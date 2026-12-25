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

## ยืนตรงจุดของของแปลก แล้วรอให้นับ
func see(k: String) -> bool:
	var o: Dictionary = Data.ODDS[g.day][k]
	if o.has("by"):
		await use(o.by)
		await until(func() -> bool: return g.mode in [g.Mode.PLAY, g.Mode.PEEK, g.Mode.BOOK], 60.0)
		if g.mode == g.Mode.PEEK:
			await tap("use")
	else:
		g.world.stair_s = -1.0
		var at: Vector3 = g.odd.fish_at[g.odd.loose] if o.has("fish") else o.at
		if o.has("fish"):
			at.y = World.UP if at.y > World.UP else 0.0
		g.meiti.position = at
		for i in 4: await process_frame
	return g.odd.seen.has(k)

func sleep_to(d: int) -> bool:
	await use("bed")
	return await until(func() -> bool: return g.day == d and g.mode == g.Mode.PLAY, 60.0)

func play() -> bool:
	return await until(func() -> bool: return g.mode == g.Mode.PLAY, 90.0)

func run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://meiti_save.json"))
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
	# เดินถึงกันทุกที่
	ok(w.walk(Vector3(0, 0, -2.95), Vector2(0, -0.2)).z > -3.1, "ม่านปิด ออกไปไม่ได้")
	w.set_curtain(1.0)
	var bad := 0
	for id: String in w.spots:
		bad += walk_route(w.spots["bed"].at, w.spots[id].at)
	bad += walk_route(w.spots["green"].at, w.spots["bed"].at) + walk_route(w.maze_at(0, 4.2), w.spots["green"].at)
	ok(bad == 0, "เดินจากห้องนอนไปได้ทุกจุด และกลับได้")
	w.set_curtain(0.0)
	# วันที่ 1
	g.odd.seen = {}
	g.odd.setup_day(1, false)
	ok(await use("toy") and g.mode == g.Mode.PLAY and not g.key_found, "วันที่ 1: บ้านของเล่นยังมืด")
	ok(await sleep_to(1) and g.loop_n == 2, "นอนก่อนเจอเหตุการณ์ ตื่นมาเป็นวันเดิม")
	ok(await see("lamp") and await see("drape"), "วันที่ 1: เห็นโคมกระพริบ กับม่านที่เปิดไม่ออก")
	ok(g.odd.unlocked, "เห็นครบสองอย่าง ไฟในบ้านของเล่นเปิด")
	ok(await see("loop") and await see("crows"), "วันที่ 1: ของแปลกอีกสองอย่าง")
	for id in ["curtain", "letter"]:
		ok(await use(id), "วันที่ 1: " + id)
	await tap("mail")
	ok(g.mode == g.Mode.LETTER and g.ui.letter_l.text.contains("บางอย่างจะรอ"), "จดหมายรอบ 2 บอกใบ้")
	await close_letter()
	for id in ["chair1", "plants", "pond", "radio", "green"]:
		ok(await use(id), "วันที่ 1: " + id)
	g.meiti.position = Vector3(-29.8, 0, 1.0)
	await process_frame
	await tap("mail")
	await play()
	ok(g.mail == "reply" and g.reply_place == "annex", "ตอบจดหมายในห้องปลาแก้ว")
	ok(await use("mailbox"), "ส่งจดหมาย")
	ok(await use("toy") and g.mode == g.Mode.PEEK and g.key_found, "ส่องบ้านของเล่น ข้างในว่าง ได้เหตุการณ์")
	await tap("use")
	ok(await sleep_to(2) and g.loop_n == 1 and g.auto, "เข้าวันที่ 2 กิจวัตรเดินเอง")
	# วันที่ 2
	Input.action_press("fast")
	Engine.time_scale = 4.0
	ok(await until(func() -> bool: return g.mode == g.Mode.LETTER), "รอบ 1: ลงบันไดไปอ่านจดหมายเอง")
	ok(g.ui.letter_l.text.contains("เงาปลา"), "จดหมายรู้ว่าเมื่อวานเขียนในห้องปลาแก้ว")
	await close_letter()
	ok(await until(func() -> bool: return g.loop_n == 2 and g.mode == g.Mode.PLAY, 500.0), "ไม่เจอเหตุการณ์ วันที่ 2 วนใหม่")
	Input.action_release("fast")
	await until(func() -> bool: return g.mode == g.Mode.LETTER)
	await close_letter()
	ok(await until(func() -> bool: return g.next_step() == "chair1" and g.wait > 1.8), "เธอลังเลหน้าเก้าอี้")
	Input.action_press("left")
	for i in 2: await process_frame
	Input.action_release("left")
	ok(g.control and g.stats.interrupts == 1, "ขยับแล้วขัดจังหวะได้")
	ok(await use("chair2") and g.key_found, "นั่งเก้าอี้อีกตัว")
	ok(await use("camera") and g.has_camera, "หยิบกล้อง")
	for k in ["lamps", "fish", "lotus", "toy"]:
		ok(await see(k), "วันที่ 2 ของแปลก: " + k)
	ok(await sleep_to(3), "เข้าวันที่ 3")
	Engine.time_scale = 1.0 if shots else 6.0
	# วันที่ 3
	ok(await use("letter") and g.mode == g.Mode.LETTER, "วันที่ 3: จดหมายเช้า")
	await close_letter()
	for k in ["fish", "toy"]:
		ok(await see(k), "วันที่ 3 ของแปลก: " + k)
	ok(g.odd.unlocked, "วันที่ 3: เมฆลอยขึ้น")
	ok(await see("knock") and await see("cloud"), "วันที่ 3: เสียงเคาะตอบ กับเมฆ")
	await use("letters")
	ok(g.mode == g.Mode.PILE, "เปิดกองจดหมาย")
	for i in 6: await tap("right")
	ok(g.pile_i == 6 and g.mode == g.Mode.PILE, "ไล่อ่านครบ 7 ฉบับ")
	await tap("left")
	ok(g.pile_i == 5, "ย้อนกลับได้")
	await tap("use")
	await tap("use")
	ok(g.key_found and await sleep_to(4), "เข้าวันที่ 4")
	# วันที่ 4
	ok(await use("toy") and g.mode == g.Mode.PLAY, "วันที่ 4: บ้านของเล่นมืดก่อน")
	for k in ["lamps", "fish", "breath", "shade"]:
		ok(await see(k), "วันที่ 4 ของแปลก: " + k)
	ok(await use("toy") and g.mode == g.Mode.PEEK, "วันที่ 4: ส่องได้แล้ว")
	await tap("use")
	ok(await use("eye"), "มองลอดม่าน")
	ok(await until(func() -> bool: return g.odd.eye.visible), "ดวงตาโผล่")
	ok(await play() and g.key_found and not g.odd.eye.visible, "ฉากดวงตาจบ")
	ok(await sleep_to(5), "เข้าวันที่ 5")
	# เซฟกลับมาเล่นต่อได้
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://meiti_save.json"))
	ok(int(s.day) == 5 and s.camera and s.entries.size() == g.entries.size(), "เซฟเก็บวันที่ 5 กับสมุดไว้")
	g._resume()
	ok(await until(func() -> bool: return g.mode == g.Mode.PLAY) and g.day == 5 and g.entries.size() == s.entries.size(), "เล่นต่อจากเซฟได้")
	# วันที่ 5
	for k in ["p1", "p3", "p5"]:
		ok(await see(k), "วันที่ 5 ถ่ายภาพ: " + k)
	ok(g.key_found, "ถ่ายครบสามจุด")
	for k in ["p2", "p4", "red"]:
		ok(await see(k), "วันที่ 5: " + k)
	for i in 30: await process_frame
	ok(g.odd.red > 0.9, "เรือนกระจกเป็นสีแดง")
	ok(await sleep_to(6) and g.odd.red == 0.0, "เข้าวันที่ 6")
	# วันที่ 6
	ok(not w._twin.visible and w._ok(Vector2(9.7, -1.3), false), "เก้าอี้หาย เดินผ่านที่ว่างได้")
	for k in ["chair", "rain", "lotus", "radio"]:
		ok(await see(k), "วันที่ 6 ของแปลก: " + k)
	ok(await use("finger"), "เงยหน้ามองเพดานน้ำ")
	ok(await play() and g.key_found, "ฉากปลายนิ้วจบ")
	ok(await sleep_to(7), "เข้าวันที่ 7")
	# วันที่ 7
	for k in ["none", "still", "dust", "toy"]:
		ok(await see(k), "วันที่ 7 ของแปลก: " + k)
	g.meiti.position = Vector3(-18.2, World.UP, 0.4)
	await process_frame
	ok(not g.can_do("lamp"), "โคมยังไม่ดับ ยังไม่มีไอคอน")
	ok(await until(func() -> bool: return g.lamp_ready), "โคมกระพริบแล้วดับหมด")
	ok(g.odd.lit.max() < 0.05, "โคมมืดทุกใบ")
	ok(await use("lamp") and g.key_found, "จุดโคมเอง")
	ok(await sleep_to(8), "เข้าวันที่ 8")
	# วันที่ 8
	for k in ["trail", "gone"]:
		ok(await see(k), "วันที่ 8 ของแปลก: " + k)
	await use("far")
	ok(await until(func() -> bool: return g.mode == g.Mode.BOOK), "เจอสมุดในบ้านอีกหลัง")
	await tap("use")
	ok(g.mode == g.Mode.CHOOSE, "เลือกภาพใส่ซอง")
	await tap("use")
	ok(await play() and g.mail == "final", "ออกมาพร้อมซอง")
	ok(await use("mailbox") and g.key_found, "ส่งจดหมายฉบับสุดท้าย")
	await use("bed")
	ok(await until(func() -> bool: return g.day == 9), "เช้าสุดท้าย")
	Input.action_press("fast")
	ok(await until(func() -> bool: return g.mode == g.Mode.END, 400.0), "เธอเดินไปเอง จบเกม")
	Input.action_release("fast")
	ok(not FileAccess.file_exists("user://meiti_save.json"), "จบแล้วล้างเซฟ")
	print("RESULT ", "OK" if fails == 0 else "%d FAILED" % fails)
	quit(fails)
