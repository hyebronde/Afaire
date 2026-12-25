class_name Odd
extends Node3D
## ความพิศวงของแต่ละวัน: ปลา โคม เมฆ บัว ดวงตา รอยซ่อม และฉากพิเศษ
## main.gd เรียก setup_day(), look_around(), unlock() ส่วนข้อความอยู่ใน data.gd

const UP := World.UP
const EYE_AT := Vector3(0, 2.7, -8.6)
const ROOM := Vector3(0, -90, 0)       ## ห้องที่ยังวาดไม่เสร็จในวันที่ 8
const FINGER_AT := Vector3(-30.0, 6.6, 0.9)
const CLOUD_LOW := 1.6

var w: World
var day := 1
var unlocked := false
var seen := {}
var red := 0.0                          ## เรือนกระจกสีแดง 0 ถึง 1
var red_goal := 0.0
var lit: Array[float] = []              ## ความสว่างของโคมแต่ละใบ
var lit_goal: Array[float] = []
var flick := {}                         ## โคมใบไหนกำลังกระพริบ
var breathing := false                  ## โคมกับม่านหายใจ
var fish_mode := "home"
var fish_at: Array[Vector3] = []
var fish_dir: Array[float] = []
var fish_still := false
var loose := -1                         ## ปลาที่ย้ายที่ตอนไม่มีใครมอง
var eye := MeshInstance3D.new()
var eye_mat: ShaderMaterial
var room := Node3D.new()
var _paper: Array = []                  ## กระดาษโคม: วัสดุ
var _t := 0.0
var _maze_cloud: Node3D
var _maze_goal := CLOUD_LOW
var _rain_cloud: Node3D
var _rain: CPUParticles3D
var _letters := Node3D.new()
var _trail := Node3D.new()
var _fix := Node3D.new()                ## รอยซ่อมของวันที่ 5
var _dents := Node3D.new()              ## รอยขาเก้าอี้บนพรม
var _dust := Node3D.new()
var _shade: MeshInstance3D              ## เงาที่พาดผ่านเพดานน้ำ
var _shade_low: MeshInstance3D
var _fingers := Node3D.new()
var _rings: Array[MeshInstance3D] = []
var _green_mats: Array = []
var _lotus_nodes: Array[Node3D] = []
var _drape: Array[ShaderMaterial] = []
var tap := 0.0
var drape_open := 0.0
var crows_up := 0.0
var stage := Vector3.ZERO               ## ตำแหน่งเธอ ให้ดวงตามองตาม
var loose_n := 0
const LOOSE := [Vector3(13.6, 2.2, -2.6), Vector3(-5.2, 3.0, 0.4), Vector3(-18.2, 2.9, 1.2), Vector3(-21.0, UP + 2.4, 0.6), Vector3(1.6, 2.2, -11.5), Vector3(-22.5, 1.0, -15.5), Vector3(4.2, 1.9, -0.6), Vector3(8.4, 2.4, 1.4)]
const LOOSE_ZONE := ["tea", "hall", "empty", "bedroom", "lawn", "pond", "hall", "tea"]

func setup(world: World) -> void:
	w = world
	for i in w._fish.size():
		fish_at.append(w._fish[i][1])
		fish_dir.append(0.0)
	for i in w.lamps.size():
		lit.append(1.0)
		lit_goal.append(1.0)
	for n in [_letters, _trail, _fix, _dents, _dust, _fingers, room]:
		add_child(n)
	_build_eye()
	_build_clouds()
	_build_letters()
	_build_fixes()
	_build_dust()
	_build_fingers()
	_build_room()
	_collect_green()
	for n: Node3D in w.find_children("*Closed*", "MeshInstance3D", true, false) + w.find_children("*Peltate*", "MeshInstance3D", true, false):
		_lotus_nodes.append(n)

# ---------- แต่ละวัน ----------

