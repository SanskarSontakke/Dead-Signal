class_name EnemyRig
extends Node3D

var enemy_type: String = "echo_stalker"
var body: Node3D
var limb_l: Node3D
var limb_r: Node3D
var rotor_l: Node3D
var rotor_r: Node3D
var core_mesh: MeshInstance3D
var status_light: MeshInstance3D
var laser_cone: MeshInstance3D
var _cone_mat: StandardMaterial3D
var _status_mat: StandardMaterial3D

func build(type: String) -> void:
	enemy_type = type
	for c in get_children():
		c.queue_free()

	body = Node3D.new()
	add_child(body)

	if type == "echo_stalker":
		var shell := WeaponModel.make_mat(Color(0.11, 0.12, 0.14), 0.1, 0.82)
		var crim := WeaponModel.make_mat(Color(0.90, 0.16, 0.16), 0.0, 0.35, Color(0.95, 0.18, 0.18), 1.3)
		WeaponModel.add_box(body, Vector3(0.55, 0.88, 0.44), Vector3(0, 1.05, 0), shell, Vector3(-16, 0, 0))
		WeaponModel.add_box(body, Vector3(0.36, 0.32, 0.38), Vector3(0, 1.62, -0.18), shell)
		# Pulsing crimson acoustic crests
		WeaponModel.add_box(body, Vector3(0.58, 0.08, 0.14), Vector3(0, 1.72, -0.22), crim)
		core_mesh = WeaponModel.add_box(body, Vector3(0.24, 0.24, 0.14), Vector3(0, 1.18, -0.26), crim)

		limb_l = Node3D.new()
		limb_l.position = Vector3(-0.34, 1.1, -0.05)
		body.add_child(limb_l)
		WeaponModel.add_box(limb_l, Vector3(0.12, 0.85, 0.14), Vector3(0, -0.40, -0.12), shell, Vector3(-24, 0, 0))

		limb_r = Node3D.new()
		limb_r.position = Vector3(0.34, 1.1, -0.05)
		body.add_child(limb_r)
		WeaponModel.add_box(limb_r, Vector3(0.12, 0.85, 0.14), Vector3(0, -0.40, -0.12), shell, Vector3(-24, 0, 0))

		# Hind legs
		WeaponModel.add_box(body, Vector3(0.15, 0.72, 0.16), Vector3(-0.20, 0.38, 0.10), shell)
		WeaponModel.add_box(body, Vector3(0.15, 0.72, 0.16), Vector3(0.20, 0.38, 0.10), shell)

		_status_mat = WeaponModel.make_mat(Color(0.35, 0.42, 0.50), 0.0, 0.3, Color(0.35, 0.42, 0.50), 0.6)
		status_light = WeaponModel.add_box(self, Vector3(0.12, 0.12, 0.12), Vector3(0, 2.02, 0), _status_mat)

	elif type == "tunnel_lurker":
		var shell := WeaponModel.make_mat(Color(0.14, 0.12, 0.16), 0.15, 0.80)
		var amber := WeaponModel.make_mat(Color(0.98, 0.45, 0.09), 0.0, 0.35, Color(0.98, 0.45, 0.09), 1.3)
		WeaponModel.add_box(body, Vector3(0.68, 0.46, 0.88), Vector3(0, 0.48, 0), shell)
		WeaponModel.add_box(body, Vector3(0.16, 0.20, 0.65), Vector3(0, 0.78, 0.06), amber)
		core_mesh = WeaponModel.add_box(body, Vector3(0.32, 0.22, 0.22), Vector3(0, 0.58, -0.52), amber)

		limb_l = Node3D.new()
		limb_l.position = Vector3(-0.42, 0.42, -0.18)
		body.add_child(limb_l)
		WeaponModel.add_box(limb_l, Vector3(0.16, 0.52, 0.18), Vector3(0, -0.22, 0), shell)

		limb_r = Node3D.new()
		limb_r.position = Vector3(0.42, 0.42, -0.18)
		body.add_child(limb_r)
		WeaponModel.add_box(limb_r, Vector3(0.16, 0.52, 0.18), Vector3(0, -0.22, 0), shell)

		_status_mat = WeaponModel.make_mat(Color(0.35, 0.42, 0.50), 0.0, 0.3, Color(0.35, 0.42, 0.50), 0.6)
		status_light = WeaponModel.add_box(self, Vector3(0.12, 0.12, 0.12), Vector3(0, 1.25, 0), _status_mat)

	else: # patrol_drone
		var armor := WeaponModel.make_mat(Color(0.62, 0.66, 0.70), 0.65, 0.38)
		var dark := WeaponModel.make_mat(Color(0.18, 0.22, 0.28), 0.5, 0.55)
		var core_m := WeaponModel.make_mat(Color(0.96, 0.65, 0.14), 0.0, 0.2, Color(0.96, 0.65, 0.14), 1.8)
		WeaponModel.add_box(body, Vector3(0.86, 0.44, 0.92), Vector3(0, 2.0, 0), armor)
		WeaponModel.add_box(body, Vector3(1.45, 0.10, 0.24), Vector3(0, 2.05, 0), dark)
		core_mesh = WeaponModel.add_cyl(body, 0.20, 0.18, Vector3(0, 2.0, 0.52), core_m)

		rotor_l = Node3D.new()
		rotor_l.position = Vector3(-0.74, 2.15, 0)
		body.add_child(rotor_l)
		WeaponModel.add_box(rotor_l, Vector3(0.56, 0.03, 0.09), Vector3.ZERO, dark)

		rotor_r = Node3D.new()
		rotor_r.position = Vector3(0.74, 2.15, 0)
		body.add_child(rotor_r)
		WeaponModel.add_box(rotor_r, Vector3(0.56, 0.03, 0.09), Vector3.ZERO, dark)

		# Volumetric-style sweeping laser scan cone
		var cone_mesh := CylinderMesh.new()
		cone_mesh.top_radius = 0.20
		cone_mesh.bottom_radius = 3.8
		cone_mesh.height = 15.0
		cone_mesh.radial_segments = 14
		_cone_mat = StandardMaterial3D.new()
		_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cone_mat.albedo_color = Color(0.96, 0.65, 0.14, 0.16)
		_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

		laser_cone = MeshInstance3D.new()
		laser_cone.mesh = cone_mesh
		laser_cone.material_override = _cone_mat
		laser_cone.position = Vector3(0, 1.85, -7.8)
		laser_cone.rotation_degrees = Vector3(90, 0, 0)
		body.add_child(laser_cone)

		_status_mat = WeaponModel.make_mat(Color(0.96, 0.65, 0.14), 0.0, 0.2, Color(0.96, 0.65, 0.14), 1.4)
		status_light = WeaponModel.add_box(self, Vector3(0.16, 0.16, 0.16), Vector3(0, 2.48, 0), _status_mat)

