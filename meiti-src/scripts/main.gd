extends Node3D
## ลำดับของเกม: วัน กิจวัตร การขัดจังหวะ กล้อง และสถิติทดสอบ

enum Mode { PLAY, BUSY, LETTER, LENS, BOOK, FADE, END, PEEK, SCENE, PILE, CHOOSE, START }

var world := World.new()
var meiti := Meiti.new()
var ui := Ui.new()
var sfx := Sfx.new()
var cam := Camera3D.new()

var odd := Odd.new()
var mode := Mode.FADE
var day := 1
var loop_n := 1            ## วันนี้วนมากี่รอบแล้ว
var done := {}             ## สิ่งที่ทำแล้วในวันนี้
var auto := false          ## วันนี้กิจวัตรเดินเองหรือไม่
var control := true        ## ตอนนี้ผู้เล่นคุมอยู่หรือไม่
var idle := 0.0
var wait := 0.0            ## เวลาที่เธอหยุดก่อนทำ
var resting := false
var key_found := false     ## เจอเหตุการณ์ของวันแล้วหรือยัง ดู Data.DAYS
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
var loose_shift := ""
var pile_i := 0
var pick := 0
var sent: Dictionary = {}  ## ภาพที่ใส่ซองฉบับสุดท้าย
var room_seen := false
var lamp_ready := false    ## วันที่ 7 โคมดับหมดแล้ว จุดได้
var lamp_seq := false
var scene_n := 0
var pushes := 0            ## เช้าสุดท้าย: กี่ครั้งที่กดแล้วเธอไม่ทำตาม
const SAVE := "user://meiti_save.json"
var was_locked := false   ## เบราว์เซอร์ปลดเมาส์เองได้เมื่อกด Esc

## สถิติที่ใช้ตัดสินว่ากลไกนี้ใช้ได้หรือไม่
var stats := {"first_interrupt": -1.0, "interrupts": 0, "told": false, "loops": 1, "photos": 0, "ff": 0.0, "places": 0}
var clock_day2 := 0.0
var clock_all := 0.0

func _ready() -> void:
	_keys()
	_spots()
	for n in [world, meiti, sfx, ui, cam]:
		add_child(n)
	add_child(odd)
	odd.setup(world)
	odd.stick_print()
	cam.current = true
	_look_third(1.0, true)
	if FileAccess.file_exists(SAVE):
		mode = Mode.START
		var s: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if s is Dictionary and s.get("v") == 1 and (int(s.day) > 1 or int(s.loop) > 1):
			ui.fade_l.text = "วันที่ %d\n\nE  เล่นต่อ        R  เริ่มใหม่" % s.day
			return
	start_day(1)

## จุดเพิ่มของเหตุการณ์ในแต่ละวัน
func _spots() -> void:
	world.extra_spots = {
		"letters": {"at": Vector3(43.5 - 4.0, 0, -14.8), "focus": Vector3(43.5, 1.2, -14.8)},
		"eye": {"at": Vector3(0, 0, -2.45), "focus": Vector3(0, 1.9, -3.6)},
		"finger": {"at": Vector3(-29.0, 0, 0.9), "focus": Vector3(-30.0, 2.4, 0.9)},
		"lamp": {"at": Vector3(-17.9, World.UP, -0.75), "focus": Vector3(-17.85, World.UP + 2.35, -2.29)},
		"gcurtain": {"at": Vector3(46.2, 0, -48.9), "focus": Vector3(47.6, 1.5, -47.8)},
		"p1": {"at": Vector3(-16.6, World.UP, -0.7), "focus": Vector3(-15.8, World.UP + 1.3, -2.5), "eye": Vector3(-16.5, World.UP + 1.6, -0.4), "fov": 48.0},
		"p2": {"at": Vector3(-8.8, 0, -2.6), "focus": Vector3(-8.75, 2.05, -4.1), "eye": Vector3(-8.3, 1.7, -0.9), "fov": 58.0},
		"p3": {"at": Vector3(-29.2, 0, 1.4), "focus": Vector3(-29.81, 2.73, 1.36), "eye": Vector3(-29.2, 2.75, 1.5), "fov": 42.0},
		"p4": {"at": Vector3(-23.2, 0, -12.9), "focus": Vector3(-21.5, 6.6, -33.0), "eye": Vector3(-23.0, 1.9, -13.4), "fov": 40.0, "icon": Vector3(-23.0, 2.4, -14.5)},
		"p5": {"at": Vector3(17.3, 0, -35.0), "focus": Vector3(17.6, 0.0, -36.0), "eye": Vector3(17.2, 1.5, -34.6), "fov": 44.0},
	}

# ---------- เซฟ ----------

