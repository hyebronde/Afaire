extends SceneTree
## ถ่ายภาพท่าทางและจุดนั่งไว้ตรวจ: godot --path . -s tests/look.gd
func _initialize() -> void:
	run()
func snap(g: Node, n: String) -> void:
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../shots/%s.png" % n)
	await process_frame
func run() -> void:
	root.msaa_3d = Viewport.MSAA_DISABLED
	var g: Node = load("res://main.tscn").instantiate()
	root.add_child(g)
	while g.mode != g.Mode.PLAY: await process_frame
	g.set_process(false)
	g.world.set_curtain(1.0)
	g.ui.visible = false
	var c: Camera3D = g.cam
	c.fov = 40
	for it in [["idle", Vector3(0, 0, 0), Vector2(0.3, 1), false, Vector3(0.4, 1.3, 3.4), Vector3(0, 0.85, 0)],
		["chair1", Vector3.INF, Vector2(-1, 0), true, Vector3(5.2, 1.0, 2.6), Vector3(6.1, 0.7, -0.6)],
		["chair2", Vector3.INF, Vector2(1, 0), true, Vector3(3.2, 1.0, 1.8), Vector3(3.1, 0.7, -1.6)],
		["lake", Vector3.INF, Vector2(0, 1), true, Vector3(0.6, 0.9, -8.6), Vector3(3.4, 0.5, -10)]]:
		g.meiti.position = g.world.spots[it[0]].sit if it[1] == Vector3.INF else it[1]
		g.meiti.face(it[2]); g.meiti.snap_face()
		g.meiti.sitting = it[3]
		for i in 25:
			g.meiti._process(0.1)
		c.look_at_from_position(it[4], it[5])
		await snap(g, "look_" + it[0])
	quit()