func set_ai_state(state: String) -> void:
	var c := Color(0.35, 0.42, 0.50)
	match state:
		"SUSPICIOUS": c = Color(0.96, 0.65, 0.14)
		"COMBAT": c = Color(0.94, 0.27, 0.27)
		"STUNNED": c = Color(0.13, 0.83, 0.93)
		"SEARCH": c = Color(0.98, 0.80, 0.15)
	if _status_mat != null:
		_status_mat.albedo_color = c
		_status_mat.emission = c
	if _cone_mat != null:
		_cone_mat.albedo_color = Color(c.r, c.g, c.b, 0.22 if state == "COMBAT" else 0.14)
	if laser_cone != null:
		laser_cone.visible = state != "STUNNED"

func animate(t: float, state: String) -> void:
	if enemy_type == "patrol_drone":
		body.position.y = sin(t * 2.8) * 0.14
		if rotor_l != null:
			rotor_l.rotation.y = t * 18.0
		if rotor_r != null:
			rotor_r.rotation.y = -t * 18.0
	elif limb_l != null and limb_r != null:
		var spd := 12.0 if state == "COMBAT" else 4.5
		var amp := 0.48 if state == "COMBAT" else 0.18
		limb_l.rotation.x = sin(t * spd) * amp
		limb_r.rotation.x = -sin(t * spd) * amp