## เก็บทุกเช้า รูปถ่ายย่อเป็น jpg ฝังไว้ในไฟล์เดียว
func _save() -> void:
	var list: Array = []
	for e: Dictionary in entries:
		var c := {"day": e.day, "text": e.text}
		if e.has("photo"):
			c["jpg"] = Marshalls.raw_to_base64((e.photo as ImageTexture).get_image().save_jpg_to_buffer(0.8))
		list.append(c)
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"v": 1, "day": day, "loop": loop_n, "camera": has_camera, "entries": list, "seen": odd.seen.keys(),
			"place": last_place, "stats": stats, "clock": clock_all, "clue": clue_photo, "sent": entries.find(sent) if not sent.is_empty() else -1}))

func _resume() -> void:
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	entries = []
	for c: Dictionary in s.entries:
		var e := {"day": int(c.day), "text": c.text}
		if c.has("jpg"):
			var img := Image.new()
			if img.load_jpg_from_buffer(Marshalls.base64_to_raw(c.jpg)) == OK:
				e["photo"] = ImageTexture.create_from_image(img)
		entries.append(e)
	has_camera = s.camera
	meiti.cam_prop.visible = has_camera
	for k: String in s.stats:
		if stats.has(k):
			stats[k] = s.stats[k]
	clock_all = s.clock
	clue_photo = s.clue
	if int(s.sent) >= 0 and int(s.sent) < entries.size():
		sent = entries[int(s.sent)]
	loop_n = int(s.loop)
	day = int(s.day)
	reply_place = s.place
	for k: String in s.seen:
		odd.seen[k] = true
	start_day(day)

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
	if reply_place != "" or d != day:
		last_place = reply_place
	reply_place = ""
	day = d
	done = {}
	mail = ""
	world.mail_flag(false)
	resting = false
	room_seen = false
	lamp_ready = false
	lamp_seq = false
	sfx.radio(false)
	sfx.broken = d == 6
	scene_n += 1
	if d >= 5 and d < 9 and not has_camera:
		has_camera = true
		meiti.cam_prop.visible = true
	path = []
	world.stair_s = -1.0
	world.set_day(d)
	odd.setup_day(mini(d, 9), loop_n > 1)
	world.ring_on(false)
	_save()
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
	world.letter_mesh.visible = d < 7
	world.camera_mesh.visible = d in [3, 4] and not has_camera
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
	if d == 9:
		_last_morning()
		return
	_count()
	await ui.fade_to(0.0, 0.9)
	mode = Mode.PLAY
	_check_unlock(true)
	if loop_n >= 2 and day != 2:
		_help()
		ui.toast("ยังเป็นวันเดิม", 5.0)
	elif day == 1:
		_help()
		ui.toast("ห้องนอน")
	elif day == 2:
		_help()
		if loop_n >= 2 and stats.interrupts == 0:
			stats.told = true
			ui.toast("ขยับ WASD เมื่อไรก็ได้ เพื่อขัดจังหวะเธอ", 7.0)
		elif loop_n >= 2:
			ui.toast("ยังเป็นวันเดิม", 5.0)
	else:
		_help()
		ui.toast(["", "", "", "", "ม่านขยับอยู่ข้างล่าง", "วันนี้ลองมองใกล้ ๆ ดูไหม", "", "เงียบ", "มีแสงมาจากข้างนอก"][day], 4.0)

func _help() -> void:
	var t: String = {1: "WASD เดิน    Shift วิ่ง    E ทำ    Tab สมุด", 2: "กดค้าง Space เร่งเวลา    Tab สมุด"}.get(day, "Shift วิ่ง    Tab สมุด")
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
	# วันเปลี่ยนก็ต่อเมื่อเจอเหตุการณ์ของวันแล้ว ไม่อย่างนั้นตื่นมาเป็นวันเดิม
	if key_found:
		loop_n = 1
		start_day(day + 1)
	else:
		loop_n += 1
		if day == 2:
			stats.loops = loop_n
		start_day(day)

## เจอเหตุการณ์ของวัน: คืนนี้นอนแล้วจะขึ้นวันใหม่
func _found(id: String) -> void:
	if Data.DAYS.has(day) and Data.DAYS[day].event == id and (id != "toy" or odd.unlocked):
		key_found = true
		odd.done_event()

# ---------- ของแปลกในแต่ละวัน ----------

func _count() -> void:
	var all: Dictionary = Data.ODDS.get(day, {})
	var n := 0
	for k: String in all:
		n += int(odd.seen.has(k))
	ui.counter.text = "" if all.is_empty() else "วันนี้เห็นแล้ว %d จาก %d" % [n, all.size()]

func _missing() -> int:
	var n := 0
	for k: String in Data.ODDS.get(day, {}):
		n += int(not odd.seen.has(k))
	return n

func _see(k: String, photo: Texture2D = null) -> void:
	if odd.seen.has(k):
		return
	odd.seen[k] = true
	var e := {"day": day, "text": Data.ODDS[day][k].note}
	if photo:
		e["photo"] = photo
	entries.append(e)
	_count()
	sfx.play("odd")
	ui.toast((Data.ODDS[day][k].note as String).replace("\n", " "), 4.0)
	if day == 2 or day == 3:
		loose_shift = world.zone(meiti.position)
	_check_unlock(false)
	if day >= 3:
		_advance()

