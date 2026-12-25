class_name Meiti
extends Node3D
## ตัวแทนเหม่ยตี้ ผมบ๊อบ โค้ตยาว กระเป๋าสะพาย ขยับแบบสต็อปโมชัน 12 เฟรมต่อวินาที

var body := Node3D.new()
var cam_prop := Node3D.new()
var moving := false
var _t := 0.0
var _yaw := 0.0

func _ready() -> void:
	add_child(body)
	_part(CylinderMesh.new(), Vector3(0, 0.62, 0), Vector3(0.62, 0.42, 0.52), Color(0.25, 0.25, 0.28))
	(body.get_child(0) as MeshInstance3D).mesh.top_radius = 0.26
	_ball(Vector3(0, 1.28, 0), Vector3(0.46, 0.46, 0.44), Color(0.93, 0.80, 0.70))
	_ball(Vector3(0, 1.36, -0.05), Vector3(0.58, 0.48, 0.52), Color(0.06, 0.06, 0.07))
	for x in [-0.19, 0.19]:
		_ball(Vector3(x, 1.25, -0.04), Vector3(0.22, 0.46, 0.42), Color(0.06, 0.06, 0.07))
	for x in [-0.09, 0.09]:
		_ball(Vector3(x, 1.25, 0.215), Vector3(0.04, 0.05, 0.03), Color(0.08, 0.07, 0.07))
	for x in [-0.12, 0.12]:
		_part(BoxMesh.new(), Vector3(x, 0.1, 0.03), Vector3(0.16, 0.2, 0.26), Color(0.40, 0.25, 0.15))
	_part(BoxMesh.new(), Vector3(-0.32, 0.62, 0.05), Vector3(0.12, 0.26, 0.32), Color(0.42, 0.24, 0.14))
	body.add_child(cam_prop)
	var c := _part(BoxMesh.new(), Vector3(0.1, 0.72, 0.28), Vector3(0.24, 0.15, 0.1), Color(0.75, 0.75, 0.74))
	c.reparent(cam_prop)
	cam_prop.visible = false

func _part(m: PrimitiveMesh, pos: Vector3, s: Vector3, c: Color) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.position = pos
	i.scale = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 1.0
	i.material_override = mat
	body.add_child(i)
	return i

func _ball(pos: Vector3, s: Vector3, c: Color) -> void:
	_part(SphereMesh.new(), pos, s, c)

func face(dir: Vector2) -> void:
	if dir.length() > 0.01:
		_yaw = atan2(dir.x, dir.y)

func _process(delta: float) -> void:
	_t += delta
	var stepped := floorf(_t * 12.0) / 12.0
	body.rotation.y = lerp_angle(body.rotation.y, _yaw, minf(delta * 10.0, 1.0))
	body.position.y = absf(sin(stepped * 9.0)) * 0.06 if moving else sin(stepped * 1.8) * 0.008
	body.rotation.z = sin(stepped * 9.0) * 0.05 if moving else 0.0
