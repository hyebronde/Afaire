class_name World
extends Node3D
## สร้างฉากกล่องเทาจากรูปทรงพื้นฐาน เปลี่ยนเป็นโมเดลจริงทีละชิ้นได้โดยไม่แตะระบบเกม
## แกน x = ซ้าย/ขวา, z = ลึก (ค่าลบคือออกไปนอกห้อง)

const LENS_LAYER := 2   ## ของในเลเยอร์นี้เห็นผ่านกล้องถ่ายภาพเท่านั้น
const DOOR_IN := Vector2(0, -2.3)
const DOOR_OUT := Vector2(0, -5.4)

## at = จุดยืน (x, z), focus = ตำแหน่งวัตถุ, sit = ตำแหน่งนั่ง (ถ้ามี)
var spots := {
	"bed": {"at": Vector2(-3.4, -1.1), "focus": Vector3(-5.6, 0.9, -1.5)},
	"curtain": {"at": Vector2(0, -2.6), "focus": Vector3(0, 1.9, -3.6)},
	"letter": {"at": Vector2(-5.7, 1.1), "focus": Vector3(-6.8, 1.0, 0.5)},
	"chair1": {"at": Vector2(5.6, 0.6), "focus": Vector3(6.2, 1.2, -0.7), "sit": Vector3(5.66, 0.0, -0.7)},
	"chair2": {"at": Vector2(2.5, -0.8), "focus": Vector3(3.0, 1.2, -1.7), "sit": Vector3(3.38, 0.0, -1.7)},
	"camera": {"at": Vector2(4.4, -2.4), "focus": Vector3(4.7, 1.75, -2.9)},
	"plants": {"at": Vector2(-1.4, -8.4), "focus": Vector3(-2.7, 0.5, -8.6)},
	"lake": {"at": Vector2(2.2, -9.6), "focus": Vector3(3.6, 0.8, -10.0), "sit": Vector3(3.5, 0.0, -9.62)},
	"mailbox": {"at": Vector2(-0.4, -13.4), "focus": Vector3(-1.3, 1.1, -13.8)},
}

## สิ่งกีดขวาง: Rect2 บนระนาบ x-z
var blocks: Array[Rect2] = [
	Rect2(-7.6, -2.9, 3.7, 2.4), Rect2(-7.5, 0.0, 1.3, 1.0), Rect2(3.9, -1.5, 1.0, 1.0),
	Rect2(5.5, -1.4, 1.5, 1.3), Rect2(2.65, -2.1, 0.7, 0.7), Rect2(5.7, -3.9, 2.0, 1.8),
	Rect2(-3.9, -9.2, 1.8, 1.2), Rect2(2.7, -10.6, 2.0, 1.1), Rect2(-1.6, -14.1, 0.6, 0.6),
	Rect2(-0.5, -12.6, 8.0, 1.4),
]

var letter_mesh: MeshInstance3D
var camera_mesh: Node3D
var cup2: Node3D
var chair2_mat: StandardMaterial3D
var chair_glow := OmniLight3D.new()
var chair_mark := Vector3(3.0, 1.2, -1.7)
var sun: DirectionalLight3D
var lamp: OmniLight3D
var shaft: MeshInstance3D
var env: Environment
var marker: MeshInstance3D
var curtain_open := 0.0
var SLOTS := {}
var _slot_from := 0
var _folds: Array = []
var _cloth: Array[StandardMaterial3D] = []

const WALL := Color(0.42, 0.47, 0.37)
const CARPET := Color(0.56, 0.38, 0.47)
const CREAM := Color(0.93, 0.89, 0.79)
const DOT := Color(0.80, 0.25, 0.19)
const WOOD := Color(0.42, 0.28, 0.20)
const LEATHER := Color(0.36, 0.21, 0.17)
const LEAF := Color(0.48, 0.62, 0.30)
const GRASS := Color(0.30, 0.43, 0.19)
const MUSTARD := Color(0.62, 0.60, 0.18)
const GLOW := Color(1.0, 0.86, 0.52)

