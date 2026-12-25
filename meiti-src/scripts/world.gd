class_name World
extends Node3D
## โลกของเหม่ยตี้ เป็นบ้านตุ๊กตาผ่าซีก กล้องมองไปทาง -z เสมอ
## ชั้นล่าง: ห้องเปล่า | โถงม่าน | มุมจิบชา   ชั้นบน: ห้องนอน
## ข้างนอก: ซ้าย = บ่อบัว, ขวา = เขาวงกต แล้วถึงเรือนกระจก, ตรงไป = บ้านอีกหลัง

const LENS_LAYER := 2
const UP := 4.6                       ## ความสูงพื้นชั้นบน
const S0 := Vector2(-5.9, 1.2)        ## โค้งบันได: ล่าง กลาง บน
const S1 := Vector2(-6.6, -2.7)
const S2 := Vector2(-12.6, -2.2)
const STAIR_LEN := 9.2
const POND := Vector2(-20, -16)
const POND_R := 6.0
const CELL := 2.4                     ## เขาวงกต
const COLS := 8
const ROWS := 6
const MAZE0 := Vector2(13.0, -8.8)
const EXIT_C := 6

## at = จุดยืน, focus = ตำแหน่งวัตถุ, sit = ตำแหน่งนั่ง
var spots := {
	"bed": {"at": Vector3(-18.7, UP, -1.3), "focus": Vector3(-21.2, UP + 0.8, -1.6)},
	"curtain": {"at": Vector3(0, 0, -2.6), "focus": Vector3(0, 1.9, -3.6)},
	"letter": {"at": Vector3(2.3, 0, -2.2), "focus": Vector3(2.7, 0.1, -2.8)},
	"chair1": {"at": Vector3(12.8, 0, 0.6), "focus": Vector3(13.4, 1.2, -0.7), "sit": Vector3(12.9, 0.187, -0.7), "dir": Vector2(-1, 0)},
	"chair2": {"at": Vector3(9.7, 0, -0.8), "focus": Vector3(10.2, 1.2, -1.7), "sit": Vector3(10.58, 0, -1.7), "dir": Vector2(1, 0)},
	"camera": {"at": Vector3(15.2, 0, -2.3), "focus": Vector3(15.4, 1.75, -3.6)},
	"plants": {"at": Vector3(-1.9, 0, -10.2), "focus": Vector3(-3.2, 0.5, -10.4)},
	"write": {"at": Vector3(-12.6, 0, -13.6), "focus": Vector3(-14, 0.3, -14.4)},
	"mailbox": {"at": Vector3(1.3, 0, -19.0), "focus": Vector3(2.2, 1.1, -19.4)},
	"pond": {"at": Vector3(-15.4, 0, -16), "focus": Vector3(-17, 0.4, -16), "sit": Vector3(-18.9, -0.62, -15.2), "dir": Vector2(0.3, 1), "stand": true},
	"radio": {"at": Vector3(-4.7, 0, 1.9), "focus": Vector3(-4.6, 0.5, 0.9), "sit": Vector3(-5.86, 0.2, 1.05), "dir": Vector2(0.25, 1)},
	"toy": {"at": Vector3(-18.6, 0, 0.3), "focus": Vector3(-18.6, 1.2, -1.6)},
	"green": {"at": Vector3(28.6, 0, -27.4), "focus": Vector3(28.6, 1.0, -28.8), "sit": Vector3(28.6, 0, -28.5), "dir": Vector2(0, 1)},
	"far": {"at": Vector3(0, 0, -41), "focus": Vector3(0, 1.6, -43)},
}

const ZONE_NAMES := {"bedroom": "ห้องนอน", "hall": "โถงม่าน", "stairs": "บันไดวน", "empty": "ห้องเปล่า", "tea": "มุมจิบชา",
	"lawn": "สนามหญ้า", "pond": "บ่อดอกบัว", "maze": "เขาวงกต", "green": "เรือนกระจก", "far": "บ้านอีกหลัง"}

var letter_mesh: MeshInstance3D
var camera_mesh: Node3D
var cup2: Node3D
var chair2_mat: StandardMaterial3D
var chair_glow := OmniLight3D.new()
var chair_mark := Vector3(10.2, 1.2, -1.7)
var sun: DirectionalLight3D
var lamp: OmniLight3D
var tea_lamp: OmniLight3D
var shaft: MeshInstance3D
var env: Environment
var marker: MeshInstance3D
var curtain_open := 0.0
var stair_s := -1.0                   ## 0 ถึง 1 ตอนอยู่บนบันได, -1 ตอนไม่ได้อยู่
var nav := AStar3D.new()
var day := 1
var upstairs := true                  ## เห็นทุ่งหิมะเฉพาะตอนอยู่ห้องนอน

var SLOTS := {}
var _slot_from := 0
var _folds: Array = []
var _cloth: Array[StandardMaterial3D] = []
var _areas: Array[Rect2] = []         ## พื้นที่เดินได้ชั้นล่างและข้างนอก
var _maze_rects: Array[Rect2] = []
var _blocks: Array[Rect2] = []
var _up_area := Rect2(-24.0, -3.5, 11.6, 6.7)
var _up_blocks: Array[Rect2] = [Rect2(-23.5, -2.9, 3.9, 2.5), Rect2(-15.9, -3.9, 2.0, 1.9)]
var _links := {}                      ## ทางเชื่อมในเขาวงกต
var _xmas := Node3D.new()
var _blossom: Array[MeshInstance3D] = []
var _petals: CPUParticles3D
var _floor_dots: StandardMaterial3D
var _lotus: Array[StandardMaterial3D] = []
var _crows: Array = []
var _peek := Node3D.new()
var _ring: MeshInstance3D
var _t := 0.0

const CREAM := Color(0.93, 0.89, 0.79)
const DOT := Color(0.80, 0.25, 0.19)
const WOOD := Color(0.42, 0.28, 0.20)
const LEATHER := Color(0.36, 0.21, 0.17)
const LEAF := Color(0.48, 0.62, 0.30)
const GRASS := Color(0.30, 0.43, 0.19)
const HEDGE := Color(0.20, 0.31, 0.17)
const CARPET := Color(0.56, 0.38, 0.47)
const GLOW := Color(1.0, 0.86, 0.52)

