extends SceneTree
## ถ่ายของทีละชิ้นบนพื้นเทา ใช้เป็นภาพสัดส่วนให้ GPT และ Meshy
func _initialize() -> void:
	run()
func run() -> void:
	root.size = Vector2i(900, 900)
	var g: Node = load("res://main.tscn").instantiate()
	root.add_child(g)
	while g.mode != g.Mode.PLAY: await process_frame
	g.set_process(false)
	g.ui.visible = false
	var w: World = g.world
	w.set_process(false)
	var items: Dictionary = w.SLOTS.duplicate()
	items["camera"] = {"size": Vector3(0.42, 0.3, 0.25), "base": Vector3(15.4, 1.6, -3.95), "nodes": [w.camera_mesh], "yaw": 0.0}
	(w.camera_mesh.get_child(w.camera_mesh.get_child_count() - 1) as Node3D).visible = false
	var c0: Dictionary = w._crows[0]
	items["crow"] = {"size": Vector3(0.3, 0.5, 0.55), "base": c0.n.position, "nodes": [c0.n], "yaw": 0.0}
	c0.n.rotation = Vector3.ZERO
	for n in w.get_children():
		if n is Node3D and not n is Light3D:
			n.visible = false
	g.meiti.visible = false
	w.env.fog_enabled = false
	w.env.background_color = Color(0.80, 0.80, 0.80)
	w.env.ambient_light_color = Color.WHITE
	w.env.ambient_light_energy = 0.62
	w.sun.light_energy = 0.7
	w.sun.light_color = Color.WHITE
	w.sun.shadow_enabled = false
	for l in w.get_children():
		if l is OmniLight3D: l.visible = false
	var c: Camera3D = g.cam
	c.fov = 28
	for id: String in items:
		var it: Dictionary = items[id]
		for n in it.nodes: n.visible = true
		var s: Vector3 = it.size
		var mid: Vector3 = it.base + Vector3(0, s.y * 0.5, 0)
		var yaw: float = deg_to_rad(it.yaw)
		var dir := Vector3(0.55, 0.36, 1.0).normalized().rotated(Vector3.UP, yaw)
		var r := s.length() * 0.5
		c.look_at_from_position(mid + dir * r / tan(deg_to_rad(14)) * 1.12, mid)
		w.sun.look_at_from_position(Vector3.ZERO, -(Vector3(-0.5, 0.9, 1.0).rotated(Vector3.UP, yaw)))
		for i in 2: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../shots/p_%s.png" % id)
		for n in it.nodes: n.visible = false
		await process_frame
	quit()
