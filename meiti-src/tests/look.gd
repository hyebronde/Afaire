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
		["hall", Vector3(0.6, 0, 1.4), 0.1, ""], ["hall0", Vector3(0.6, 0, 1.4), 0.1, ""], ["hall5", Vector3(0.6, 0, 1.4), 0.1, ""], ["farn", Vector3(0.5, 0, -30), 1.0, ""], ["stairs", Vector3.INF, 0.1, ""], ["bed0", Vector3(-1.9, 0, -9.0), 0.1, ""], ["radio", Vector3.ZERO, 0.1, "radio"],
		["empty", Vector3(-17.2, 0, 0.9), 0.1, ""], ["tea_day", Vector3.ZERO, 0.1, "chair1"], ["sofa", Vector3.ZERO, 0.1, "sofa"], ["chaise", Vector3.ZERO, 0.1, "chaise"], ["pondn", Vector3.ZERO, 1.0, "pond"], ["tea_night", Vector3.ZERO, 1.0, "chair2"],
		["lawn", Vector3(0, 0, -10.5), 0.1, ""], ["pond", Vector3.ZERO, 0.1, "pond"], ["pond2", Vector3.ZERO, 0.1, "pond"], ["pond3", Vector3.ZERO, 1.0, "pond"], ["pondside", w.spots["pond"].at, 0.1, ""], ["annex0", Vector3(-24.0, 0, 0.9), 0.1, ""], ["annex", Vector3(-29.6, 0, 1.6), 0.1, ""], ["annexn", Vector3(-29.6, 0, 0.2), 1.0, ""], ["court", Vector3(0.6, 0, -15.5), 0.1, ""], ["courtn", Vector3(3.0, 0, -17.5), 1.0, ""], ["walk", Vector3(16, 0, -32), 0.7, ""], ["garden", Vector3(-7.4, 0, -8.4), 0.1, ""], ["shore", Vector3(-20.6, 0, -13.6), 0.1, ""], ["willow", Vector3(-28, 0, -32.5), 0.1, ""], ["greenout", Vector3(36, 0, -47.8), 0.3, ""], ["maze", w.maze_at(0, 22.9), 0.3, ""], ["maze2", w.maze_at(0, 4.2), 0.3, ""], ["maze3", w.maze_at(-22.6, 1.0), 1.0, ""],
		["green", Vector3.ZERO, 0.3, "green"], ["far", Vector3(0.5, 0, -36), 0.6, ""], ["peek1", Vector3.ZERO, 0.1, ""], ["peek2", Vector3.ZERO, 0.1, ""], ["peek3", Vector3.ZERO, 0.1, ""]]:
		w.set_curtain({"hall0": 0.0, "hall5": 0.5}.get(v[0], 1.0))
		w.set_time(v[2])
		w.upstairs = v[0].begins_with("bed")
		w.set_time(v[2])
		w.stair_s = 0.55 if v[0] == "stairs" else -1.0
		w.ring_on(v[3] == "pond")
		w.set_day(2 if v[0] == "pond2" else (3 if v[0] == "pond3" else 1))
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
		if v[0].begins_with("peek"):
			w.set_day(int(v[0].right(1)))
			g.cam.fov = 46
			g.cam.position = World.PEEK + w.peek_cam
			g.cam.rotation = Vector3(0.02, 0, 0)
		w._fog_in = 1.0 if v[0].begins_with("maze") else 0.0
		w.maze_fog = w._fog_in > 0.5
		w.env.fog_depth_begin = lerpf(20.0, 11.0, w._fog_in)
		w.env.fog_depth_end = lerpf(78.0, 30.0, w._fog_in)
		await snap(v[0])
	quit()