func _odd_by(id: String) -> void:
	for k: String in Data.ODDS.get(day, {}):
		if Data.ODDS[day][k].get("by", "") == id:
			_see(k)

func _look_around() -> void:
	for k: String in Data.ODDS.get(day, {}):
		var o: Dictionary = Data.ODDS[day][k]
		if odd.seen.has(k) or o.has("by"):
			continue
		var at: Vector3 = odd.fish_at[odd.loose] if o.has("fish") else o.at
		var p := meiti.position
		if o.has("fish"):
			if world.zone(at * Vector3(1, 0, 1) + Vector3(0, World.UP if at.y > World.UP else 0.0, 0)) != world.zone(p):
				continue
		elif absf(at.y - p.y) > 1.5:
			continue
		if Vector2(at.x - p.x, at.z - p.z).length() < o.r:
			_see(k)
			return

func _check_unlock(quiet: bool) -> void:
	if odd.unlocked or not Data.DAYS.has(day):
		return
	var n := 0
	for k: String in Data.ODDS[day]:
		n += int(odd.seen.has(k))
	if n < Data.DAYS[day].need:
		return
	odd.unlock()
	if Data.DAYS[day].open == "":
		return
	if day in [6, 7]:
		time_goal = 1.0
	if quiet:
		return
	await get_tree().create_timer(3.6).timeout
	sfx.play({3: "wind", 6: "tap", 7: "low"}.get(day, "bell"))
	ui.toast(Data.DAYS[day].open, 6.0)

