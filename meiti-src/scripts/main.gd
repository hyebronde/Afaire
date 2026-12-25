extends Node3D
## ลำดับของเกม: วัน กิจวัตร การขัดจังหวะ กล้อง และสถิติทดสอบ

enum Mode { PLAY, BUSY, LETTER, LENS, BOOK, FADE, END }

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
var key_found := false     ## กุญแจของวันที่ 2: นั่งเก้าอี้อีกตัว
var has_camera := false
var entries: Array = []    ## สมุดบันทึก อยู่ข้ามวัน
var clue_photo := false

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
var was_locked := false   ## เบราว์เซอร์ปลดเมาส์เองได้เมื่อกด Esc

## สถิติที่ใช้ตัดสินว่ากลไกนี้ใช้ได้หรือไม่
var stats := {"first_interrupt": -1.0, "interrupts": 0, "told": false, "loops": 1, "photos": 0, "ff": 0.0, "found_after_hint": false}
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
		"use": [KEY_E, KEY_ENTER], "fast": [KEY_SPACE], "lens": [KEY_C], "book": [KEY_TAB], "restart": [KEY_R], "back": [KEY_ESCAPE]}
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
	meiti.position = Vector3(-3.3, 0, -0.9)
	meiti.face(Vector2(0.4, 1))
	_look_third(1.0, true)
	ui.fade.color.a = 1.0
	ui.fade_l.text = "07:07"
	await get_tree().create_timer(1.6).timeout
	ui.fade_l.text = ""
	await ui.fade_to(0.0, 0.9)
	mode = Mode.PLAY
	if day == 1:
		ui.help.text = "WASD เดิน    E ทำ"
	elif day == 2:
		_help_day2()
		if loop_n >= 2 and stats.interrupts == 0:
			stats.told = true
			ui.toast("ขยับ WASD เมื่อไรก็ได้ เพื่อขัดจังหวะเธอ", 7.0)

func _help_day2() -> void:
	ui.help.text = "กดค้าง Space เร่งเวลา    Tab สมุด" + ("    C ยกกล้อง" if has_camera else "")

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
	ui.end_l.text = "จบต้นแบบ\n\nขัดจังหวะครั้งแรก: %s\nขัดจังหวะทั้งหมด: %d ครั้ง\nวันที่ 2 วน: %d รอบ\nถ่ายภาพ: %d ใบ\nเร่งเวลา: %d วินาที\nเล่นทั้งหมด: %d นาที %d วินาที\n\nกด C คัดลอกผลส่งให้คนทำเกม        กด R เริ่มใหม่" % [
		first, stats.interrupts, stats.loops, stats.photos, stats.ff, int(clock_all) / 60, int(clock_all) % 60]
	_save_stats()