func _ready() -> void:
	_make_maze()
	_make_areas()
	_make_nav()
	_light()
	_shell()
	_hall()
	_stairs()
	_bedroom()
	_tea_room()
	_empty_room()
	_outside()
	_pond()
	_maze_mesh()
	_greenhouse()
	_peek_room()
	_lens_only()
	add_child(chair_glow)
	chair_glow.position = Vector3(10.4, 1.1, -1.1)
	chair_glow.omni_range = 1.8
	chair_glow.light_color = GLOW
	chair_glow.light_energy = 0.0
	marker = _ball(0.1, Vector3.ZERO, GLOW)
	(marker.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_curtain(0.0)
	set_time(0.0)
	set_day(1)

# ---------- การเดิน ----------

func stair_pos(s: float) -> Vector3:
	var p := S0.lerp(S1, s).lerp(S1.lerp(S2, s), s)
	return Vector3(p.x, UP * s, p.y)

func _cell(c: int, r: int) -> Vector2:
	return MAZE0 + Vector2((c + 0.5) * CELL, -(r + 0.5) * CELL)

func _make_maze() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	var seen := {Vector2i(0, 2): true}
	var stack := [Vector2i(0, 2)]
	while not stack.is_empty():
		var c: Vector2i = stack.back()
		var opts: Array = []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x >= 0 and n.x < COLS and n.y >= 0 and n.y < ROWS and not seen.has(n):
				opts.append(n)
		if opts.is_empty():
			stack.pop_back()
			continue
		var n: Vector2i = opts[rng.randi() % opts.size()]
		seen[n] = true
		_links[[c, n]] = true
		_links[[n, c]] = true
		stack.append(n)
	# เปิดทางลัดเพิ่ม ให้หลงแบบสบาย ๆ ไม่ใช่หลงจนเหนื่อย
	for extra in [[Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(4, 3), Vector2i(4, 4)], [Vector2i(5, 1), Vector2i(6, 1)], [Vector2i(1, 4), Vector2i(2, 4)]]:
		_links[extra] = true
		_links[[extra[1], extra[0]]] = true

func _between(a: Vector2, b: Vector2, half: float) -> Rect2:
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(half, half)
	var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(half, half)
	return Rect2(lo, hi - lo)

func _make_areas() -> void:
	_areas = [
		Rect2(-12.2, -3.0, 18.4, 6.2), Rect2(-13.4, 0.2, 1.6, 3.0), Rect2(-24.0, -3.5, 11.0, 6.7),
		Rect2(6.0, 0.2, 1.6, 3.0), Rect2(7.3, -3.4, 9.3, 6.6),
		Rect2(-2.4, -9.4, 4.8, 4.2), Rect2(-30, -25, 40, 16),
		Rect2(-3.0, -41.4, 6.0, 17), Rect2(9.8, -16.0, 4.2, 2.4),
		Rect2(27.9, -25.0, 1.4, 3.6), Rect2(22.8, -32.6, 11.6, 8.4),
	]
	for c in COLS:
		for r in ROWS:
			var p := _cell(c, r)
			_maze_rects.append(_between(p, p, 0.82))
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				if _links.has([Vector2i(c, r), Vector2i(c, r) + d]):
					_maze_rects.append(_between(p, _cell(c + d.x, r + d.y), 0.82))
	_blocks = [
		Rect2(11.1, -1.5, 1.0, 1.0), Rect2(12.7, -1.4, 1.5, 1.3), Rect2(9.85, -2.1, 0.7, 0.7),
		Rect2(-20.1, -2.9, 3.0, 2.5), Rect2(-4.3, -11.0, 2.0, 1.2), Rect2(1.9, -19.7, 0.6, 0.6),
		Rect2(27.9, -29.3, 1.4, 0.9), Rect2(-5.0, 0.5, 0.8, 0.8),
	]
	for k in 7:
		var q := stair_pos(0.24 + k * 0.125)
		_blocks.append(Rect2(q.x - 0.85, q.z - 0.85, 1.7, 1.7))

func _ok(p: Vector2, upstairs: bool) -> bool:
	if upstairs:
		if not _up_area.has_point(p):
			return false
		for b in _up_blocks:
			if b.has_point(p):
				return false
		return true
	for b in _blocks:
		if b.has_point(p):
			return false
	# ในบ่อเดินได้เฉพาะสะพานไม้
	if p.distance_to(POND) < POND_R and not (p.x > -16.4 and absf(p.y + 16.0) < 0.6):
		return false
	if absf(p.x) < 1.05 and p.y > -5.6 and p.y < -2.8 and curtain_open > 0.5:
		return true
	for a in _areas:
		if a.has_point(p):
			return true
	if p.x > MAZE0.x - 0.6:
		for a in _maze_rects:
			if a.has_point(p):
				return true
	return false

## ขยับ d (x, z) แล้วคืนตำแหน่งใหม่ ไถลตามขอบได้ และขึ้นลงบันไดได้
func walk(pos: Vector3, d: Vector2) -> Vector3:
	if stair_s >= 0.0:
		return climb((1.0 if -d.x - d.y > 0.0 else -1.0) * d.length())
	var p := Vector2(pos.x, pos.z)
	var up := pos.y > 1.0
	if not up and p.distance_to(S0) < 0.9 and d.y < 0.0 and absf(p.x - S0.x) < 0.75:
		stair_s = 0.02
		return stair_pos(stair_s)
	if up and p.distance_to(S2) < 0.95 and d.x > 0.0:
		stair_s = 0.98
		return stair_pos(stair_s)
	for t: Vector2 in [d, Vector2(d.x, 0), Vector2(0, d.y)]:
		if t != Vector2.ZERO and _ok(p + t, up):
			return Vector3(p.x + t.x, pos.y, p.y + t.y)
	return pos

func climb(dist: float) -> Vector3:
	stair_s += dist / STAIR_LEN
	if stair_s <= 0.0:
		stair_s = -1.0
		return Vector3(S0.x, 0, S0.y + 0.35)
	if stair_s >= 1.0:
		stair_s = -1.0
		return Vector3(S2.x - 0.75, UP, S2.y)
	return stair_pos(stair_s)

func zone(p: Vector3) -> String:
	if stair_s >= 0.0:
		return "stairs"
	if p.y > 1.0:
		return "bedroom"
	if p.z > -4.4:
		return "empty" if p.x < -12.7 else ("tea" if p.x > 6.7 else "hall")
	if p.z < -23.4 and p.x > 20.0:
		return "green"
	if p.x > 12.6:
		return "maze"
	if Vector2(p.x, p.z).distance_to(POND) < 9.0:
		return "pond"
	if p.z < -30.0:
		return "far"
	return "lawn"

# ---------- เส้นทางของกิจวัตร ----------

func _node(id: int, p: Vector3, to: Array = []) -> void:
	nav.add_point(id, p)
	for t: int in to:
		nav.connect_points(id, t)

func _make_nav() -> void:
	_node(0, Vector3(-16.5, UP, 0.6))
	_node(1, Vector3(S2.x - 0.75, UP, S2.y), [0])
	_node(2, Vector3(S0.x, 0, S0.y + 0.35), [1])
	_node(3, Vector3(-1.0, 0, 1.6), [2])
	_node(4, Vector3(0, 0, -2.2), [3])
	_node(5, Vector3(0, 0, -6.4), [4])
	_node(6, Vector3(0, 0, -11.5), [5])
	_node(7, Vector3(0, 0, -18.5), [6])
	_node(8, Vector3(-12.6, 0, -13.6), [6, 7])
	_node(9, Vector3(10.4, 0, -14.8), [6, 7])
	_node(10, Vector3(-18.6, 0, 1.6), [2])
	_node(11, Vector3(11.2, 0, 1.6), [3])
	_node(12, Vector3(0, 0, -39), [7])
	_node(16, Vector3(-12.8, 0, -16), [8])
	_node(13, Vector3(-15.4, 0, -16), [16])
	_node(14, Vector3(15.0, 0, 1.0), [11])
	_node(15, Vector3(28.6, 0, -26.6))
	for c in COLS:
		for r in ROWS:
			var p := _cell(c, r)
			_node(100 + r * COLS + c, Vector3(p.x, 0, p.y))
	for k: Array in _links:
		nav.connect_points(100 + k[0].y * COLS + k[0].x, 100 + k[1].y * COLS + k[1].x)
	nav.connect_points(9, 100 + 2 * COLS)
	nav.connect_points(15, 100 + 5 * COLS + EXIT_C)

func route(from: Vector3, to: Vector3) -> Array:
	if absf(from.y - to.y) < 0.5 and zone(from) == zone(to) and zone(to) != "maze" and from.distance_to(to) < 7.0:
		return [to]
	var ids := nav.get_id_path(_near(from), _near(to))
	var out: Array = []
	for i in ids:
		out.append(nav.get_point_position(i))
	out.append(to)
	return out

## จุดนำทางที่ใกล้สุดในโซนเดียวกัน กันไม่ให้ลัดผ่านกำแพง
func _near(p: Vector3) -> int:
	var best := -1
	var bd := INF
	var z := zone(p)
	for pass_n in 2:
		for i in nav.get_point_ids():
			var q := nav.get_point_position(i)
			if absf(q.y - p.y) > 1.0 or (pass_n == 0 and zone(q) != z):
				continue
			var d := q.distance_to(p)
			if d < bd:
				bd = d
				best = i
		if best >= 0:
			break
	return best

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
	SLOTS[id] = {"size": size, "base": base, "nodes": get_children().slice(_slot_from), "yaw": yaw}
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
	env.fog_depth_begin = 20.0
	env.fog_depth_end = 78.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_bias = 0.05
	sun.directional_shadow_max_distance = 38.0
	add_child(sun)
	lamp = _omni(Vector3(-23.2, UP + 1.7, -2.9), 6.0, Color(1.0, 0.78, 0.48))
	tea_lamp = _omni(Vector3(15.6, 2.6, -1.0), 7.5, Color(1.0, 0.72, 0.62))

func _omni(p: Vector3, r: float, c: Color) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = r
	l.light_color = c
	add_child(l)
	return l

func set_time(t: float) -> void:
	var dusk := smoothstep(0.45, 0.82, t)
	var night := smoothstep(0.82, 0.97, t)
	var sky := Color(0.84, 0.87, 0.84).lerp(Color(0.95, 0.70, 0.52), dusk).lerp(Color(0.16, 0.12, 0.26), night)
	env.background_color = sky
	env.fog_light_color = sky
	env.ambient_light_color = Color(0.86, 0.88, 0.80).lerp(Color(0.95, 0.76, 0.66), dusk).lerp(Color(0.42, 0.56, 0.64), night)
	env.ambient_light_energy = lerpf(0.62, 0.42, t)
	sun.rotation_degrees = Vector3(lerpf(-36, -20, t), 180 + lerpf(-14, 20, t), 0)
	sun.light_color = Color(1, 0.94, 0.80).lerp(Color(1.0, 0.62, 0.36), dusk).lerp(Color(0.55, 0.66, 1.0), night)
	sun.light_energy = lerpf(0.88, 0.16, night)
	lamp.light_energy = lerpf(0.5, 2.0, night)
	tea_lamp.light_energy = lerpf(0.3, 1.5, night)
	for m in _cloth:
		m.emission_energy_multiplier = lerpf(0.26, 0.02, night)
	(shaft.material_override as StandardMaterial3D).albedo_color.a = lerpf(0.10, 0.0, night)
	_xmas.visible = night > 0.05 and upstairs
	for b in _blossom:                 # กลางวันดอกไม้ร่วง กลางคืนดอกไม้บาน
		b.scale = Vector3.ONE * lerpf(0.05, 1.0, night)
	_petals.emitting = night < 0.5
	_floor_dots.emission_energy_multiplier = lerpf(0.0, 1.6, night)

## สิ่งที่เปลี่ยนไปในแต่ละวัน
func set_day(d: int) -> void:
	day = d
	var tones := [[Color(0.24, 0.44, 0.30), Color(0.94, 0.62, 0.66)], [Color(0.42, 0.30, 0.52), Color(0.86, 0.62, 0.92)], [Color(0.52, 0.18, 0.18), Color(0.96, 0.42, 0.34)]]
	var pick: Array = tones[(d - 1) % 3]
	_lotus[0].albedo_color = pick[0]
	_lotus[1].albedo_color = pick[1]
	for c in _peek.get_children():
		if c.has_meta("day"):
			c.visible = c.get_meta("day") == mini(d, 3)

# ---------- บ้าน ----------

func _wall(x0: float, x1: float, y0: float, y1: float, c: Color, z := -4.25) -> void:
	_box(Vector3(x1 - x0, y1 - y0, 0.3), Vector3((x0 + x1) / 2, (y0 + y1) / 2, z), c)

func _shell() -> void:
	var trim := Color(0.80, 0.76, 0.66)
	# พื้น
	_box(Vector3(12.0, 0.2, 9.0), Vector3(-18.6, -0.1, 0.3), Color(0.40, 0.46, 0.22))
	_box(Vector3(19.3, 0.2, 9.0), Vector3(-2.95, -0.1, 0.3), Color(0.37, 0.45, 0.25))
	_box(Vector3(10.6, 0.2, 9.0), Vector3(12.0, -0.1, 0.3), Color(0.10, 0.11, 0.16))
	_box(Vector3(12.0, 0.3, 9.0), Vector3(-18.6, UP - 0.15, 0.3), CARPET)
	# ผนังข้าง เว้นด้านหน้าให้เดินทะลุ
	for w in [[-24.75, 0.0, UP - 0.3, 9.0, 0.3], [-24.75, UP, 9.4, 9.0, 0.3], [17.45, 0.0, 4.6, 9.0, 0.3], [-12.6, 0.0, UP - 0.3, 3.9, -2.25], [6.7, 0.0, 9.4, 3.9, -2.25]]:
		_box(Vector3(0.3, w[2] - w[1], w[3]), Vector3(w[0], (w[1] + w[2]) / 2, w[4]), trim)
	_box(Vector3(0.3, 9.4 - UP - 2.9, 9.0), Vector3(-12.6, UP + 2.9 + (9.4 - UP - 2.9) / 2, 0.3), trim)
	_box(Vector3(0.3, 2.9, 5.4), Vector3(-12.6, UP + 1.45, 2.1), trim)
	# หลังคา
	_box(Vector3(19.6, 0.25, 9.2), Vector3(-2.9, 9.5, 0.3), trim)
	_box(Vector3(10.9, 0.25, 9.2), Vector3(12.0, 4.72, 0.3), trim)
	_box(Vector3(7.2, 0.25, 9.2), Vector3(-21.2, 9.5, 0.3), trim)
	_box(Vector3(5.2, 0.25, 5.8), Vector3(-15.1, 9.5, 2.0), trim)

func _hall() -> void:
	var blue := Color(0.47, 0.61, 0.74)
	_wall(-12.6, -1.45, 0.45, 9.4, blue)
	_wall(1.45, 6.7, 0.45, 9.4, blue)
	_wall(-1.45, 1.45, 5.2, 9.4, blue)
	_wall(-12.6, -1.45, 0.0, 0.45, DOT)
	_wall(1.45, 6.7, 0.0, 0.45, DOT)
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.08, 5.1, 1.2), Vector3(sx * 1.42, 2.55, -4.95), CREAM).rotation_degrees.y = sx * 14.0
	_cyl(0.06, 11.4, Vector3(0, 8.6, -3.7), WOOD).rotation_degrees.z = 90
	for side in [-1, 1]:
		for k in 18:
			var f := _cyl(0.19, 8.5, Vector3.ZERO, CREAM)
			f.scale.z = 0.7
			var fm := f.material_override as StandardMaterial3D
			fm.emission_enabled = true
			fm.emission = Color(0.95, 0.78, 0.50)
			_cloth.append(fm)
			for r in 9:
				if (k + r) % 3 == 0:
					var dot := _ball(0.17, Vector3(0, -3.6 + r * 0.9 + (k % 2) * 0.2, 0.18), DOT, f)
					dot.scale = Vector3(1, 1, 0.25)
					dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_folds.append([f, side, k])
	_box(Vector3(1.3, 0.03, 0.8), Vector3(2.7, 0.015, -2.8), Color(0.62, 0.52, 0.36))
	letter_mesh = _box(Vector3(0.44, 0.03, 0.28), Vector3(2.7, 0.05, -2.75), Color.WHITE)
	letter_mesh.rotation_degrees.y = 14
	# วิทยุข้างบันได
	_slot()
	_box(Vector3(0.6, 0.42, 0.26), Vector3(-4.6, 0.21, 0.9), WOOD)
	_box(Vector3(0.26, 0.26, 0.02), Vector3(-4.72, 0.22, 1.04), CREAM)
	_cyl(0.05, 0.03, Vector3(-4.43, 0.27, 1.05), GLOW).rotation_degrees.x = 90
	_fit("radio", Vector3(0.6, 0.45, 0.3), Vector3(-4.6, 0, 0.9))

