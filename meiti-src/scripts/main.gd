extends Node3D
## ลำดับของเกม: วัน กิจวัตร การขัดจังหวะ กล้อง และสถิติทดสอบ

enum Mode { PLAY, BUSY, LETTER, LENS, BOOK, FADE, END, PEEK }

var world := World.new()
var meiti := Meiti.new()
var ui := Ui.new()
var sfx := Sfx.new()
var cam := Camera3D.new()

var mode := Mode.FADE
var day := 1
var loop_n := 1            ## วันที่ 2 วนมากี่รอบแล้ว
var done := {}             ## สิ่งที่ทำแล้วในวันนี้
var auto := false          ## วันนี้กิจวัตรเดินเองหรือไม่
var control := true        ## ตอนนี้ผู้เล่นคุมอยู่หรือไม่
var idle := 0.0
var wait := 0.0            ## เวลาที่เธอหยุดก่อนทำ
var resting := false
var key_found := false     ## กุญแจของวันที่ 2: นั่งเก้าอี้อีกตัว
var has_camera := false
var entries: Array = []    ## สมุดบันทึก อยู่ข้ามวัน
var clue_photo := false
var mail := ""             ## จดหมายในมือ: "" ไม่มี, "new" ยังไม่เปิด, "read" อ่านแล้ว, "reply" เขียนตอบแล้ว
var reply_place := ""      ## วันนี้ตอบจดหมายที่ไหน
var last_place := ""       ## เมื่อวานตอบที่ไหน
var visited := {}
var zone_now := ""
var path: Array = []       ## เส้นทางของกิจวัตร
var path_for := ""

var act_id := ""
var act_t := 0.0
var act_auto := false
var cued := false
var curtain_goal := 0.0
var curtain_tw: Tween
var time_now := 0.0
var time_goal := 0.0
var yaw := 0.0
var pitch := 0.0
var view_yaw := 0.0       ## ทิศที่กล้องหัน ปุ่มเดินอิงตามนี้
var key_yaw := 0.0        ## ทิศของปุ่มที่กดค้างอยู่ เปลี่ยนเมื่อปล่อยปุ่มเท่านั้น
var was_locked := false   ## เบราว์เซอร์ปลดเมาส์เองได้เมื่อกด Esc

## สถิติที่ใช้ตัดสินว่ากลไกนี้ใช้ได้หรือไม่
var stats := {"first_interrupt": -1.0, "interrupts": 0, "told": false, "loops": 1, "photos": 0, "ff": 0.0, "places": 0}
var clock_day2 := 0.0
var clock_all := 0.0

func _ready() -> void:
	_keys()
	for n in [world, meiti, sfx, ui, cam]:
		add_child(n)
	cam.current = true
	_look_third(1.0, true)
	start_day(1)

