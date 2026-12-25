extends SceneTree
## ถ่ายภาพทุกที่ไว้ตรวจ: godot --path . -s tests/look.gd
var g: Node

func _initialize() -> void:
	run()

func snap(n: String) -> void:
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../shots/v_%s.png" % n)
	await process_frame

func run() -> void:
	root.msaa_3d = Viewport.MSAA_DISABLED
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	while g.mode != g.Mode.PLAY: await process_frame
	g.set_process(false)
	g.ui.visible = false
	var w: World = g.world
	w.marker.visible = false
	w.set_curtain(1.0)
	var c := w._cell(3, 3)
	for v in [["bed_day", Vector3(-17.6, World.UP, 0.6), 0.1, ""], ["bed_night", Vector3(-17.6, World.UP, 0.6), 1.0, ""],
		["hall", Vector3(0.6, 0, 1.4), 0.1, ""], ["stairs", Vector3.INF, 0.1, ""], ["radio", Vector3.ZERO, 0.1, "radio"],
		["empty", Vector3(-17.2, 0, 0.9), 0.1, ""], ["tea_day", Vector3.ZERO, 0.1, "chair1"], ["tea_night", Vector3.ZERO, 1.0, "chair2"],
		["lawn", Vector3(0, 0, -10.5), 0.1, ""], ["pond", Vector3.ZERO, 0.1, "pond"], ["maze", Vector3(c.x, 0, c.y), 0.3, ""],
		["green", Vector3.ZERO, 0.3, "green"], ["far", Vector3(0.5, 0, -36), 0.6, ""], ["peek", Vector3(0, 0, 0), 0.1, ""]]:
		w.set_time(v[2])
		w.upstairs = v[0].begins_with("bed")
		w.set_time(v[2])
		w.stair_s = 0.55 if v[0] == "stairs" else -1.0
		w.ring_on(v[3] == "pond")
		g.meiti.sitting = v[3] != "" and v[3] != "pond"
		g.meiti.face(Vector2(0.2, 1))
		if v[3] != "":
			g.meiti.position = w.spots[v[3]].sit
			g.meiti.face(w.spots[v[3]].dir)
		else:
			g.meiti.position = w.stair_pos(0.55) if v[0] == "stairs" else v[1]
		g.meiti.snap_face()
		for i in 25: g.meiti._process(0.1)
		g._look_third(1.0, true)
		if v[0] == "peek":
			w.set_day(2)
			g.cam.fov = 46
			g.cam.position = World.PEEK + Vector3(0, 1.55, 3.6)
			g.cam.rotation = Vector3(-0.06, 0, 0)
		await snap(v[0])
	quit()