func _finish() -> void:
	mode = Mode.FADE
	await ui.fade_to(1.0, 1.6)
	mode = Mode.END
	ui.help.text = ""
	ui.end_l.visible = true
	var first: String = "ไม่ได้ขัดเลย" if stats.first_interrupt < 0 else "%d วินาทีหลังเริ่มวันที่ 2%s" % [stats.first_interrupt, " (หลังเกมบอกปุ่ม)" if stats.told else " (โดยไม่มีใครบอก)"]
	ui.end_l.text = "จบ\n\nขัดจังหวะครั้งแรก: %s\nขัดจังหวะทั้งหมด: %d ครั้ง\nวันที่ 2 วน: %d รอบ\nถ่ายภาพ: %d ใบ\nไปมาแล้ว: %d จาก 11 ที่\nเร่งเวลา: %d วินาที\nเล่นทั้งหมด: %d นาที %d วินาที\n\nกด C คัดลอกผลส่งให้คนทำเกม        กด R เริ่มใหม่" % [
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
	odd.stage = meiti.position
	world.set_time(time_now)
	ui.bar.visible = mode == Mode.BUSY
	world.marker.visible = false
	ui.prompt.text = ""
	ui.show_icon("")
	ui.counter.visible = mode == Mode.PLAY or mode == Mode.BUSY
	if mode != Mode.SCENE:
		meiti.moving = false
	meiti.speed = 1.0
	if mode != Mode.SCENE and mode != Mode.START:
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
		Mode.START:
			if Input.is_action_just_pressed("use"):
				_resume()
			elif Input.is_action_just_pressed("restart"):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
				start_day(1)
		Mode.PILE: _pile()
		Mode.CHOOSE: _choose()
		Mode.PEEK:
			ui.prompt.text = "E  ถอยออกมา"
			if Input.is_action_just_pressed("use") or Input.is_action_just_pressed("back"):
				mode = Mode.PLAY
				_look_third(1.0, true)
				if day == 4 and odd.unlocked and not key_found:
					sfx.play("knock")
					ui.toast("มีบางอย่างอยู่หลังม่าน  ก้มมองแบบเดียวกับที่ฉันทำเมื่อกี้", 6.0)
		Mode.BOOK:
			if Input.is_action_just_pressed("book") or Input.is_action_just_pressed("back"):
				ui.book.visible = false
				if room_seen and mail == "" and day == 8:
					_start_choice()
					return
				mode = Mode.PLAY
			elif room_seen and mail == "" and day == 8 and Input.is_action_just_pressed("use"):
				ui.book.visible = false
				_start_choice()
				return
		Mode.END:
			if Input.is_action_just_pressed("lens"):
				DisplayServer.clipboard_set("MEITI " + _stats_line())
				ui.end_l.text = ui.end_l.text.replace("กด C คัดลอกผลส่งให้คนทำเกม", "คัดลอกแล้ว ขอบคุณ")
			if Input.is_action_just_pressed("restart"):
				get_tree().reload_current_scene()
	var seated: bool = mode == Mode.BUSY and act_id != "reply" and world.spots[act_id].has("sit")
	meiti.body.position.y = lerpf(meiti.body.position.y, 0.0 if seated else world.floor_at(meiti.position), 1.0 - exp(-delta * 10.0))
	if mode not in [Mode.LENS, Mode.PEEK, Mode.SCENE, Mode.CHOOSE, Mode.START] and not (room_seen and mail == "" and mode in [Mode.BOOK, Mode.FADE] and day == 8):
		_look_third(delta)

func _zone_check() -> void:
	var z := world.zone(meiti.position)
	if z == zone_now or mode == Mode.FADE:
		return
	if loose_shift != "" and z != loose_shift and zone_now == loose_shift:
		odd.shift_loose(z)
		loose_shift = ""
	zone_now = z
	if day == 5 and z == "green" and odd.red_goal == 0.0:
		odd.red_goal = 1.0
		sfx.play("low")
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
	_look_around()
	if day == 7 and odd.unlocked and not lamp_seq and zone_now == "bedroom" and world.stair_s < 0.0:
		_lamps_out()
	if day == 6 and odd.unlocked and not key_found and fmod(clock_all, 7.0) < delta:
		sfx.play("tap")
	if Input.is_action_just_pressed("book"):
		ui.fill_book(entries, day, _missing())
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
		var n := _pointer()
		if n != "":
			world.marker.visible = true
			world.marker.position = world.spots[n].focus + Vector3(0, 0.6 + sin(Time.get_ticks_msec() * 0.004) * 0.06, 0)
	var id := _nearest()
	if id != "":
		ui.prompt.text = "E  " + _prompt(id)
		if id.begins_with("p") and id.length() == 2:
			_icon_at("camera", world.spots[id].get("icon", world.spots[id].focus))
			ui.prompt.text += "  หรือคลิก"
		elif id == "lamp":
			_icon_at("flame", world.spots.lamp.focus)
		if Input.is_action_just_pressed("use") or (ui.icon.visible and Input.is_action_just_pressed("shoot")):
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

func _icon_at(kind: String, p: Vector3) -> void:
	if not cam.is_position_behind(p):
		var s := ui.finder.size
		var q := cam.unproject_position(p)
		ui.show_icon(kind, Vector2(clampf(q.x, 60, s.x - 60), clampf(q.y, 60, s.y - 150)))

## วันที่ 3 เป็นต้นไป ลูกแสงชี้เฉพาะจดหมายเช้า และเหตุการณ์หลักเมื่อเข้าใกล้หรือวนรอบที่สอง
func _pointer() -> String:
	if day == 1:
		return "toy" if odd.unlocked and not key_found else next_step()
	if day < 7 and not done.has("letter"):
		return "letter"
	if day == 8 and mail == "final":
		return "mailbox"
	if key_found or not odd.unlocked:
		return ""
	var e: String = {3: "letters", 4: "eye", 6: "finger"}.get(day, "")
	if e != "" and (loop_n > 1 or meiti.position.distance_to(world.spots[e].at) < 14.0):
		return e
	return ""

func next_step() -> String:
	if day >= 3:
		return ""
	for s: String in Data.ROUTINE:
		if not done.has(s):
			return s
	return ""

func can_do(id: String) -> bool:
	if id == "curtain" and day != 1:
		return true
	match id:
		"letters": return day == 3 and odd.unlocked and not done.has(id)
		"eye": return day == 4 and odd.unlocked and world.curtain_open < 0.5 and not done.has(id)
		"finger": return day == 6 and odd.unlocked and not done.has(id)
		"lamp": return day == 7 and lamp_ready and not done.has(id)
		"gcurtain": return not done.has(id)
		"p1", "p2", "p3", "p4", "p5": return day == 5 and not odd.seen.has(id)
		"letter": return day < 7 and not done.has(id)
		"mailbox":
			if day == 8:
				return mail == "final"
		"far":
			return not (day == 8 and room_seen)
	if id == "chair2" and day in [6, 7]:
		return false
	if id in ["pond", "radio", "toy", "green", "far", "sofa", "chaise", "chair1", "bed"]:
		return true
	if id == "chair2" and (done.has(id) or day >= 3):
		return true
	if done.has(id):
		return false
	if day == 1:
		return id == next_step() or id == "chair2"
	match id:
		"camera": return (key_found or day > 2) and not has_camera
		"mailbox": return mail == "reply"
		"write": return mail == "read" or mail == "new"
	return true

## นั่งเล่นเฉย ๆ ไม่นับเป็นขั้นของกิจวัตร
func _just_sitting(id: String) -> bool:
	if id in ["sofa", "chaise"]:
		return true
	if id == "chair1":
		return done.has(id) or day >= 3 or (day == 1 and next_step() != id)
	return id == "chair2" and (done.has(id) or day >= 3)

func _prompt(id: String) -> String:
	if _just_sitting(id):
		return "นั่งพัก"
	if id == "bed":
		return "เข้านอน" if key_found else "เข้านอน  (วันนี้ยังมีบางอย่างที่เธอไม่เห็น)"
	if id == "curtain" and world.curtain_open > 0.5:
		return "ปิดม่าน"
	if id == "curtain" and day == 4 and done.has("letter"):
		return "เปิดม่าน  (จดหมายบอกว่าอย่าเพิ่งเปิด)"
	if id == "far" and day in [3, 4, 6, 7]:
		return "เคาะประตู"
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
		if id in ["p4", "p5", "letters"]:
			d -= 0.7
		if d < bd and can_do(id):
			bd = d
			best = id
	return best

func _begin(id: String, by_routine: bool) -> void:
	if day == 1 and id == "chair2":
		ui.toast("เธอไม่เคยนั่งตัวนี้  วันนี้ก็ยังไม่กล้า")
		return
	if id == "toy" and day in [1, 4] and not odd.unlocked:
		ui.toast("ข้างในมืด  มองไม่เห็นอะไรเลย")
		return
	if id == "toy" and day == 7:
		pass
	if id == "gcurtain":
		sfx.play("stop")
		done[id] = true
		_odd_by(id)
		if day != 1:
			ui.toast("ม่านผืนนี้ยังเปิดไม่ออก")
		return
	if id == "far" and day in [3, 4, 6, 7]:
		_knock()
		return
	if id == "far" and day == 8:
		_enter_room()
		return
	if id == "eye":
		_eye_scene()
		return
	if id == "finger":
		_finger_scene()
		return
	if id == "letters":
		_face_spot(id)
		pile_i = 0
		mode = Mode.PILE
		_show_pile()
		return
	if id.begins_with("p") and id.length() == 2:
		_take_photo(id)
		return
	if day == 7 and id in ["plants", "chair1", "pond"]:
		ui.toast("ทำแล้ว  แต่ไม่มีอะไรเกิดขึ้น")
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
		if day == 7:
			ui.toast("วิทยุเงียบ")
		else:
			sfx.radio(true)
		_odd_by(id)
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
		if day == 7 and act_t > 14.0 and not done.has("hum"):
			done["hum"] = true
			_note("เธอฮัมเพลงของวิทยุ\nออกมาเอง")
			ui.toast("เธอฮัมเพลงของวิทยุออกมาเอง", 5.0)
		return
	var note: String = Data.ACTIONS[id].note
	_found(id)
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
			if act_auto or day >= 3:
				_open_letter()
			else:
				ui.toast("กด F เปิดอ่านตรงไหนก็ได้", 5.0)
		"mailbox":
			world.mail_flag(true)
			if mail == "final":
				mail = "gone"
				key_found = true
				done[id] = true
				_note("ส่งจดหมายฉบับสุดท้าย\n" + Data.LAST_LETTER)
				sfx.play("bell")
				ui.toast("ส่งแล้ว  กลับไปที่ห้องนอนเถอะ", 6.0)
				for i in odd.lit_goal.size():
					odd.lit_goal[i] = 1.0
				time_goal = 0.97
				return
			mail = ""
		"toy":
			_odd_by(id)
			if day == 1:
				ui.toast("ข้างในว่างเปล่า  แล้วใครเปิดไฟ", 6.0)
			mode = Mode.PEEK
			cam.cull_mask = 1
			cam.fov = 46
			cam.position = World.PEEK + world.peek_cam
			cam.rotation = Vector3(0.02 if world.peek_cam.z > 5.0 else -0.06, 0, 0)
		"pond":
			world.ring_on(false)
		"far":
			if day == 1:
				_odd_by(id)
			_through_door()
			return
		"chair2":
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
		"lamp":
			odd.lit_goal[3] = 1.0
			sfx.play("bell")
			meiti.feel("Smile", 5.0)
			ui.toast("ไฟดวงนี้  ฉันจุดเอง", 6.0)
	if id not in ["chair2", "letter", "lamp"]:
		sfx.play("soft")
	done[id] = true
	if id == "toy":
		if day == 1:
			_note("ไฟในบ้านของเล่นเปิดเอง\nข้างในว่างเปล่า")
	elif not (day >= 3 and id in ["curtain", "radio", "pond", "green", "plants", "chair1"]):
		_note(note)
	_advance()
	_help()
	if id == "bed":
		_sleep()

func _advance() -> void:
	var n := 0
	for s: String in Data.ROUTINE:
		n += int(done.has(s))
	if day >= 3:
		# วันหลัง ๆ เวลาเดินตามสิ่งที่เห็น ไม่ใช่ตามกิจวัตร
		if day in [6, 7] and odd.unlocked:
			time_goal = 1.0
		elif key_found:
			time_goal = 0.97
		else:
			time_goal = maxf(time_goal, minf(0.16 * (Data.ODDS[day].size() - _missing()), 0.72))
		return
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

# ---------- เหตุการณ์หลัก ----------

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _cut(at: Vector3, to: Vector3, fov := 48.0) -> void:
	cam.cull_mask = 1
	cam.fov = fov
	cam.look_at_from_position(at, to)

## วันที่ 3: บ้านตรงข้ามล็อก เคาะแล้วมีคนเคาะตอบ
func _knock() -> void:
	mode = Mode.SCENE
	_face_spot("far")
	sfx.play("knock")
	await _wait(1.9)
	if day == 3:
		sfx.play("knock")
		ui.toast("มีคนเคาะตอบ", 4.0)
		meiti.feel("Surprised", 2.0)
		await _wait(1.6)
		_odd_by("far")
	else:
		ui.toast("ล็อกอยู่  ไม่มีเสียงตอบ", 4.0)
	mode = Mode.PLAY

func _show_pile() -> void:
	ui.show_letter(Data.PILE[pile_i], "ฉบับที่ %d จาก %d" % [pile_i + 1, Data.PILE.size()])
	sfx.play("click")

func _pile() -> void:
	var last := pile_i == Data.PILE.size() - 1
	ui.prompt.text = ("A  ย้อนกลับ        E  พับเก็บ" if last else ("D หรือ E  ฉบับถัดไป" + ("        A  ย้อนกลับ" if pile_i > 0 else "")))
	if last and Input.is_action_just_pressed("use"):
		ui.letter_box.visible = false
		mode = Mode.PLAY
		done["letters"] = true
		_note(Data.ACTIONS.letters.note)
		_found("letters")
		sfx.play("bell")
		meiti.feel("Surprised", 2.0)
		ui.toast("ทุกฉบับเป็นลายมือเดียวกัน  ลายมือของฉัน", 6.0)
		_advance()
	elif not last and (Input.is_action_just_pressed("right") or Input.is_action_just_pressed("use")):
		pile_i += 1
		_show_pile()
	elif pile_i > 0 and Input.is_action_just_pressed("left"):
		pile_i -= 1
		_show_pile()

## วันที่ 4: ดวงตาหลังม่าน
func _eye_scene() -> void:
	mode = Mode.SCENE
	done["eye"] = true
	meiti.position = Vector3(0.0, 0, 0.6)
	meiti.face(Vector2(0, -1))
	meiti.snap_face()
	odd.breathing = false
	var from := cam.position
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float) -> void: _cut(from.lerp(Vector3(0, 2.0, 7.6), k), Vector3(0, 2.5, -4.0), lerpf(48.0, 44.0, k)), 0.0, 1.0, 1.6)
	sfx.play("low")
	await tw.finished
	await _wait(0.7)
	odd.eye.visible = true
	odd.part_fish()
	curtain_tw = create_tween().set_trans(Tween.TRANS_SINE)
	curtain_tw.tween_method(world.set_curtain, 0.0, 1.0, 3.4)
	await _wait(2.2)
	sfx.play("low")
	meiti.feel("Surprised", 4.0)
	await _wait(5.0)
	ui.toast("มันมองเข้ามา  แบบเดียวกับที่ฉันมองบ้านของเล่น", 5.0)
	await _wait(4.6)
	sfx.play("night")
	await ui.fade_to(1.0, 1.0)
	odd.eye.visible = false
	world.set_curtain(0.0)
	odd.fish_mode = "home"
	odd._place_fish(true)
	_note(Data.ACTIONS.eye.note)
	_found("eye")
	_advance()
	_look_third(1.0, true)
	await _wait(0.8)
	await ui.fade_to(0.0, 1.0)
	mode = Mode.PLAY
	ui.toast("หลังม่านไม่มีอะไรแล้ว", 4.0)

