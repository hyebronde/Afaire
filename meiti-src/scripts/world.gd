class_name World
extends Node3D
## โลกของเหม่ยตี้ เป็นบ้านตุ๊กตาผ่าซีก กล้องมองไปทาง -z เสมอ
## ชั้นล่าง: ห้องเปล่า | โถงม่าน | มุมจิบชา   ชั้นบน: ห้องนอน
## ข้างนอก: ซ้าย = บ่อบัว, ขวา = เขาวงกต แล้วถึงเรือนกระจก, ตรงไป = บ้านอีกหลัง

const LENS_LAYER := 2
const UP := 4.6                       ## ความสูงพื้นชั้นบน
var S0 := Vector2(-5.9, 1.2)        ## โค้งบันได: ล่าง กลาง บน
const S1 := Vector2(-6.6, -2.7)
var S2 := Vector2(-12.6, -2.2)
var STAIR_LEN := 9.2
const STAIR_AT := Vector3(-7.25, 0, 2.1)  ## บันไดจริง: จุดวางและอัตราย่อขยาย
const STAIR_K := Vector3(1.0, 1.0624, 0.78)
const POND := Vector2(-20, -16)
const POND_R := 6.0
const POND_K := 1.5                   ## ขยายโมเดลบ่อจริง
const POND_E := Vector2(5.9, 4.4)     ## ขอบบ่อจริงเป็นวงรี
const POND_Y := -0.44                 ## ระดับน้ำของบ่อจริง
const CELL := 2.4                     ## เขาวงกต
const COLS := 8
const ROWS := 6
const MAZE0 := Vector2(13.0, -8.8)
const EXIT_C := 6
const MAZE_C := Vector2(43.5, -14.8)   ## ศูนย์กลางเขาวงกตจริง (น้ำพุ)
const MAZE_R := 27.3
const HEDGE_K := 0.6                   ## กดพุ่มไม้ให้สูงเท่าเธอ กล้องจะได้เห็นทาง

