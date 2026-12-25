extends SceneTree
## ถ่ายผังฉากสามมุม และพิมพ์พิกัดจอของทุกช่องไว้ทำแผนที่หมายเลข
func _initialize() -> void:
	run()
func run() -> void:
	var g: Node = load("res://main.tscn").instantiate()
	root.add_child(g)
	while g.mode != g.Mode.PLAY: await process_frame
	g.set_process(false)
	g.world.set_curtain(1.0)
	g.world.camera_mesh.visible = true
	g.world.marker.visible = false
	g.ui.visible = false
	var c: Camera3D = g.cam
	g.meiti.position = Vector3(-1.4, 0, 0.8)
	var pts := {"camera": Vector3(4.7, 1.75, -2.9)}
	for id: String in g.world.SLOTS:
		pts[id] = g.world.SLOTS[id].base + Vector3(0, g.world.SLOTS[id].size.y * 0.5, 0)
	for view in ["room", "outside", "top"]:
		if view == "room":
			c.fov = 50
			c.look_at_from_position(Vector3(0, 2.5, 8.9), Vector3(0, 1.85, 0))
		elif view == "outside":
			g.meiti.position = Vector3(0, 0, -9.0)
			c.fov = 58
			c.look_at_from_position(Vector3(0.3, 2.4, -4.0), Vector3(0.3, 1.5, -12))
		else:
			g.meiti.position = Vector3(-1.4, 0, 0.8)
			c.projection = Camera3D.PROJECTION_ORTHOGONAL
			c.size = 20.5
			c.near = 0.05
			c.position = Vector3(0, 4.6, -5.4)
			c.rotation_degrees = Vector3(-90, 0, 0)
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../shots/plan_%s.png" % view)
		var out := {}
		for id: String in pts:
			if not c.is_position_behind(pts[id]):
				var q := c.unproject_position(pts[id])
				out[id] = [q.x, q.y]
		print("PTS ", view, " ", JSON.stringify(out))
		await process_frame
	quit()
