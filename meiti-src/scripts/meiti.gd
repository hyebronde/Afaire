class_name Meiti
extends Node3D
## เหม่ยตี้ตัวจริง (models/meiti.glb) เล่นท่าแบบสต็อปโมชัน 12 เฟรมต่อวินาที

const SCALE := 0.84          ## โมเดลสูง 1.9 ในห้องนี้ให้สูงราว 1.6
const FPS := 12.0
const BLEND := 0.22

var body := Node3D.new()
var cam_prop := BoneAttachment3D.new()
var moving := false
var sitting := false
var seat_y := 0.0            ## ความสูงเบาะ ใช้ตอนนั่ง
var speed := 1.0

var _anim: AnimationPlayer
var _face: MeshInstance3D
var _yaw := 0.0
var _acc := 0.0
var _blink := 2.5
var _mood := ""
var _mood_t := 0.0

func _ready() -> void:
	add_child(body)
	var m: Node3D = (load("res://models/meiti.glb") as PackedScene).instantiate()
	m.scale = Vector3.ONE * SCALE
	body.add_child(m)
	_anim = m.find_child("AnimationPlayer", true, false)
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for a in ["Idle", "Walk"]:
		_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_face = m.find_child("METI_Face", true, false)
	var sk: Skeleton3D = m.find_child("Skeleton3D", true, false)
	cam_prop.bone_name = "chest"
	sk.add_child(cam_prop)
	var c := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.24, 0.15, 0.1)
	c.mesh = b
	c.position = Vector3(0, -0.02, 0.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.75, 0.74)
	c.material_override = mat
	var real := World.load_fit("camera", 0.34)
	if real:
		real.position = Vector3(0, -0.30, 0.27)
		real.rotation_degrees.y = 28
		cam_prop.add_child(real)
		# สายคล้องคอสองเส้น
		for sx: float in [-1.0, 1.0]:
			var a := Vector3(sx * 0.09, 0.17, 0.06)
			var z := Vector3(sx * 0.035, 0.02, 0.27)
			var strap := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(0.016, 0.006, a.distance_to(z))
			strap.mesh = sb
			var sm := StandardMaterial3D.new()
			sm.albedo_color = Color(0.32, 0.18, 0.10)
			strap.material_override = sm
			strap.transform = Transform3D(Basis.looking_at(z - a, Vector3.UP), (a + z) * 0.5)
			cam_prop.add_child(strap)
	else:
		cam_prop.add_child(c)
	cam_prop.visible = false
	_anim.play("Idle")

func face(dir: Vector2) -> void:
	if dir.length() > 0.01:
		_yaw = atan2(dir.x, dir.y)

func snap_face() -> void:
	body.rotation.y = _yaw

## แสดงสีหน้าชั่วครู่ เช่น Surprised, Sad, Smile, Sleepy
func feel(mood: String, secs := 2.0) -> void:
	_shape(_mood, 0.0)
	_mood = mood
	_mood_t = secs

func _shape(n: String, v: float) -> void:
	if n == "" or _face == null:
		return
	var i := _face.find_blend_shape_by_name(n)
	if i >= 0:
		_face.set_blend_shape_value(i, v)

func _process(delta: float) -> void:
	body.rotation.y = lerp_angle(body.rotation.y, _yaw, minf(delta * 10.0, 1.0))
	var want := "Sit" if sitting else ("Walk" if moving else "Idle")
	if _anim.current_animation != want and not (want == "Sit" and _anim.assigned_animation == "Sit"):
		_anim.play(want, BLEND)
	_anim.speed_scale = 1.35 * speed if want == "Walk" else 1.0
	_acc += delta
	if _acc < 1.0 / FPS:
		return
	_anim.advance(_acc)
	_blink -= _acc
	_mood_t -= _acc
	_acc = 0.0
	var shut := 1.0 if _blink < 0.0 else 0.0
	if _blink < -0.12:
		_blink = randf_range(2.0, 5.0)
	_shape("Blink_L", shut)
	_shape("Blink_R", shut)
	if _mood != "":
		_shape(_mood, clampf(_mood_t * 4.0, 0.0, 1.0))
		if _mood_t <= 0.0:
			_mood = ""