## วันที่ 5: ถ่ายรอยซ่อม กล้องตัดไปมุมใกล้แล้วเก็บภาพจริง
func _take_photo(id: String) -> void:
	mode = Mode.SCENE
	_face_spot(id)
	var s: Dictionary = world.spots[id]
	meiti.visible = false
	var look: Vector3 = s.focus
	if id == "p3":
		look = (world._fish[21][0] as Node3D).global_position
	_cut(s.eye if id != "p3" else look + (world._fish[21][0] as Node3D).global_basis * Vector3(0.62, 0.03, 0.05), look, s.fov)
	ui.finder.visible = true
	ui.help.visible = false
	await _wait(1.1)
	var pic: Texture2D = null
	if DisplayServer.get_name() != "headless":
		ui.visible = false
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		ui.visible = true
		if img:
			img.resize(480, int(480.0 * img.get_height() / img.get_width()))
			pic = ImageTexture.create_from_image(img)
	stats.photos += 1
	ui.do_flash()
	sfx.play("click")
	await _wait(0.9)
	ui.finder.visible = false
	ui.help.visible = true
	meiti.visible = true
	_look_third(1.0, true)
	mode = Mode.PLAY
	_see(id, pic)
	var n := 0
	for k in ["p1", "p2", "p3", "p4", "p5"]:
		n += int(odd.seen.has(k))
	if n == 3:
		_found("photos")
		_note("ทุกที่ที่พัง\nมีคนซ่อมไว้ด้วยความรัก")
		_advance()
		await _wait(4.2)
		sfx.play("bell")
		ui.toast("มีเด็กคนหนึ่งสร้างที่นี่  แล้วซ่อมมันทุกครั้งที่พัง", 6.0)