func setup_day(d: int, keep: bool) -> void:
	day = d
	unlocked = false
	if not keep:
		seen = {}
	red = 0.0
	red_goal = 0.0
	tap = 0.0
	drape_open = 0.0
	crows_up = 0.0
	flick = {}
	breathing = d == 4
	fish_still = d == 7
	fish_mode = {4: "hall", 6: "huddle", 8: "trail", 9: "trail"}.get(d, "home")
	loose = 6 if d in [2, 3] else -1
	loose_n = 0 if d == 2 else 1
	var n: int = [9, 8, 7, 6, 5, 3, 3, 1, 9][clampi(d, 1, 9) - 1]
	var order := [8, 0, 6, 2, 7, 1, 5, 4, 3]     # ดับเรียงจากขอบเข้ามา ใบต่ำสุดอยู่ท้ายสุด
	for i in lit.size():
		lit_goal[order[i]] = 0.0 if i < 9 - n else 1.0
		lit[order[i]] = lit_goal[order[i]]
	if d == 1:
		flick[4] = 1.0
	elif d == 3:
		flick[2] = 1.0
	_place_fish(true)
	_maze_cloud.visible = d == 3
	_maze_goal = CLOUD_LOW
	_maze_cloud.position.y = CLOUD_LOW
	_letters.visible = false
	_trail.visible = false
	_rain_cloud.visible = d == 6
	_rain.emitting = d == 6
	_fix.visible = d == 5
	_dust.visible = d == 7
	_shade.visible = d == 4
	_fingers.visible = false
	eye.visible = false
	room.visible = false
	w.lotus_look(d)
	for l in _lotus_nodes:
		var dead := d in [6, 7]
		l.scale.y = 0.42 if dead else 1.0
		l.position.y = -0.43 * 0.58 if dead else 0.0
	w.quiet = d == 7
	w.chair2_gone(d in [6, 7])
	_dents.visible = d in [6, 7]
	w.toy_light(not d in [1, 4, 7])
	w.crows_stare = d == 1
	w.crows_gone = d == 8
	_paint_green()

## ปลดล็อกเหตุการณ์หลักของวัน หลังเห็นของแปลกครบ
func unlock() -> void:
	if unlocked:
		return
	unlocked = true
	match day:
		1, 4:
			w.toy_light(true)
		3:
			_maze_goal = 9.5
			_letters.visible = true
			_lay_trail()
			_trail.visible = true
		6:
			_fingers.visible = true

func done_event() -> void:
	if day == 3:
		_trail.visible = false

## ย้ายปลาหลงฝูงไปที่ใหม่ ตอนเธอออกจากห้องนั้นแล้ว
func shift_loose(zone_now: String) -> void:
	if loose < 0:
		return
	for k in LOOSE.size():
		loose_n = (loose_n + 1) % LOOSE.size()
		if LOOSE_ZONE[loose_n] != zone_now:
			break
	fish_at[loose] = LOOSE[loose_n]
	(w._fish[loose][0] as Node3D).position = fish_at[loose]

## ฝูงปลาแหวกทางให้ดวงตา
func part_fish() -> void:
	for i in fish_at.size():
		var s := 1.0 if fish_at[i].x >= 0.0 else -1.0
		fish_at[i].x = s * (absf(fish_at[i].x) * 0.55 + 2.0)

func _place_fish(jump: bool) -> void:
	for i in w._fish.size():
		var home: Vector3 = w._fish[i][1]
		var at := home
		var look := 0.0
		match fish_mode:
			"hall":
				# ทั้งฝูงลอยอยู่ในโถง หันหาม่าน
				at = Vector3(-2.6 + (i % 6) * 0.95 + (i / 6) * 0.22, 2.1 + (i / 6) * 0.62 + sin(i * 2.1) * 0.18, 0.9 - (i % 5) * 0.34)
				look = PI
			"huddle":
				at = Vector3(-31.6 + (i % 4) * 0.22, 0.6 + (i / 4) * 0.3, -1.2 + (i % 3) * 0.2)
				look = -PI / 2
			"trail":
				# เรียงแถวนำทางไปบ้านอีกหลัง
				at = Vector3(sin(i * 0.9) * 0.9, 1.5 + sin(i * 1.7) * 0.35, -7.0 - i * 1.55)
				look = PI
		if i == loose:
			at = LOOSE[loose_n]
		fish_at[i] = at
		fish_dir[i] = look
		if jump:
			(w._fish[i][0] as Node3D).position = at

# ---------- ทุกเฟรม ----------