func _ready() -> void:
	_light()
	_room()
	_curtain()
	_furniture()
	add_child(chair_glow)
	chair_glow.position = Vector3(3.2, 1.1, -1.1)
	chair_glow.omni_range = 1.8
	chair_glow.light_color = GLOW
	chair_glow.light_energy = 0.0
	_outside()
	_lens_only()
	marker = _ball(0.09, Vector3.ZERO, GLOW)
	(marker.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_curtain(0.0)
	set_time(0.0)

func walkable(p: Vector2) -> Vector2:
	var door := curtain_open > 0.5
	if p.y > -3.0:
		p = Vector2(clampf(p.x, -7.4, 7.4), minf(p.y, 2.6))
	elif not door and p.y > -4.6:
		p.y = -3.0
	if p.y < -3.0 and p.y > -4.8:
		p.x = clampf(p.x, -1.05, 1.05)
	elif p.y <= -4.8:
		p = Vector2(clampf(p.x, -4.6, 5.6), maxf(p.y, -14.6))
	for b in blocks:
		if b.has_point(p):
			var l := p.x - b.position.x
			var r := b.end.x - p.x
			var t := p.y - b.position.y
			var d := b.end.y - p.y
			var m := minf(minf(l, r), minf(t, d))
			if m == l: p.x = b.position.x
			elif m == r: p.x = b.end.x
			elif m == t: p.y = b.position.y
			else: p.y = b.end.y
	return p

# ---------- ตัวช่วยสร้างรูปทรง ----------

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m

func _mesh(m: PrimitiveMesh, pos: Vector3, c: Color, parent: Node3D = self) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = _mat(c)
	i.position = pos
	parent.add_child(i)
	return i

func _box(size: Vector3, pos: Vector3, c: Color, parent: Node3D = self) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(b, pos, c, parent)

func _cyl(r: float, h: float, pos: Vector3, c: Color, parent: Node3D = self, top := -1.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r if top < 0.0 else top
	m.bottom_radius = r
	m.height = h
	return _mesh(m, pos, c, parent)

func _ball(r: float, pos: Vector3, c: Color, parent: Node3D = self) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	return _mesh(m, pos, c, parent)

# ---------- ช่องเสียบโมเดลจริง ----------

## เริ่มช่อง: ของที่สร้างหลังจากนี้คือกล่องชั่วคราวของชิ้นนั้น
func _slot() -> void:
	_slot_from = get_child_count()

## ปิดช่อง: ถ้ามี models/set/<id>.glb จะซ่อนกล่องแล้ววางโมเดลแทน
## size = ขนาดที่ต้องการ (กว้าง สูง ลึก), base = กึ่งกลางฐาน, yaw = องศาที่หมุน
## โมเดลถูกย่อขยายเท่ากันทุกแกนตามความสูง จึงไม่บิดสัดส่วน
func _fit(id: String, size: Vector3, base: Vector3, yaw := 0.0) -> void:
	SLOTS[id] = {"size": size, "base": base}
	var m := load_fit(id, size.y)
	if m == null:
		return
	for i in range(_slot_from, get_child_count()):
		(get_child(i) as Node3D).visible = false
	add_child(m)
	m.position = base
	m.rotation_degrees.y = yaw

## โหลด models/set/<id>.glb แล้วปรับให้สูงตามที่กำหนด ฐานอยู่ที่ศูนย์
static func load_fit(id: String, height: float) -> Node3D:
	var path := "res://models/set/%s.glb" % id
	if not ResourceLoader.exists(path):
		return null
	var holder := Node3D.new()
	var m: Node3D = (load(path) as PackedScene).instantiate()
	holder.add_child(m)
	var box := AABB()
	var first := true
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var q: Node = n
		while q != holder:
			t = (q as Node3D).transform * t
			q = q.get_parent()
		var a := t * n.get_aabb()
		box = a if first else box.merge(a)
		first = false
	if first or box.size.y <= 0.0:
		return holder
	var k := height / box.size.y
	m.transform = Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * k) * m.transform
	return holder

func set_chair_glow(v: float) -> void:
	chair2_mat.emission_energy_multiplier = v
	chair_glow.light_energy = v * 4.0

# ---------- แสงและเวลา ----------

func _light() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.2
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 16.0
	env.fog_depth_end = 60.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 32.0
	add_child(sun)
	lamp = OmniLight3D.new()
	lamp.position = Vector3(-6.9, 1.7, -3.0)
	lamp.omni_range = 5.0
	lamp.light_color = Color(1.0, 0.78, 0.48)
	add_child(lamp)

## t = 0 เช้า ถึง 1 ค่ำ เวลาเดินตามสิ่งที่ทำ ไม่ใช่นาฬิกาจริง
func set_time(t: float) -> void:
	var dusk := smoothstep(0.45, 0.85, t)
	var night := smoothstep(0.85, 1.0, t)
	var sky := Color(0.84, 0.87, 0.84).lerp(Color(0.95, 0.70, 0.52), dusk).lerp(Color(0.17, 0.13, 0.27), night)
	env.background_color = sky
	env.fog_light_color = sky
	env.ambient_light_color = Color(0.86, 0.88, 0.80).lerp(Color(0.95, 0.76, 0.66), dusk).lerp(Color(0.40, 0.55, 0.62), night)
	env.ambient_light_energy = lerpf(0.62, 0.42, t)
	# แสงมาจากนอกหน้าต่างเข้าหาผู้เล่น ม่านเปิดเมื่อไร แสงจึงพาดลงบนพรม
	sun.rotation_degrees = Vector3(lerpf(-34, -20, t), 180 + lerpf(-14, 20, t), 0)
	sun.light_color = Color(1, 0.94, 0.80).lerp(Color(1.0, 0.62, 0.36), dusk)
	sun.light_energy = lerpf(0.88, 0.10, night)
	lamp.light_energy = lerpf(0.6, 1.8, night)
	for m in _cloth:
		m.emission_energy_multiplier = lerpf(0.26, 0.02, night)
	(shaft.material_override as StandardMaterial3D).albedo_color.a = lerpf(0.09, 0.0, night)

# ---------- ห้อง ----------

func _room() -> void:
	_box(Vector3(16.4, 0.2, 9.0), Vector3(0, -0.1, 0.3), CARPET)
	_box(Vector3(0.3, 4.8, 9.0), Vector3(-8.15, 2.4, 0.3), WALL)
	_box(Vector3(0.3, 4.8, 9.0), Vector3(8.15, 2.4, 0.3), WALL)
	_box(Vector3(6.7, 4.8, 0.3), Vector3(-4.8, 2.4, -4.25), WALL)
	_box(Vector3(6.7, 4.8, 0.3), Vector3(4.8, 2.4, -4.25), WALL)
	_box(Vector3(2.9, 0.8, 0.3), Vector3(0, 4.4, -4.25), WALL)
	for sx in [-1.0, 1.0]:
		var d := _box(Vector3(0.08, 3.3, 1.1), Vector3(sx * 1.42, 1.65, -4.9), CREAM)
		d.rotation_degrees.y = sx * 14.0
	# เพดานมีรูให้ต้นไม้ทะลุ
	var ceil_c := Color(0.50, 0.46, 0.40)
	_box(Vector3(12.6, 0.2, 9.0), Vector3(-1.9, 4.9, 0.3), ceil_c)
	_box(Vector3(3.8, 0.2, 5.6), Vector3(6.3, 4.9, 2.0), ceil_c)
	# ต้นไม้
	_slot()
	var trunk := _cyl(0.85, 5.6, Vector3(6.7, 2.6, -3.0), WOOD, self, 0.5)
	trunk.rotation_degrees.z = 7
	for k in 3:
		var br := _cyl(0.22, 3.0, Vector3(5.5 - k * 0.5, 4.1 + k * 0.15, -2.9 + k * 0.4), WOOD, self, 0.08)
		br.rotation_degrees = Vector3(k * 14 - 10, 0, 62 + k * 7)
	_fit("tree", Vector3(4.2, 5.8, 2.2), Vector3(6.4, 0, -2.9))
	for p in [Vector3(4.3, 4.55, -2.7), Vector3(5.4, 5.3, -2.4), Vector3(3.5, 4.7, -2.2), Vector3(6.9, 5.7, -2.5), Vector3(5.0, 4.75, -3.2)]:
		_ball(0.62, p, LEAF).scale = Vector3(1.4, 0.55, 1.0)
	for k in 26:
		var a := k * 2.4
		var leaf := _box(Vector3(0.13, 0.012, 0.09), Vector3(5.2 + cos(a) * (0.5 + k * 0.09), 0.012, -1.9 + sin(a) * (0.3 + k * 0.07)), Color(0.66, 0.50, 0.22))
		leaf.rotation.y = a
	var cone := _cyl(1.7, 5.2, Vector3(4.6, 2.5, -1.7), Color(1.0, 0.95, 0.72), self, 0.8)
	cone.rotation_degrees.z = -14
	var sm := cone.material_override as StandardMaterial3D
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.disable_fog = true
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft = cone

func _curtain() -> void:
	_cyl(0.05, 11.0, Vector3(0, 4.45, -3.7), WOOD).rotation_degrees.z = 90
	for side in [-1, 1]:
		for k in 18:
			var f := _cyl(0.19, 4.4, Vector3.ZERO, CREAM)
			f.scale.z = 0.7
			# ผ้าบางโปร่งแสงเล็กน้อย เหมือนมีแดดอยู่ข้างหลัง
			var fm := f.material_override as StandardMaterial3D
			fm.emission_enabled = true
			fm.emission = Color(0.95, 0.78, 0.50)
			_cloth.append(fm)
			for r in 5:
				if (k + r) % 3 == 0:
					var dot := _ball(0.15, Vector3(0, -1.75 + r * 0.85 + (k % 2) * 0.2, 0.18), DOT, f)
					dot.scale = Vector3(1, 1, 0.25)
			_folds.append([f, side, k])

func set_curtain(v: float) -> void:
	curtain_open = v
	for d in _folds:
		var closed: float = 0.14 + d[2] * 0.29
		var opened: float = 1.45 + d[2] * 0.215
		var x: float = lerpf(closed, opened, v)
		(d[0] as Node3D).position = Vector3(d[1] * x, 2.22, -3.7 + (0.09 if d[2] % 2 else -0.05))

func _furniture() -> void:
	# เตียง
	_slot()
	_box(Vector3(3.3, 0.45, 2.0), Vector3(-5.8, 0.25, -1.6), Color(0.70, 0.64, 0.54))
	_box(Vector3(3.2, 0.25, 2.05), Vector3(-5.7, 0.58, -1.6), CREAM)
	_box(Vector3(0.15, 1.3, 2.1), Vector3(-7.5, 0.65, -1.6), Color(0.78, 0.73, 0.62))
	_box(Vector3(0.6, 0.22, 0.8), Vector3(-7.0, 0.8, -2.0), Color.WHITE)
	_box(Vector3(0.6, 0.22, 0.8), Vector3(-7.0, 0.8, -1.15), Color.WHITE)
	_fit("bed", Vector3(3.4, 1.3, 2.1), Vector3(-5.85, 0, -1.6), 90)
	# โต๊ะข้างเตียง โทรศัพท์ จดหมาย
	_box(Vector3(1.2, 0.85, 0.9), Vector3(-6.9, 0.43, 0.5), Color(0.74, 0.69, 0.58))
	_slot()
	_box(Vector3(0.36, 0.16, 0.3), Vector3(-7.2, 0.93, 0.35), Color(0.08, 0.08, 0.09))
	_box(Vector3(0.44, 0.08, 0.1), Vector3(-7.2, 1.06, 0.35), Color(0.08, 0.08, 0.09))
	_fit("phone", Vector3(0.46, 0.3, 0.36), Vector3(-7.2, 0.855, 0.35), 30)
	letter_mesh = _box(Vector3(0.44, 0.03, 0.28), Vector3(-6.62, 0.88, 0.62), Color.WHITE)
	letter_mesh.rotation_degrees.y = 14
	# โคมไฟหัวเตียง
	_box(Vector3(0.7, 0.6, 0.6), Vector3(-7.2, 0.3, -3.1), Color(0.74, 0.69, 0.58))
	_slot()
	_cyl(0.05, 0.6, Vector3(-7.2, 0.9, -3.1), WOOD)
	var shade := _cyl(0.28, 0.34, Vector3(-7.2, 1.35, -3.1), GLOW, self, 0.17)
	(shade.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fit("lamp", Vector3(0.56, 0.92, 0.56), Vector3(-7.2, 0.6, -3.1))
	# โต๊ะชากับถ้วยสองใบ
	_cyl(0.52, 0.07, Vector3(4.4, 0.64, -1.0), WOOD)
	_cyl(0.07, 0.6, Vector3(4.4, 0.33, -1.0), WOOD)
	_cyl(0.28, 0.06, Vector3(4.4, 0.04, -1.0), WOOD)
	_cyl(0.08, 0.13, Vector3(4.62, 0.74, -0.95), Color(0.93, 0.80, 0.42), self, 0.11)
	_cyl(0.08, 0.13, Vector3(4.18, 0.74, -1.05), Color(0.93, 0.80, 0.42), self, 0.11)
	cup2 = _cyl(0.085, 0.02, Vector3(4.18, 0.79, -1.05), Color(0.45, 0.22, 0.10))   # ชาในถ้วยที่สอง
	cup2.visible = false
	# เก้าอี้นวมของเธอ
	_slot()
	_box(Vector3(1.0, 0.38, 1.0), Vector3(6.2, 0.19, -0.7), LEATHER)
	_box(Vector3(0.28, 1.2, 1.2), Vector3(6.75, 0.6, -0.7), LEATHER)
	_box(Vector3(0.95, 0.58, 0.2), Vector3(6.22, 0.29, -1.25), LEATHER)
	_box(Vector3(0.95, 0.58, 0.2), Vector3(6.22, 0.29, -0.15), LEATHER)
	_fit("armchair", Vector3(1.2, 1.2, 1.2), Vector3(6.3, 0, -0.7), -90)
	# เก้าอี้อีกตัว
	_slot()
	chair2_mat = _mat(Color(0.80, 0.75, 0.64))
	chair2_mat.emission = GLOW
	chair2_mat.emission_enabled = true
	chair2_mat.emission_energy_multiplier = 0.0
	for part in [[Vector3(0.7, 0.08, 0.7), Vector3(3.0, 0.34, -1.7)], [Vector3(0.08, 0.8, 0.7), Vector3(2.69, 0.74, -1.7)],
			[Vector3(0.08, 0.32, 0.08), Vector3(2.72, 0.16, -1.4)], [Vector3(0.08, 0.32, 0.08), Vector3(3.28, 0.16, -1.4)],
			[Vector3(0.08, 0.32, 0.08), Vector3(2.72, 0.16, -2.0)], [Vector3(0.08, 0.32, 0.08), Vector3(3.28, 0.16, -2.0)]]:
		_box(part[0], part[1], CREAM).material_override = chair2_mat
	_fit("wood_chair", Vector3(0.7, 1.14, 0.7), Vector3(3.0, 0, -1.7), 90)
	# กล้องแขวนอยู่บนกิ่งไม้
	camera_mesh = Node3D.new()
	camera_mesh.position = Vector3(4.7, 1.75, -2.9)
	add_child(camera_mesh)
	var real := load_fit("camera", 0.3)
	if real:
		real.position.y = -0.15
		camera_mesh.add_child(real)
	else:
		_box(Vector3(0.42, 0.28, 0.18), Vector3.ZERO, Color(0.75, 0.75, 0.74), camera_mesh)
		_box(Vector3(0.43, 0.15, 0.19), Vector3(0, -0.02, 0), Color(0.12, 0.11, 0.11), camera_mesh)
		_cyl(0.1, 0.14, Vector3(0, 0, 0.14), Color(0.25, 0.25, 0.27), camera_mesh).rotation_degrees.x = 90
	_box(Vector3(0.02, 2.2, 0.02), Vector3(0.17, 1.2, 0), LEATHER, camera_mesh)
	camera_mesh.visible = false

# ---------- ข้างนอก ----------

func _outside() -> void:
	var g := PlaneMesh.new()
	g.size = Vector2(160, 120)
	_mesh(g, Vector3(0, -0.15, -64.2), GRASS)
	_box(Vector3(1.9, 0.04, 10.0), Vector3(-0.2, -0.13, -9.4), Color(0.52, 0.48, 0.34))
	# แปลงดอกไม้
	_slot()
	_box(Vector3(1.5, 0.3, 1.0), Vector3(-3.0, 0.0, -8.6), WOOD)
	for i in 6:
		var p := Vector3(-3.5 + (i % 3) * 0.5, 0.4, -8.85 + (i / 3) * 0.5)
		_cyl(0.025, 0.5, p, LEAF)
		_ball(0.13, p + Vector3(0, 0.3, 0), [DOT, CREAM][i % 2])
	_fit("flowers", Vector3(1.5, 0.95, 1.0), Vector3(-3.0, -0.15, -8.6))
	# ทะเลสาบ โซฟา พรมกลม
	var water := _cyl(4.4, 0.04, Vector3(4.6, -0.12, -15.4), Color(0.20, 0.27, 0.34))
	(water.material_override as StandardMaterial3D).roughness = 0.2
	water.scale.z = 0.62
	_cyl(1.9, 0.03, Vector3(3.4, -0.12, -9.7), Color(0.66, 0.22, 0.17))
	_slot()
	_box(Vector3(2.0, 0.5, 0.9), Vector3(3.7, 0.13, -10.1), MUSTARD)
	for k in 5:
		_cyl(0.23, 0.95, Vector3(2.9 + k * 0.4, 0.55, -10.5), MUSTARD)
	_fit("sofa", Vector3(2.0, 1.15, 1.1), Vector3(3.7, -0.12, -10.2))
	# ตู้ไปรษณีย์
	_slot()
	_cyl(0.07, 1.1, Vector3(-1.3, 0.42, -13.8), WOOD)
	_box(Vector3(0.5, 0.44, 0.7), Vector3(-1.3, 1.15, -13.8), DOT)
	_fit("mailbox", Vector3(0.5, 1.5, 0.7), Vector3(-1.3, -0.13, -13.8), 25)
	# บ้านหลังเล็กไกล ๆ รูปทรงชั่วคราว รอออกแบบของตัวเอง
	_slot()
	var h := Node3D.new()
	h.position = Vector3(-0.6, -0.15, -34)
	add_child(h)
	_box(Vector3(5.2, 4.2, 3.4), Vector3(0, 2.1, 0), Color(0.90, 0.82, 0.64), h)
	var roof := PrismMesh.new()
	roof.size = Vector3(5.8, 1.9, 3.8)
	_mesh(roof, Vector3(0, 5.15, 0), Color(0.36, 0.33, 0.36), h)
	_box(Vector3(0.9, 1.7, 0.1), Vector3(0, 0.85, 1.72), DOT, h)
	for x in [-1.6, 1.6]:
		_box(Vector3(0.9, 1.1, 0.1), Vector3(x, 2.7, 1.72), Color(0.25, 0.27, 0.30), h)
	_fit("house", Vector3(5.8, 6.1, 3.8), Vector3(-0.6, -0.15, -34))
	for d in [[-9.0, -30.0, 5.0], [7.5, -36.0, 7.0], [10.5, -31.0, 5.5], [-13.0, -38.0, 8.0]]:
		_ball(1.6, Vector3(d[0], d[2] * 0.55, d[1]), Color(0.22, 0.34, 0.22)).scale = Vector3(0.75, d[2] / 3.0, 0.75)
	for d in [[-26.0, -58.0, 13.0], [2.0, -62.0, 10.0], [28.0, -58.0, 16.0]]:
		_cyl(17.0, d[2], Vector3(d[0], d[2] * 0.5 - 1.0, d[1]), Color(0.34, 0.45, 0.33), self, 0.5)

# ---------- ร่องรอยของคนที่สร้างโลก เห็นผ่านเลนส์เท่านั้น ----------

func _lens_only() -> void:
	var marks: Array = []
	for sx in [-1, 1]:
		for k in 7:
			marks.append(_box(Vector3(0.035, 0.11, 0.035), Vector3(3.0 + sx * 0.5, 0.12 + k * 0.21, -1.28), GLOW))
	for k in 5:
		marks.append(_box(Vector3(0.11, 0.035, 0.035), Vector3(2.6 + k * 0.2, 1.5, -1.28), GLOW))
	marks.append(_scribble("ที่ของฉัน", Vector3(3.0, 1.75, -1.28), 0.0045))
	marks.append(_scribble("ซ่อมแล้ว", Vector3(6.1, 2.2, -2.1), 0.0055))
	marks.append(_scribble("ใส่น้ำตรงนี้", Vector3(4.0, 0.9, -12.8), 0.009))
	for m in marks:
		m.layers = 1 << (LENS_LAYER - 1)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m is MeshInstance3D:
			m.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _scribble(text: String, pos: Vector3, px: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://fonts/Mali-Medium.ttf")
	l.font_size = 72
	l.pixel_size = px
	l.modulate = GLOW
	l.outline_size = 0
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	add_child(l)
	return l
