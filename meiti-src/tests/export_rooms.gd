extends SceneTree
## ส่งออกฉากเป็น GLB แยกห้อง: godot --path . -s tests/export_rooms.gd
var w: World
var baked := {}

func _initialize() -> void:
	run()

func run() -> void:
	var g: Node = load("res://main.tscn").instantiate()
	root.add_child(g)
	while g.mode != g.Mode.PLAY: await process_frame
	g.set_process(false)
	w = g.world
	w.set_process(false)
	w.set_curtain(1.0)
	w.set_time(0.1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../rooms"))
	var rooms := {}
	var skip := w._crows.map(func(c): return c.n) + [w._xmas, w._peek, w.marker, w.camera_mesh]
	for n in w.get_children():
		if not n is Node3D or n is Light3D or n is GPUParticles3D or n is CPUParticles3D or n in skip or n is WorldEnvironment:
			continue
		if not n.visible:
			continue
		var b := _box(n)
		if b.size == Vector3.ZERO or b.size.x > 100.0 or b.position.y < -10.0 or b.get_center().z < -80.0:
			continue
		var id := _room(b)
		if not rooms.has(id): rooms[id] = []
		rooms[id].append(n)
	var all := []
	for id in rooms.keys(): all.append_array(rooms[id])
	rooms["00_all_scenes"] = all
	for id: String in rooms:
		var r := Node3D.new()
		r.name = id
		root.add_child(r)
		var cnt := 0
		for n in rooms[id]:
			cnt += _copy(n, r, Transform3D.IDENTITY)
		_own(r, r)
		_save(r, id)
		print("ROOM ", id, " parts ", cnt)
		r.free()
	quit()

func _box(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m in [n] + n.find_children("*", "MeshInstance3D", true, false):
		if m is MeshInstance3D and m.layers & 1:
			var a: AABB = m.global_transform * m.get_aabb()
			out = a if first else out.merge(a)
			first = false
	return out

func _room(b: AABB) -> String:
	var c := b.get_center()
	if Vector2(c.x, c.z).distance_to(w.MAZE_C) < 28.0: return "07_maze"
	if c.z > -5.3:
		if c.x < -12.5: return "01_bedroom" if c.y > 4.4 else "04_empty_room"
		return "03_tea_room" if c.x > 6.72 else "02_hall"
	if c.z < -41.5 and c.x > 34.0: return "08_greenhouse"
	if Vector2(c.x, c.z).distance_to(w.POND) < 11.0: return "06_pond"
	return "05_garden_and_house"

func _copy(n: Node, r: Node3D, _t: Transform3D) -> int:
	var k := 0
	if n is MeshInstance3D and n.mesh and n.layers & 1:
		var m := MeshInstance3D.new()
		m.mesh = _bake(n)
		m.name = String(n.name).validate_node_name()
		r.add_child(m, true)
		m.transform = n.global_transform
		k += 1
	for c in n.get_children():
		if c is Node3D: k += _copy(c, r, _t)
	return k

## ลายพื้นกำแพงในเกมใช้พิกัดโลก ไฟล์ GLB ทำแบบนั้นไม่ได้ จึงคำนวณ UV ลงไปในผิวแทน
func _bake(n: MeshInstance3D) -> Mesh:
	var out := ArrayMesh.new()
	for s in n.mesh.get_surface_count():
		var arr := n.mesh.surface_get_arrays(s)
		var mt: Material = n.get_active_material(s)
		if mt is ShaderMaterial:
			mt = n.mesh.surface_get_material(s)
		if mt is StandardMaterial3D and mt.uv1_triplanar:
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var uv := PackedVector2Array()
			for i in v.size():
				var p: Vector3 = (n.global_transform * v[i]) * float(mt.uv1_scale.x)
				var d: Vector3 = (n.global_basis * nn[i]).abs()
				uv.append(Vector2(p.x, p.z) if d.y > d.x and d.y > d.z else (Vector2(p.z, -p.y) if d.x > d.z else Vector2(p.x, -p.y)))
			arr[Mesh.ARRAY_TEX_UV] = uv
			arr[Mesh.ARRAY_TANGENT] = null
			if not baked.has(mt):
				var c: StandardMaterial3D = mt.duplicate()
				c.uv1_triplanar = false
				c.uv1_world_triplanar = false
				c.uv1_scale = Vector3.ONE
				c.normal_enabled = false
				baked[mt] = c
			mt = baked[mt]
		# GLB คูณสีที่ฝังในจุดเสมอ ถ้าในเกมไม่ได้ใช้ ต้องเอาออก
		if mt is StandardMaterial3D and not mt.vertex_color_use_as_albedo:
			arr[Mesh.ARRAY_COLOR] = null
		arr[Mesh.ARRAY_BONES] = null
		arr[Mesh.ARRAY_WEIGHTS] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(s, mt)
	return out

func _own(n: Node, o: Node) -> void:
	for c in n.get_children():
		c.owner = o
		_own(c, o)

func _save(r: Node3D, id: String) -> void:
	var d := GLTFDocument.new()
	d.image_format = "JPEG"
	d.lossy_quality = 0.88
	var st := GLTFState.new()
	var e := d.append_from_scene(r, st)
	if e == OK: e = d.write_to_filesystem(st, "res://../rooms/%s.glb" % id)
	if e != OK: print("SAVE ERROR ", id, " ", e)