## at = จุดยืน, focus = ตำแหน่งวัตถุ, sit = ตำแหน่งนั่ง
var spots := {
	"bed": {"at": Vector3(-20.5, UP, -0.9), "focus": Vector3(-22.4, UP + 1.1, -1.6), "rect": Rect2(-24.2, -3.8, 3.0, 3.6)},
	"curtain": {"at": Vector3(0, 0, -2.6), "focus": Vector3(0, 1.9, -3.6)},
	"letter": {"at": Vector3(2.3, 0, -2.2), "focus": Vector3(2.7, 0.1, -2.8)},
	"chair1": {"at": Vector3(12.8, 0, 0.6), "focus": Vector3(13.4, 1.2, -0.7), "sit": Vector3(12.9, 0.187, -0.7), "dir": Vector2(-1, 0), "rect": Rect2(12.7, -1.4, 1.5, 1.3)},
	"chair2": {"at": Vector3(10.1, 0, 0.1), "focus": Vector3(9.7, 1.1, -1.3), "sit": Vector3(10.3, 0.187, -1.3), "dir": Vector2(1, 0), "rect": Rect2(9.05, -1.95, 1.3, 1.3)},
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

var extra_spots := {}                 ## จุดของเหตุการณ์ประจำวัน main.gd ใส่ให้ก่อนสร้างโลก

const ZONE_NAMES := {"bedroom": "ห้องนอน", "hall": "โถงม่าน", "stairs": "บันไดวน", "empty": "ห้องเปล่า", "tea": "มุมจิบชา",
	"annex": "ห้องปลาแก้ว", "lawn": "สนามหญ้า", "pond": "บ่อดอกบัว", "maze": "เขาวงกต", "green": "เรือนกระจก", "far": "บ้านอีกหลัง"}

var letter_mesh: MeshInstance3D
var camera_mesh: Node3D
var cup2: Node3D
var chair2_mat: StandardMaterial3D
var chair_glow := OmniLight3D.new()
var chair_mark := Vector3(9.7, 1.1, -1.3)
var sun: DirectionalLight3D
var lamp: OmniLight3D
var tea_lamp: OmniLight3D
var _lamp_mat: StandardMaterial3D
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
var _up_blocks: Array[Rect2] = [Rect2(-24.2, -3.8, 3.0, 3.6), Rect2(-18.1, -3.9, 4.3, 2.75)]
var _links := {}                      ## ทางเชื่อมในเขาวงกต
var _xmas := Node3D.new()
var _blossom: Array[MultiMeshInstance3D] = []
var _dead: Array[Node3D] = []         ## ต้นแห้งนอกหน้าต่างตอนกลางวัน
var _sakura: Array[Node3D] = []       ## ต้นเดียวกันตอนกลางคืน
var _petals: CPUParticles3D
var _floor_dots: StandardMaterial3D
var _lotus: Array[StandardMaterial3D] = []
var _crows: Array = []
var _drapes: Array[MeshInstance3D] = []
var _amber: Array[StandardMaterial3D] = []
var _flag: Array = []
var _fly := 2.6                      ## รัศมีบินของอีกา
var _green_real := false
var _maze_real := false
var _stairs_real := false
var _stair_path: Array[Vector3] = []
var _tea_real := false
var _water: StandardMaterial3D
var _candle: OmniLight3D
var GREEN_AT := Vector3(28.6, 0, -29.64)
var _fog_in := 0.0                    ## 1 = อยู่ในเขาวงกต หมอกหนาขึ้น
var maze_fog := false
var _pond_real := false
var _tint: Array[ShaderMaterial] = []
var _green_area := Rect2(22.8, -32.6, 11.6, 8.4)
var _green_block := Rect2(27.9, -29.3, 1.4, 0.9)
var _peek := Node3D.new()
var dusk := false                     ## มีชุดฉากพลบค่ำ (dusk_garden.glb) หรือไม่
var _fish: Array = []
var _glows: Array = []                ## [วัสดุ, ความแรงเดิม, ตัวคูณตอนกลางคืน]
var _lantern: OmniLight3D
var lamps: Array = []                 ## โคมแต่ละใบ: [ชิ้น, วัสดุกระดาษ, ความเรือง, สี]
var now_t := 0.0
var green_node: Node3D
var green_back: Array = []
var green_light: Array = []
var MAZE_C3 := Vector3(43.5, 0, -14.8)
var crows_stare := false
var crows_gone := false
var crows_up := 0.0
var _twin: Node3D
var _toy_glow: Array = []             ## [วัสดุ, ความเรือง]
var _toy_inside: MeshInstance3D
var no_chair := false
var quiet := false                    ## วันที่ 7: ต้นคริสต์มาสกับตะเกียงไม่ติด
var annex_light: OmniLight3D
var _ring: MeshInstance3D
var _t := 0.0

const CREAM := Color(0.93, 0.89, 0.79)
const DOT := Color(0.80, 0.25, 0.19)
const WOOD := Color(0.42, 0.28, 0.20)
const LEATHER := Color(0.36, 0.21, 0.17)
## สีจากโมเดล open-room ของห้องนอน
const SAGE := Color(0.63, 0.69, 0.66)
const SAGE_TOP := Color(0.78, 0.81, 0.785)
const WARM_GRAY := Color(0.50, 0.50, 0.485)
const LEAF := Color(0.48, 0.62, 0.30)
const GRASS := Color(0.30, 0.43, 0.19)
const HEDGE := Color(0.20, 0.31, 0.17)
const CARPET := Color(0.56, 0.38, 0.47)
const GLOW := Color(1.0, 0.86, 0.52)

func _ready() -> void:
	dusk = ResourceLoader.exists("res://models/set/dusk_garden.glb")
	spots.merge(extra_spots)
	_maze_real = ResourceLoader.exists("res://models/set/maze.glb")
	_fit_stairs()
	_fit_tea()
	if _maze_real:
		GREEN_AT = Vector3(44.14, 0, -47.8) if dusk else Vector3(MAZE_C.x, 0, -48.44)
	_fit_greenhouse_paths()
	_fit_pond_paths()
	_make_maze()
	_make_areas()
	_make_nav()
	_light()
	_shell()
	_hall()
	_stairs()
	_bedroom()
	_tea_room()
	_chaise()
	_empty_room()
	_outside()
	_pond()
	_maze_mesh()
	_greenhouse()
	_peek_room()
	if dusk:
		_annex()
	_lens_only()
	add_child(chair_glow)
	chair_glow.position = Vector3(10.2, 1.2, -0.9)
	chair_glow.omni_range = 1.8
	chair_glow.light_color = GLOW
	chair_glow.light_energy = 0.0
	marker = _ball(0.1, Vector3.ZERO, GLOW)
	(marker.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_skin_all()
	if dusk:
		_apply_palette()
	set_curtain(0.0)
	set_time(0.0)
	set_day(1)

# ---------- การเดิน ----------

## แนวเดินกลางบันไดจริง: โค้งวงกลมขึ้นไป แล้วเดินชานพักราบถึงห้องนอน
func _fit_stairs() -> void:
	_stairs_real = ResourceLoader.exists("res://models/set/stairs.glb")
	if not _stairs_real:
		return
	for k in 33:
		var a := lerpf(deg_to_rad(143.0), deg_to_rad(270.0), k / 32.0)
		# ในโมเดล (ก่อนกลับซ้ายขวา) โค้งมีศูนย์กลางที่ x 1.15, z -2.09 รัศมี 3.52
		var mx := 1.15 + cos(a) * 3.52
		var mz := -2.09 - sin(a) * -3.52
		_stair_path.append(STAIR_AT + Vector3(-mx, 0, mz * STAIR_K.z) + Vector3(0, UP * k / 32.0, 0))
	_stair_path.append(Vector3(-12.55, UP, _stair_path[-1].z))
	STAIR_LEN = 0.0
	for k in _stair_path.size() - 1:
		STAIR_LEN += _stair_path[k].distance_to(_stair_path[k + 1])
	S0 = Vector2(_stair_path[0].x, _stair_path[0].z)
	S2 = Vector2(-12.55, _stair_path[-1].z)
	spots["radio"] = {"at": Vector3(-4.5, 0, 3.0), "focus": Vector3(-4.2, 0.5, 1.95), "sit": Vector3(S0.x - 0.02, 0.02, S0.y + 0.10), "dir": Vector2(-0.15, 1)}

func stair_pos(s: float) -> Vector3:
	if _stairs_real:
		var want := clampf(s, 0.0, 1.0) * STAIR_LEN
		for k in _stair_path.size() - 1:
			var seg := _stair_path[k].distance_to(_stair_path[k + 1])
			if want <= seg:
				return _stair_path[k].lerp(_stair_path[k + 1], want / seg)
			want -= seg
		return _stair_path[-1]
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
		Rect2(27.9, -25.0, 1.4, 3.6), _green_area,
	]
	if dusk:
		# สวนใช้แผนที่จากโมเดล เหลือเฉพาะในบ้าน อุโมงค์ ห้องปลาแก้ว และเรือนกระจก
		_areas.resize(6)
		_areas.append_array([Rect2(-27.6, 0.05, 4.2, 1.8), Rect2(-32.1, -1.4, 5.0, 4.7), _green_area])
	elif _maze_real:
		_areas.append(Rect2(9.8, -16.0, 8.4, 2.4))
		_areas.append(Rect2(GREEN_AT.x - 0.9, GREEN_AT.z + 4.8, 1.8, 2.2))
	for c in COLS:
		for r in ROWS:
			var p := _cell(c, r)
			_maze_rects.append(_between(p, p, 0.82))
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				if _links.has([Vector2i(c, r), Vector2i(c, r) + d]):
					_maze_rects.append(_between(p, _cell(c + d.x, r + d.y), 0.82))
	_blocks = [
		(Rect2(10.7, -1.5, 1.8, 1.0) if ResourceLoader.exists("res://models/set/tea_set.glb") else Rect2(11.1, -1.5, 1.0, 1.0)), Rect2(12.7, -1.4, 1.5, 1.3), Rect2(9.05, -1.95, 1.3, 1.3),
		Rect2(-20.1, -2.9, 3.0, 2.5), Rect2(-4.3, -11.0, 2.0, 1.2), Rect2(1.9, -19.7, 0.6, 0.6),
		_green_block, (Rect2(-4.5, 1.65, 0.6, 0.6) if _stairs_real else Rect2(-5.0, 0.5, 0.8, 0.8)), Rect2(-28.9, -24.8, 1.8, 1.6),
	]
	if dusk:
		_blocks.remove_at(8)
		_blocks.remove_at(4)
	for k in 7:
		var q := stair_pos((0.17 + k * 0.035) if _stairs_real else (0.24 + k * 0.125))
		_blocks.append(Rect2(q.x - 0.75, q.z - 0.75, 1.5, 1.5) if _stairs_real else Rect2(q.x - 0.85, q.z - 0.85, 1.7, 1.7))

func _ok(p: Vector2, upstairs: bool) -> bool:
	if upstairs:
		if not _up_area.has_point(p):
			return false
		for b in _up_blocks:
			if b.has_point(p):
				return false
		return true
	for b in _blocks:
		if b.has_point(p) and not (no_chair and is_equal_approx(b.position.x, 9.05)):
			return false
	# ในบ่อเดินได้เฉพาะสะพานไม้
	if dusk:
		if p.y < -5.0 and GardenMap.free_at(p):
			return true
	elif _pond_real:
		if _in_water(p):
			return false
	elif p.distance_to(POND) < POND_R and not (p.x > -16.4 and absf(p.y + 16.0) < 0.6):
		return false
	if absf(p.x) < 1.05 and p.y > -5.6 and p.y < -2.8 and curtain_open > 0.5:
		return true
	for a in _areas:
		if a.has_point(p):
			return true
	if _maze_real:
		return _in_maze(p)
	if p.x > MAZE0.x - 0.6:
		for a in _maze_rects:
			if a.has_point(p):
				return true
	return false

## ใส่ลายพื้นและกำแพงตามสีของผิว: [ชื่อลาย, เมตรต่อหนึ่งผืน, ความนูน]
## ใช้พิกัดโลก ลายจึงต่อเนื่องข้ามกล่องและไม่ยืดตามขนาด
func _skin_all() -> void:
	var path := Color(0.52, 0.48, 0.34)
	var skins := {
		GRASS: ["grass", 3.7, 0.7], path: ["gravel", 1.7, 0.9],
		Color(0.80, 0.76, 0.66): ["plaster", 3.4, 0.6], SAGE: ["plaster", 3.4, 0.6], SAGE_TOP: ["plaster", 4.2, 0.5],
		Color(0.55, 0.67, 0.755): ["plaster", 3.4, 0.6], Color(0.715, 0.635, 0.527): ["plaster", 3.0, 0.7],
		Color(0.35, 0.22, 0.34): ["plaster", 3.0, 0.6], Color(0.72, 0.71, 0.66): ["wallpaper", 1.9, 0.5],
		WARM_GRAY: ["boards", 1.5, 0.8], Color(0.40, 0.46, 0.22): ["carpet", 1.1, 0.9], Color(0.42, 0.45, 0.25): ["carpet", 1.1, 0.9],
		Color(0.62, 0.74, 0.84): ["snow", 5.0, 0.6],
	}
	for n in get_children() + _xmas.get_children():
		if n is MeshInstance3D and n.material_override is StandardMaterial3D:
			var m := n.material_override as StandardMaterial3D
			for c: Color in skins:
				if m.albedo_texture == null and m.albedo_color.is_equal_approx(c):
					_skin(m, skins[c][0], skins[c][1], skins[c][2])
					break

func _skin(m: StandardMaterial3D, kind: String, metres: float, bump: float) -> void:
	m.albedo_texture = load("res://textures/%s.jpg" % kind)
	m.normal_enabled = true
	m.normal_texture = load("res://textures/%s_n.png" % kind)
	m.normal_scale = bump
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 8.0
	m.uv1_scale = Vector3.ONE / metres
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# ชดเชยความมืดที่ลายคูณลงไป
	m.albedo_color = (m.albedo_color * {"grass": 1.22, "gravel": 1.25, "carpet": 1.22, "boards": 1.14}.get(kind, 1.10)).clamp()

## โมเดลเขาวงกตหมุน -90 องศา: ประตูหันมาทางบ้าน ทางออกไปเรือนกระจกอยู่ด้านไกล
func _in_maze(p: Vector2) -> bool:
	return MazeMap.free_at(p.y - MAZE_C.y, MAZE_C.x - p.x)

## จุดบนเขาวงกตจากพิกัดในโมเดล
func maze_at(mx: float, mz: float) -> Vector3:
	return Vector3(MAZE_C.x - mz, 0, MAZE_C.y + mx)

## ขยับ d (x, z) แล้วคืนตำแหน่งใหม่ ไถลตามขอบได้ และขึ้นลงบันไดได้
func walk(pos: Vector3, d: Vector2) -> Vector3:
	if stair_s >= 0.0:
		if _stairs_real:
			# เดินตามแนวโค้งจริง กดทิศไหนก็ขึ้นหรือลงตามทิศนั้น
			var here := stair_pos(stair_s)
			var tan := stair_pos(stair_s + 0.03) - here if stair_s < 0.97 else here - stair_pos(stair_s - 0.03)
			var along := d.dot(Vector2(tan.x, tan.z).normalized())
			if absf(along) < d.length() * 0.2:
				along = d.length() * (1.0 if -d.x - d.y > 0.0 else -1.0)
			return climb(signf(along) * d.length())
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

## ระยะถึงจุดที่กดใช้ ของที่มี rect เข้าจากด้านไหนก็ได้
func reach(id: String, p: Vector3) -> float:
	var d := p.distance_to(spots[id].at)
	if spots[id].has("rect") and absf(p.y - spots[id].at.y) < 1.0:
		var q: Rect2 = spots[id].rect
		var c := Vector2(clampf(p.x, q.position.x, q.end.x), clampf(p.z, q.position.y, q.end.y))
		d = minf(d, c.distance_to(Vector2(p.x, p.z)) + 0.35)
	return d

func zone(p: Vector3) -> String:
	if stair_s >= 0.0:
		return "stairs"
	if p.y > 1.0:
		return "bedroom"
	if _maze_real and Vector2(p.x, p.z).distance_to(MAZE_C) < MAZE_R:
		return "maze"
	if p.z > -4.4:
		if dusk and p.x < -24.75:
			return "annex"
		return "empty" if p.x < -12.7 else ("tea" if p.x > 6.7 else "hall")
	if dusk:
		if p.x > 37.4 and p.z < -43.6:
			return "green"
		if p.x < -15.0:
			return "pond"
		return "far" if p.z < -30.0 and p.x < 13.0 else "lawn"
	if _maze_real:
		if p.z < GREEN_AT.z + 6.0 and p.x > 30.0:
			return "green"
	elif p.z < -23.4 and p.x > 20.0:
		return "green"
	elif p.x > 12.6:
		return "maze"
	if Vector2(p.x, p.z).distance_to(POND) < 9.0:
		return "pond"
	if p.z < -30.0:
		return "far"
	return "lawn"

## พื้นจริงสูงต่ำจากศูนย์เท่าไร ใช้ขยับตัวเธอให้เท้าแตะพื้น
func floor_at(p: Vector3) -> float:
	if not dusk or stair_s >= 0.0 or p.y > 1.0:
		return 0.0
	if p.z > -4.6:
		return 0.22 * smoothstep(-24.6, -26.7, p.x)
	if zone(p) in ["maze", "green"]:
		return 0.0
	return -0.08 if GardenMap.path_at(Vector2(p.x, p.z)) else -0.19

# ---------- เส้นทางของกิจวัตร ----------

func _node(id: int, p: Vector3, to: Array = []) -> void:
	nav.add_point(id, p)
	for t: int in to:
		nav.connect_points(id, t)

func _make_nav() -> void:
	_node(0, Vector3(-16.5, UP, 0.6))
	_node(17, Vector3(-13.45, UP, -0.5), [0])   # อ้อมรากต้นไม้
	_node(1, Vector3(S2.x - 0.75, UP, S2.y), [17])
	_node(2, Vector3(S0.x, 0, S0.y + 0.35), [1])
	if _stairs_real:
		_node(22, Vector3(-4.0, 0, 2.95), [2])
		_node(23, Vector3(-7.4, 0, 2.6), [2])
		_node(3, Vector3(-1.0, 0, 1.6), [22])
	else:
		_node(3, Vector3(-1.0, 0, 1.6), [2])
	_node(4, Vector3(0, 0, -2.2), [3])
	_node(5, Vector3(0, 0, -6.4), [4])
	_node(6, Vector3(0, 0, -11.5), [5])
	_node(7, Vector3(0, 0, -18.5), [6])
	_node(8, Vector3(-12.6, 0, -13.6), [6, 7])
	_node(9, Vector3(10.4, 0, -14.8), [6, 7])
	_node(10, Vector3(-18.6, 0, 1.6), [23 if _stairs_real else 2])
	_node(11, Vector3(11.2, 0, 1.6), [3])
	_node(12, Vector3(0, 0, -39), [7])
	if dusk:
		for i in [6, 7, 8, 12]:
			nav.remove_point(i)
		_node(24, Vector3(-26.0, 0, 0.95), [10])
		_node(25, Vector3(-29.8, 0, 0.95), [24])
		var have := {}
		for r in 49:
			for c in 84:
				var w := Vector3(-45.0 + c, 0, -53.0 + r)
				if not GardenMap.free_at(Vector2(w.x, w.z)):
					continue
				var id := 10000 + r * 84 + c
				_node(id, w)
				have[id] = true
				for o in [-1, -84, -85, -83]:
					if have.has(id + o) and _garden_line(w, nav.get_point_position(id + o)):
						nav.connect_points(id, id + o)
		nav.connect_points(5, _grid(Vector3(0, 0, -7)))
		nav.connect_points(9, _grid(Vector3(10, 0, -15)))
	elif _pond_real:
		# อ้อมรอบบ่อได้ ท่าลงน้ำอยู่ด้านหน้า
		_node(16, Vector3(-12.4, 0, -10.0), [8])
		_node(13, Vector3(-20.0, 0, -9.9), [16])
		_node(18, Vector3(-26.8, 0, -11.0), [13])
		_node(19, Vector3(-27.0, 0, -18.0), [18])
		_node(20, Vector3(-20.0, 0, -21.4), [19])
		_node(21, Vector3(-13.2, 0, -19.6), [20, 8])
	else:
		_node(16, Vector3(-12.8, 0, -16), [8])
		_node(13, Vector3(-15.4, 0, -16), [16])
	_node(14, Vector3(15.0, 0, 1.0), [11])
	if _maze_real:
		_node(15, GREEN_AT + _g(Vector3(0, 0, 3.2)))
		# ตาข่ายจุดเดินทุก 0.8 เมตรบนทางในเขาวงกต
		var ids := {}
		for r in range(-35, 36):
			for c in range(-35, 36):
				var w := maze_at(c * 0.8, r * 0.8)
				if not _in_maze(Vector2(w.x, w.z)):
					continue
				var id := 1000 + (r + 35) * 71 + c + 35
				_node(id, w)
				ids[id] = true
				for o in [-1, -71, -72, -70]:
					if ids.has(id + o) and _maze_line(w, nav.get_point_position(id + o)):
						nav.connect_points(id, id + o)
		nav.connect_points(9, 1000 + (33 + 35) * 71 + 35)
		var way_out := 1000 + 35 * 71 + (-33 + 35)
		if dusk:
			nav.connect_points(15, _grid(Vector3(37, 0, -48)))
			nav.connect_points(way_out, _grid(Vector3(43, 0, -42.6)))
		else:
			nav.connect_points(15, way_out)
		return
	_node(15, Vector3(28.6, 0, -26.6))
	for c in COLS:
		for r in ROWS:
			var p := _cell(c, r)
			_node(100 + r * COLS + c, Vector3(p.x, 0, p.y))
	for k: Array in _links:
		nav.connect_points(100 + k[0].y * COLS + k[0].x, 100 + k[1].y * COLS + k[1].x)
	nav.connect_points(9, 100 + 2 * COLS)
	nav.connect_points(15, 100 + 5 * COLS + EXIT_C)

## จุดตาข่ายของสวนที่ใกล้ที่สุด
func _grid(p: Vector3) -> int:
	var best := -1
	var bd := INF
	for i in nav.get_point_ids():
		if i >= 10000 and nav.get_point_position(i).distance_to(p) < bd:
			bd = nav.get_point_position(i).distance_to(p)
			best = i
	return best

func _garden_line(a: Vector3, b: Vector3) -> bool:
	var n := int(ceil(a.distance_to(b) / 0.12))
	for k in n + 1:
		var q := a.lerp(b, float(k) / maxi(n, 1))
		for o: Vector2 in [Vector2(0.1, 0.1), Vector2(-0.1, 0.1), Vector2(0.1, -0.1), Vector2(-0.1, -0.1)]:
			if not GardenMap.free_at(Vector2(q.x, q.z) + o):
				return false
	return true

func _maze_line(a: Vector3, b: Vector3) -> bool:
	var n := int(ceil(a.distance_to(b) / 0.12))
	for k in n + 1:
		var q := a.lerp(b, float(k) / maxi(n, 1))
		# เผื่อระยะรอบตัว ไม่ให้เส้นทางเฉียดมุมพุ่มจนติด
		for o: Vector2 in [Vector2(0.16, 0.16), Vector2(-0.16, 0.16), Vector2(0.16, -0.16), Vector2(-0.16, -0.16)]:
			if not _in_maze(Vector2(q.x, q.z) + o):
				return false
	return true

## ชั้นบน: เส้นตรงต้องไม่ผ่านเตียงหรือต้นไม้
func _clear(a: Vector3, b: Vector3) -> bool:
	if a.y < 1.0:
		if dusk:
			return a.z > -5.0 or zone(a) == "green" or _garden_line(a, b)
		if _pond_real:
			for k in 21:
				var w := a.lerp(b, k / 20.0)
				if _in_water(Vector2(w.x, w.z)):
					return false
		return true
	for k in 21:
		var q := a.lerp(b, k / 20.0)
		for u in _up_blocks:
			if u.has_point(Vector2(q.x, q.z)):
				return false
	return true

func route(from: Vector3, to: Vector3) -> Array:
	if absf(from.y - to.y) < 0.5 and zone(from) == zone(to) and zone(to) != "maze" and from.distance_to(to) < 7.0 and _clear(from, to):
		return [to]
	var ids := nav.get_id_path(_near(from), _near(to))
	var out: Array = []
	for i in ids:
		out.append(nav.get_point_position(i))
	out.append(to)
	if _maze_real:
		# ดึงเส้นให้ตรง ไม่เดินซิกแซกตามตาข่าย
		var k := 0
		while k + 2 < out.size():
			var both := zone(out[k]) == "maze" and zone(out[k + 2]) == "maze"
			if (both and _maze_line(out[k], out[k + 2])) or (dusk and not both and _garden_line(out[k], out[k + 2])):
				out.remove_at(k + 1)
			else:
				k += 1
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
	now_t = t
	var eve := smoothstep(0.45, 0.82, t)
	var night := smoothstep(0.82, 0.97, t)
	var sky := Color(0.84, 0.87, 0.84).lerp(Color(0.95, 0.70, 0.52), eve).lerp(Color(0.16, 0.12, 0.26), night)
	env.background_color = sky
	env.fog_light_color = sky
	env.ambient_light_color = Color(0.86, 0.88, 0.80).lerp(Color(0.95, 0.76, 0.66), eve).lerp(Color(0.42, 0.56, 0.64), night)
	env.ambient_light_energy = lerpf(0.62, 0.42, t)
	sun.rotation_degrees = Vector3(lerpf(-36, -20, t), 180 + lerpf(-14, 20, t), 0)
	sun.light_color = Color(1, 0.94, 0.80).lerp(Color(1.0, 0.62, 0.36), eve).lerp(Color(0.55, 0.66, 1.0), night)
	sun.light_energy = lerpf(0.88, 0.16, night)
	if dusk:
		# พลบค่ำทั้งวัน: เช้าม่วงฟ้าสว่าง เย็นม่วงกุหลาบ กลางคืนครามเข้ม
		sky = Color(0.42, 0.42, 0.61).lerp(Color(0.48, 0.36, 0.55), eve).lerp(Color(0.13, 0.13, 0.28), night)
		env.background_color = sky
		env.fog_light_color = sky
		env.ambient_light_color = Color(0.86, 0.86, 1.0).lerp(Color(1.0, 0.84, 0.95), eve).lerp(Color(0.56, 0.62, 0.95), night)
		env.ambient_light_energy = lerpf(0.92, 0.62, night)
		sun.light_color = Color(0.92, 0.90, 1.0).lerp(Color(1.0, 0.74, 0.74), eve).lerp(Color(0.55, 0.66, 1.0), night)
		sun.light_energy = lerpf(0.42, 0.2, night)
		for g: Array in _glows:
			(g[0] as StandardMaterial3D).emission_energy_multiplier = g[1] * lerpf(1.0, g[2], night)
	lamp.light_energy = lerpf(0.5, 2.0, night)
	if _lamp_mat:
		_lamp_mat.emission_energy_multiplier = lerpf(0.25, 1.1, night)
	tea_lamp.light_energy = lerpf(0.3, 1.5, night)
	if _water:
		_water.albedo_color = Color(0.22, 0.60, 0.82, 0.80).lerp(Color(0.07, 0.22, 0.46, 0.88), night)
		_water.emission_energy_multiplier = lerpf(0.30, 0.20, night)
	if _candle:
		_candle.light_energy = lerpf(0.25, 1.5, night)
	for m in _cloth:
		m.emission_energy_multiplier = lerpf(0.26, 0.02, night)
	(shaft.material_override as StandardMaterial3D).albedo_color.a = lerpf(0.10, 0.0, night)
	_xmas.visible = night > 0.05 and upstairs and not quiet
	if quiet:
		lamp.light_energy = 0.0
		if _lamp_mat:
			_lamp_mat.emission_energy_multiplier = 0.0
	for am in _amber:                  # หน้าต่างบ้านอีกหลังสว่างขึ้นตอนกลางคืน
		am.emission_energy_multiplier = lerpf(1.5, 2.3, night) if dusk else lerpf(0.35, 0.9, night)
	for k in _sakura.size():           # กลางวันเห็นต้นแห้ง กลางคืนดอกบานเต็มต้น
		_dead[k].visible = night < 0.35
		_sakura[k].visible = night >= 0.35
		_sakura[k].scale = Vector3.ONE * lerpf(0.86, 1.0, smoothstep(0.35, 1.0, night))
	for b in _blossom:                 # กลางวันดอกไม้ร่วง กลางคืนดอกไม้บาน
		b.visible = night > 0.03
		((b.multimesh.mesh as SphereMesh).material as StandardMaterial3D).grow_amount = lerpf(-0.09, 0.0, night)
	_petals.emitting = night < 0.5
	_floor_dots.emission_energy_multiplier = lerpf(0.0, 1.6, night)

## สิ่งที่เปลี่ยนไปในแต่ละวัน
func set_day(d: int) -> void:
	day = d
	var tones := [[Color(0.24, 0.44, 0.30), Color(0.94, 0.62, 0.66)], [Color(0.42, 0.30, 0.52), Color(0.86, 0.62, 0.92)], [Color(0.52, 0.18, 0.18), Color(0.96, 0.42, 0.34)]]
	var pick: Array = tones[(d - 1) % 3]
	if _pond_real:
		# วันแรกสีจริงของโมเดล วันต่อไปย้อมใบกับดอกโดยเก็บลายเส้นไว้
		for i in 2:
			_tint[i].set_shader_parameter("tint", pick[i])
			_tint[i].set_shader_parameter("amount", 0.0 if (d - 1) % 3 == 0 else 0.85)
	else:
		_lotus[0].albedo_color = pick[0]
		_lotus[1].albedo_color = pick[1]
	for c in _peek.get_children():
		if c.has_meta("day"):
			c.visible = c.get_meta("day") == d

## สีบัวของแต่ละวัน: ปกติ ม่วง ขาวซีด ปกติ แดง ตาย ตาย ปกติ
func lotus_look(d: int) -> void:
	if not _pond_real:
		return
	var look: Array = [[], [Color(0.42, 0.30, 0.52), Color(0.86, 0.62, 0.92)], [Color(0.52, 0.56, 0.66), Color(0.90, 0.92, 1.0)], [], [Color(0.52, 0.18, 0.18), Color(0.96, 0.42, 0.34)],
		[Color(0.24, 0.19, 0.17), Color(0.30, 0.21, 0.19)], [Color(0.24, 0.19, 0.17), Color(0.30, 0.21, 0.19)], [], []][clampi(d, 1, 9) - 1]
	for i in 2:
		_tint[i].set_shader_parameter("amount", 0.0 if look.is_empty() else 0.92)
		if not look.is_empty():
			_tint[i].set_shader_parameter("tint", look[i])

func chair2_gone(gone: bool) -> void:
	no_chair = gone
	if _twin:
		_twin.visible = not gone

func toy_light(on: bool) -> void:
	for g: Array in _toy_glow:
		(g[0] as StandardMaterial3D).emission_energy_multiplier = g[1] if on else 0.0
		(g[0] as StandardMaterial3D).albedo_color = Color(1.0, 0.80, 0.42) if on else Color(0.10, 0.10, 0.17)
	if _toy_inside:
		(_toy_inside.material_override as StandardMaterial3D).albedo_color = Color(0.98, 0.80, 0.46) if on else Color(0.06, 0.06, 0.11)

# ---------- บ้าน ----------

func _wall(x0: float, x1: float, y0: float, y1: float, c: Color, z := -4.25) -> void:
	_box(Vector3(x1 - x0, y1 - y0, 0.3), Vector3((x0 + x1) / 2, (y0 + y1) / 2, z), c)

func _shell() -> void:
	var trim := Color(0.80, 0.76, 0.66)
	# พื้น
	_box(Vector3(12.0, 0.2, 9.0), Vector3(-18.6, -0.1, 0.3), Color(0.40, 0.46, 0.22))
	_box(Vector3(19.3, 0.2, 9.0), Vector3(-2.95, -0.1, 0.3), Color(0.42, 0.45, 0.25))
	_box(Vector3(10.6, 0.2, 9.0), Vector3(12.0, -0.1, 0.3), Color(0.10, 0.11, 0.16))
	_box(Vector3(12.0, 0.3, 9.0), Vector3(-18.6, UP - 0.15, 0.3), WARM_GRAY)
	# ผนังข้าง เว้นด้านหน้าให้เดินทะลุ
	for w in [[-24.75, 0.0, UP - 0.3, 9.0, 0.3], [-24.75, UP, 9.4, 9.0, 0.3], [17.45, 0.0, 4.6, 9.0, 0.3], [-12.6, 0.0, UP - 0.3, 3.9, -2.25], [6.7, 0.0, 9.4, 3.9, -2.25]]:
		if dusk and w[0] == -24.75 and w[1] == 0.0:
			continue   # ผนังที่มีซุ้มโค้งมากับ annex.glb
		_box(Vector3(0.3, w[2] - w[1], w[3]), Vector3(w[0], (w[1] + w[2]) / 2, w[4]), trim)
	_box(Vector3(0.3, 9.4 - UP - 2.9, 9.0), Vector3(-12.6, UP + 2.9 + (9.4 - UP - 2.9) / 2, 0.3), trim)
	_box(Vector3(0.3, 2.9, 5.4), Vector3(-12.6, UP + 1.45, 2.1), trim)
	# หลังคา
	_box(Vector3(19.6, 0.25, 9.2), Vector3(-2.9, 9.5, 0.3), trim)
	_box(Vector3(10.9, 0.25, 9.2), Vector3(12.0, 4.72, 0.3), trim)
	_box(Vector3(7.2, 0.25, 9.2), Vector3(-21.2, 9.5, 0.3), SAGE_TOP)
	_box(Vector3(5.2, 0.25, 5.8), Vector3(-15.1, 9.5, 2.0), SAGE_TOP)
	# แผ่นผนังเขียวเสจทับด้านในห้องนอน เว้นช่องประตูขวา
	_box(Vector3(0.06, 9.4 - UP, 9.02), Vector3(-24.57, (9.4 + UP) / 2, 0.3), SAGE)
	_box(Vector3(0.06, 9.4 - UP - 2.9, 9.02), Vector3(-12.78, UP + 2.9 + (9.4 - UP - 2.9) / 2, 0.3), SAGE)
	_box(Vector3(0.06, 2.9, 5.42), Vector3(-12.78, UP + 1.45, 2.1), SAGE)
	# ขอบผนังหนาที่ปลายห้องฝั่งเปิดโล่ง
	_box(Vector3(0.36, 9.4 - UP, 0.06), Vector3(-24.72, (9.4 + UP) / 2, -4.22), SAGE)
	_box(Vector3(0.36, 9.4 - UP - 2.9, 0.06), Vector3(-12.63, UP + 2.9 + (9.4 - UP - 2.9) / 2, -4.22), SAGE)

func _hall() -> void:
	var sand := Color(0.715, 0.635, 0.527)   # ปูนสีทรายจากโมเดลห้องม่าน
	var blue := Color(0.55, 0.67, 0.755) if _stairs_real else sand   # สีจากโมเดลโถงบันได ต่อกันหลังผืนม่าน
	_wall(-12.6, -1.45, 0.45, 9.4, blue)
	_wall(1.45, 6.7, 0.45, 9.4, sand)
	_wall(-1.45, 1.45, 5.2, 9.4, sand)
	_wall(-12.6, -1.45, 0.13, 0.30, Color(0.75, 0.33, 0.25) if _stairs_real else Color(0.69, 0.62, 0.52))
	_wall(-12.6, -1.45, 0.0, 0.13, CREAM)
	_wall(-12.6, -1.45, 0.30, 0.45, blue)
	_wall(1.45, 6.7, 0.0, 0.45, Color(0.69, 0.62, 0.52))
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.08, 5.1, 1.2), Vector3(sx * 1.42, 2.55, -4.95), CREAM).rotation_degrees.y = sx * 14.0
	if ResourceLoader.exists("res://models/set/curtain.glb"):
		_real_curtain()
	else:
		_cyl(0.06, 11.4, Vector3(0, 8.6, -3.7), WOOD).rotation_degrees.z = 90
	for side in ([] if _drapes else [-1, 1]):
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
	if _stairs_real and _slot_from < get_child_count():
		for i in range(_slot_from, get_child_count()):
			(get_child(i) as Node3D).position += Vector3(0.4, 0, 1.05)

