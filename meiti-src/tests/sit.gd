extends SceneTree
## ถ่ายเหม่ยตี้นั่งเก้าอี้นวมจากสามมุม
func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	var g: Node = load("res://main.tscn").instantiate()
	root.add_child(g)
	while g.mode != g.Mode.PLAY: await process_frame
	g.set_process(false)
	g.ui.visible = false
	var w: World = g.world
	w.marker.visible = false
	w.set_curtain(1.0)
	w.set_time(0.1)
	g.meiti.sitting = true
	g.meiti.position = w.spots.chair1.sit
	g.meiti.face(w.spots.chair1.dir)
	g.meiti.snap_face()
	for i in 25: g.meiti._process(0.1)
	var t := Vector3(13.2, 0.7, -0.7)
	var k := 0
	for d in [Vector3(-2.6, 0.7, 1.6), Vector3(-0.2, 0.3, 3.0), Vector3.ZERO]:
		if d == Vector3.ZERO: g._look_third(1.0, true)
		else:
			g.cam.fov = 40
			g.cam.look_at_from_position(t + d, t)
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../shots/s_%d.png" % k)
		k += 1
	w.cup2.visible = true
	w.camera_mesh.visible = true
	g.meiti.sitting = false
	g.meiti.cam_prop.visible = true
	g.meiti.position = Vector3(15.0, 0, -2.6)
	g.meiti.face(Vector2(0.1, 1))
	g.meiti.snap_face()
	for i in 25: g.meiti._process(0.1)
	g.cam.fov = 34
	g.cam.look_at_from_position(Vector3(14.2, 1.7, 1.6), Vector3(14.0, 0.9, -2.0))
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../shots/c_0.png")
	for up in 2:
		w.mail_flag(up == 1)
		g.cam.look_at_from_position(Vector3(0.6, 1.7, -16.4), Vector3(2.2, 1.0, -19.4))
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../shots/c_%d.png" % (up + 1))
	quit()
