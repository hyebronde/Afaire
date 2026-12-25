extends SceneTree
## ถ่ายภาพเหตุการณ์ของทุกวัน: godot --path . -s tests/story.gd
var g: Node

func _initialize() -> void:
	run()

func snap(n: String) -> void:
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://../shots/s_%s.jpg" % n, 0.9)

func day(d: int, t: float) -> void:
	g.day = d
	g.loop_n = 1
	g.odd.setup_day(d, false)
	g.world.set_day(d)
	g.odd.setup_day(d, false)
	g.world.set_curtain(0.0 if d == 4 else 1.0)
	g.world.set_time(t)
	g.ui.toast("", 0)

func at(p: Vector3, dir: Vector2, name: String, wait := 1.0) -> void:
	var w: World = g.world
	g.meiti.position = p
	g.odd.stage = p
	g.meiti.face(dir)
	g.meiti.snap_face()
	w.upstairs = w.zone(p) == "bedroom"
	w.set_time(w.now_t)
	for i in int(wait / 0.05):
		g.meiti._process(0.05)
		g.odd._process(0.05)
	w._process(0.05)
	g._look_third(1.0, true)
	g.meiti.body.position.y = w.floor_at(p)
	await snap(name)

func run() -> void:
	root.msaa_3d = Viewport.MSAA_DISABLED
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://meiti_save.json"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	while g.mode != g.Mode.PLAY: await process_frame
	g.set_process(false)
	g.odd.set_process(false)
	var w: World = g.world
	var o: Odd = g.odd
	var bed := Vector3(-17.6, World.UP, 0.6)
	day(1, 0.1)
	await at(bed, Vector2(0.2, 1), "1_lamp")
	await at(Vector3(42.5, 0, -47.8), Vector2(1, 0), "1_crows")
	day(2, 0.2)
	await at(Vector3(12.6, 0, 0.8), Vector2(0.4, -1), "2_fish")
	await at(w.spots.pond.at, Vector2(0, -1), "2_lotus")
	day(3, 0.2)
	await at(w.maze_at(0, 5.5), Vector2(1, 0), "3_cloud")
	o.unlock()
	await at(Vector3(20.5, 0, -14.8), Vector2(1, 0), "3_trail", 9.0)
	await at(w.spots.letters.at, Vector2(1, 0), "3_letters", 9.0)
	g.pile_i = 5
	g._show_pile()
	await snap("3_pile")
	g.ui.letter_box.visible = false
	day(4, 0.2)
	await at(Vector3(-0.6, 0, 1.6), Vector2(0, -1), "4_hall")
	o._t = TAU / 0.42 - 1.0
	await at(Vector3(-29.0, 0, 0.9), Vector2(-1, 0), "4_shade")
	o.eye.visible = true
	w.set_curtain(1.0)
	g.meiti.position = Vector3(0, 0, 0.6)
	o._process(0.05)
	o.stage = Vector3(0, 0, 0.6)
	o.part_fish()
	o._process(4.0)
	g.meiti.face(Vector2(0, -1)); g.meiti.snap_face()
	o._t = 3.0
	o._process(0.05)
	g._cut(Vector3(0, 2.0, 7.6), Vector3(0, 2.5, -4.0), 44)
	await snap("4_eye")
	o.eye.visible = false
	day(5, 0.4)
	g.meiti.visible = false
	for k in ["p1", "p2", "p3", "p4", "p5"]:
		var s: Dictionary = w.spots[k]
		w.upstairs = k == "p1"
		w.set_time(0.4)
		o._process(0.05)
		var look: Vector3 = s.focus
		if k == "p3": look = w._fish[21][0].global_position
		g._cut(s.eye if k != "p3" else look + w._fish[21][0].global_basis * Vector3(0.62, 0.03, 0.05), look, s.fov)
		await snap("5_" + k)
	g.meiti.visible = true
	await at(w.spots.p1.at, Vector2(0.3, -1), "5_near1")
	await at(w.spots.p2.at, Vector2(0, -1), "5_near2")
	await at(w.spots.p4.at, Vector2(0, -1), "5_near4")
	await at(w.spots.p5.at, Vector2(0, -1), "5_near5")
	o.red_goal = 1.0
	await at(Vector3(41.5, 0, -47.8), Vector2(1, 0), "5_red", 2.0)
	day(6, 0.4)
	await at(Vector3(11.0, 0, 1.4), Vector2(-0.4, -1), "6_chair")
	await at(Vector3(-0.8, 0, 1.6), Vector2(-0.5, -1), "6_rain", 2.0)
	await at(w.spots.pond.at, Vector2(0, -1), "6_lotus")
	w.set_time(1.0)
	o.unlock()
	g.meiti.position = Vector3(-29.0, 0, 0.9)
	g._cut(Vector3(-27.5, 0.9, 0.9), Vector3(-30.0, 5.6, 0.9), 62)
	o._t = 2.4 * 4 + 0.6
	o._process(0.02)
	await snap("6_finger")
	day(7, 0.6)
	await at(Vector3(11.0, 0, 1.4), Vector2(0, -1), "7_dust")
	w.set_time(1.0)
	for i in 9: o.lit_goal[i] = 0.0
	await at(w.spots.lamp.at, Vector2(0, -1), "7_dark", 2.0)
	g.ui.icon.visible = true
	g._icon_at("flame", w.spots.lamp.focus)
	await snap("7_icon")
	g.ui.show_icon("")
	o.lit_goal[3] = 1.0
	await at(w.spots.lamp.at, Vector2(0, -1), "7_lit", 2.0)
	day(8, 0.5)
	await at(Vector3(0.4, 0, -10.5), Vector2(0, -1), "8_trail")
	o.room.visible = true
	g.meiti.position = Odd.ROOM + Vector3(-0.6, 0, 1.1)
	g.meiti.face(Vector2(0.9, -0.1)); g.meiti.snap_face()
	g._cut(Odd.ROOM + Vector3(0, 2.5, 8.2), Odd.ROOM + Vector3(0, 2.0, -1.0), 50)
	await snap("8_room")
	g._cut(Odd.ROOM + Vector3(0.9, 2.3, 3.6), Odd.ROOM + Vector3(0.6, 0.2, 0.8), 50)
	await snap("8_book")
	day(9, 0.0)
	g.meiti.position = w.GREEN_AT + w._g(Vector3(-0.95, 0, -0.6))
	g.meiti.face(Vector2(-1, 0)); g.meiti.snap_face()
	for k in [0.0, 1.0]:
		o.drape_open = k; o.crows_up = k
		o._process(0.05); w._process(0.05)
		g._cut(w.GREEN_AT + w._g(Vector3(0, 1.9, 5.6)), w.GREEN_AT + w._g(Vector3(-0.3, 2.0, -3.0)), 48)
		await snap("9_drape%d" % int(k))
	g._cut(g.meiti.position + w._g(Vector3(0.1, 1.45, 2.3)), g.meiti.position + Vector3(0, 1.25, 0), 38)
	await snap("9_look")
	# หน้าจอ
	g.day = 6
	g.entries = []
	for d in [1, 5]:
		for k in Data.ODDS[d]:
			g.entries.append({"day": d, "text": Data.ODDS[d][k].note})
	for i in 3:
		var im := Image.load_from_file("res://../shots/s_5_p%d.jpg" % (i + 1)); im.resize(480, 270)
		g.entries[4 + i]["photo"] = ImageTexture.create_from_image(im)
	g.ui.fill_book(g.entries, 6, 3)
	g.ui.book.visible = true
	await snap("u_book")
	g.ui.fill_choice(g._photos(), 1)
	await snap("u_choose")
	g.ui.book.visible = false
	for d in [4]:
		w.set_day(d)
		g.cam.fov = 46
		g.cam.position = World.PEEK + w.peek_cam
		g.cam.rotation = Vector3(0.02, 0, 0)
		await snap("p%d" % d)
	quit()
