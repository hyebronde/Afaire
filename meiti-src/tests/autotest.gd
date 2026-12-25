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
	g.world.stair_s = -1.0
	g.meiti.position = g.world.spots[id].at
	await process_frame
	var got: String = g._nearest()
	await tap("use")
	await until(func() -> bool: return g.mode != g.Mode.BUSY)
	return got == id

func close_letter() -> void:
	if g.mode == g.Mode.LETTER:
		await tap("use")

## เดินด้วยกฎการชนจริงไปตามเส้นทาง คืนจำนวนจุดที่ติด
func walk_route(from: Vector3, to: Vector3) -> int:
	var w: World = g.world
	var p := from
	var stuck := 0
	w.stair_s = -1.0
	for q: Vector3 in w.route(from, to):
		var n := 0
		while n < 2500:
			n += 1
			if w.stair_s >= 0.0:
				p = w.climb(0.1 if q.y > 1.0 else -0.1)
				continue
			if absf(q.y - p.y) > 1.0:
				w.stair_s = 0.02 if q.y > 1.0 else 0.98
				continue
			var d := Vector2(q.x - p.x, q.z - p.z)
			if d.length() < 0.12:
				break
			p = w.walk(p, d.normalized() * 0.09)
		if n >= 2500:
			stuck += 1
			print("      ติดที่ ", p, " จะไป ", q)
			p = q
	w.stair_s = -1.0
	return stuck