## ม่านจากโมเดลห้องโค้ง ยืดให้สูงเต็มโถง ท่าปิดเป็น blend shape ชื่อ closed
func _real_curtain() -> void:
	var m: Node3D = (load("res://models/set/curtain.glb") as PackedScene).instantiate()
	add_child(m)
	m.scale = Vector3(1.5, 1.75, 0.36)
	m.position = Vector3(0, 0.0, -2.78)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh.get_blend_shape_count() == 0:
			continue
		var mt := mi.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mt.vertex_color_use_as_albedo = true
		mt.emission_enabled = true
		mt.emission = Color.BLACK
		mt.emission_texture = mt.albedo_texture
		mt.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		mi.material_override = mt
		_cloth.append(mt)
		_drapes.append(mi)

func _chaise() -> void:
	var m := load_fit("chaise", 0.96)
	if m:
		add_child(m)
		m.position = Vector3(6.02, 0, -2.45)
		m.rotation_degrees.y = -90
		_blocks.append(Rect2(5.45, -3.6, 1.2, 2.3))
		spots["chaise"] = {"at": Vector3(4.95, 0, -2.2), "focus": Vector3(6.0, 0.7, -2.4), "sit": Vector3(5.5, 0.22, -2.2), "dir": Vector2(-1, 0.25), "rect": Rect2(5.45, -3.6, 1.2, 2.3)}