## วันที่ 6: ปลายนิ้วเคาะเพดานน้ำ
func _finger_scene() -> void:
	mode = Mode.SCENE
	done["finger"] = true
	meiti.position = Vector3(-29.0, 0, 0.9)
	meiti.face(Vector2(-1, 0))
	meiti.snap_face()
	var from := cam.position
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float) -> void: _cut(from.lerp(Vector3(-27.5, 0.9, 0.9), k), Vector3(-30.0, lerpf(2.2, 5.6, k), 0.9), lerpf(70.0, 62.0, k)), 0.0, 1.0, 2.4)
	for i in 3:
		sfx.play("tap")
		await _wait(2.4)
	ui.toast("นิ้วนี้ใหญ่กว่ารอยบนปลา", 4.0)
	sfx.play("tap")
	await _wait(4.4)
	ui.toast("เธอโตขึ้น", 4.0)
	await _wait(2.8)
	odd._fingers.visible = false
	_note(Data.ACTIONS.finger.note)
	_found("finger")
	_look_third(1.0, true)
	mode = Mode.PLAY

## วันที่ 7: โคมที่เหลือกระพริบ ดับหมด แล้วไอคอนจุดไฟจึงขึ้น
func _lamps_out() -> void:
	lamp_seq = true
	var mine := scene_n
	for i in odd.lit.size():
		if odd.lit_goal[i] > 0.5:
			odd.flick[i] = 1.0
	for k in 5:
		sfx.play("buzz")
		await _wait(0.75)
		if mine != scene_n: return
	for i in odd.lit.size():
		if odd.lit_goal[i] > 0.5:
			odd.flick.erase(i)
			odd.lit_goal[i] = 0.0
			sfx.play("tick")
			await _wait(0.7)
			if mine != scene_n: return
	ui.toast("โคมดับหมดแล้ว  ไม่มีใครมาจุดให้", 5.0)
	await _wait(3.4)
	if mine != scene_n: return
	lamp_ready = true
	ui.toast("บนโต๊ะข้างเตียงมีไม้ขีดอยู่", 5.0)

