extends SceneTree
## เปิดไฟล์ห้องที่ส่งออกแล้วถ่ายภาพตรวจ
func _initialize() -> void:
	root.size = Vector2i(960, 600)
	var e := WorldEnvironment.new(); e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.82,0.84,0.86)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 0.8
	root.add_child(e)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-50, 30, 0); root.add_child(s)
	var c := Camera3D.new(); root.add_child(c); c.far = 900; c.fov = 45
	for f in DirAccess.get_files_at("res://../rooms"):
		if not f.ends_with(".glb"): continue
		var d := GLTFDocument.new(); var st := GLTFState.new()
		var err := d.append_from_file("res://../rooms/" + f, st)
		var m := d.generate_scene(st) as Node3D
		root.add_child(m)
		var b := AABB(); var first := true
		for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			var a := n.global_transform * n.get_aabb(); b = a if first else b.merge(a); first = false
		print("VIEW ", f, " ", err, " ", b.size)
		var up := 0.75 if f.begins_with("00") or f.begins_with("07") else 0.28
		c.look_at_from_position(b.get_center() + Vector3(0.15, up, 1).normalized() * b.size.length() * 0.95, b.get_center())
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../shots/r_%s.png" % f.left(2))
		m.free()
	quit()