func set_curtain(v: float) -> void:
	curtain_open = v
	for d in _drapes:
		d.set_blend_shape_value(0, 1.0 - v)
	for d in _folds:
		var x: float = lerpf(0.14 + d[2] * 0.29, 1.5 + d[2] * 0.21, v)
		(d[0] as Node3D).position = Vector3(d[1] * x, 4.27, -3.7 + (0.09 if d[2] % 2 else -0.05))

func _real_stairs() -> void:
	for id in ["stairs", "niche"]:
		var m: Node3D = (load("res://models/set/%s.glb" % id) as PackedScene).instantiate()
		add_child(m)
		m.position = STAIR_AT if id == "stairs" else Vector3(-7.25, 0, -3.10)
		m.scale = STAIR_K if id == "stairs" else Vector3(1, 1, 0.15)

func _stairs() -> void:
	if _stairs_real:
		_real_stairs()
		return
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
	# ห้องเปิดโล่ง ไม่มีผนังหลัง เห็นข้างนอกเต็มตา
	var y := UP
	_slot()
	_box(Vector3(3.3, 0.45, 2.0), Vector3(-21.4, y + 0.25, -1.6), Color(0.70, 0.64, 0.54))
	_box(Vector3(3.2, 0.25, 2.05), Vector3(-21.3, y + 0.58, -1.6), CREAM)
	_box(Vector3(0.15, 1.3, 2.1), Vector3(-23.1, y + 0.65, -1.6), Color(0.78, 0.73, 0.62))
	_box(Vector3(0.6, 0.22, 0.8), Vector3(-22.6, y + 0.8, -2.0), Color.WHITE)
	_box(Vector3(0.6, 0.22, 0.8), Vector3(-22.6, y + 0.8, -1.15), Color.WHITE)
	_fit("bed", Vector3(2.6, 4.0, 2.4), Vector3(-22.7, y, -1.6), 90)
	if ResourceLoader.exists("res://models/set/bed.glb"):
		_cyl(0.008, 0.9, Vector3(-22.27, y + 4.43, -1.6), WOOD)   # เชือกแขวนมุ้งจากเพดาน
	_box(Vector3(0.8, 0.6, 0.7), Vector3(-23.4, y + 0.3, -3.4), Color(0.74, 0.69, 0.58))
	_slot()
	_cyl(0.05, 0.6, Vector3(-23.4, y + 0.9, -3.4), WOOD)
	var shade := _cyl(0.28, 0.34, Vector3(-23.4, y + 1.35, -3.4), GLOW, self, 0.17)
	(shade.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fit("lamp", Vector3(0.64, 1.1, 0.64), Vector3(-23.4, y + 0.6, -3.4))
	if ResourceLoader.exists("res://models/set/lamp.glb"):
		# โป๊ะผ้าเรืองจากสีของมันเอง ฐานทองเหลืองสีเข้มจึงแทบไม่เรือง
		var lm: MeshInstance3D = get_child(-1).find_children("*", "MeshInstance3D", true, false)[0]
		_lamp_mat = lm.mesh.surface_get_material(0).duplicate()
		_lamp_mat.emission_enabled = true
		_lamp_mat.emission = Color.WHITE
		_lamp_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		_lamp_mat.emission_texture = _lamp_mat.albedo_texture
		lm.material_override = _lamp_mat
	# ต้นไม้ทะลุเพดาน
	_slot()
	var trunk := _cyl(0.85, 5.6, Vector3(-14.7, y + 2.6, -3.0), WOOD, self, 0.5)
	trunk.rotation_degrees.z = 7
	for k in 3:
		_cyl(0.22, 3.0, Vector3(-15.9 - k * 0.5, y + 4.1 + k * 0.15, -2.9 + k * 0.4), WOOD, self, 0.08).rotation_degrees = Vector3(k * 14 - 10, 0, 62 + k * 7)
	_fit("tree", Vector3(4.2, 7.8, 2.8), Vector3(-16.55, y, -2.55), 180)
	for p in [Vector3(-17.1, 4.55, -2.7), Vector3(-16.0, 5.3, -2.4), Vector3(-17.9, 4.7, -2.2), Vector3(-14.5, 5.7, -2.5), Vector3(-16.4, 4.75, -3.2)]:
		if ResourceLoader.exists("res://models/set/tree.glb"):
			break   # ต้นจริงเป็นต้นแห้ง ไม่มีใบ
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
	_box(Vector3(85.4, 0.1, 66), Vector3(-37.3, y - 0.12, -37.4), Color(0.62, 0.74, 0.84), _xmas)
	var fir := load_fit("christmas_tree", 7.4)
	if fir:
		_xmas.add_child(fir)
		fir.position = Vector3(-20.3, y - 0.1, -13.5)
		for mi: MeshInstance3D in fir.find_children("*", "MeshInstance3D", true, false):
			for k in mi.mesh.get_surface_count():
				var fm := mi.mesh.surface_get_material(k) as StandardMaterial3D
				if fm.resource_name.begins_with("Gold"):
					fm.emission_energy_multiplier = 3.0
					fm.grow = true
					fm.grow_amount = 0.006
		# แสงไฟประดับส่องต้นไม้กับหิมะรอบ ๆ
		for q in [Vector3(-19.0, y + 3.2, -9.8), Vector3(-21.8, y + 1.3, -10.4)]:
			var gl := _omni(q, 9.0, Color(1.0, 0.72, 0.34))
			gl.light_energy = 2.6
			gl.reparent(_xmas)
	else:
		for k in 5:
			var c := _cyl(1.9 - k * 0.34, 1.5, Vector3(-20.5, y + 1.0 + k * 0.95, -17), Color(0.95, 0.70, 0.25), _xmas, 0.3)
			(c.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var st := _ball(0.26, Vector3(-20.5, y + 5.8, -17), Color(1, 1, 0.85), _xmas)
		(st.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	## ต้นไม้ในสวน: ลำต้นขาวเรียวแตกกิ่งชูขึ้น คนละพันธุ์กับต้นในห้องนอน
	## seed ต่างกันให้ทรงไม่ซ้ำ กลางคืนมีดอกบานตามปลายกิ่ง

func _garden_tree(t: Vector3, sd: int, h: float, yaw: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var tips: Array[Vector3] = []
	var real := load_fit("garden_tree", h)
	if real:
		add_child(real)
		real.position = t
		real.rotation_degrees.y = yaw
		var full := load_fit("sakura", h * 1.12)
		if full:
			add_child(full)
			full.position = t
			full.rotation_degrees.y = yaw + 40.0
			_dead.append(real)
			_sakura.append(full)
			for sm: MeshInstance3D in full.find_children("*", "MeshInstance3D", true, false):
				sm.material_override = _night_petals()
			return
		_real_tips(real, t, h, rng, tips)
	else:
		_grown_tree(t, rng, tips)
	_bloom(t, rng, tips)

## หาปลายกิ่งบนโมเดลจริง: จุดบนครึ่งบนที่อยู่ห่างแกนลำต้น และไม่ชิดกันเอง
func _real_tips(real: Node3D, t: Vector3, h: float, rng: RandomNumberGenerator, tips: Array[Vector3]) -> void:
	var mi: MeshInstance3D = real.find_children("*", "MeshInstance3D", true, false)[0]
	var tf := mi.transform
	var q: Node = mi.get_parent()
	while q != self:
		tf = (q as Node3D).transform * tf
		q = q.get_parent()
	var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for k in 6000:
		var p := tf * verts[rng.randi() % verts.size()] - t
		if p.y < h * 0.38 or Vector2(p.x, p.z).length() < h * (0.13 if p.y < h * 0.75 else 0.05):
			continue
		if tips.any(func(o: Vector3) -> bool: return o.distance_to(p) < 0.17):
			continue
		tips.append(p)
		if tips.size() >= 150:
			return

## ดอกซากุระเรืองเองนิด ๆ ลำต้นสีเข้มจึงแทบไม่เรือง
func _night_petals() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float l = dot(COLOR.rgb, vec3(0.33));
	vec3 c = COLOR.rgb * mix(vec3(1.0), vec3(1.25, 0.72, 0.92), smoothstep(0.12, 0.35, l));
	ALBEDO = c;
	EMISSION = c * smoothstep(0.12, 0.4, l) * 0.62;
	ROUGHNESS = 0.9;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

func _grown_tree(t: Vector3, rng: RandomNumberGenerator, tips: Array[Vector3]) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_grow(st, rng, Vector3.ZERO, Vector3(rng.randf_range(-0.08, 0.08), 1, 0).normalized(), 1.5, 0.15, 0, tips)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(0.80, 0.79, 0.76))
	mi.position = t
	add_child(mi)

func _bloom(t: Vector3, rng: RandomNumberGenerator, tips: Array[Vector3]) -> void:
	var petal := _mat(Color(0.98, 0.72, 0.80))
	petal.emission_enabled = true
	petal.emission = Color(0.6, 0.3, 0.4)
	# ดอกทั้งต้นวาดครั้งเดียว ขยายหุบบานด้วยการเลื่อนผิวตามแนวตั้งฉาก
	var ball := SphereMesh.new()
	ball.radius = 0.1
	ball.height = 0.2
	ball.radial_segments = 10
	ball.rings = 5
	ball.material = petal
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ball
	mm.instance_count = tips.size()
	for k in tips.size():
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 1.3)), tips[k]))
	var f := MultiMeshInstance3D.new()
	f.multimesh = mm
	f.position = t
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	petal.grow = true
	_blossom.append(f)