func set_curtain(v: float) -> void:
	curtain_open = v
	for d in _folds:
		var x: float = lerpf(0.14 + d[2] * 0.29, 1.5 + d[2] * 0.21, v)
		(d[0] as Node3D).position = Vector3(d[1] * x, 4.27, -3.7 + (0.09 if d[2] % 2 else -0.05))

func _stairs() -> void:
	var n := 16
	for k in n:
		var s := (k + 0.5) / n
		var p := stair_pos(s)
		var q := stair_pos(s + 0.02)
		var y := UP * (k + 1) / n
		var step := Node3D.new()
		step.position = Vector3(p.x, 0, p.z)
		step.rotation.y = atan2(q.x - p.x, q.z - p.z)
		add_child(step)
		var low := maxf(0.0, y - 1.1)
		_box(Vector3(1.7, y - low, 0.66), Vector3(0, (y + low) / 2, 0), CREAM, step)
		_box(Vector3(1.72, 0.05, 0.68), Vector3(0, y, 0), DOT, step)
		_box(Vector3(1.1, 0.06, 0.7), Vector3(0, y + 0.005, 0), Color(0.24, 0.40, 0.24), step)
		_cyl(0.025, 0.9, Vector3(0.8, y + 0.45, 0), CREAM, step)
		var rail := _box(Vector3(0.09, 0.08, 0.72), Vector3(0.8, y + 0.93, 0), DOT, step)
		rail.rotation.x = -0.45

