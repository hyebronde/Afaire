extends SceneTree
## ถ่ายโมเดลรอบตัว: godot --path . -s tests/model.gd -- <id> <สูง>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 800)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.8, 0.8, 0.8)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color.WHITE
	e.environment.ambient_light_energy = 0.7
	root.add_child(e)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-40, 30, 0)
	root.add_child(s)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 3.4
	root.add_child(c)
	c.position = Vector3(0, 1.9, 6)
	c.rotation_degrees.x = -10
	var i := 0
	for r in [0, 90, 180, 270, 35, 215]:
		var m := World.load_fit(a[0], float(a[1]))
		root.add_child(m)
		m.position = Vector3(-2.1 + (i % 4) * 1.4, 1.2 - 1.5 * int(i / 4.0), 0)
		m.rotation_degrees.y = r
		i += 1
	for k in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../shots/m_%s.png" % a[0])
	quit()