func _grow(st: SurfaceTool, rng: RandomNumberGenerator, a: Vector3, dir: Vector3, length: float, r: float, depth: int, tips: Array[Vector3]) -> void:
	# กิ่งหนึ่งท่อนแบ่งสามช่วง โค้งขึ้นหาแสงทีละนิด
	var d := dir
	for s in 3:
		var b := a + d * length / 3.0
		_limb(st, a, b, r * (1.0 - s * 0.12), r * (0.88 - s * 0.12))
		a = b
		d = (d + Vector3(rng.randf_range(-0.16, 0.16), 0.10, rng.randf_range(-0.10, 0.10))).normalized()
		if depth > 0 and s == 1 and depth < 5:
			_grow(st, rng, a, _tilt(d, rng, 0.75), length * 0.55, r * 0.45, depth + 1, tips)
	if depth >= 4:
		tips.append(a)
		return
	var n := 3 if depth == 0 else 2
	for k in n:
		_grow(st, rng, a, _tilt(d, rng, 0.52, k * TAU / n), length * rng.randf_range(0.66, 0.8), r * 0.62, depth + 1, tips)

func _tilt(d: Vector3, rng: RandomNumberGenerator, amount: float, around := -1.0) -> Vector3:
	var ang := rng.randf() * TAU if around < 0.0 else around + rng.randf_range(-0.4, 0.4)
	return (d + Vector3(cos(ang), 0, sin(ang) * 0.6) * amount).normalized()

func _limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var up := (b - a).normalized()
	var x := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := up.cross(x)
	for k in 6:
		var u := x * cos(k * TAU / 6) + z * sin(k * TAU / 6)
		var v := x * cos((k + 1) * TAU / 6) + z * sin((k + 1) * TAU / 6)
		for q: Vector3 in [a + u * ra, a + v * ra, b + u * rb, b + u * rb, a + v * ra, b + v * rb]:
			st.add_vertex(q)

## ห้องหน้าต่างเที่ยงคืน: ย้ายกล้องจากผนังมาวางบนโต๊ะเล็ก เพราะหน้าต่างกว้างเกือบเต็มผนัง
const TEA_PROPS := Vector3(13.6, 0, 1.0)
const TEA_K := 1.15

func _fit_tea() -> void:
	_tea_real = ResourceLoader.exists("res://models/set/tea_shell.glb")
	if _tea_real:
		spots["camera"] = {"at": Vector3(15.3, 0, -2.5), "focus": Vector3(16.1, 0.95, -3.1)}

func _tea_model(id: String, at: Vector3, k: Vector3) -> Node3D:
	var m: Node3D = (load("res://models/set/%s.glb" % id) as PackedScene).instantiate()
	add_child(m)
	m.position = at
	m.scale = k
	return m

func _soft_metal(m: Node3D) -> void:
	# ไม่มีภาพสะท้อนในฉาก โลหะล้วนจะดำสนิท จึงลดความเป็นโลหะลง และทำแก้วให้ใส
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(k) as StandardMaterial3D
			var id := mt.resource_name.to_lower()
			if id.contains("silver"):
				mt.metallic = 0.25
				mt.roughness = 0.3
			elif id.contains("glass") or id.contains("amber tea"):
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mt.albedo_color.a = 0.28 if id.contains("glass") else 0.85
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _real_tea_set() -> void:
	var at := Vector3(11.6, 0.016, -0.98)
	_soft_metal(_tea_model("tea_set", at, Vector3.ONE * 0.9))
	var mine := _tea_model("tea_glass", at, Vector3.ONE * 0.9)
	_soft_metal(mine)
	# แก้วที่สอง ฝั่งเก้าอี้ที่ว่าง จะมีให้เห็นในวันที่ 3
	cup2 = _tea_model("tea_glass", at + Vector3(-1.27, 0, -0.17), Vector3.ONE * 0.9)
	_candle = _omni(at + Vector3(-0.1, 1.15, 0.1), 3.6, Color(1.0, 0.70, 0.36))

func _real_tea_shell() -> void:
	var shell := _tea_model("tea_shell", Vector3(12.05, 0.004, -1.5), Vector3(1.672, 1.085, 1.29))
	for mi: MeshInstance3D in shell.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(k) as StandardMaterial3D
			if mt.resource_name.contains("terrazzo"):
				mt.roughness = 0.45
			elif mt.resource_name.contains("plum") or mt.resource_name.contains("ceiling"):
				_skin(mt, "plaster", 3.0, 0.6)
	_box(Vector3(0.55, 4.6, 0.10), Vector3(6.98, 2.3, -4.27), Color(0.35, 0.22, 0.34))
	_box(Vector3(0.04, 4.55, 3.94), Vector3(6.87, 2.275, -2.23), Color(0.35, 0.22, 0.34))   # ผนังซ้ายฝั่งห้องจิบชา
	_tea_model("tea_sofa", TEA_PROPS, Vector3.ONE * TEA_K)
	_tea_model("tea_picture", TEA_PROPS, Vector3.ONE * TEA_K)
	_tea_model("tea_table", TEA_PROPS + Vector3(0, 0, -2.55), Vector3.ONE * TEA_K)
	_tea_model("marbles", Vector3(12.05, 0.018, 0.2), Vector3(1.6, 1.0, 1.3))
	_blocks.append(Rect2(15.85, -0.5, 1.3, 3.0))
	spots["sofa"] = {"at": Vector3(15.4, 0, 1.06), "focus": Vector3(16.6, 0.8, 1.06), "sit": Vector3(15.93, 0.1, 1.06), "dir": Vector2(-1, 0.2), "rect": Rect2(15.85, -0.5, 1.3, 3.0)}
	_blocks.append(Rect2(15.85, -3.8, 1.2, 1.2))