func _bedroom() -> void:
	var olive := Color(0.42, 0.47, 0.37)
	_wall(-24.6, -20.2, UP, 9.4, olive)
	_wall(-15.0, -12.7, UP, 9.4, olive)
	_wall(-20.2, -15.0, UP, UP + 0.7, olive)
	_wall(-20.2, -15.0, UP + 3.7, 9.4, olive)
	# หน้าต่างบานกว้าง
	for x in [-20.2, -17.6, -15.0]:
		_box(Vector3(0.12, 3.0, 0.2), Vector3(x, UP + 2.2, -4.15), CREAM)
	var y := UP
	_slot()
	_box(Vector3(3.3, 0.45, 2.0), Vector3(-21.4, y + 0.25, -1.6), Color(0.70, 0.64, 0.54))
	_box(Vector3(3.2, 0.25, 2.05), Vector3(-21.3, y + 0.58, -1.6), CREAM)
	_box(Vector3(0.15, 1.3, 2.1), Vector3(-23.1, y + 0.65, -1.6), Color(0.78, 0.73, 0.62))
	_box(Vector3(0.6, 0.22, 0.8), Vector3(-22.6, y + 0.8, -2.0), Color.WHITE)
	_box(Vector3(0.6, 0.22, 0.8), Vector3(-22.6, y + 0.8, -1.15), Color.WHITE)
	_fit("bed", Vector3(3.4, 1.3, 2.1), Vector3(-21.45, y, -1.6), 90)
	_box(Vector3(0.8, 0.6, 0.7), Vector3(-23.4, y + 0.3, -3.4), Color(0.74, 0.69, 0.58))
	_slot()
	_cyl(0.05, 0.6, Vector3(-23.4, y + 0.9, -3.4), WOOD)
	var shade := _cyl(0.28, 0.34, Vector3(-23.4, y + 1.35, -3.4), GLOW, self, 0.17)
	(shade.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fit("lamp", Vector3(0.56, 0.92, 0.56), Vector3(-23.4, y + 0.6, -3.4))
	# ต้นไม้ทะลุเพดาน
	_slot()
	var trunk := _cyl(0.85, 5.6, Vector3(-14.7, y + 2.6, -3.0), WOOD, self, 0.5)
	trunk.rotation_degrees.z = 7
	for k in 3:
		_cyl(0.22, 3.0, Vector3(-15.9 - k * 0.5, y + 4.1 + k * 0.15, -2.9 + k * 0.4), WOOD, self, 0.08).rotation_degrees = Vector3(k * 14 - 10, 0, 62 + k * 7)
	_fit("tree", Vector3(4.2, 5.8, 2.2), Vector3(-15.0, y, -2.9))
	for p in [Vector3(-17.1, 4.55, -2.7), Vector3(-16.0, 5.3, -2.4), Vector3(-17.9, 4.7, -2.2), Vector3(-14.5, 5.7, -2.5), Vector3(-16.4, 4.75, -3.2)]:
		_ball(0.62, p + Vector3(0, y, 0), LEAF).scale = Vector3(1.4, 0.55, 1.0)
	for k in 26:
		var a := k * 2.4
		_box(Vector3(0.13, 0.012, 0.09), Vector3(-16.4 + cos(a) * (0.5 + k * 0.09), y + 0.012, -0.9 + sin(a) * (0.3 + k * 0.07)), Color(0.66, 0.50, 0.22)).rotation.y = a
	shaft = _cyl(1.7, 5.2, Vector3(-17.0, y + 2.5, -1.4), Color(1.0, 0.95, 0.72), self, 0.8)
	shaft.rotation_degrees.z = -14
	var sm := shaft.material_override as StandardMaterial3D
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.disable_fog = true
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# กลางคืน: ทุ่งหิมะกับต้นคริสต์มาส เห็นจากหน้าต่างห้องนอนเท่านั้น
	add_child(_xmas)
	_box(Vector3(46, 0.1, 34), Vector3(-17.6, y + 0.2, -22), Color(0.62, 0.74, 0.84), _xmas)
	for k in 5:
		var c := _cyl(1.9 - k * 0.34, 1.5, Vector3(-17.9, y + 1.0 + k * 0.95, -17), Color(0.95, 0.70, 0.25), _xmas, 0.3)
		(c.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var st := _ball(0.26, Vector3(-17.9, y + 5.8, -17), Color(1, 1, 0.85), _xmas)
	(st.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _tea_room() -> void:
	var purple := Color(0.40, 0.22, 0.42)
	_wall(6.7, 8.0, 0.0, 4.6, purple)
	_wall(14.6, 17.4, 0.0, 4.6, purple)
	_wall(8.0, 14.6, 0.0, 0.5, purple)
	_wall(8.0, 14.6, 4.1, 4.6, purple)
	for x in [8.0, 10.2, 12.4, 14.6]:
		_box(Vector3(0.12, 3.6, 0.2), Vector3(x, 2.3, -4.15), CREAM)
	_box(Vector3(6.6, 0.1, 0.2), Vector3(11.3, 1.5, -4.15), CREAM)
	# ต้นไม้นอกหน้าต่าง
	var bark := Color(0.60, 0.62, 0.66)
	for t in [Vector3(9.2, 0, -6.4), Vector3(12.6, 0, -6.9)]:
		_cyl(0.16, 2.2, t + Vector3(0, 1.0, 0), bark, self, 0.1)
		for k in 6:
			var a := k * 1.05
			var b := _cyl(0.07, 1.7, t + Vector3(cos(a) * 0.55, 2.5 + (k % 3) * 0.35, sin(a) * 0.3), bark, self, 0.02)
			b.rotation_degrees = Vector3(sin(a) * 30, 0, -cos(a) * 45)
			var f := _ball(0.3, t + Vector3(cos(a) * 1.05, 3.0 + (k % 3) * 0.4, sin(a) * 0.5), Color(0.98, 0.72, 0.80))
			(f.material_override as StandardMaterial3D).emission_enabled = true
			(f.material_override as StandardMaterial3D).emission = Color(0.6, 0.3, 0.4)
			_blossom.append(f)
	_petals = CPUParticles3D.new()
	var pm := QuadMesh.new()
	pm.size = Vector2(0.09, 0.07)
	var pmat := _mat(Color(0.98, 0.72, 0.80))
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.material = pmat
	_petals.mesh = pm
	_petals.amount = 60
	_petals.lifetime = 6.0
	_petals.preprocess = 6.0
	_petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_petals.emission_box_extents = Vector3(4.2, 0.1, 2.4)
	_petals.direction = Vector3(0.3, -1, 0)
	_petals.gravity = Vector3(0.05, -0.12, 0)
	_petals.initial_velocity_min = 0.3
	_petals.initial_velocity_max = 0.6
	_petals.angular_velocity_max = 120.0
	_petals.position = Vector3(11.6, 4.3, -1.4)
	add_child(_petals)
	# พื้นเงามีจุดสีเรืองแสงตอนกลางคืน
	_floor_dots = _mat(Color(0.75, 0.50, 0.55))
	_floor_dots.emission_enabled = true
	_floor_dots.emission = Color(0.95, 0.65, 0.55)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 46:
		var d := _cyl(0.045, 0.01, Vector3(rng.randf_range(7.2, 16.8), 0.006, rng.randf_range(-3.7, 4.2)), DOT)
		d.material_override = _floor_dots
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# โต๊ะชากับถ้วยสองใบ
	_cyl(0.52, 0.07, Vector3(11.6, 0.64, -1.0), WOOD)
	_cyl(0.07, 0.6, Vector3(11.6, 0.33, -1.0), WOOD)
	_cyl(0.28, 0.06, Vector3(11.6, 0.04, -1.0), WOOD)
	_cyl(0.08, 0.13, Vector3(11.82, 0.74, -0.95), Color(0.93, 0.80, 0.42), self, 0.11)
	_cyl(0.08, 0.13, Vector3(11.38, 0.74, -1.05), Color(0.93, 0.80, 0.42), self, 0.11)
	cup2 = _cyl(0.085, 0.02, Vector3(11.38, 0.79, -1.05), Color(0.45, 0.22, 0.10))
	cup2.visible = false
	_slot()
	_box(Vector3(1.0, 0.38, 1.0), Vector3(13.4, 0.19, -0.7), LEATHER)
	_box(Vector3(0.28, 1.2, 1.2), Vector3(13.95, 0.6, -0.7), LEATHER)
	_box(Vector3(0.95, 0.58, 0.2), Vector3(13.42, 0.29, -1.25), LEATHER)
	_box(Vector3(0.95, 0.58, 0.2), Vector3(13.42, 0.29, -0.15), LEATHER)
	_fit("armchair", Vector3(1.2, 1.0, 1.0), Vector3(13.5, 0, -0.7), -90)
	chair2_mat = _mat(Color(0.80, 0.75, 0.64))
	chair2_mat.emission = GLOW
	chair2_mat.emission_enabled = true
	chair2_mat.emission_energy_multiplier = 0.0
	_slot()
	for part in [[Vector3(0.7, 0.08, 0.7), Vector3(10.2, 0.34, -1.7)], [Vector3(0.08, 0.8, 0.7), Vector3(9.89, 0.74, -1.7)],
			[Vector3(0.08, 0.32, 0.08), Vector3(9.92, 0.16, -1.4)], [Vector3(0.08, 0.32, 0.08), Vector3(10.48, 0.16, -1.4)],
			[Vector3(0.08, 0.32, 0.08), Vector3(9.92, 0.16, -2.0)], [Vector3(0.08, 0.32, 0.08), Vector3(10.48, 0.16, -2.0)]]:
		_box(part[0], part[1], CREAM).material_override = chair2_mat
	_fit("wood_chair", Vector3(0.7, 1.14, 0.7), Vector3(10.2, 0, -1.7), 90)
	# กล้องแขวนอยู่บนผนัง
	camera_mesh = Node3D.new()
	camera_mesh.position = Vector3(15.4, 1.75, -3.95)
	add_child(camera_mesh)
	var real := load_fit("camera", 0.3)
	if real:
		real.position.y = -0.15
		camera_mesh.add_child(real)
	else:
		_box(Vector3(0.42, 0.28, 0.18), Vector3.ZERO, Color(0.75, 0.75, 0.74), camera_mesh)
		_box(Vector3(0.43, 0.15, 0.19), Vector3(0, -0.02, 0), Color(0.12, 0.11, 0.11), camera_mesh)
		_cyl(0.1, 0.14, Vector3(0, 0, 0.14), Color(0.25, 0.25, 0.27), camera_mesh).rotation_degrees.x = 90
	_box(Vector3(0.02, 0.7, 0.02), Vector3(0.17, 0.45, 0), LEATHER, camera_mesh)
	camera_mesh.visible = false

func _empty_room() -> void:
	var pale := Color(0.72, 0.71, 0.66)
	_wall(-24.6, -20.6, 0.0, UP - 0.3, pale)
	_wall(-16.6, -12.7, 0.0, UP - 0.3, pale)
	_wall(-20.6, -16.6, 0.0, 0.6, pale)
	_wall(-20.6, -16.6, 3.6, UP - 0.3, pale)
	for x in [-20.6, -18.6, -16.6]:
		_box(Vector3(0.12, 3.0, 0.2), Vector3(x, 2.1, -4.15), CREAM)
	# บ้านของเล่น
	_slot()
	var h := Node3D.new()
	h.position = Vector3(-18.6, 0, -1.6)
	add_child(h)
	var green := Color(0.58, 0.76, 0.46)
	_box(Vector3(2.6, 0.12, 1.9), Vector3(0, 0.06, 0), WOOD, h)
	_box(Vector3(2.3, 1.5, 1.5), Vector3(0, 0.87, 0), green, h)
	var roof := PrismMesh.new()
	roof.size = Vector3(2.7, 0.8, 1.9)
	_mesh(roof, Vector3(0, 2.02, 0), Color(0.16, 0.15, 0.17), h)
	_box(Vector3(0.18, 0.5, 0.18), Vector3(0.6, 2.35, 0), DOT, h)
	_box(Vector3(0.32, 0.6, 0.04), Vector3(0.3, 0.42, 0.76), DOT, h)
	for p in [[-0.75, 0.55], [0.85, 0.55], [-0.75, 1.25], [0.0, 1.25], [0.8, 1.25]]:
		_box(Vector3(0.36, 0.44, 0.04), Vector3(p[0], p[1], 0.76), CREAM, h)
		var win := _box(Vector3(0.28, 0.36, 0.05), Vector3(p[0], p[1], 0.765), Color(0.98, 0.84, 0.50), h)
		(win.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fit("toy_house", Vector3(2.7, 2.5, 1.9), Vector3(-18.6, 0, -1.6))

# ---------- ข้างนอก ----------

func _outside() -> void:
	var g := PlaneMesh.new()
	g.size = Vector2(220, 150)
	_mesh(g, Vector3(0, -0.15, -79.6), GRASS)
	_box(Vector3(1.9, 0.04, 36.0), Vector3(0, -0.13, -23), Color(0.52, 0.48, 0.34))
	_box(Vector3(12.0, 0.04, 1.5), Vector3(-6.6, -0.128, -13.6), Color(0.52, 0.48, 0.34))
	_box(Vector3(13.0, 0.04, 1.5), Vector3(6.6, -0.128, -14.8), Color(0.52, 0.48, 0.34))
	_slot()
	_box(Vector3(1.5, 0.3, 1.0), Vector3(-3.3, 0.0, -10.4), WOOD)
	for i in 6:
		var p := Vector3(-3.8 + (i % 3) * 0.5, 0.4, -10.65 + (i / 3) * 0.5)
		_cyl(0.025, 0.5, p, LEAF)
		_ball(0.13, p + Vector3(0, 0.3, 0), [DOT, CREAM][i % 2])
	_fit("flowers", Vector3(1.5, 0.95, 1.0), Vector3(-3.3, -0.15, -10.4))
	_slot()
	_cyl(0.07, 1.1, Vector3(2.2, 0.42, -19.4), WOOD)
	_box(Vector3(0.5, 0.44, 0.7), Vector3(2.2, 1.15, -19.4), DOT)
	_fit("mailbox", Vector3(0.5, 1.5, 0.7), Vector3(2.2, -0.13, -19.4), -25)
	# บ้านอีกหลัง หน้าตาเหมือนบ้านของเธอ
	_slot()
	var h := Node3D.new()
	h.position = Vector3(0, -0.15, -45)
	add_child(h)
	_box(Vector3(8.0, 8.4, 4.4), Vector3(0, 4.2, 0), Color(0.86, 0.76, 0.58), h)
	var roof := PrismMesh.new()
	roof.size = Vector3(8.8, 1.7, 5.0)
	_mesh(roof, Vector3(0, 9.2, 0), Color(0.32, 0.31, 0.35), h)
	_box(Vector3(1.4, 2.6, 0.1), Vector3(0, 1.3, 2.22), CREAM, h)
	_box(Vector3(1.0, 2.3, 0.12), Vector3(0, 1.15, 2.24), DOT, h)
	for r in 3:
		for x in [-2.5, 0.0, 2.5]:
			if r > 0 or x != 0.0:
				_box(Vector3(1.05, 1.35, 0.1), Vector3(x, 1.7 + r * 2.5, 2.22), CREAM, h)
				_box(Vector3(0.85, 1.15, 0.12), Vector3(x, 1.7 + r * 2.5, 2.23), Color(0.22, 0.24, 0.28), h)
	_fit("house", Vector3(8.8, 10.0, 5.0), Vector3(0, -0.15, -45))
	for d in [[-9.5, -49.0, 8.0], [8.0, -52.0, 9.0], [13.5, -47.0, 7.0], [-15.0, -53.0, 10.0], [-7.0, -30.0, 6.0], [8.5, -29.0, 5.5]]:
		_cyl(0.2, 1.6, Vector3(d[0], 0.6, d[1]), WOOD)
		_ball(1.5, Vector3(d[0], d[2] * 0.55 + 0.4, d[1]), HEDGE).scale = Vector3(0.95, d[2] / 3.0, 0.95)
	for d in [[-46.0, -88.0, 18.0], [4.0, -98.0, 13.0], [48.0, -90.0, 22.0]]:
		_cyl(27.0, d[2], Vector3(d[0], d[2] * 0.5 - 1.0, d[1]), Color(0.34, 0.45, 0.33), self, 0.5)

func _multi(m: Mesh, mat: Material, xf: Array, shadow := true) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	if not shadow:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _pond() -> void:
	var w := _cyl(POND_R + 0.4, 0.06, Vector3(POND.x, -0.13, POND.y), Color(0.12, 0.20, 0.22))
	(w.material_override as StandardMaterial3D).roughness = 0.15
	for k in 5:
		_box(Vector3(0.5, 0.08, 1.3), Vector3(-13.9 - k * 0.56, 0.0, -16), Color(0.52, 0.40, 0.28))
	_lotus = [_mat(LEAF), _mat(DOT)]
	var pad := CylinderMesh.new()
	pad.top_radius = 0.55
	pad.bottom_radius = 0.4
	pad.height = 0.06
	var stem := CylinderMesh.new()
	stem.top_radius = 0.03
	stem.bottom_radius = 0.03
	stem.height = 1.0
	var bud := SphereMesh.new()
	bud.radius = 0.17
	bud.height = 0.44
	var pads: Array = []
	var stems: Array = []
	var buds: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 170:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * POND_R
		var p := POND + Vector2(cos(a), sin(a)) * r
		# เว้นที่ให้สะพานและห่วงยาง
		if (p.x > -16.9 and absf(p.y + 16.0) < 1.0) or p.distance_to(Vector2(-18.9, -15.2)) < 1.5 or (p.y > -15.2 and absf(p.x + 18.9) < 1.0):
			continue
		var tall := rng.randf_range(0.0, 0.75) if p.y < -15.4 else rng.randf_range(0.0, 0.22)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), a, rng.randf_range(-0.3, 0.3))).scaled(Vector3.ONE * rng.randf_range(0.7, 1.4))
		pads.append(Transform3D(b, Vector3(p.x, -0.06 + tall, p.y)))
		if tall > 0.15:
			stems.append(Transform3D(Basis.from_scale(Vector3(1, tall, 1)), Vector3(p.x, -0.1 + tall * 0.5, p.y)))
		if i % 6 == 0:
			buds.append(Transform3D(Basis(), Vector3(p.x + 0.35, 0.25 + tall, p.y)))
			stems.append(Transform3D(Basis.from_scale(Vector3(1, tall + 0.3, 1)), Vector3(p.x + 0.35, tall * 0.5, p.y)))
	_multi(pad, _lotus[0], pads)
	_multi(stem, _mat(LEAF), stems, false)
	_multi(bud, _lotus[1], buds)
	var t := TorusMesh.new()
	t.inner_radius = 0.42
	t.outer_radius = 0.72
	_ring = _mesh(t, Vector3(-17.5, 0.05, -14.9), DOT)

## ห่วงยางมาอยู่รอบตัวเธอตอนลงน้ำ
func ring_on(on: bool) -> void:
	_ring.position = Vector3(-18.9, 0.12, -15.2) if on else Vector3(-17.5, 0.05, -14.9)

func _maze_mesh() -> void:
	var flat: Array = []
	var side: Array = []
	for c in COLS:
		for r in ROWS + 1:
			if r == ROWS and c == EXIT_C:
				continue
			if r > 0 and r < ROWS and _links.has([Vector2i(c, r - 1), Vector2i(c, r)]):
				continue
			flat.append(Transform3D(Basis(), Vector3(MAZE0.x + (c + 0.5) * CELL, 0.6, MAZE0.y - r * CELL)))
	for r in ROWS:
		for c in COLS + 1:
			if c == 0 and r == 2:
				continue
			if c > 0 and c < COLS and _links.has([Vector2i(c - 1, r), Vector2i(c, r)]):
				continue
			side.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(MAZE0.x + c * CELL, 0.6, MAZE0.y - (r + 0.5) * CELL)))
	var b := BoxMesh.new()
	b.size = Vector3(CELL + 0.5, 1.5, 0.5)
	_multi(b, _mat(HEDGE), flat + side)
	_box(Vector3(COLS * CELL, 0.04, ROWS * CELL), Vector3(MAZE0.x + COLS * CELL / 2, -0.12, MAZE0.y - ROWS * CELL / 2), Color(0.34, 0.27, 0.20))
	# อีกายืนบอกทาง
	for p in [Vector2i(3, 2), Vector2i(5, 4)]:
		var q := _cell(p.x, p.y)
		_crow(Vector3(q.x + 0.6, 0, q.y - 0.5), 0)