func _process(delta: float) -> void:
	_t += delta
	var night := smoothstep(0.82, 0.97, w.now_t)
	# ปลา
	for i in w._fish.size():
		var n: Node3D = w._fish[i][0]
		var ft := _t * 0.55 + i * 1.9
		var amp := 0.0 if fish_still else (0.03 if fish_mode == "huddle" else 1.0)
		var goal := fish_at[i] + Vector3(sin(ft) * 0.10, sin(ft * 1.3) * 0.05, cos(ft * 0.8) * 0.10) * amp
		n.position = n.position.lerp(goal, 1.0 - exp(-delta * 1.4)) if not fish_still else fish_at[i]
		var turn: float = w._fish[i][2]
		if fish_mode != "home" or i == loose:
			turn = fish_dir[i] - w._fish[i][3]
		n.rotation.y = turn + sin(ft) * 0.22 * amp
		# ตัวที่ออกมานอกห้องดูใหญ่ขึ้น จะได้เห็นชัดจากไกล
		n.scale = Vector3.ONE * (2.1 if fish_mode in ["hall", "trail"] or i == loose else 1.0)
	# โคม
	var breath := 0.5 + 0.5 * sin(_t * 1.5)
	var sum := 0.0
	var many := 0.0
	for i in lit.size():
		lit[i] = move_toward(lit[i], lit_goal[i], delta * 2.0)
		var v := lit[i]
		many += lit[i]
		if breathing:
			v *= lerpf(0.06, 1.0, breath)
		if flick.has(i):
			v *= 0.05 if sin(_t * 13.0 + i) * sin(_t * 7.3 + i * 2.0) > 0.1 else 1.0
		sum += v
		var m: StandardMaterial3D = w.lamps[i][1]
		m.emission_energy_multiplier = w.lamps[i][2] * v * lerpf(1.0, 1.5, night)
		m.albedo_color = (w.lamps[i][3] as Color).darkened(0.55 * (1.0 - v))
	if w._lantern:
		w._lantern.light_energy = lerpf(0.7, 1.6, night) * (sum / maxf(many, 0.01)) * clampf(many * 2.0, 0.0, 1.0) * lerpf(0.5, 1.0, many / 9.0)
	# ม่านหายใจตอนยังปิดอยู่
	if day == 4 and w.curtain_open < 0.02:
		for d in w._drapes:
			d.scale.z = 1.0 - 0.42 * breath
	else:
		for d in w._drapes:
			d.scale.z = 1.0
	# เมฆ
	if _maze_cloud.visible:
		_maze_cloud.position.y = move_toward(_maze_cloud.position.y, _maze_goal, delta * 1.3)
		_maze_cloud.rotation.y = _t * 0.05
		_maze_cloud.scale = Vector3.ONE * clampf(remap(_maze_cloud.position.y, 6.0, 9.5, 1.0, 0.35), 0.35, 1.0)
	if _letters.visible:
		for i in _letters.get_child_count():
			var l: Node3D = _letters.get_child(i)
			var a := i * TAU / 7.0 + _t * 0.12
			l.position = w.MAZE_C3 + Vector3(cos(a) * 2.7, 1.25 + sin(_t * 0.9 + i) * 0.13, sin(a) * 2.7)
			l.rotation = Vector3(-0.5, -a, 0.12 * sin(_t + i))
	if _rain_cloud.visible:
		_rain_cloud.position = Vector3(-1.8 + sin(_t * 0.13) * 1.2, 4.9, 0.6)
	if _shade.visible:
		var sx := sin(_t * 0.42) * 6.5
		_shade.position = Vector3(-30.0 + sx, 5.98, 0.9)
		_shade_low.position = Vector3(-30.0 + sx, 0.235, 0.9)
		_shade_low.visible = absf(sx) < 1.3
		if w.annex_light:
			w.annex_light.light_energy = 1.5 * lerpf(0.12, 1.0, smoothstep(0.8, 3.4, absf(sx)))
	elif w.annex_light:
		w.annex_light.light_energy = 1.5
	if not _shade.visible:
		_shade_low.visible = false
	# นิ้วเคาะเพดานน้ำ
	if _fingers.visible:
		var beat := fmod(_t, 2.4)
		var hit := 0.0
		for q in [0.2, 0.62, 1.04]:
			hit = maxf(hit, exp(-absf(beat - q) * 16.0))
		tap = hit
		for i in _fingers.get_child_count():
			var f: Node3D = _fingers.get_child(i)
			f.position.y = 0.16 - (hit if i == 1 else hit * 0.45) * 0.46
		for i in _rings.size():
			var age := fmod(_t - 0.2 - i * 0.42 + 2.4, 2.4)
			_rings[i].scale = Vector3(0.3 + age * 1.1, 1, 0.3 + age * 1.1)
			(_rings[i].material_override as StandardMaterial3D).albedo_color.a = clampf(0.75 - age * 0.36, 0.0, 1.0)
	# ดวงตามองตาม
	if eye.visible:
		var to := (stage + Vector3(0, 1.3, 0) - EYE_AT).normalized()
		eye_mat.set_shader_parameter("look", Vector3(to.x * 1.25, to.y * 0.8, to.z).normalized())
		var bl := fmod(_t, 5.2)
		eye_mat.set_shader_parameter("lid", maxf(smoothstep(0.0, 0.12, bl) * (1.0 - smoothstep(0.16, 0.34, bl)), 0.16))
	# เรือนกระจกแดง และม่านผืนที่สอง
	if not is_equal_approx(red, red_goal):
		red = move_toward(red, red_goal, delta * 1.8)
		_paint_green()
	for m in _drape:
		m.set_shader_parameter("open", drape_open)
	w.crows_up = crows_up