func _keys() -> void:
	# ใช้ตำแหน่งปุ่มจริง จึงเล่นได้แม้คีย์บอร์ดเป็นภาษาไทย
	var map := {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN],
		"use": [KEY_E, KEY_ENTER], "fast": [KEY_SPACE], "lens": [KEY_C], "book": [KEY_TAB], "restart": [KEY_R], "back": [KEY_ESCAPE], "mail": [KEY_F], "run": [KEY_SHIFT]}
	for a: String in map:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		for k: Key in map[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	if not InputMap.has_action("shoot"):
		InputMap.add_action("shoot")
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("shoot", m)

# ---------- วัน ----------

func start_day(d: int) -> void:
	mode = Mode.FADE
	day = d
	done = {}
	mail = ""
	last_place = reply_place
	path = []
	world.stair_s = -1.0
	world.set_day(d)
	world.ring_on(false)
	key_found = false
	auto = day == 2
	control = not auto
	idle = 0.0
	wait = 0.0
	cued = false
	time_now = 0.0
	time_goal = 0.0
	world.set_time(0.0)
	world.set_curtain(0.0)
	world.letter_mesh.visible = true
	world.camera_mesh.visible = false
	world.cup2.visible = day == 3
	world.set_chair_glow(0.0)
	meiti.visible = true
	meiti.position = Vector3(-18.2, World.UP, 0.4)
	zone_now = "bedroom"
	world.upstairs = true
	meiti.face(Vector2(0.4, 1))
	_look_third(1.0, true)
	ui.fade.color.a = 1.0
	ui.fade_l.text = "07:07"
	await get_tree().create_timer(1.6).timeout
	ui.fade_l.text = ""
	await ui.fade_to(0.0, 0.9)
	mode = Mode.PLAY
	if day == 1:
		_help()
		ui.toast("ห้องนอน")
	elif day == 2:
		_help()
		if loop_n >= 2 and stats.interrupts == 0:
			stats.told = true
			ui.toast("ขยับ WASD เมื่อไรก็ได้ เพื่อขัดจังหวะเธอ", 7.0)

func _help() -> void:
	var t := "WASD เดิน    Shift วิ่ง    E ทำ" if day == 1 else "กดค้าง Space เร่งเวลา    Tab สมุด"
	if mail == "new":
		t += "    F เปิดจดหมาย"
	elif mail == "read":
		t += "    F ตอบจดหมาย"
	if has_camera:
		t += "    C ยกกล้อง"
	ui.help.text = t

func _sleep() -> void:
	mode = Mode.FADE
	sfx.play("night")
	await ui.fade_to(1.0, 1.4)
	await get_tree().create_timer(0.8).timeout
	if day == 1:
		start_day(2)
	elif key_found:
		start_day(3)
	else:
		loop_n += 1
		stats.loops = loop_n
		start_day(2)

func _finish() -> void:
	mode = Mode.FADE
	await ui.fade_to(1.0, 1.6)
	mode = Mode.END
	ui.help.text = ""
	ui.end_l.visible = true
	var first: String = "ไม่ได้ขัดเลย" if stats.first_interrupt < 0 else "%d วินาทีหลังเริ่มวันที่ 2%s" % [stats.first_interrupt, " (หลังเกมบอกปุ่ม)" if stats.told else " (โดยไม่มีใครบอก)"]
	ui.end_l.text = "จบต้นแบบ\n\nขัดจังหวะครั้งแรก: %s\nขัดจังหวะทั้งหมด: %d ครั้ง\nวันที่ 2 วน: %d รอบ\nถ่ายภาพ: %d ใบ\nไปมาแล้ว: %d จาก 11 ที่\nเร่งเวลา: %d วินาที\nเล่นทั้งหมด: %d นาที %d วินาที\n\nกด C คัดลอกผลส่งให้คนทำเกม        กด R เริ่มใหม่" % [
		first, stats.interrupts, stats.loops, stats.photos, stats.places, stats.ff, int(clock_all) / 60, int(clock_all) % 60]
	_save_stats()

func _save_stats() -> void:
	var path := "user://playtest.csv"
	var fresh := not FileAccess.file_exists(path)
	var f := FileAccess.open(path, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if f == null:
		return
	if fresh:
		f.store_line("time,first_interrupt_s,was_told,interrupts,day2_loops,photos,clue_photo,fast_forward_s,total_s,places")
	f.seek_end()
	f.store_line(_stats_line())
	print("playtest log: ", ProjectSettings.globalize_path(path))

func _stats_line() -> String:
	return "%s,%.1f,%s,%d,%d,%d,%s,%.1f,%.0f,%d" % [Time.get_datetime_string_from_system(), stats.first_interrupt, stats.told,
		stats.interrupts, stats.loops, stats.photos, clue_photo, stats.ff, clock_all, stats.places]

# ---------- ทุกเฟรม ----------

func _process(delta: float) -> void:
	if mode != Mode.END and mode != Mode.FADE:
		clock_all += delta
		if day == 2:
			clock_day2 += delta
	time_now = move_toward(time_now, time_goal, delta * 0.12)
	world.set_time(time_now)
	ui.bar.visible = mode == Mode.BUSY
	world.marker.visible = false
	ui.prompt.text = ""
	meiti.moving = false
	meiti.speed = 1.0
	_zone_check()
	meiti.sitting = mode == Mode.BUSY and act_id != "reply" and world.spots[act_id].has("sit") and not world.spots[act_id].has("stand")
	match mode:
		Mode.PLAY: _play(delta)
		Mode.BUSY: _busy(delta)
		Mode.LETTER:
			ui.prompt.text = "E  พับเก็บ"
			if Input.is_action_just_pressed("use"):
				_close_letter()
		Mode.LENS: _lens()
		Mode.PEEK:
			ui.prompt.text = "E  ถอยออกมา"
			if Input.is_action_just_pressed("use") or Input.is_action_just_pressed("back"):
				mode = Mode.PLAY
				_look_third(1.0, true)
		Mode.BOOK:
			if Input.is_action_just_pressed("book") or Input.is_action_just_pressed("back"):
				ui.book.visible = false
				mode = Mode.PLAY
		Mode.END:
			if Input.is_action_just_pressed("lens"):
				DisplayServer.clipboard_set("MEITI " + _stats_line())
				ui.end_l.text = ui.end_l.text.replace("กด C คัดลอกผลส่งให้คนทำเกม", "คัดลอกแล้ว ขอบคุณ")
			if Input.is_action_just_pressed("restart"):
				get_tree().reload_current_scene()
	var seated: bool = mode == Mode.BUSY and act_id != "reply" and world.spots[act_id].has("sit")
	meiti.body.position.y = lerpf(meiti.body.position.y, 0.0 if seated else world.floor_at(meiti.position), 1.0 - exp(-delta * 10.0))
	if mode != Mode.LENS and mode != Mode.PEEK:
		_look_third(delta)

func _zone_check() -> void:
	var z := world.zone(meiti.position)
	if z == zone_now or mode == Mode.FADE:
		return
	zone_now = z
	world.upstairs = z == "bedroom" or z == "stairs"
	world.maze_fog = z == "maze" and world._maze_real
	if z == "maze" or z == "green":
		sfx.play("crow")
	if not visited.has(z):
		visited[z] = true
		stats.places = visited.size()
		if z != "stairs":
			ui.toast(World.ZONE_NAMES[z])
	sfx.radio_near(meiti.position.distance_to(world.spots["radio"].focus))

func _play(delta: float) -> void:
	var v := Input.get_vector("left", "right", "up", "down")
	if v == Vector2.ZERO:
		key_yaw = view_yaw
	v = v.rotated(-key_yaw)
	if day >= 2 and Input.is_action_just_pressed("book"):
		ui.fill_book(entries)
		ui.book.visible = true
		mode = Mode.BOOK
		return
	if Input.is_action_just_pressed("mail") and mail in ["new", "read"]:
		if not control:
			_interrupt()
		idle = 0.0
		if mail == "new":
			_open_letter()
		else:
			_begin("reply", false)
		return
	if has_camera and Input.is_action_just_pressed("lens"):
		_raise_camera()
		return
	if not control and (v != Vector2.ZERO or Input.is_action_just_pressed("use")):
		_interrupt()
	if control:
		_player(v, delta)
	else:
		_routine(delta)

func _player(v: Vector2, delta: float) -> void:
	if v != Vector2.ZERO:
		idle = 0.0
		meiti.moving = true
		meiti.face(v)
		var k := Data.RUN if Input.is_action_pressed("run") else 1.0
		meiti.speed = k
		meiti.position = world.walk(meiti.position, v * Data.WALK_SPEED * k * minf(delta, 0.1))
		sfx.radio_near(meiti.position.distance_to(world.spots["radio"].focus))
	elif auto:
		idle += delta
		if idle > Data.RESUME_AFTER:
			control = false
			path_for = ""
			wait = 0.0
			cued = false
			ui.toast("เธอกลับไปทำตามเดิม")
	if day != 2:
		var n := next_step()
		if n != "":
			world.marker.visible = true
			world.marker.position = world.spots[n].focus + Vector3(0, 0.6 + sin(Time.get_ticks_msec() * 0.004) * 0.06, 0)
	var id := _nearest()
	if id != "":
		ui.prompt.text = "E  " + _prompt(id)
		if Input.is_action_just_pressed("use"):
			idle = 0.0
			_begin(id, false)

func _interrupt() -> void:
	control = true
	idle = 0.0
	stats.interrupts += 1
	if stats.first_interrupt < 0:
		stats.first_interrupt = clock_day2
	sfx.play("stop")
	meiti.feel("Surprised", 1.4)
	ui.toast("เธอหยุด")

## กิจวัตรเดินเองไปยังสิ่งถัดไปที่ยังไม่ได้ทำ
func _routine(delta: float) -> void:
	var ff := 1.0
	if Input.is_action_pressed("fast"):
		ff = Data.FAST_FORWARD
		stats.ff += delta
	var id := next_step()
	var goal: Vector3 = world.spots[id].at
	if world.stair_s >= 0.0:
		var before := meiti.position
		meiti.position = world.climb((1.0 if goal.y > 1.0 else -1.0) * Data.AUTO_SPEED * delta * ff)
		meiti.moving = true
		meiti.speed = 2.2 if ff > 1.0 else 1.0
		meiti.face(Vector2(meiti.position.x - before.x, meiti.position.z - before.z))
		return
	if path_for != id:
		path_for = id
		path = world.route(meiti.position, goal)
	if not path.is_empty():
		var next: Vector3 = path[0]
		if absf(next.y - meiti.position.y) > 1.0:
			world.stair_s = 0.01 if next.y > 1.0 else 0.99
			path.pop_front()
			return
		_step_to(next, delta * ff)
		if meiti.position.distance_to(next) < 0.05:
			path.pop_front()
		return
	# เธอหยุดก่อนทำ นี่คือช่องให้ผู้เล่นขัด
	var hold := Data.HESITATE_CHAIR if id == "chair1" else Data.HESITATE
	if id == "chair1" and not cued:
		cued = true
		sfx.play("bell")
	if id == "chair1":
		ff = 1.0
		var c: Vector3 = world.spots.chair2.focus
		meiti.face(Vector2(c.x - meiti.position.x, c.z - meiti.position.z))
		world.set_chair_glow(0.28 * sin(PI * clampf(wait / hold, 0, 1)))
	else:
		_face_spot(id)
	wait += delta * ff
	if wait >= hold:
		wait = 0.0
		world.set_chair_glow(0.0)
		_begin(id, true)

func _step_to(goal: Vector3, d: float) -> void:
	meiti.speed = 2.2 if Input.is_action_pressed("fast") else 1.0
	meiti.moving = true
	meiti.face(Vector2(goal.x - meiti.position.x, goal.z - meiti.position.z))
	meiti.position = meiti.position.move_toward(goal, Data.AUTO_SPEED * d)
	sfx.radio_near(meiti.position.distance_to(world.spots["radio"].focus))

func _face_spot(id: String) -> void:
	var f: Vector3 = world.spots[id].focus
	meiti.face(Vector2(f.x - meiti.position.x, f.z - meiti.position.z))

# ---------- สิ่งที่ทำได้ ----------

func next_step() -> String:
	if day == 3:
		return "" if done.has("letter") else "letter"
	for s: String in Data.ROUTINE:
		if not done.has(s):
			return s
	return ""

func can_do(id: String) -> bool:
	if id == "curtain" and day == 2:
		return true
	if id in ["pond", "radio", "toy", "green", "far", "sofa", "chaise", "chair1"]:
		return true
	if id == "chair2" and (done.has(id) or day == 3):
		return true
	if done.has(id):
		return false
	if day == 1:
		return id == next_step() or id == "chair2"
	if day == 3:
		return id == "letter"
	match id:
		"camera": return key_found and not has_camera
		"mailbox": return mail == "reply"
		"write": return mail == "read" or mail == "new"
		"bed": return done.has("mailbox")
	return true

## นั่งเล่นเฉย ๆ ไม่นับเป็นขั้นของกิจวัตร
func _just_sitting(id: String) -> bool:
	if id in ["sofa", "chaise"]:
		return true
	if id == "chair1":
		return done.has(id) or day == 3 or (day == 1 and next_step() != id)
	return id == "chair2" and (done.has(id) or day == 3)

func _prompt(id: String) -> String:
	if _just_sitting(id):
		return "นั่งพัก"
	if id == "curtain" and world.curtain_open > 0.5:
		return "ปิดม่าน"
	if id == "radio" and sfx._radio_on:
		return "ปิดวิทยุ"
	return Data.ACTIONS[id].prompt

func _nearest() -> String:
	var best := ""
	if world.stair_s >= 0.0:
		return best
	var bd := Data.REACH
	for id: String in world.spots:
		var d := world.reach(id, meiti.position)
		if d < bd and can_do(id):
			bd = d
			best = id
	return best

func _begin(id: String, by_routine: bool) -> void:
	if day == 1 and id == "chair2":
		ui.toast("เธอไม่เคยนั่งตัวนี้  วันนี้ก็ยังไม่กล้า")
		return
	resting = _just_sitting(id) and not by_routine
	act_id = id
	act_t = 0.0
	act_auto = by_routine
	mode = Mode.BUSY
	path_for = ""
	if id == "reply":
		meiti.feel("Look_Down", 3.0)
		return
	_face_spot(id)
	if id == "radio" and sfx._radio_on:
		sfx.radio(false)
		mode = Mode.PLAY
		return
	if id == "radio":
		sfx.radio(true)
	if id == "pond":
		world.ring_on(true)
		meiti.feel("Smile", 7.0)
	if world.spots[id].has("sit"):
		meiti.position = world.spots[id].sit
		meiti.face(world.spots[id].dir)
		meiti.snap_face()
	if id == "curtain":
		curtain_goal = 0.0 if world.curtain_open > 0.5 else 1.0
		curtain_tw = create_tween()
		curtain_tw.tween_method(world.set_curtain, world.curtain_open, curtain_goal, Data.ACTIONS[id].secs).set_trans(Tween.TRANS_SINE)

func _busy(delta: float) -> void:
	var secs: float = 2.4 if act_id == "reply" else (30.0 if resting else Data.ACTIONS[act_id].secs)
	if act_auto:
		if Input.is_action_pressed("fast"):
			delta *= Data.FAST_FORWARD
		if act_id != "curtain" and Input.get_vector("left", "right", "up", "down") != Vector2.ZERO:
			meiti.position = world.spots[act_id].at
			mode = Mode.PLAY
			_interrupt()
			return
	# กิจกรรมเล่น ๆ เลิกเมื่อไรก็ได้ แค่ขยับ
	if (resting or act_id in ["pond", "radio", "green"]) and act_t > 0.6 and Input.get_vector("left", "right", "up", "down") != Vector2.ZERO:
		act_t = secs
	act_t += delta
	ui.bar.value = act_t / secs
	if resting:
		ui.bar.visible = false
		ui.prompt.text = "เดินเพื่อลุก"
	if act_t >= secs:
		_complete(act_id)

func _complete(id: String) -> void:
	mode = Mode.PLAY
	idle = 0.0
	if id == "reply" or id == "write":
		if mail == "new":
			_open_letter()
			return
		mail = "reply"
		done["write"] = true
		reply_place = world.zone(meiti.position)
		_note("ตอบจดหมาย\nที่" + World.ZONE_NAMES[reply_place])
		sfx.play("soft")
		_advance()
		_help()
		return
	meiti.position = world.spots[id].at
	if resting:
		resting = false
		return
	var note: String = Data.ACTIONS[id].note
	match id:
		"curtain":
			# ตอนเร่งเวลา ท่าทางจบก่อนม่านเลื่อนสุด จึงตัดสินจากปลายทาง
			curtain_tw.kill()
			world.set_curtain(curtain_goal)
			if curtain_goal < 0.5:
				done.erase("curtain")   # ถ้าปล่อยมือ เธอจะกลับมาเปิดม่านเอง
				_note("ปิดม่าน\nแสงหายไป")
				ui.toast("ห้องมืดลง")
				return
			if done.has("curtain"):
				return
		"letter":
			world.letter_mesh.visible = false
			mail = "new"
			if act_auto or day == 3:
				_open_letter()
			else:
				ui.toast("กด F เปิดอ่านตรงไหนก็ได้", 5.0)
		"mailbox":
			mail = ""
			world.mail_flag(true)
		"toy":
			mode = Mode.PEEK
			cam.cull_mask = 1
			cam.fov = 46
			cam.position = World.PEEK + world.peek_cam
			cam.rotation = Vector3(0.02 if world.peek_cam.z > 5.0 else -0.06, 0, 0)
		"pond":
			world.ring_on(false)
		"far":
			_note(note)
			_through_door()
			return
		"chair2":
			key_found = true
			meiti.feel("Smile", 3.0)
			done["chair1"] = true
			sfx.play("bell")
			if not has_camera:
				world.camera_mesh.visible = true
				ui.toast("จากตรงนี้ เธอเห็นบางอย่างวางอยู่บนโต๊ะเล็ก", 5.0)
		"camera":
			has_camera = true
			world.camera_mesh.visible = false
			meiti.cam_prop.visible = true
			_help()
			ui.toast("กด C เพื่อยกกล้องขึ้นมอง", 5.0)
	if id not in ["chair2", "letter"]:
		sfx.play("soft")
	done[id] = true
	_note(note)
	_advance()
	_help()
	if id == "bed":
		_sleep()

func _advance() -> void:
	var n := 0
	for s: String in Data.ROUTINE:
		n += int(done.has(s))
	time_goal = 0.97 if done.has("mailbox") else float(n) / Data.ROUTINE.size()

func _open_letter() -> void:
	mail = "read"
	ui.show_letter(Data.letter_from(day, loop_n, last_place))
	mode = Mode.LETTER
	_help()

## บ้านอีกหลังคือบ้านหลังเดิม
func _through_door() -> void:
	mode = Mode.FADE
	await ui.fade_to(1.0, 0.7)
	meiti.position = Vector3(0.2, 0, 2.2)
	meiti.face(Vector2(0, -1))
	meiti.snap_face()
	_look_third(1.0, true)
	await ui.fade_to(0.0, 0.9)
	mode = Mode.PLAY
	ui.toast("บ้านหลังเดิม", 4.0)

func _close_letter() -> void:
	ui.letter_box.visible = false
	mode = Mode.PLAY
	if day == 3:
		_finish()

func _note(text: String) -> void:
	entries.append({"day": day, "text": text})

# ---------- มุมมอง ----------

## กล้องของแต่ละที่ มองไปทาง -z เสมอ เหมือนมีคนมองเข้ามาในบ้านตุ๊กตา
func _look_third(delta: float, snap := false) -> void:
	cam.cull_mask = 1
	var p := meiti.position
	var goal := Vector3.ZERO
	var tilt := -5.0
	var fov := 48.0
	var turn := 0.0
	match world.zone(p):
		"bedroom":
			goal = Vector3(clampf(p.x, -19.5, -17.0), World.UP + 2.3, 8.0)
		"stairs":
			goal = Vector3(clampf(p.x, -12.5, -5.0), p.y + 2.4, 9.0)
		"empty":
			goal = Vector3(clampf(p.x, -21.4, -18.6) if world.dusk else -18.6, 2.1, 7.4)
		"annex":
			# มองผ่านอุโมงค์เข้าไปทางทิศตะวันตก
			goal = Vector3(clampf(p.x + 4.4, -26.5, -21.0), 1.95, 0.95)
			tilt = 5.0
			fov = 70.0
			turn = PI / 2
		"tea":
			goal = Vector3(clampf(p.x, 11.4, 12.4), 2.2, 7.2)
		"hall":
			goal = Vector3(clampf(p.x, -7.5, 2.0), 2.9, 9.0)
			tilt = -4.0
			if p.z < -3.2:
				goal = Vector3(0, 2.4, 4.0)
		"maze":
			goal = p + (Vector3(0, 11.5, 5.2) if world._maze_real else Vector3(0, 10.0, 4.6))
			tilt = -65.0
		"green":
			goal = Vector3(clampf(p.x, 26.6, 30.6), 3.6, -20.0)
			tilt = -9.0
			if world._green_real:
				goal = Vector3(clampf(p.x, world.GREEN_AT.x - 0.6, world.GREEN_AT.x + 0.6), 3.2, world.GREEN_AT.z + 11.14)
				tilt = 3.0
			if world.dusk:
				goal = Vector3(world.GREEN_AT.x - 11.14, 3.2, clampf(p.z, world.GREEN_AT.z - 0.6, world.GREEN_AT.z + 0.6))
				turn = -PI / 2
		"far":
			goal = p + Vector3(0, 3.4, 8.0)
			tilt = -3.0
		"pond":
			goal = Vector3(p.x, 4.4, minf(p.z + 8.0, -5.6))
			tilt = -19.0
		_:
			goal = Vector3(p.x, 2.7, p.z + 5.6)
			tilt = -8.0
			if goal.z > -5.6:
				# ใกล้ประตู: มองผ่านกลางช่องม่าน แล้วค่อยออกมาข้างนอก
				if absf(p.x) < 2.4 and p.z > -8.6:
					goal.x = clampf(goal.x, -0.25, 0.25)
					goal.z = p.z + 5.0
				else:
					goal.z = -5.6
					if world.dusk:
						# หลังบ้านถอยกล้องไม่ได้ จึงเงยขึ้นและใช้มุมกว้างแทน
						var tight := clampf((p.z + 11.2) / 3.0, 0.0, 1.0)
						goal.y = lerpf(2.7, 3.1, tight)
						tilt = lerpf(-8.0, -24.0, tight)
						fov = lerpf(48.0, 66.0, tight)
	var far_jump := cam.position.distance_to(goal) > 26.0
	var k := 1.0 if snap or far_jump else 1.0 - exp(-delta * 3.2)
	cam.position = cam.position.lerp(goal, k)
	view_yaw = turn
	cam.rotation = Vector3(lerp_angle(cam.rotation.x, deg_to_rad(tilt), k), lerp_angle(cam.rotation.y, turn, k), 0)
	cam.fov = lerpf(cam.fov, fov, k)

func _raise_camera() -> void:
	mode = Mode.LENS
	meiti.visible = false
	yaw = meiti.body.rotation.y + PI
	# ไม่มีผนังด้านหน้า จึงเริ่มมองเข้าหาห้องเสมอ
	if cos(yaw) < 0.2:
		yaw = 0.0
	pitch = 0.0
	ui.finder.visible = true
	ui.toast("", 0.0)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	was_locked = false
	sfx.play("soft")

func _lower_camera() -> void:
	mode = Mode.PLAY
	idle = 0.0
	meiti.visible = true
	ui.finder.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_look_third(1.0, true)

func _lens() -> void:
	cam.cull_mask = 1 | (1 << (World.LENS_LAYER - 1))
	cam.fov = 52
	cam.position = meiti.position + Vector3(0, 1.3, 0)
	cam.rotation = Vector3(pitch, yaw, 0)
	ui.prompt.text = "คลิกซ้าย  ถ่าย        C  วางกล้อง"
	var locked := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var released := was_locked and not locked
	was_locked = locked
	if released or Input.is_action_just_pressed("lens") or Input.is_action_just_pressed("back"):
		_lower_camera()
	elif Input.is_action_just_pressed("shoot"):
		_shoot()

func _shoot() -> void:
	var to := (world.chair_mark - cam.global_position)
	var is_clue := to.length() < 7.0 and rad_to_deg(to.angle_to(-cam.global_basis.z)) < 17.0
	stats.photos += 1
	ui.visible = false
	await RenderingServer.frame_post_draw
	var e := {"day": day, "text": "ที่ของฉัน?" if is_clue else "ภาพถ่าย"}
	var img := get_viewport().get_texture().get_image()
	if img:
		img.resize(480, int(480.0 * img.get_height() / img.get_width()))
		e["photo"] = ImageTexture.create_from_image(img)
	entries.append(e)
	ui.visible = true
	ui.do_flash()
	sfx.play("click")
	if is_clue:
		clue_photo = true
		ui.toast("มีคนวาดกรอบไว้รอบเก้าอี้ตัวนี้", 4.0)
	else:
		ui.toast("เก็บลงสมุดแล้ว", 2.0)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and mode == Mode.LENS:
		yaw -= e.relative.x * 0.0028
		pitch = clampf(pitch - e.relative.y * 0.0028, -1.1, 1.1)