func _greenhouse() -> void:
	var gx := 28.6
	_box(Vector3(12.4, 0.1, 9.4), Vector3(gx, -0.08, -28.6), Color(0.45, 0.50, 0.20))
	var green := Color(0.36, 0.52, 0.20)
	var k := 0
	for side in [[Vector3(gx, 3.4, -33.2), 0.0, 26], [Vector3(gx - 6.1, 3.4, -28.8), 90.0, 18], [Vector3(gx + 6.1, 3.4, -28.8), 90.0, 18]]:
		var xf: Array = []
		var n: int = side[2]
		for i in n:
			var o := (i - (n - 1) / 2.0) * 0.47
			# ม่านกลางแยกออกให้แสงส่องลงมา
			if side[1] == 0.0:
				o += signf(o) * 0.35
			var p: Vector3 = side[0] + (Vector3(o, 0, 0.12 if i % 2 else 0.0) if side[1] == 0.0 else Vector3(0.12 if i % 2 else 0.0, 0, o))
			xf.append(Transform3D(Basis(), p))
		var c := CylinderMesh.new()
		c.top_radius = 0.2
		c.bottom_radius = 0.3
		c.height = 7.0
		var m := _mat(green)
		m.emission_enabled = true
		m.emission = Color(0.40, 0.48, 0.10)
		m.emission_energy_multiplier = 0.35
		_multi(c, m, xf)
		k += 1
	var glow := _box(Vector3(1.1, 7.0, 0.05), Vector3(gx, 3.4, -33.3), Color(1.0, 0.95, 0.55))
	(glow.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_omni(Vector3(gx, 3.0, -30.4), 8.0, Color(1.0, 0.92, 0.50)).light_energy = 1.6
	var ch := load_fit("wood_chair", 1.14)
	if ch:
		add_child(ch)
		ch.position = Vector3(gx, 0, -28.8)
	else:
		_box(Vector3(0.7, 0.08, 0.7), Vector3(gx, 0.34, -28.85), WOOD)
		_box(Vector3(0.7, 0.8, 0.08), Vector3(gx, 0.74, -29.17), WOOD)
		for x in [-0.3, 0.3]:
			for z in [-28.55, -29.15]:
				_box(Vector3(0.08, 0.32, 0.08), Vector3(gx + x, 0.16, z), WOOD)
	for p in [Vector3(24.0, 0, -31.8), Vector3(25.2, 0, -32.2), Vector3(32.2, 0, -32.0), Vector3(33.4, 0, -31.2), Vector3(23.6, 0, -30.4)]:
		_cyl(0.22, 0.4, p + Vector3(0, 0.2, 0), Color(0.70, 0.44, 0.28), self, 0.28)
		_ball(0.4, p + Vector3(0, 0.8, 0), LEAF)
	for i in 4:
		_crow(Vector3(24.8 + i * 2.3, 0, -26.4 - (i % 2) * 2.2), 1)
	for i in 3:
		_crow(Vector3(gx, 3.6 + i * 0.7, -28.8), 2)

## kind: 0 ยืน, 1 เดิน, 2 บิน
func _crow(p: Vector3, kind: int) -> void:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	var real := load_fit("crow", 0.42)
	var black := Color(0.06, 0.06, 0.08)
	var wings: Array = []
	if real:
		n.add_child(real)
	else:
		_ball(0.15, Vector3(0, 0.24, 0), black, n).scale = Vector3(0.85, 0.85, 1.5)
		_ball(0.09, Vector3(0, 0.38, 0.17), black, n)
		_cyl(0.03, 0.12, Vector3(0, 0.37, 0.29), Color(0.3, 0.28, 0.25), n, 0.0).rotation_degrees.x = 90
		for x in [-0.05, 0.05]:
			_box(Vector3(0.02, 0.14, 0.02), Vector3(x, 0.06, 0), black, n)
	if kind == 2:
		for sx in [-1.0, 1.0]:
			var w := Node3D.new()
			w.position = Vector3(sx * 0.1, 0.27, 0)
			n.add_child(w)
			_box(Vector3(0.46, 0.02, 0.22), Vector3(sx * 0.23, 0, 0), black, w)
			wings.append(w)
	_crows.append({"n": n, "home": p, "kind": kind, "wings": wings, "ph": _crows.size() * 1.7})

func _process(delta: float) -> void:
	_t += delta
	for c: Dictionary in _crows:
		var n: Node3D = c.n
		var t: float = _t + c.ph
		if c.kind == 0:
			n.rotation.y = 0.6 * roundf(sin(t * 0.7))
		elif c.kind == 1:
			var q: Vector3 = c.home + Vector3(sin(t * 0.35) * 0.9, 0, cos(t * 0.27) * 0.7)
			var hop := maxf(0.0, sin(t * 5.0)) * 0.07
			n.rotation.y = atan2(cos(t * 0.35), -sin(t * 0.27))
			n.position = q + Vector3(0, hop, 0)
		else:
			var r := 2.6 + sin(t * 0.3) * 0.6
			var a := t * 0.7
			n.position = c.home + Vector3(cos(a) * r, sin(t * 1.3) * 0.3, sin(a) * r * 0.7)
			n.rotation.y = -a
			for i in 2:
				(c.wings[i] as Node3D).rotation.z = sin(t * 9.0) * 0.7 * (1.0 if i else -1.0)

# ---------- ข้างในบ้านของเล่น ----------

const PEEK := Vector3(0, -60, 0)

func _peek_room() -> void:
	_peek.position = PEEK
	add_child(_peek)
	var plank := Color(0.66, 0.64, 0.58)
	_box(Vector3(5.0, 0.1, 4.0), Vector3(0, -0.05, 0), Color(0.62, 0.42, 0.26), _peek)
	_box(Vector3(5.0, 0.1, 4.0), Vector3(0, 3.0, 0), plank, _peek)
	for x in [-2.5, 2.5]:
		_box(Vector3(0.1, 3.0, 4.0), Vector3(x, 1.5, 0), plank, _peek)
	for w in [[-2.1, 0.8], [-0.82, 0.55], [0.82, 0.55], [2.1, 0.8]]:
		_box(Vector3(w[1], 3.0, 0.1), Vector3(w[0], 1.5, -2.0), plank, _peek)
	for x in [-1.42, 0.0, 1.42]:
		_box(Vector3(1.1, 0.9, 0.1), Vector3(x, 0.45, -2.0), plank, _peek)
		_box(Vector3(1.1, 0.7, 0.1), Vector3(x, 2.65, -2.0), plank, _peek)
		var g := _box(Vector3(1.1, 1.5, 0.02), Vector3(x, 1.6, -2.1), Color(0.95, 0.96, 0.90), _peek)
		(g.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.4, 1.0)
	l.omni_range = 7.0
	l.light_energy = 1.2
	l.light_color = Color(1.0, 0.92, 0.78)
	_peek.add_child(l)
	# วันที่ 1 เตียงเล็ก / วันที่ 2 เก้าอี้สองตัว / วันที่ 3 เธอหันมา
	for d in 3:
		var n := Node3D.new()
		n.set_meta("day", d + 1)
		_peek.add_child(n)
		var doll: Node3D = (load("res://models/meiti.glb") as PackedScene).instantiate()
		doll.scale = Vector3.ONE * 0.7
		n.add_child(doll)
		var ap: AnimationPlayer = doll.find_child("AnimationPlayer", true, false)
		ap.play("Sit" if d == 1 else "Idle")
		ap.advance(2.0)
		ap.pause()
		if d == 0:
			_box(Vector3(1.6, 0.4, 0.9), Vector3(-1.4, 0.2, -1.0), CREAM, n)
			doll.position = Vector3(0.7, 0, -0.9)
			doll.rotation_degrees.y = 180
		elif d == 1:
			for x in [-0.9, 0.9]:
				_box(Vector3(0.55, 0.3, 0.55), Vector3(x, 0.15, -0.6), WOOD, n)
				_box(Vector3(0.08, 0.95, 0.55), Vector3(x * 1.35, 0.47, -0.6), WOOD, n)
			doll.position = Vector3(-0.62, 0, -0.6)
			doll.rotation_degrees.y = 90
		else:
			doll.position = Vector3(0, 0, 0.9)

# ---------- เห็นผ่านเลนส์เท่านั้น ----------

func _lens_only() -> void:
	var marks: Array = []
	for sx in [-1, 1]:
		for k in 7:
			marks.append(_box(Vector3(0.035, 0.11, 0.035), Vector3(10.2 + sx * 0.5, 0.12 + k * 0.21, -1.28), GLOW))
	for k in 5:
		marks.append(_box(Vector3(0.11, 0.035, 0.035), Vector3(9.8 + k * 0.2, 1.5, -1.28), GLOW))
	for s in [["ที่ของฉัน", Vector3(10.2, 1.75, -1.28), 0.0045], ["ซ่อมแล้ว", Vector3(-15.3, UP + 2.2, -2.0), 0.0055],
			["ใส่น้ำตรงนี้", Vector3(-20, 1.2, -13.4), 0.012], ["ทางนี้", Vector3(26.2, 2.2, -21.6), 0.012],
			["ห้ามตก", Vector3(-9.0, 4.6, -1.6), 0.007], ["วาดใหม่พรุ่งนี้", Vector3(0, 5.0, -42.3), 0.016]]:
		marks.append(_scribble(s[0], s[1], s[2]))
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