func _save_stats() -> void:
	var path := "user://playtest.csv"
	var fresh := not FileAccess.file_exists(path)
	var f := FileAccess.open(path, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if f == null:
		return
	if fresh:
		f.store_line("time,first_interrupt_s,was_told,interrupts,day2_loops,photos,clue_photo,fast_forward_s,total_s")
	f.seek_end()
	f.store_line(_stats_line())
	print("playtest log: ", ProjectSettings.globalize_path(path))

func _stats_line() -> String:
	return "%s,%.1f,%s,%d,%d,%d,%s,%.1f,%.0f" % [Time.get_datetime_string_from_system(), stats.first_interrupt, stats.told,
		stats.interrupts, stats.loops, stats.photos, clue_photo, stats.ff, clock_all]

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
	meiti.sitting = mode == Mode.BUSY and world.spots[act_id].has("sit")
	match mode:
		Mode.PLAY: _play(delta)
		Mode.BUSY: _busy(delta)
		Mode.LETTER:
			ui.prompt.text = "E  พับเก็บ"
			if Input.is_action_just_pressed("use"):
				_close_letter()
		Mode.LENS: _lens()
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
	if mode != Mode.LENS:
		_look_third(delta)

func _pos2() -> Vector2:
	return Vector2(meiti.position.x, meiti.position.z)

func _set_pos2(p: Vector2) -> void:
	meiti.position = Vector3(p.x, 0, p.y)

func _play(delta: float) -> void:
	var v := Input.get_vector("left", "right", "up", "down")
	if day >= 2 and Input.is_action_just_pressed("book"):
		ui.fill_book(entries)
		ui.book.visible = true
		mode = Mode.BOOK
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
		_set_pos2(world.walkable(_pos2() + v * Data.WALK_SPEED * delta))
	elif auto:
		idle += delta
		if idle > Data.RESUME_AFTER:
			control = false
			wait = 0.0
			cued = false
			ui.toast("เธอกลับไปทำตามเดิม")
	if day != 2:
		var n := next_step()
		if n != "":
			world.marker.visible = true
			world.marker.position = world.spots[n].focus + Vector3(0, 0.55 + sin(Time.get_ticks_msec() * 0.004) * 0.06, 0)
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
	var goal: Vector2 = world.spots[id].at
	var p := _pos2()
	var inside := p.y > -3.6
	if inside != (goal.y > -3.6):
		goal = World.DOOR_IN if inside and absf(p.x) > 0.3 else (World.DOOR_OUT if inside else (World.DOOR_OUT if absf(p.x) > 0.3 and p.y < -5.3 else World.DOOR_IN))
		_step_to(goal, delta * ff)
		return
	if p.distance_to(goal) > 0.05:
		_step_to(goal, delta * ff)
		return
	# เธอหยุดก่อนทำ นี่คือช่องให้ผู้เล่นขัด
	var hold := Data.HESITATE_CHAIR if id == "chair1" else Data.HESITATE
	if id == "chair1" and not cued:
		cued = true
		sfx.play("bell")
	if id == "chair1":
		ff = 1.0
		var c: Vector3 = world.spots.chair2.focus
		meiti.face(Vector2(c.x, c.z) - p)
		world.set_chair_glow(0.28 * sin(PI * clampf(wait / hold, 0, 1)))
	else:
		_face_spot(id)
	wait += delta * ff
	if wait >= hold:
		wait = 0.0
		world.set_chair_glow(0.0)
		_begin(id, true)

func _step_to(goal: Vector2, d: float) -> void:
	meiti.speed = 2.2 if Input.is_action_pressed("fast") else 1.0
	var p := _pos2()
	meiti.moving = true
	meiti.face(goal - p)
	_set_pos2(p.move_toward(goal, Data.AUTO_SPEED * d))

func _face_spot(id: String) -> void:
	var f: Vector3 = world.spots[id].focus
	meiti.face(Vector2(f.x, f.z) - _pos2())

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
	if done.has(id):
		return false
	if day == 1:
		return id == next_step() or id == "chair2"
	if day == 3:
		return id == "letter"
	match id:
		"camera": return key_found and not has_camera
		"mailbox": return done.has("lake")
		"bed": return done.has("mailbox")
	return true

func _prompt(id: String) -> String:
	if id == "curtain" and world.curtain_open > 0.5:
		return "ปิดม่าน"
	return Data.ACTIONS[id].prompt

func _nearest() -> String:
	var best := ""
	var bd := Data.REACH
	for id: String in world.spots:
		var d := _pos2().distance_to(world.spots[id].at)
		if d < bd and can_do(id):
			bd = d
			best = id
	return best

func _begin(id: String, by_routine: bool) -> void:
	if day == 1 and id == "chair2":
		ui.toast("เธอไม่เคยนั่งตัวนี้")
		return
	act_id = id
	act_t = 0.0
	act_auto = by_routine
	mode = Mode.BUSY
	_face_spot(id)
	if world.spots[id].has("sit"):
		meiti.position = world.spots[id].sit
		meiti.face(Vector2(-1 if id == "chair1" else 1, 0) if id != "lake" else Vector2(0, 1))
		meiti.snap_face()
	if id == "curtain":
		curtain_goal = 0.0 if world.curtain_open > 0.5 else 1.0
		curtain_tw = create_tween()
		curtain_tw.tween_method(world.set_curtain, world.curtain_open, curtain_goal, Data.ACTIONS[id].secs).set_trans(Tween.TRANS_SINE)

func _busy(delta: float) -> void:
	var secs: float = Data.ACTIONS[act_id].secs
	if act_auto:
		if Input.is_action_pressed("fast"):
			delta *= Data.FAST_FORWARD
		if act_id != "curtain" and Input.get_vector("left", "right", "up", "down") != Vector2.ZERO:
			_set_pos2(world.spots[act_id].at)
			mode = Mode.PLAY
			_interrupt()
			return
	act_t += delta
	ui.bar.value = act_t / secs
	if act_t >= secs:
		_complete(act_id)

func _complete(id: String) -> void:
	_set_pos2(world.spots[id].at)
	mode = Mode.PLAY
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
			ui.show_letter(Data.letter(day, loop_n))
			mode = Mode.LETTER
		"chair2":
			key_found = true
			meiti.feel("Smile", 3.0)
			done["chair1"] = true
			sfx.play("bell")
			if not has_camera:
				world.camera_mesh.visible = true
				ui.toast("จากตรงนี้ เธอเห็นบางอย่างแขวนอยู่บนกิ่งไม้", 5.0)
		"camera":
			has_camera = true
			world.camera_mesh.visible = false
			meiti.cam_prop.visible = true
			_help_day2()
			ui.toast("กด C เพื่อยกกล้องขึ้นมอง", 5.0)
	if id not in ["chair2", "letter"]:
		sfx.play("soft")
	done[id] = true
	_note(note)
	var n := 0
	for s: String in Data.ROUTINE:
		n += int(done.has(s))
	time_goal = float(n) / Data.ROUTINE.size()
	if id == "bed":
		_sleep()

func _close_letter() -> void:
	ui.letter_box.visible = false
	mode = Mode.PLAY
	if day == 3:
		_finish()

func _note(text: String) -> void:
	entries.append({"day": day, "text": text})

# ---------- มุมมอง ----------

func _look_third(delta: float, snap := false) -> void:
	cam.cull_mask = 1
	cam.fov = 48
	var p := meiti.position
	var outside := smoothstep(-3.2, -6.0, p.z)
	var goal := Vector3(p.x * lerpf(0.42, 0.7, outside), lerpf(2.5, 2.0, outside), lerpf(8.6, p.z + 4.6, outside))
	# ตอนกล้องยังอยู่ในห้อง ให้มองผ่านกลางช่องม่านเสมอ
	if outside > 0.0 and cam.position.z > -5.2:
		goal.x = clampf(goal.x, -0.25, 0.25)
	var k := 1.0 if snap else 1.0 - exp(-delta * 3.0)
	cam.position = cam.position.lerp(goal, k)
	cam.rotation = Vector3(deg_to_rad(-4.0), 0, 0)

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