func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	Engine.time_scale = 1.0 if shots else 6.0
	await until(func() -> bool: return g.mode == g.Mode.PLAY)
	var w: World = g.world
	# นั่งเล่นได้ตั้งแต่ต้นเกม จากด้านไหนก็ได้ และไม่ไปนับเป็นกิจวัตร
	for t in [["chair1", Vector3(14.75, 0, -0.7)], ["chair1", Vector3(13.4, 0, 0.4)], ["sofa", Vector3(15.3, 0, 1.9)], ["chaise", Vector3(4.9, 0, -1.6)]]:
		g.meiti.position = t[1]
		await process_frame
		var near: String = g._nearest()
		await tap("use")
		var sat: bool = g.mode == g.Mode.BUSY and g.meiti.position.is_equal_approx(w.spots[t[0]].sit)
		await until(func() -> bool: return g.act_t > 0.8)
		Input.action_press("down")
		await until(func() -> bool: return g.mode == g.Mode.PLAY)
		Input.action_release("down")
		ok(near == t[0] and sat and g.done.is_empty(), "นั่งพักรอบแรก: " + t[0])
	ok(w.walk(Vector3(0, 0, -2.95), Vector2(0, -0.2)).z > -3.1, "ม่านปิด ออกไปไม่ได้")
	w.set_curtain(1.0)
	var names := w.spots.keys()
	var bad := 0
	for id in names:
		bad += walk_route(w.spots["bed"].at, w.spots[id].at)
	bad += walk_route(w.spots["green"].at, w.spots["bed"].at)
	if w.dusk:
		bad += walk_route(w.spots["bed"].at, Vector3(-30.5, 0, 0.9)) + walk_route(Vector3(-30.5, 0, 0.9), w.spots["pond"].at)
		bad += walk_route(w.maze_at(0, 4.2), w.spots["green"].at)
	ok(bad == 0, "เดินจากห้องนอนไปได้ทุกที่ และกลับจากเรือนกระจกได้")
	w.set_curtain(0.0)
	g.meiti.position = Vector3(-18.2, World.UP, 0.4)
	for id in ["curtain", "letter"]:
		ok(await use(id), "วันที่ 1: " + id)
	ok(g.mail == "new" and g.mode == g.Mode.PLAY, "ถือจดหมายไว้ก่อนได้")
	g.meiti.position = w.GREEN_AT + w._g(Vector3(-1.5, 0, 3.0))
	await tap("mail")
	ok(g.mode == g.Mode.LETTER and g.mail == "read", "เปิดจดหมายในเรือนกระจก")
	await close_letter()
	for id in ["chair1", "plants", "pond", "radio", "green"]:
		ok(await use(id), "วันที่ 1: " + id)
	ok(await use("toy") and g.mode == g.Mode.PEEK, "ส่องบ้านของเล่น")
	await tap("use")
	ok(g.mode == g.Mode.PLAY, "ถอยออกจากบ้านของเล่น")
	g.meiti.position = w.maze_at(0, 4.2) if w._maze_real else Vector3(w._cell(2, 3).x, 0, w._cell(2, 3).y)
	await tap("mail")
	await until(func() -> bool: return g.mode == g.Mode.PLAY)
	ok(g.mail == "reply" and g.reply_place == "maze", "ตอบจดหมายในเขาวงกต")
	ok(await use("far") and await until(func() -> bool: return g.mode == g.Mode.PLAY), "เข้าบ้านอีกหลัง")
	ok(w.zone(g.meiti.position) == "hall", "กลับมาอยู่บ้านตัวเอง")
	for id in ["mailbox", "bed"]:
		ok(await use(id), "วันที่ 1: " + id)
	ok(await until(func() -> bool: return g.day == 2 and g.mode == g.Mode.PLAY), "เข้าวันที่ 2")
	ok(g.auto and not g.control, "กิจวัตรเดินเอง")
	Input.action_press("fast")
	Engine.time_scale = 4.0
	ok(await until(func() -> bool: return g.mode == g.Mode.LETTER), "รอบ 1: ลงบันไดไปอ่านจดหมายเอง")
	ok(g.ui.letter_l.text.contains("ใบไม้"), "จดหมายรู้ว่าเมื่อวานเขียนในเขาวงกต")
	await close_letter()
	ok(await until(func() -> bool: return g.loop_n == 2 and g.mode == g.Mode.PLAY, 400.0), "ไม่เจอกุญแจ วันที่ 2 วนใหม่")
	Input.action_release("fast")
	ok(g.stats.told, "รอบ 2: เกมบอกปุ่มขัดจังหวะ")
	await until(func() -> bool: return g.mode == g.Mode.LETTER)
	await close_letter()
	ok(await until(func() -> bool: return g.next_step() == "chair1" and g.wait > 1.8), "เธอลังเลหน้าเก้าอี้")
	Input.action_press("left")
	await process_frame
	await process_frame
	Input.action_release("left")
	ok(g.control and g.stats.interrupts == 1, "ขยับแล้วขัดจังหวะได้")
	ok(await use("chair2") and g.key_found, "นั่งเก้าอี้อีกตัว ได้กุญแจของวัน")
	ok(await use("camera"), "หยิบกล้อง")
	g.meiti.position = Vector3(10.4, 0, 1.6)
	await tap("lens")
	g.yaw = 0.06
	g.pitch = -0.05
	await process_frame
	if DisplayServer.get_name() != "headless":
		await tap("shoot")
		await until(func() -> bool: return g.stats.photos == 1 and g.ui.visible)
		ok(g.clue_photo, "ถ่ายเบาะแสติด")
	await tap("lens")
	ok(g.mode == g.Mode.PLAY and g.meiti.visible, "วางกล้อง")
	ok(await use("curtain") and w.curtain_open < 0.5, "ผู้เล่นปิดม่านเองได้")
	ok(g.next_step() == "curtain", "ถ้าปล่อยมือ เธอจะเปิดม่านก่อนออกไป")
	g.meiti.position = Vector3(26.0, 0, -26.0)
	Input.action_press("fast")
	ok(await until(func() -> bool: return g.day == 3 and g.mode == g.Mode.PLAY, 500.0), "ปล่อยเธอไว้ในเรือนกระจก เธอหาทางกลับไปทำกิจวัตรจนจบวัน")
	Input.action_release("fast")
	ok(await use("letter") and g.mode == g.Mode.LETTER, "จดหมายวันที่ 3")
	await close_letter()
	ok(await until(func() -> bool: return g.mode == g.Mode.END), "จบต้นแบบ")
	print("RESULT ", "OK" if fails == 0 else "%d FAILED" % fails)
	quit(fails)