func _tea_room() -> void:
	var purple := Color(0.40, 0.22, 0.42)
	if _tea_real:
		_real_tea_shell()
	else:
		_wall(6.7, 8.0, 0.0, 4.6, purple)
		_wall(14.6, 17.4, 0.0, 4.6, purple)
		_wall(8.0, 14.6, 0.0, 0.5, purple)
		_wall(8.0, 14.6, 4.1, 4.6, purple)
		for x in [8.0, 10.2, 12.4, 14.6]:
			_box(Vector3(0.12, 3.6, 0.2), Vector3(x, 2.3, -4.15), CREAM)
		_box(Vector3(6.6, 0.1, 0.2), Vector3(11.3, 1.5, -4.15), CREAM)
	# ต้นไม้นอกหน้าต่าง
	if dusk:
		_garden_tree(Vector3(5.6, -0.18, -8.3), 11, 3.28, 0)
		_garden_tree(Vector3(9.5, -0.18, -11.3), 29, 2.95, 145)
	else:
		_garden_tree(Vector3(9.3, 0, -6.5), 11, 4.9, 0)
		_garden_tree(Vector3(12.9, 0, -7.4), 29, 4.4, 145)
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
		var d := _cyl(0.045, 0.01, Vector3(rng.randf_range(7.2, 16.8), 0.022, rng.randf_range(-3.7, 4.2)), DOT)
		d.material_override = _floor_dots
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# โต๊ะชากับถ้วยสองใบ
	if ResourceLoader.exists("res://models/set/rug.jpg"):
		# พรมแบน ใช้ภาพลายที่อบจากโมเดลแผ่นเดียว คมและเบากว่า
		var rm := _mat(Color.WHITE)
		rm.albedo_texture = load("res://models/set/rug.jpg")
		var pm2 := PlaneMesh.new()
		pm2.size = Vector2(5.7, 4.66)
		var rug := _mesh(pm2, Vector3(11.6, 0.016, -0.95), Color.WHITE)
		rug.material_override = rm
		_box(Vector3(5.68, 0.014, 4.64), Vector3(11.6, 0.007, -0.95), Color(0.36, 0.14, 0.15))
	if ResourceLoader.exists("res://models/set/tea_set.glb"):
		_real_tea_set()
	else:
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
	# เก้าอี้ตัวที่สองเป็นแบบเดียวกัน หันหน้าเข้าหากัน มีวัสดุแยกเพื่อให้เรืองใบ้ผู้เล่นได้
	chair2_mat = _mat(LEATHER)
	var twin := load_fit("armchair", 1.0)
	if twin:
		add_child(twin)
		twin.position = Vector3(9.7, 0, -1.3)
		_twin = twin
		twin.rotation_degrees.y = 90
		var tm: MeshInstance3D = twin.find_children("*", "MeshInstance3D", true, false)[0]
		chair2_mat = tm.mesh.surface_get_material(0).duplicate()
		tm.material_override = chair2_mat
	else:
		for part in [[Vector3(1.0, 0.38, 1.0), Vector3(9.8, 0.19, -1.3)], [Vector3(0.28, 1.0, 1.2), Vector3(9.25, 0.5, -1.3)],
				[Vector3(0.95, 0.58, 0.2), Vector3(9.78, 0.29, -1.85)], [Vector3(0.95, 0.58, 0.2), Vector3(9.78, 0.29, -0.75)]]:
			_box(part[0], part[1], LEATHER).material_override = chair2_mat
	chair2_mat.emission_enabled = true
	chair2_mat.emission = GLOW * 0.45
	chair2_mat.emission_energy_multiplier = 0.0
	# กล้องแขวนอยู่บนผนัง
	camera_mesh = Node3D.new()
	camera_mesh.position = Vector3(16.12, 0.945, -3.08) if _tea_real else Vector3(15.4, 1.75, -3.95)
	add_child(camera_mesh)
	var real := load_fit("camera", 0.46)
	if real:
		real.position.y = -0.25
		real.rotation_degrees.y = -58 if _tea_real else -90
		camera_mesh.add_child(real)
	else:
		_box(Vector3(0.42, 0.28, 0.18), Vector3.ZERO, Color(0.75, 0.75, 0.74), camera_mesh)
		_box(Vector3(0.43, 0.15, 0.19), Vector3(0, -0.02, 0), Color(0.12, 0.11, 0.11), camera_mesh)
		_cyl(0.1, 0.14, Vector3(0, 0, 0.14), Color(0.25, 0.25, 0.27), camera_mesh).rotation_degrees.x = 90
	if not _tea_real:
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
	_fit("toy_house", Vector3(3.1, 2.5, 1.9), Vector3(-18.6, 0, -1.6))
	if ResourceLoader.exists("res://models/set/toy_house.glb"):
		_glow_panes(get_child(-1), Color(1.0, 0.80, 0.42), 0.7)
		_toy_inside = _box(Vector3(2.8, 1.7, 0.02), Vector3(-18.6, 0.95, -1.08), Color(0.98, 0.80, 0.46))
		(_toy_inside.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

## กระจกหน้าต่างของบ้านของเล่นเรืองเหมือนมีคนอยู่
func _glow_panes(m: Node3D, c: Color, e: float) -> void:
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if mt.resource_name == "Warm shadow":
				var g := mt.duplicate() as StandardMaterial3D
				g.albedo_color = c
				g.emission_enabled = true
				g.emission = c
				g.emission_energy_multiplier = e
				mi.set_surface_override_material(i, g)
				if m.position.y > -1.0 and m.get_parent() == self:
					_toy_glow.append([g, e])

# ---------- ข้างนอก ----------

func _outside() -> void:
	var bed := Vector3(-9.2, -0.15, -7.25) if dusk else Vector3(-3.3, -0.15, -10.4)
	if dusk:
		_lotus_tint()
		_dusk_garden()
	elif _pond_real:
		_lawn_with_hole()
		_box(Vector3(1.5, 0.04, 5.0), Vector3(-12.4, -0.128, -11.7), Color(0.52, 0.48, 0.34))
		_box(Vector3(8.4, 0.04, 1.3), Vector3(-16.8, -0.126, -9.85), Color(0.52, 0.48, 0.34))
	else:
		var g := PlaneMesh.new()
		g.size = Vector2(220, 150)
		_mesh(g, Vector3(0, -0.15, -79.6), GRASS)
	if not dusk:
		_box(Vector3(1.9, 0.04, 36.0), Vector3(0, -0.13, -23), Color(0.52, 0.48, 0.34))
		_box(Vector3(12.0, 0.04, 1.5), Vector3(-6.6, -0.128, -13.6), Color(0.52, 0.48, 0.34))
		_box(Vector3(13.0, 0.04, 1.5), Vector3(6.6, -0.128, -14.8), Color(0.52, 0.48, 0.34))
	_slot()
	_box(Vector3(1.5, 0.3, 1.0), Vector3(-3.3, 0.0, -10.4), WOOD)
	for i in 6:
		var p := Vector3(-3.8 + (i % 3) * 0.5, 0.4, -10.65 + (i / 3) * 0.5)
		_cyl(0.025, 0.5, p, LEAF)
		_ball(0.13, p + Vector3(0, 0.3, 0), [DOT, CREAM][i % 2])
	_fit("flowers", Vector3(1.5, 0.95, 1.0), bed)
	if ResourceLoader.exists("res://models/set/rose.glb") and not ResourceLoader.exists("res://models/set/flowers.glb"):
		for i in range(_slot_from, get_child_count()):
			(get_child(i) as Node3D).visible = false
		_flower_bed(bed)
	_slot()
	_cyl(0.07, 1.1, Vector3(2.2, 0.42, -19.4), WOOD)
	_box(Vector3(0.5, 0.44, 0.7), Vector3(2.2, 1.15, -19.4), DOT)
	_fit("mailbox", Vector3(0.5, 1.62, 0.7), Vector3(2.2, -0.13, -19.4), -72)
	if ResourceLoader.exists("res://models/set/mailbox.glb"):
		for n: Node3D in get_child(-1).find_children("Vermilion*", "MeshInstance3D", true, false):
			_flag.append([n, n.transform])
		mail_flag(false)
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
	# ประตูของโมเดลอยู่เยื้องซ้าย จึงเลื่อนบ้านให้ประตูตรงกับทางเดิน
	_fit("house", Vector3(5.9, 11.6, 7.6), Vector3(0.89, -0.17, -45.7))
	if ResourceLoader.exists("res://models/set/house.glb"):
		for mi: MeshInstance3D in get_child(-1).find_children("*", "MeshInstance3D", true, false):
			for k in mi.mesh.get_surface_count():
				var hm := mi.mesh.surface_get_material(k) as StandardMaterial3D
				if hm.resource_name.begins_with("Amber"):
					_amber.append(hm)
	if dusk:
		# [โมเดล, x, z, สูง, หมุน, ระดับพื้น] ตำแหน่งคือกึ่งกลางพุ่ม
		for d in [["green_tree", -7.62, -43.35, 7.2, 0.0, -0.17], ["ancient", 6.55, -30.54, 7.4, 20.0, -0.17], ["ancient", -6.55, -30.26, 7.4, 200.0, -0.17],
				["green_tree", 7.73, -43.57, 7.2, 165.0, -0.17], ["green_tree", -42.4, -28.12, 4.88, 70.0, -0.17], ["juniper", -19.39, -29.2, 2.76, 0.0, -0.17], ["willow", -33.1, -32.63, 10.42, 0.0, -0.19]]:
			var gt := load_fit(d[0], d[3])
			if gt:
				add_child(gt)
				gt.rotation_degrees.y = d[4]
				gt.position.y = d[5]
				var bx := _bounds(gt).get_center()
				gt.position += Vector3(d[1] - bx.x, 0, d[2] - bx.z)
	elif ResourceLoader.exists("res://models/set/green_tree.glb"):
		# แต่ละต้นหมุนคนละมุมและสูงไม่เท่ากัน
		for d in [["green_tree", -9.0, -29.5, 7.2, 0.0], ["ancient", 9.6, -31.0, 7.4, 20.0], ["ancient", -14.5, -49.0, 9.5, 200.0],
				["green_tree", 10.5, -50.0, 9.0, 165.0], ["green_tree", -23.5, -41.0, 8.0, 70.0], ["juniper", -28.0, -24.0, 4.6, 0.0], ["willow", -18.6, -27.2, 7.6, 0.0]]:
			var gt := load_fit(d[0], d[3])
			if gt:
				add_child(gt)
				# กิ่งหลิวห้อยต่ำกว่าโคนต้น จึงกดลงให้โคนติดดิน
				gt.position = Vector3(d[1], -0.17 if d[0] != "willow" else -0.62, d[2])
				gt.rotation_degrees.y = d[4]
	else:
		for d in [[-9.5, -49.0, 8.0], [8.0, -52.0, 9.0], [13.5, -47.0, 7.0], [-15.0, -53.0, 10.0], [-7.0, -30.0, 6.0], [8.5, -29.0, 5.5]]:
			_cyl(0.2, 1.6, Vector3(d[0], 0.6, d[1]), WOOD)
			_ball(1.5, Vector3(d[0], d[2] * 0.55 + 0.4, d[1]), HEDGE).scale = Vector3(0.95, d[2] / 3.0, 0.95)
	for d in [[-46.0, -88.0, 18.0], [4.0, -98.0, 13.0], [48.0, -90.0, 22.0]]:
		_cyl(27.0, d[2], Vector3(d[0], d[2] * 0.5 - 1.0, d[1]), Color(0.30, 0.31, 0.45) if dusk else Color(0.34, 0.45, 0.33), self, 0.5)

func _bounds(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var a := m.global_transform * m.get_aabb()
		out = a if first else out.merge(a)
		first = false
	return out

## สวนพลบค่ำ: พื้น ทางเดิน ลานกลม บ่อ และกอบัวมาจากโมเดลเดียว วางตรงพิกัดโลก
func _dusk_garden() -> void:
	var far := PlaneMesh.new()
	far.size = Vector2(240, 160)
	_mesh(far, Vector3(0, -0.5, -84), Color(0.27, 0.29, 0.40)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: Node3D = (load("res://models/set/dusk_garden.glb") as PackedScene).instantiate()
	add_child(m)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(i) as StandardMaterial3D
			var id := mt.resource_name
			if id.contains("ground") or id.contains("pond garden") or id.contains("planting"):
				_skin(mt, "grass", 3.7, 0.7)
			elif id.contains("leaf") or id.contains("petal"):
				var k := 0 if id.contains("leaf") else 1
				_tint[k].set_shader_parameter("base", mt.albedo_color)
				mi.set_surface_override_material(i, _tint[k])
			elif id.contains("water"):
				mt.metallic_specular = 0.25
				mt.roughness = 0.35
			elif id.contains("lens edge") or id.contains("marker") or id.contains("inlay"):
				_glows.append([mt, mt.emission_energy_multiplier, 2.2])
			if not id.contains("Lotus"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## อุโมงค์กับห้องปลาแก้วด้านซ้าย กระจกสีเหนือบันได และโคมกระดาษบนต้นไม้ในห้องนอน
func _annex() -> void:
	for id in ["annex", "lanterns", "annex_fish"]:
		var m: Node3D = (load("res://models/set/%s.glb" % id) as PackedScene).instantiate()
		add_child(m)
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			if id == "annex_fish":
				# หาทิศที่หัวปลาหัน: แกนยาวของลำตัว โดยใช้ตาบอกว่าด้านไหนคือหัว
				var face := 0.0
				var xx := 0.0
				var zz := 0.0
				var xz := 0.0
				var ey := Vector3.ZERO
				for i in mi.mesh.get_surface_count():
					var vs: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
					if mi.mesh.surface_get_material(i).resource_name.contains("eye"):
						ey = vs[0]
						continue
					for v in vs:
						xx += v.x * v.x
						zz += v.z * v.z
						xz += v.x * v.z
				var th := 0.5 * atan2(2.0 * xz, zz - xx)
				if sin(th) * ey.x + cos(th) * ey.z < 0.0:
					th += PI
				face = th
				_fish.append([mi, mi.position, mi.rotation.y, face])
			for i in mi.mesh.get_surface_count():
				var mt := mi.mesh.surface_get_material(i) as StandardMaterial3D
				if mt.resource_name == "" or mt.resource_name.ends_with("sage plaster"):
					_skin(mt, "plaster", 3.4, 0.6)
				if id == "lanterns" and mt.emission_enabled:
					var own := mt.duplicate() as StandardMaterial3D
					mi.set_surface_override_material(i, own)
					lamps.append([mi, own, own.emission_energy_multiplier, own.albedo_color])
				elif mt.emission_enabled:
					_glows.append([mt, mt.emission_energy_multiplier, 1.5])
	annex_light = _omni(Vector3(-29.9, 4.9, 0.9), 7.0, Color(0.55, 0.88, 1.0))
	annex_light.light_energy = 1.5
	_lantern = _omni(Vector3(-16.8, UP + 3.2, -1.6), 6.0, Color(1.0, 0.80, 0.62))

## เปลี่ยนสีวัสดุทั้งบ้านตามจานสีพลบค่ำ วัสดุที่เกมคุมแสงเองจะเปลี่ยนแค่สีผิว
func _apply_palette() -> void:
	var own: Array = [_lamp_mat, chair2_mat] + _cloth + _amber + _toy_glow.map(func(g: Array) -> Material: return g[0])
	var seen := {}
	for top in get_children():
		if top == _peek or top == _xmas or top == marker:
			continue
		for n in [top] + top.find_children("*", "MeshInstance3D", true, false):
			if not n is MeshInstance3D or n.mesh == null:
				continue
			for s in n.mesh.get_surface_count():
				var m := n.get_active_material(s) as StandardMaterial3D
				if m == null or seen.has(m):
					continue
				seen[m] = true
				var key := "%s|%s|%s|%s" % [n.mesh.resource_path.get_slice("::", 0).get_file(), m.resource_name, m.albedo_color.to_html(),
					m.albedo_texture.resource_path.get_file() if m.albedo_texture else ""]
				if not DuskPalette.MAP.has(key):
					continue
				var c: Array = DuskPalette.MAP[key][0]
				var e: Array = DuskPalette.MAP[key][1]
				m.albedo_color = Color(c[0], c[1], c[2], c[3])
				if not e.is_empty() and not m in own:
					m.emission_enabled = true
					m.emission = Color(e[0], e[1], e[2])
					_glows.append([m, e[3], 1.0 if e[3] > 0.4 else 0.55])

## แปลงดอกไม้: กุหลาบแดงกับคามิเลียชมพูจากโมเดล ก้านกับใบสร้างด้วยโค้ด
func _flower_bed(at: Vector3) -> void:
	_box(Vector3(2.1, 0.30, 1.15), at + Vector3(0, 0.15, 0), Color(0.45, 0.32, 0.24))
	_box(Vector3(1.96, 0.06, 1.01), at + Vector3(0, 0.29, 0), Color(0.16, 0.11, 0.08))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for d in [["rose", -0.72, 0.18, 0.62], ["camellia", -0.36, -0.16, 0.86], ["rose", 0.02, 0.24, 0.52], ["rose", 0.38, -0.22, 0.92], ["camellia", 0.70, 0.12, 0.66], ["rose", -0.80, -0.30, 0.95], ["camellia", 0.12, -0.34, 1.12]]:
		var foot := at + Vector3(d[1], 0.3, d[2])
		var h: float = d[3]
		_cyl(0.014, h, foot + Vector3(0, h / 2, 0), Color(0.22, 0.36, 0.16))
		var head := load_fit(d[0], 0.17 if d[0] == "rose" else 0.34)
		add_child(head)
		head.position = foot + Vector3(0, h - 0.02, 0) + (Vector3.ZERO if d[0] == "rose" else Vector3(0, -0.12, 0.05))
		head.rotation_degrees = Vector3(rng.randf_range(12, 28) if d[0] == "rose" else rng.randf_range(-22, -8), rng.randf_range(-28, 28), 0)
		for k in 4:
			var a := rng.randf() * TAU
			var leaf := _ball(0.09, foot + Vector3(cos(a) * 0.09, h * (0.2 + k * 0.17), sin(a) * 0.09), Color(0.20, 0.38, 0.17))
			leaf.scale = Vector3(1.25, 0.12, 0.6)
			leaf.rotation = Vector3(0, -a, 0.5)

## ธงแดงของตู้จดหมาย: พับไว้ปกติ ยกขึ้นเมื่อส่งจดหมายแล้ว
func mail_flag(up: bool) -> void:
	var pivot := Vector3(0.155, 1.25, 0.258)
	for f: Array in _flag:
		var turn := Basis(Vector3.RIGHT, 0.0 if up else -PI / 2)
		(f[0] as Node3D).transform = Transform3D(turn, pivot - turn * pivot) * (f[1] as Transform3D)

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

func _in_water(p: Vector2) -> bool:
	return ((p - POND) / POND_E).length() < 0.99

## ท่าลงน้ำของโมเดลจริงอยู่ด้านหน้า ตรงกลางเว้นที่ให้ลอยตัว
func _fit_pond_paths() -> void:
	_pond_real = dusk or ResourceLoader.exists("res://models/set/pond.glb")
	if dusk:
		spots["pond"] = {"at": Vector3(-24, 0, -12.5), "focus": Vector3(-24.4, 0.3, -14.6), "sit": Vector3(-25, -0.98, -16.8), "dir": Vector2(0.2, 1), "stand": true}
		spots["write"] = {"at": Vector3(-20.6, 0, -13.6), "focus": Vector3(-21.6, 0.3, -15.6)}
		spots["plants"] = {"at": Vector3(-7.4, 0, -8.4), "focus": Vector3(-9.0, 0.6, -7.5)}
	elif _pond_real:
		spots["pond"] = {"at": Vector3(-20, 0, -10.9), "focus": Vector3(-20, 0.3, -13.0), "sit": Vector3(-20, -0.98, -15.4), "dir": Vector2(0.2, 1), "stand": true}

## สนามหญ้าที่เจาะช่องวงรีไว้ให้บ่อ เพราะผิวน้ำต่ำกว่าพื้น
func _lawn_with_hole() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var lo := Vector2(-110, -154.6)
	var hi := Vector2(110, -4.6)
	var angs: Array[float] = []
	for k in 64:
		angs.append(k * TAU / 64)
	for c: Vector2 in [lo, hi, Vector2(lo.x, hi.y), Vector2(hi.x, lo.y)]:
		angs.append(fposmod((c - POND).angle(), TAU))
	angs.sort()
	var inner: Array[Vector3] = []
	var outer: Array[Vector3] = []
	for a in angs:
		var d := Vector2(cos(a), sin(a))
		var ri := 0.95 / (d / POND_E).length()
		var tx := INF if absf(d.x) < 1e-6 else ((hi.x if d.x > 0 else lo.x) - POND.x) / d.x
		var tz := INF if absf(d.y) < 1e-6 else ((hi.y if d.y > 0 else lo.y) - POND.y) / d.y
		var i2 := POND + d * ri
		var o2 := POND + d * minf(tx, tz)
		inner.append(Vector3(i2.x, -0.15, i2.y))
		outer.append(Vector3(o2.x, -0.15, o2.y))
	for k in angs.size():
		var n := (k + 1) % angs.size()
		for q: Vector3 in [inner[k], outer[k], outer[n], inner[k], outer[n], inner[n]]:
			st.add_vertex(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(GRASS)
	(mi.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(mi)

func _lotus_tint() -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color = vec3(1.0);
uniform float amount = 0.0;
uniform float ref_light = 0.25;
uniform vec4 base : source_color = vec4(1.0);
void fragment() {
	float l = dot(COLOR.rgb, vec3(0.3, 0.6, 0.1));
	ALBEDO = mix(COLOR.rgb * base.rgb, tint * clamp(l / ref_light, 0.0, 2.2), amount);
	ROUGHNESS = 0.6;
}"""
	for i in 2:
		var t := ShaderMaterial.new()
		t.shader = sh
		t.set_shader_parameter("ref_light", [0.2, 0.42][i])
		_tint.append(t)

func _pond_model() -> void:
	var m: Node3D = (load("res://models/set/pond.glb") as PackedScene).instantiate()
	add_child(m)
	m.position = Vector3(POND.x, POND_Y, POND.y)
	m.scale = Vector3.ONE * POND_K
	_lotus_tint()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(i) as StandardMaterial3D
			var id := mt.resource_name
			if id.contains("leaf"):
				mi.set_surface_override_material(i, _tint[0])
			elif id.contains("petal"):
				mi.set_surface_override_material(i, _tint[1])
			elif id.contains("water"):
				# น้ำสีฟ้าใส คลื่นมาจากรูปทรงของโมเดลเอง กลางคืนเข้มลงใน set_time
				_water = StandardMaterial3D.new()
				_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				_water.roughness = 0.16
				_water.metallic_specular = 0.7
				_water.emission_enabled = true
				_water.emission = Color(0.10, 0.42, 0.62)
				mi.set_surface_override_material(i, _water)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _pond() -> void:
	if _pond_real:
		if not dusk:
			_pond_model()
		var rt := TorusMesh.new()
		rt.inner_radius = 0.42
		rt.outer_radius = 0.72
		_ring = _mesh(rt, Vector3.ZERO, DOT)
		ring_on(false)
		return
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
	if dusk:
		_ring.position = Vector3(-25, POND_Y + 0.12, -16.8) if on else Vector3(-23.2, POND_Y + 0.05, -15.2)
		return
	if _pond_real:
		_ring.position = Vector3(-20, POND_Y + 0.12, -15.4) if on else Vector3(-18.4, POND_Y + 0.05, -14.6)
		return
	_ring.position = Vector3(-18.9, 0.12, -15.2) if on else Vector3(-17.5, 0.05, -14.9)

func _real_maze() -> void:
	var m: Node3D = (load("res://models/set/maze.glb") as PackedScene).instantiate()
	add_child(m)
	m.position = Vector3(MAZE_C.x, -0.10, MAZE_C.y)
	m.rotation_degrees.y = -90
	if not dusk:
		_box(Vector3(3.4, 0.04, 1.5), Vector3(14.7, -0.127, -14.8), Color(0.52, 0.48, 0.34))
	var side: Material
	var crown: Material
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with("Hedge"):
			mi.scale.y = HEDGE_K
			var mt := mi.mesh.surface_get_material(0)
			if mi.name.contains("crown"): crown = mt
			if mi.name.contains("upper"): side = mt
		elif mi.name.contains("lantern pane"):
			var lm := mi.mesh.surface_get_material(0) as StandardMaterial3D
			lm.emission_energy_multiplier = 2.2
	# ปิดปลายพุ่มไม้ตรงช่องที่เจาะเพิ่มด้วยทรงกระบอก
	for c in [[15.2, 200.0], [18.4, 320.0], [24.6, 180.0]]:
		var a := deg_to_rad(c[1])
		for q: float in [-1.25, 1.25]:
			var w := maze_at(cos(a) * c[0] - sin(a) * q, sin(a) * c[0] + cos(a) * q)
			_cyl(0.55, 2.97 * HEDGE_K, Vector3(w.x, -0.10 + 1.485 * HEDGE_K, w.z), HEDGE).material_override = side
			_cyl(0.42, 0.02, Vector3(w.x, -0.09 + 2.97 * HEDGE_K, w.z), HEDGE).material_override = crown
	# ไฟอุ่นที่ประตูกับน้ำพุ ให้เห็นทางตอนกลางคืน
	for q in [[maze_at(0, 25.0), 7.0, Color(1.0, 0.78, 0.45)], [maze_at(0, 0), 11.0, Color(0.70, 0.92, 0.90)], [maze_at(-23.0, 0), 7.0, Color(1.0, 0.86, 0.50)]]:
		_omni(q[0] + Vector3(0, 3.2, 0), q[1], q[2]).light_energy = 1.1
	# อีกาเกาะพุ่มไม้ใกล้ทางเลี้ยวที่ถูก
	for c in [[24.6, 84.0], [18.4, 311.0], [15.2, 209.0], [24.6, 187.0]]:
		var a := deg_to_rad(c[1])
		var w := maze_at(cos(a) * c[0], sin(a) * c[0])
		_crow(Vector3(w.x, 2.97 * HEDGE_K - 0.1, w.z), 0)

func _maze_mesh() -> void:
	if _maze_real:
		_real_maze()
		return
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
		if ResourceLoader.exists("res://models/set/crow.glb"):
			_crow(Vector3(q.x + 0.5, 1.35, q.y - CELL * 0.5 + 0.15), 0)
		else:
			_crow(Vector3(q.x + 0.6, 0, q.y - 0.5), 0)

const GREEN_K := 1.2

## หมุนระยะในเรือนกระจกตามทิศที่หันหน้า ฉากพลบค่ำหันหน้าไปทางทิศตะวันตก
func _g(v: Vector3) -> Vector3:
	return Vector3(-v.z, v.y, v.x) if dusk else v

## เรือนกระจกจริงแคบและลึกกว่ากล่องชั่วคราว จึงต้องปรับที่เดิน ที่นั่ง และกล้อง
func _fit_greenhouse_paths() -> void:
	_green_real = ResourceLoader.exists("res://models/set/greenhouse.glb")
	if not _green_real:
		return
	_green_area = Rect2(GREEN_AT.x - 2.2, GREEN_AT.z - 2.96, 4.4, 8.4)
	_green_block = Rect2(GREEN_AT.x - 0.55, GREEN_AT.z - 1.91, 1.1, 0.95)
	_fly = 1.5
	if dusk:
		_green_area = Rect2(37.3, GREEN_AT.z - 2.2, 9.8, 4.4)
		_green_block = Rect2(GREEN_AT.x + 0.96, GREEN_AT.z - 0.55, 0.95, 1.1)
	spots["green"] = {"at": GREEN_AT + _g(Vector3(-0.2, 0, -0.26)), "focus": GREEN_AT + _g(Vector3(0, 1.0, -1.36)), "sit": GREEN_AT + _g(Vector3(-0.1, 0.02, -1.16)), "dir": Vector2(-0.91, -0.41) if dusk else Vector2(-0.41, 0.91)}

func _greenhouse_real() -> void:
	var m: Node3D = (load("res://models/set/greenhouse.glb") as PackedScene).instantiate()
	add_child(m)
	green_node = m
	m.position = GREEN_AT
	m.scale = Vector3.ONE * GREEN_K
	m.rotation_degrees.y = -90.0 if dusk else 0.0
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if mt and mt.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# ฉากหลังมืดสองข้าง กับแผ่นสว่างหลังม่าน กันเห็นสนามทะลุออกไป
	for b in [_box(Vector3(0.1, 9.4, 11.2), GREEN_AT + _g(Vector3(-3.95, 4.6, 0.65)), Color(0.07, 0.12, 0.05)),
			_box(Vector3(0.1, 9.4, 11.2), GREEN_AT + _g(Vector3(3.95, 4.6, 0.65)), Color(0.07, 0.12, 0.05)),
			_box(Vector3(7.8, 9.4, 0.1), GREEN_AT + _g(Vector3(0, 4.6, -5.0)), Color(0.98, 0.90, 0.58))]:
		b.rotation_degrees.y = -90.0 if dusk else 0.0
		green_back.append(b)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# แสงอุ่นลอดกลางม่าน กับแสงเขียวจากหลังคา
	green_light = [_omni(GREEN_AT + _g(Vector3(0, 3.0, -1.6)), 7.0, Color(1.0, 0.86, 0.50)), _omni(GREEN_AT + _g(Vector3(0, 6.2, 2.6)), 9.0, Color(0.86, 1.0, 0.66))]
	green_light[0].light_energy = 1.8
	green_light[1].light_energy = 1.5
	for i in 4:
		_crow(GREEN_AT + _g(Vector3(-1.4 + i * 0.95, 0, 3.44 - (i % 2) * 2.0)), 1)
	for i in 3:
		_crow(GREEN_AT + _g(Vector3(0, 4.2 + i * 1.1, 1.04)), 2)

func _greenhouse() -> void:
	if _green_real:
		_greenhouse_real()
		return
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
## โมเดลหันไปทาง -x และเป็นท่าเกาะ หางห้อยต่ำกว่าเท้า
## ตัวที่เกาะ: เลื่อนให้เท้าอยู่ที่จุดเกาะ / ตัวที่เดิน: เอียงตัวให้หางขนานพื้น
func _dress_crow(real: Node3D, kind: int) -> void:
	var feet := Vector3(-0.13, 0.195, 0)
	var turn := Basis(Vector3.UP, PI / 2)
	var lean := Basis(Vector3(0, 0, 1), deg_to_rad(33.0 if kind == 1 else 0.0))
	var b := turn * lean
	real.transform = Transform3D(b, -(b * feet))
	for mi: MeshInstance3D in real.find_children("*", "MeshInstance3D", true, false):
		var m := mi.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		m.albedo_color = Color(0.40, 0.38, 0.46)
		m.metallic = 0.0
		mi.material_override = m

func _crow(p: Vector3, kind: int) -> void:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	# โมเดลจริงเป็นท่าหุบปีก ตัวที่บินจึงยังใช้ตัวที่สร้างด้วยโค้ด
	var walker := kind == 1 and ResourceLoader.exists("res://models/set/crow_walk.glb")
	var real: Node3D = null if kind == 2 else load_fit("crow_walk" if walker else "crow", 0.5 if walker else 0.62)
	var black := Color(0.06, 0.06, 0.08)
	var wings: Array = []
	if real:
		n.add_child(real)
		if not walker:
			_dress_crow(real, kind)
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
	_fog_in = move_toward(_fog_in, 1.0 if maze_fog else 0.0, delta * 0.7)
	env.fog_depth_begin = lerpf(20.0, 11.0, _fog_in)
	env.fog_depth_end = lerpf(78.0, 30.0, _fog_in)
	for c: Dictionary in _crows:
		var n: Node3D = c.n
		var t: float = _t + c.ph
		n.visible = not (crows_gone and zone(c.home) == "green")
		if crows_up > 0.0 and c.kind > 0:
			# ทั้งฝูงบินขึ้นพร้อมกันในฉากจบ
			n.position = c.home + Vector3(sin(t * 1.4) * 1.2, crows_up * (5.0 + c.ph * 0.25), cos(t * 1.1) * 1.2)
			n.rotation.y = t * 1.6
			continue
		if crows_stare and c.kind == 1:
			# ทุกตัวหยุดเดิน หันหาม่านผืนที่สอง
			n.position = c.home
			n.rotation.y = PI / 2 if dusk else PI
			continue
		if c.kind == 0:
			n.rotation.y = 0.6 * roundf(sin(t * 0.7))
		elif c.kind == 1:
			var q: Vector3 = c.home + Vector3(sin(t * 0.35) * 0.9, 0, cos(t * 0.27) * 0.7)
			var hop := maxf(0.0, sin(t * 5.0)) * 0.07
			n.rotation.y = atan2(cos(t * 0.35), -sin(t * 0.27))
			n.position = q + Vector3(0, hop, 0)
		else:
			var r := 2.6 + sin(t * 0.3) * 0.2 * _fly
			var a := t * 0.7
			n.position = c.home + Vector3(cos(a) * r, sin(t * 1.3) * 0.3, sin(a) * r * 0.7)
			n.rotation.y = -a
			for i in 2:
				(c.wings[i] as Node3D).rotation.z = sin(t * 9.0) * 0.7 * (1.0 if i else -1.0)

# ---------- ข้างในบ้านของเล่น ----------

const PEEK := Vector3(0, -60, 0)
const FLOOR1 := 0.155
const FLOOR2 := 1.82
var peek_cam := Vector3(0, 1.55, 3.6)

const PEEK_K := 10.0

## ข้างในจริง: บ้านของเล่นหลังเดิมหันด้านเปิดเข้าหากล้อง เห็นสองชั้น ของข้างในเป็นชุดเดียวกับบ้านของเธอ
func _peek_house() -> void:
	var m: Node3D = (load("res://models/set/toy_house.glb") as PackedScene).instantiate()
	_peek.add_child(m)
	m.scale = Vector3.ONE * PEEK_K
	m.rotation_degrees.y = 180
	_glow_panes(m, Color(0.95, 0.96, 0.88), 0.9)
	_box(Vector3(30, 0.1, 14), Vector3(0, -0.05, 0), Color(0.20, 0.21, 0.34) if dusk else Color(0.24, 0.31, 0.10), _peek)
	_box(Vector3(30, 14, 0.1), Vector3(0, 6, -4.5), Color(0.33, 0.31, 0.46) if dusk else Color(0.40, 0.40, 0.37), _peek)
	var day_sky := _box(Vector3(5.3, 3.1, 0.02), Vector3(0, 1.75, -1.75), Color(0.93, 0.95, 0.88), _peek)
	(day_sky.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for y in [1.25, 2.9]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, y, 2.6)
		l.omni_range = 5.5
		l.light_energy = 0.8
		l.light_color = Color(1.0, 0.86, 0.66)
		_peek.add_child(l)
	# วันที่ 1 ว่างเปล่า / 2 มีของแต่ไม่มีคน / 3 เด็กยืนหันหลัง / 4 เด็กก้มส่องบ้านที่เล็กกว่า
	# 5 เธอหันมา / 6 เหลือเก้าอี้ตัวเดียว / 7 ว่างเปล่าอีกครั้ง / 8 เก้าอี้สองตัวรออยู่
	for d in 8:
		var n := Node3D.new()
		n.set_meta("day", d + 1)
		_peek.add_child(n)
		if d in [0, 6]:
			continue
		_peek_prop(n, "bed", 1.45, Vector3(-1.75, FLOOR2, -0.2), 90)
		_peek_prop(n, "tree", 1.5, Vector3(1.5, FLOOR2, -0.4), 180)
		_peek_prop(n, "armchair", 0.7, Vector3(-0.98, FLOOR1, 0.1), 90)
		if d != 5:
			_peek_prop(n, "armchair", 0.7, Vector3(0.98 if d != 3 else 1.75, FLOOR1, 0.1 if d != 3 else -0.3), -90)
		if not d in [2, 3, 4]:
			continue
		var doll: Node3D = (load("res://models/meiti.glb") as PackedScene).instantiate()
		doll.scale = Vector3.ONE * 0.7
		n.add_child(doll)
		var ap: AnimationPlayer = doll.find_child("AnimationPlayer", true, false)
		ap.play("Idle")
		ap.advance(2.0)
		ap.pause()
		if d == 2:
			doll.position = Vector3(0.0, FLOOR1, -0.55)
			doll.rotation_degrees.y = 180
		elif d == 3:
			doll.position = Vector3(0.35, FLOOR1, 0.75)
			doll.rotation_degrees.y = 180
			_peek_prop(n, "toy_house", 0.5, Vector3(0.35, FLOOR1, -0.25), 0)
		else:
			doll.position = Vector3(0, FLOOR1, 0.85)

func _peek_prop(n: Node3D, id: String, h: float, p: Vector3, yaw: float) -> void:
	var m := load_fit(id, h)
	if m:
		n.add_child(m)
		m.position = p
		m.rotation_degrees.y = yaw

func _peek_room() -> void:
	_peek.position = PEEK
	add_child(_peek)
	if ResourceLoader.exists("res://models/set/toy_house.glb"):
		peek_cam = Vector3(0, 2.15, 7.4)
		_peek_house()
		return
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
			marks.append(_box(Vector3(0.035, 0.11, 0.035), Vector3(9.7 + sx * 0.66, 0.1 + k * 0.17, -0.55), GLOW))
	for k in 7:
		marks.append(_box(Vector3(0.11, 0.035, 0.035), Vector3(9.1 + k * 0.2, 1.24, -0.55), GLOW))
	for s in [["ที่ของฉัน", Vector3(9.7, 1.5, -0.55), 0.0045], ["ซ่อมแล้ว", Vector3(-15.3, UP + 2.2, -2.0), 0.0055],
			["ใส่น้ำตรงนี้", Vector3(-25, 0.9, -15.6) if dusk else Vector3(-20, 0.9, -13.4), 0.012], ["ทางนี้", Vector3(43.5, 2.6, -37.4) if _maze_real else Vector3(26.2, 2.2, -21.6), 0.012],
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