## วันที่ 8: ข้างในบ้านอีกหลังเป็นโถงที่ยังวาดไม่เสร็จ
func _enter_room() -> void:
	mode = Mode.SCENE
	sfx.play("soft")
	await ui.fade_to(1.0, 0.9)
	room_seen = true
	odd.room.visible = true
	meiti.position = Odd.ROOM + Vector3(-0.6, 0, 1.1)
	meiti.face(Vector2(0.9, -0.1))
	meiti.snap_face()
	_cut(Odd.ROOM + Vector3(0, 2.5, 8.2), Odd.ROOM + Vector3(0, 2.0, -1.0), 50.0)
	await _wait(0.6)
	await ui.fade_to(0.0, 1.2)
	ui.toast("โถงเดียวกัน  แต่ยังวาดไม่เสร็จ", 5.0)
	await _wait(4.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float) -> void: _cut(Odd.ROOM + Vector3(0, 2.5, 8.2).lerp(Vector3(0.9, 2.3, 3.6), k), Odd.ROOM + Vector3(0, 2.0, -1.0).lerp(Vector3(0.6, 0.2, 0.8), k), 50.0), 0.0, 1.0, 2.6)
	await tw.finished
	ui.toast("มีสมุดเปิดค้างไว้", 3.0)
	await _wait(1.8)
	_odd_by("far")
	ui.fill_book(entries, 0, 0, true)
	ui.book_title.text = "สมุดเล่มเดียวกัน        E  ปิดสมุด"
	ui.book.visible = true
	mode = Mode.BOOK

func _photos() -> Array:
	var out := entries.filter(func(e: Dictionary) -> bool: return e.has("photo"))
	return out.slice(-8) if not out.is_empty() else [{"day": day, "text": "กระดาษเปล่า"}]

func _start_choice() -> void:
	mode = Mode.CHOOSE
	pick = 0
	ui.fill_choice(_photos(), pick)
	ui.book.visible = true

func _choose() -> void:
	var all := _photos()
	var was := pick
	if Input.is_action_just_pressed("right"): pick = mini(pick + 1, all.size() - 1)
	if Input.is_action_just_pressed("left"): pick = maxi(pick - 1, 0)
	if pick != was:
		sfx.play("click")
		ui.fill_choice(all, pick)
	elif Input.is_action_just_pressed("use"):
		sent = all[pick]
		ui.book.visible = false
		mode = Mode.SCENE
		_leave_room()

