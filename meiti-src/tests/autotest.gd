extends SceneTree
## ทดสอบอัตโนมัติ: godot --headless --path . -s tests/autotest.gd   (ใส่ -- shots เพื่อเก็บภาพ)

var g: Node
var fails := 0
var shots := false

func _initialize() -> void:
	shots = "shots" in OS.get_cmdline_user_args()
	if shots:
		root.msaa_3d = Viewport.MSAA_DISABLED
	run()

func ok(c: bool, what: String) -> void:
	print("PASS  " if c else "FAIL  ", what)
	fails += int(not c)
	if not c:
		print("      mode=", g.mode, " day=", g.day, " next=", g.next_step(), " done=", g.done.keys())

func shot(n: String) -> void:
	if not shots:
		return
	var ts := Engine.time_scale
	Engine.time_scale = 1.0
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../shots/%s.png" % n)
	Engine.time_scale = ts
	await process_frame

func until(c: Callable, limit := 90.0) -> bool:
	var t := 0.0
	while not c.call():
		await process_frame
		t += g.get_process_delta_time()
		if t > limit:
			return false
	return true

func tap(a: String) -> void:
	Input.action_press(a)
	await process_frame
	await process_frame
	Input.action_release(a)
	await process_frame

func use(id: String) -> bool:
	g._set_pos2(g.world.spots[id].at)
	await process_frame
	var got: String = g._nearest()
	await tap("use")
	await until(func() -> bool: return g.mode != g.Mode.BUSY)
	return got == id

func close_letter() -> void:
	if g.mode == g.Mode.LETTER:
		await tap("use")

func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	Engine.time_scale = 1.0 if shots else 6.0
	await until(func() -> bool: return g.mode == g.Mode.PLAY)
	await shot("01_day1")
	ok(g.world.walkable(Vector2(0, -3.4)).y == -3.0, "ม่านปิด ออกไปไม่ได้")
	for id in ["curtain", "letter", "chair1", "plants", "lake", "mailbox", "bed"]:
		ok(await use(id), "วันที่ 1: " + id)
		if id == "curtain": await shot("02_curtain")
		if id == "letter": await shot("03_letter")
		await close_letter()
		if id == "plants":
			await until(func() -> bool: return absf(g.cam.position.z - (g.meiti.position.z + 4.6)) < 0.4, 6.0)
			await shot("04_outside")
		if id == "mailbox":
			await until(func() -> bool: return absf(g.cam.position.z - (g.meiti.position.z + 4.6)) < 0.4, 6.0)
			await shot("05_dusk")
	ok(await until(func() -> bool: return g.day == 2 and g.mode == g.Mode.PLAY), "เข้าวันที่ 2")
	ok(g.auto and not g.control, "กิจวัตรเดินเอง")
	# รอบที่ 1: ไม่ขัดเลย กิจวัตรต้องจบวันเองและวันต้องวน
	Input.action_press("fast")
	Engine.time_scale = 4.0
	ok(await until(func() -> bool: return g.mode == g.Mode.LETTER), "รอบ 1: เธอเดินไปอ่านจดหมายเอง")
	await close_letter()
	ok(await until(func() -> bool: return g.loop_n == 2 and g.mode == g.Mode.PLAY, 240.0), "ไม่เจอกุญแจ วันที่ 2 วนใหม่")
	Input.action_release("fast")
	ok(g.entries.filter(func(e: Dictionary) -> bool: return e.text.begins_with("ปิดม่าน")).is_empty(), "เร่งเวลาแล้วม่านไม่ปิดเอง")
	ok(g.stats.told, "รอบ 2: เกมบอกปุ่มขัดจังหวะ")
	await until(func() -> bool: return g.mode == g.Mode.LETTER)
	ok(g.ui.letter_l.text == Data.LETTERS_DAY2[1], "จดหมายใบ้ชัดขึ้น")
	await close_letter()
	ok(await until(func() -> bool: return g.next_step() == "chair1" and g.wait > 1.8), "เธอลังเลหน้าเก้าอี้")
	await shot("06_hesitate")
	Input.action_press("left")
	await process_frame
	await process_frame
	Input.action_release("left")
	ok(g.control and g.stats.interrupts == 1, "ขยับแล้วขัดจังหวะได้")
	ok(await until(func() -> bool: return not g.control, 12.0), "ปล่อยมือแล้วเธอกลับไปทำตามเดิม")
	Input.action_press("right")
	await process_frame
	await process_frame
	Input.action_release("right")
	ok(await use("curtain") and g.world.curtain_open < 0.5, "ผู้เล่นปิดม่านเองได้")
	ok(g.next_step() == "curtain", "ถ้าปล่อยมือ เธอจะเปิดม่านก่อนออกไป")
	Input.action_press("right")
	await process_frame
	await process_frame
	Input.action_release("right")
	ok(await use("chair2"), "นั่งเก้าอี้อีกตัว")
	ok(g.key_found and g.done.has("chair1"), "ได้กุญแจของวัน")
	await shot("07_camera_seen")
	ok(await use("camera"), "หยิบกล้อง")
	g._set_pos2(Vector2(3.4, 1.6))
	await tap("lens")
	g.yaw = 0.12
	g.pitch = -0.05
	await process_frame
	await shot("08_lens")
	if DisplayServer.get_name() != "headless":
		await tap("shoot")
		await until(func() -> bool: return g.stats.photos == 1 and g.ui.visible)
		ok(g.clue_photo, "ถ่ายเบาะแสติด")
	await tap("lens")
	ok(g.mode == g.Mode.PLAY and g.meiti.visible, "วางกล้อง")
	await tap("book")
	await shot("09_book")
	ok(g.mode == g.Mode.BOOK, "เปิดสมุด")
	await tap("book")
	Input.action_press("fast")
	ok(await until(func() -> bool: return g.day == 3 and g.mode == g.Mode.PLAY, 240.0), "กิจวัตรทำที่เหลือต่อจนถึงวันที่ 3")
	Input.action_release("fast")
	ok(await use("letter"), "จดหมายวันที่ 3")
	await shot("10_day3")
	await close_letter()
	ok(await until(func() -> bool: return g.mode == g.Mode.END), "จบต้นแบบ")
	await shot("11_end")
	print("RESULT ", "OK" if fails == 0 else "%d FAILED" % fails)
	quit(fails)