# ---------- ฉากและของแปลก ----------

func _build_eye() -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec3 look = vec3(0.0, 0.0, 1.0);
uniform float lid = 0.0;
varying vec3 dir;
float hash(float n) { return fract(sin(n) * 43758.5453); }
void vertex() { dir = normalize(VERTEX); }
void fragment() {
	vec3 d = normalize(dir);
	vec3 l = normalize(look);
	float a = acos(clamp(dot(d, l), -1.0, 1.0));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), l));
	vec3 upv = cross(l, side);
	float th = atan(dot(d, upv), dot(d, side));
	float k = (th + PI) / TAU * 96.0;
	float ray = mix(hash(floor(k)), hash(mod(floor(k) + 1.0, 96.0)), fract(k));
	vec3 white = mix(vec3(0.86, 0.83, 0.88), vec3(0.62, 0.50, 0.62), smoothstep(0.5, 1.3, a));
	vec3 iris = mix(vec3(0.30, 0.17, 0.13), vec3(0.72, 0.47, 0.30), ray * 0.65 + smoothstep(0.16, 0.42, a) * 0.3);
	iris *= 1.0 - smoothstep(0.38, 0.47, a) * 0.75;
	vec3 c = mix(iris, white, smoothstep(0.455, 0.475, a));
	c = mix(vec3(0.02, 0.015, 0.03), c, smoothstep(0.165, 0.18, a));
	// แสงสะท้อนรูปหน้าต่าง
	vec2 g = vec2(dot(d, side), dot(d, upv)) - vec2(-0.13, 0.15);
	float win = step(abs(g.x), 0.075) * step(abs(g.y), 0.095) * step(0.007, abs(g.x)) * step(0.007, abs(g.y));
	c = mix(c, vec3(0.95, 0.96, 1.0), win * 0.9);
	// เปลือกตา
	float top = mix(0.80, -0.35, lid);
	float bot = mix(-0.80, -0.35, lid);
	float ln = d.y + abs(d.x) * 0.25;
	vec3 skin = mix(vec3(0.60, 0.44, 0.46), vec3(0.42, 0.28, 0.34), smoothstep(0.0, 0.5, abs(d.y)));
	c = mix(c, vec3(0.05, 0.03, 0.05), smoothstep(top - 0.05, top - 0.02, ln));
	c = mix(c, skin, smoothstep(top, top + 0.015, ln));
	c = mix(c, skin, 1.0 - smoothstep(bot - 0.015, bot, d.y - abs(d.x) * 0.2));
	ALBEDO = c;
}"""
	eye_mat = ShaderMaterial.new()
	eye_mat.shader = sh
	var s := SphereMesh.new()
	s.radius = 3.6
	s.height = 7.2
	s.radial_segments = 64
	s.rings = 32
	eye.mesh = s
	eye.material_override = eye_mat
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(eye)
	eye.position = EYE_AT
	eye.visible = false

func _cloud(n: int, spread: Vector3, r: float, c: Color, sd: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 20
	ball.rings = 10
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ball
	mm.instance_count = n
	for i in n:
		var a := rng.randf() * TAU
		var q := sqrt(rng.randf())
		var p := Vector3(cos(a) * q * spread.x, rng.randf_range(-0.4, 1.0) * spread.y * (1.0 - q * 0.6), sin(a) * q * spread.z)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.15, 0.85, 1.0) * r * rng.randf_range(0.65, 1.25)), p))
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded;
uniform vec3 tint : source_color;
varying vec3 wn;
varying float h;
void vertex() { wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); h = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y; }
void fragment() {
	float up = wn.y * 0.5 + 0.5;
	float side = clamp(dot(wn, normalize(vec3(-0.5, 0.4, 0.6))), 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = tint * (0.42 + 0.34 * up + 0.26 * side + 0.16 * rim);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tint", c)
	var f := MultiMeshInstance3D.new()
	f.multimesh = mm
	f.material_override = m
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var h := Node3D.new()
	h.add_child(f)
	add_child(h)
	return h

func _build_clouds() -> void:
	_maze_cloud = _cloud(46, Vector3(3.6, 1.5, 3.6), 1.15, Color(0.82, 0.80, 0.94), 3)
	_maze_cloud.position = Vector3(World.MAZE_C.x, CLOUD_LOW, World.MAZE_C.y)
	_rain_cloud = _cloud(26, Vector3(1.9, 0.5, 0.9), 0.55, Color(0.46, 0.46, 0.62), 8)
	_rain = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.34)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.80, 0.88, 1.0, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	_rain.mesh = q
	_rain.amount = 130
	_rain.lifetime = 0.75
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(1.8, 0.05, 0.8)
	_rain.direction = Vector3.DOWN
	_rain.spread = 0.0
	_rain.gravity = Vector3.ZERO
	_rain.initial_velocity_min = 6.0
	_rain.initial_velocity_max = 6.6
	_rain.emitting = false
	_rain_cloud.add_child(_rain)
	# เงาใหญ่บนเพดานน้ำของวันที่ 4
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.02, 0.03, 0.08, 0.82)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shade = w._cyl(1.7, 0.02, Vector3(-30, 5.98, 0.9), Color.BLACK, self)
	_shade.material_override = sm
	_shade.scale = Vector3(1.0, 1.0, 0.75)
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade_low = w._cyl(1.5, 0.004, Vector3(-30, 0.235, 0.9), Color.BLACK, self)
	_shade_low.material_override = sm.duplicate()
	(_shade_low.material_override as StandardMaterial3D).albedo_color.a = 0.45
	_shade_low.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_letters() -> void:
	for i in 7:
		var l := w._box(Vector3(0.46, 0.015, 0.32), Vector3.ZERO, Color(0.96, 0.94, 0.88), _letters)
		var m := l.material_override as StandardMaterial3D
		m.emission_enabled = true
		m.emission = Color(0.9, 0.86, 0.74)
		m.emission_energy_multiplier = 0.35
		w._cyl(0.035, 0.02, Vector3(0, 0.004, 0), Color(0.55, 0.16, 0.18), l)
	_letters.visible = false

## เศษกระดาษนำทางจากประตูเขาวงกตไปน้ำพุ
func _lay_trail() -> void:
	if _trail.get_child_count() > 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var from := Vector3(10.4, 0, -14.8)
	var pts := [from] + w.route(from, w.spots["letters"].at)
	var left := 0.0
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var n := a.distance_to(b)
		while left < n:
			var p := a.lerp(b, left / n) + Vector3(rng.randf_range(-0.22, 0.22), 0.03, rng.randf_range(-0.22, 0.22))
			var s := w._box(Vector3(0.22, 0.012, 0.16), p, Color(0.97, 0.95, 0.90), _trail)
			s.rotation = Vector3(rng.randf_range(-0.15, 0.15), rng.randf() * TAU, rng.randf_range(-0.15, 0.15))
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var m := s.material_override as StandardMaterial3D
			m.emission_enabled = true
			m.emission = Color(0.85, 0.82, 0.78)
			m.emission_energy_multiplier = 0.45
			left += 1.7
		left -= n

func _torus(r: float, t: float, p: Vector3, c: Color, parent: Node3D) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r - t
	m.outer_radius = r + t
	return w._mesh(m, p, c, parent)

## รอยซ่อม 5 จุดของวันที่ 5
func _build_fixes() -> void:
	# 1 ลวดพันลำต้นในห้องนอน
	for i in 7:
		var r := _torus(0.50 - i * 0.012, 0.016, Vector3(-15.62 - i * 0.045, UP + 1.02 + i * 0.085, -2.5), Color(0.72, 0.52, 0.34), _fix)
		r.rotation_degrees = Vector3(7.0 * (1 if i % 2 else -1), i * 40.0, -16)
		(r.material_override as StandardMaterial3D).metallic = 0.5
	# 2 เส้นดินสอร่างกระจกสี บนกำแพงใต้ชานบันได
	var pen := Color(0.14, 0.13, 0.19)
	var at := Vector3(-8.75, 1.95, -4.085)
	for x in [-1.05, 0.0, 1.05]:
		w._box(Vector3(0.018, 2.5, 0.006), at + Vector3(x, 0, 0), pen, _fix).rotation_degrees.z = 0.8 * x
	for y in [-1.25, -0.4, 0.45]:
		w._box(Vector3(2.5, 0.018, 0.006), at + Vector3(0, y, 0), pen, _fix).rotation_degrees.z = 0.5
	for k in 14:
		var a := PI * k / 13.0
		var s := w._box(Vector3(0.25, 0.018, 0.006), at + Vector3(cos(a) * 1.05, 0.45 + sin(a) * 1.0, 0), pen, _fix)
		s.rotation.z = a + PI / 2
	for f in [[-0.45, 0.75], [0.4, 0.95], [0.35, 0.05]]:
		for k in 5:
			var a := TAU * k / 5.0 + 0.3
			var s := w._box(Vector3(0.30, 0.016, 0.006), at + Vector3(f[0] + cos(a) * 0.17, f[1] + sin(a) * 0.17, 0), pen, _fix)
			s.rotation.z = a
	# 3 รอยนิ้วมือเด็กบนปลาแก้วตัวหนึ่ง
	var print_at := Node3D.new()
	print_at.name = "print"
	_fix.add_child(print_at)
	for k in 7:
		var r := _torus(0.004 + k * 0.0052, 0.0011, Vector3(0, -k * 0.0014, 0), Color(0.20, 0.26, 0.30), print_at)
		r.rotation_degrees.z = 90
		r.scale = Vector3(1.45, 1.0, 1.0)
	# 4 เทปกาวแปะรอยต่อบนท้องฟ้าเหนือบ่อ
	var sky := Node3D.new()
	_fix.add_child(sky)
	sky.position = Vector3(-21.5, 6.6, -33)
	for part in [[Vector3(0.10, 9.0, 0.02), Vector3(0, 0, 0), 4.0, Color(0.10, 0.09, 0.18, 0.95)], [Vector3(2.7, 0.8, 0.02), Vector3(0.1, 1.5, 0.05), 12.0, Color(0.93, 0.89, 0.72, 0.72)],
			[Vector3(2.5, 0.8, 0.02), Vector3(-0.1, -0.4, 0.05), -9.0, Color(0.93, 0.89, 0.72, 0.72)]]:
		var b := w._box(part[0], part[1], part[3], sky)
		b.rotation_degrees.z = part[2]
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := b.material_override as StandardMaterial3D
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
	# 5 กระดุมแทนหินบนทางไปเรือนกระจก
	var bt := Vector3(17.6, -0.07, -36)
	w._cyl(0.42, 0.07, bt, Color(0.80, 0.34, 0.36), _fix)
	_torus(0.38, 0.045, bt + Vector3(0, 0.03, 0), Color(0.86, 0.42, 0.42), _fix)
	for q in [Vector2(-0.11, -0.11), Vector2(0.11, -0.11), Vector2(-0.11, 0.11), Vector2(0.11, 0.11)]:
		w._cyl(0.045, 0.012, bt + Vector3(q.x, 0.036, q.y), Color(0.12, 0.08, 0.14), _fix)

func _build_dust() -> void:
	# รอยขาเก้าอี้
	for q in [Vector2(-0.36, -0.38), Vector2(0.36, -0.38), Vector2(-0.36, 0.38), Vector2(0.36, 0.38)]:
		w._cyl(0.075, 0.004, Vector3(9.7 + q.x, 0.02, -1.3 + q.y), Color(0.16, 0.05, 0.10), _dents)
	# ฝุ่นลอยนิ่งทั้งบ้าน กับฝุ่นบนโต๊ะชา
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var xf: Array = []
	for i in 420:
		var p := Vector3(rng.randf_range(-24, 17), rng.randf_range(0.3, 4.2), rng.randf_range(-3.4, 4.2))
		if i % 4 == 0:
			p = Vector3(rng.randf_range(-24, -13), UP + rng.randf_range(0.3, 4.2), rng.randf_range(-3.4, 4.2))
		xf.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.5, 1.3)), p))
	var s := SphereMesh.new()
	s.radius = 0.012
	s.height = 0.024
	s.radial_segments = 6
	s.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.84, 0.92)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = s
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.add_child(n)
	var film := w._box(Vector3(1.66, 0.004, 0.92), Vector3(11.6, 0.712, -0.98), Color(0.62, 0.60, 0.68, 0.72), _dust)
	(film.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

func _build_fingers() -> void:
	_fingers.position = Vector3(FINGER_AT.x, 5.98, FINGER_AT.z)
	for i in 3:
		var h := Node3D.new()
		_fingers.add_child(h)
		h.position = Vector3(0.28 if i == 1 else -0.05, 0.16, -0.72 + i * 0.72)
		var c := CapsuleMesh.new()
		c.radius = 0.30
		c.height = 3.0
		var f := w._mesh(c, Vector3(-1.13, 0.30, 0), Color(0.86, 0.60, 0.54), h)
		f.rotation_degrees.z = 75
		var fm := f.material_override as StandardMaterial3D
		fm.emission_enabled = true
		fm.emission = Color(0.62, 0.36, 0.36)
		fm.emission_energy_multiplier = 0.55
		# รอยพับข้อนิ้ว
		for q: float in [0.95, 1.03]:
			var fold := _torus(0.298, 0.012, Vector3(0.16 - q, 0.04 + q * 0.268 - 0.04, 0), Color(0.60, 0.36, 0.36), h)
			fold.rotation_degrees.z = 75
	for i in 3:
		var r := _torus(1.0, 0.018, Vector3(0, -0.02, 0.1), Color(0.85, 0.97, 1.0, 0.6), _fingers)
		var m := r.material_override as StandardMaterial3D
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		r.reparent(self)
		_rings.append(r)
	_fingers.visibility_changed.connect(func() -> void:
		for r in _rings: r.visible = _fingers.visible)
	_fingers.visible = false

## โถงที่ยังวาดไม่เสร็จ: กระดาษขาว เส้นดินสอ และสมุดที่เปิดค้างไว้
func _build_room() -> void:
	room.position = ROOM
	var paper := Color(0.93, 0.91, 0.88)
	var pen := Color(0.22, 0.20, 0.28)
	w._box(Vector3(26, 0.1, 16), Vector3(0, -0.05, 0), paper, room)
	w._box(Vector3(26, 12, 0.1), Vector3(0, 6, -4.2), paper, room)
	# เส้นร่างของบ้านหลังเดิม
	var z := -4.13
	for l in [[-6.0, 0.0, -6.0, 5.2], [6.0, 0.0, 6.0, 5.2], [-6.0, 5.2, 6.0, 5.2], [-1.45, 0.0, -1.45, 4.2], [1.45, 0.0, 1.45, 4.2], [-1.45, 4.2, 1.45, 4.2],
			[-4.7, 4.9, -0.6, 4.9], [0.6, 4.9, 4.7, 4.9], [3.0, 1.1, 4.8, 1.1], [3.0, 2.9, 4.8, 2.9], [3.0, 1.1, 3.0, 2.9], [4.8, 1.1, 4.8, 2.9], [3.9, 1.1, 3.9, 2.9], [3.0, 2.0, 4.8, 2.0]]:
		_line(Vector3(l[0], l[1], z), Vector3(l[2], l[3], z), pen)
	for k in 9:
		_line(Vector3(-5.6 + k * 0.42, 0.4 + k * 0.42, z), Vector3(-5.18 + k * 0.42, 0.4 + k * 0.42, z), pen)
		_line(Vector3(-5.18 + k * 0.42, 0.4 + k * 0.42, z), Vector3(-5.18 + k * 0.42, 0.82 + k * 0.42, z), pen)
	for k in 12:
		_line(Vector3(-6.0 + k * 1.1, 0.004, -4.1), Vector3(-9.0 + k * 1.65, 0.004, 5.0), pen)
	# ม่านที่ลงสีไว้แค่ครึ่งผืน
	for k in 5:
		w._cyl(0.14, 4.4, Vector3(-1.6 - k * 0.24, 2.55, -3.95), Color(0.93, 0.88, 0.80), room)
	for q in [Vector2(-1.7, 3.6), Vector2(-2.2, 2.9), Vector2(-1.8, 2.0), Vector2(-2.4, 1.3)]:
		w._ball(0.12, Vector3(q.x, q.y, -3.82), World.DOT, room).scale = Vector3(1, 1, 0.3)
	# สมุด ดินสอ และกรรไกร
	var b := Node3D.new()
	b.position = Vector3(0.7, 0.0, 0.9)
	b.rotation_degrees.y = -14
	room.add_child(b)
	w._box(Vector3(1.3, 0.05, 0.9), Vector3(0, 0.03, 0), Color(0.55, 0.20, 0.24), b)
	for s in [-1.0, 1.0]:
		w._box(Vector3(0.61, 0.04, 0.84), Vector3(s * 0.315, 0.07, 0), Color(0.98, 0.96, 0.91), b).rotation_degrees.z = s * 2.5
	for k in 4:
		w._box(Vector3(0.22, 0.006, 0.17), Vector3(-0.45 + (k % 2) * 0.27, 0.098, -0.2 + (k / 2) * 0.32), [Color(0.52, 0.55, 0.78), Color(0.72, 0.56, 0.74), Color(0.80, 0.44, 0.46), Color(0.42, 0.52, 0.62)][k], b)
	w._cyl(0.025, 0.7, Vector3(0.95, 0.03, 0.2), Color(0.86, 0.66, 0.30), b).rotation_degrees = Vector3(90, 40, 0)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 4.5, 4)
	l.omni_range = 14
	l.light_energy = 0.55
	l.light_color = Color(1.0, 0.95, 0.88)
	room.add_child(l)

func _line(a: Vector3, b: Vector3, c: Color) -> void:
	var m := w._box(Vector3(0.028, 0.012, a.distance_to(b)), (a + b) / 2, c, room)
	var d := (b - a).normalized()
	m.basis = Basis.looking_at(d, Vector3.FORWARD if absf(d.y) > 0.9 else Vector3.UP)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------- เรือนกระจก ----------

func _collect_green() -> void:
	if w.green_node == null:
		return
	for mi: MeshInstance3D in w.green_node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null:
				continue
			if m.resource_name.begins_with("Olive"):
				# ม่านเปิดได้: ดันผ้าออกไปหาขอบสองข้าง
				var sh := Shader.new()
				sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color;
uniform float open = 0.0;
uniform float edge = 2.9;
void vertex() {
	float s = sign(VERTEX.x);
	VERTEX.x = s * (edge - (edge - abs(VERTEX.x)) * (1.0 - open * 0.80));
}
void fragment() { ALBEDO = tint.rgb; ROUGHNESS = 0.9; }"""
				var sm := ShaderMaterial.new()
				sm.shader = sh
				mi.set_surface_override_material(i, sm)
				_drape.append(sm)
				_green_mats.append([sm, m.albedo_color, false])
			else:
				_green_mats.append([m, m.albedo_color, m.emission_enabled])
	for b: MeshInstance3D in w.green_back:
		var bm := b.material_override as StandardMaterial3D
		_green_mats.append([bm, bm.albedo_color, false])
	for l: OmniLight3D in w.green_light:
		_green_mats.append([l, l.light_color, false])

func _paint_green() -> void:
	for g: Array in _green_mats:
		var c: Color = g[1]
		var v := c.get_luminance()
		var r := Color(minf(v * 1.5 + 0.22, 1.0), v * 0.22, v * 0.26, c.a)
		var now := c.lerp(r, red)
		if g[0] is ShaderMaterial:
			g[0].set_shader_parameter("tint", now)
		elif g[0] is OmniLight3D:
			g[0].light_color = c.lerp(Color(1.0, 0.22, 0.20), red)
		else:
			g[0].albedo_color = now

## รอยนิ้วมืออยู่บนข้างลำตัวของปลาตัวที่ 22 ตามตำแหน่งจริงของมัน
func stick_print() -> void:
	var p := _fix.get_node("print") as Node3D
	p.reparent(w._fish[21][0], false)
	p.position = Vector3(0.048, 0.0, 0.0)
	_fix.visibility_changed.connect(func() -> void: p.visible = _fix.visible)
	p.visible = _fix.visible