func _leave_room() -> void:
	ui.show_letter("ถึงเธอ\n\n" + Data.LAST_LETTER)
	await _wait(3.6)
	ui.letter_box.visible = false
	await ui.fade_to(1.0, 0.8)
	odd.room.visible = false
	mail = "final"
	meiti.position = world.spots.far.at
	meiti.face(Vector2(0, 1))
	meiti.snap_face()
	_look_third(1.0, true)
	await _wait(0.4)
	await ui.fade_to(0.0, 0.9)
	mode = Mode.PLAY
	ui.toast("เอาจดหมายไปใส่ตู้ข้างลานกลม", 6.0)

## เช้าสุดท้าย: ปุ่มเดินใช้ไม่ได้ เธอเดินไปเอง
func _last_morning() -> void:
	mode = Mode.SCENE
	ui.counter.text = ""
	ui.help.text = ""
	ui.fade_l.text = "07:07"
	await _wait(1.6)
	sfx.play("tick")
	ui.fade_l.text = "07:08"
	await _wait(2.0)
	ui.fade_l.text = ""
	_look_third(1.0, true)
	await ui.fade_to(0.0, 1.4)
	ui.show_letter(Data.LAST_REPLY)
	await _wait(4.5)
	ui.letter_box.visible = false
	if sent.has("photo"):
		ui.toast("ภาพที่ส่งไปกลับมาด้วย  มีคนวาดโคมเพิ่มให้เก้าใบ", 4.5)
		await _wait(4.0)
	ui.help.text = "WASD เดิน"
	pushes = 0
	var t := 0.0
	while pushes < 3 and t < 9.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if Input.is_action_just_pressed("up") or Input.is_action_just_pressed("down") or Input.is_action_just_pressed("left") or Input.is_action_just_pressed("right"):
			pushes += 1
			sfx.play("stop")
			ui.toast(["เธอไม่ได้เดินตาม", "เธอหยุดคิด", "เธอจะไปเอง"][pushes - 1], 3.0)
	ui.help.text = ""
	meiti.feel("Smile", 6.0)
	await _wait(1.4)
	await _walk_self(world.spots.curtain.at)
	curtain_tw = create_tween().set_trans(Tween.TRANS_SINE)
	curtain_tw.tween_method(world.set_curtain, 0.0, 1.0, 1.6)
	await _wait(1.7)
	await _walk_self(world.GREEN_AT + world._g(Vector3(-0.95, 0, -0.6)))
	# ม่านผืนที่สอง
	sfx.play("wind")
	meiti.face(Vector2(1, 0))
	var from := cam.position
	var rot := cam.global_basis
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float) -> void:
		odd.drape_open = k
		odd.crows_up = k
		_cut(from.lerp(world.GREEN_AT + world._g(Vector3(0, 1.9, 5.6)), k), world.GREEN_AT + world._g(Vector3(-0.3, 2.0, -3.0)), 48.0), 0.0, 1.0, 4.0)
	await tw.finished
	await _wait(1.6)
	from = cam.position
	tw = create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float) -> void: _cut(from.lerp(meiti.position + world._g(Vector3(0.1, 1.45, 2.3)), k), meiti.position + Vector3(0, lerpf(2.0, 1.25, k), 0), lerpf(48.0, 38.0, k)), 0.0, 1.0, 3.0)
	await _wait(1.2)
	meiti.face(Vector2(-1, 0))        # เธอหันกลับมาเห็นคนที่มองอยู่
	meiti.feel("Surprised", 1.4)
	await tw.finished
	await _wait(1.0)
	meiti.feel("Smile", 6.0)
	await _wait(1.6)
	sfx.play("click")
	ui.do_flash()
	await _wait(0.12)
	ui.fade.color.a = 1.0
	await _wait(2.6)
	ui.fade_l.text = "MEITI\nLetters From Outside"
	await _wait(4.5)
	ui.fade_l.text = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	_finish()

## เธอเดินเอง กล้องตามเหมือนเดิม กดค้าง Space เร่งได้
func _walk_self(to: Vector3) -> void:
	var pts := world.route(meiti.position, to)
	meiti.moving = true
	while not pts.is_empty():
		await get_tree().process_frame
		var d := minf(get_process_delta_time(), 0.1) * (Data.FAST_FORWARD if Input.is_action_pressed("fast") else 1.0)
		var was := meiti.position
		meiti.speed = 1.25
		if world.stair_s >= 0.0:
			meiti.position = world.climb(-Data.AUTO_SPEED * d)
		elif absf(pts[0].y - meiti.position.y) > 1.0:
			world.stair_s = 0.99
			pts.pop_front()
			continue
		else:
			meiti.position = meiti.position.move_toward(pts[0], 4.4 * d)
			if meiti.position.distance_to(pts[0]) < 0.05:
				pts.pop_front()
		var v := meiti.position - was
		meiti.face(Vector2(v.x, v.z))
		zone_now = world.zone(meiti.position)
		world.upstairs = zone_now == "bedroom" or zone_now == "stairs"
		_look_third(d)
	meiti.moving = false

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
