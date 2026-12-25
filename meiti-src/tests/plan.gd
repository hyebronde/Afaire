extends SceneTree
## แผนที่จากด้านบน และภาพผ่าบ้านจากด้านหน้า พร้อมพิกัดจอ
func _initialize() -> void:
	run()
func run() -> void:
	root.size = Vector2i(1600, 1200)
	var g: Node = load("res://main.tscn").instantiate()
	root.add_child(g)
	while g.mode != g.Mode.PLAY: await process_frame
	g.set_process(false)
	g.ui.visible = false
	var w: World = g.world
	w.set_curtain(1.0)
	w.marker.visible = false
	w.env.fog_enabled = false
	w.sun.directional_shadow_max_distance = 200.0
	g.meiti.position = Vector3(0, 0, 1.2)
	var c: Camera3D = g.cam
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	print("DRAW ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	for view in ["top", "front"]:
		if view == "top":
			w.sun.rotation_degrees = Vector3(-55, 150, 0)
			c.size = 62
			c.position = Vector3(2, 60, -21.5)
			c.rotation_degrees = Vector3(-90, 0, 0)
			c.far = 200
		else:
			w.set_time(0.1)
			c.size = 33
			c.position = Vector3(-3.6, 5.2, 30)
			c.rotation_degrees = Vector3.ZERO
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../shots/map_%s.png" % view)
		await process_frame
	quit()
