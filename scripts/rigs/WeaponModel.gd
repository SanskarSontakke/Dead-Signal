class_name WeaponModel
extends Node3D

var weapon_id: String = "carbine_tac"
var mag_node: Node3D
var bolt_node: Node3D
var pump_node: Node3D
var muzzle_point: Node3D
var foregrip_anchor: Node3D
var flashlight_spot: SpotLight3D

var _bolt_rest_z := 0.0
var _mag_rest_y := 0.0
var _recoil_t := 0.0

static func make_mat(col: Color, metallic: float = 0.25, roughness: float = 0.65, emission: Color = Color(0, 0, 0), em_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic
	m.roughness = roughness
	if em_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = em_energy
	return m

static func add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

static func add_cyl(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3(90, 0, 0)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 8
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func build(id: String, with_suppressor: bool = true, with_optic: bool = true, enable_light: bool = true) -> void:
	weapon_id = id
	for c in get_children():
		c.queue_free()

	var def: Dictionary = GameCatalog.WEAPONS.get(id, GameCatalog.WEAPONS["carbine_tac"])
	var dark_mat := make_mat(Color(0.09, 0.11, 0.13), 0.45, 0.55)
	var body_mat := make_mat(def["color"], 0.35, 0.62)
	var rail_mat := make_mat(Color(0.36, 0.40, 0.44), 0.6, 0.45)
	var glass_mat := make_mat(Color(0.13, 0.83, 0.93), 0.0, 0.1, Color(0.13, 0.83, 0.93), 1.4)

	var barrel_len := 0.34
	match id:
		"pistol_9mm":
			barrel_len = 0.22
			add_box(self, Vector3(0.045, 0.045, 0.19), Vector3(0, 0.02, -0.02), dark_mat)
			bolt_node = add_box(self, Vector3(0.048, 0.042, 0.18), Vector3(0, 0.055, -0.02), body_mat)
			add_box(self, Vector3(0.042, 0.13, 0.055), Vector3(0, -0.045, 0.05), dark_mat, Vector3(14, 0, 0))
			mag_node = add_box(self, Vector3(0.032, 0.11, 0.04), Vector3(0, -0.05, 0.055), rail_mat, Vector3(14, 0, 0))
			if with_suppressor or bool(def["default_suppressed"]):
				add_cyl(self, 0.019, 0.17, Vector3(0, 0.052, -0.195), dark_mat)
				barrel_len = 0.28
		"smg_compact":
			barrel_len = 0.36
			add_box(self, Vector3(0.06, 0.10, 0.30), Vector3(0, 0.03, -0.02), body_mat)
			bolt_node = add_box(self, Vector3(0.025, 0.028, 0.06), Vector3(0.038, 0.05, -0.04), rail_mat)
			add_box(self, Vector3(0.048, 0.13, 0.055), Vector3(0, -0.06, 0.09), dark_mat, Vector3(15, 0, 0))
			add_box(self, Vector3(0.035, 0.055, 0.16), Vector3(0, 0.02, 0.19), dark_mat) # folding stock
			mag_node = add_box(self, Vector3(0.034, 0.18, 0.044), Vector3(0, -0.10, -0.08), dark_mat, Vector3(-6, 0, 0))
			add_box(self, Vector3(0.034, 0.09, 0.034), Vector3(0, -0.055, -0.14), dark_mat) # vertical foregrip
			add_cyl(self, 0.016, 0.12, Vector3(0, 0.04, -0.22), dark_mat)
			if with_suppressor:
				add_cyl(self, 0.024, 0.16, Vector3(0, 0.04, -0.32), dark_mat)
				barrel_len = 0.42
		"shotgun_pump":
			barrel_len = 0.62
			add_box(self, Vector3(0.065, 0.105, 0.34), Vector3(0, 0.03, 0.0), body_mat)
			add_cyl(self, 0.020, 0.56, Vector3(0, 0.065, -0.24), dark_mat) # upper barrel
			add_cyl(self, 0.018, 0.44, Vector3(0, 0.022, -0.22), rail_mat) # tube mag
			pump_node = add_box(self, Vector3(0.068, 0.058, 0.18), Vector3(0, 0.018, -0.24), dark_mat)
			bolt_node = add_box(self, Vector3(0.018, 0.036, 0.07), Vector3(0.036, 0.055, 0.0), rail_mat)
			add_box(self, Vector3(0.052, 0.11, 0.24), Vector3(0, -0.01, 0.26), dark_mat, Vector3(-8, 0, 0)) # stock
			add_box(self, Vector3(0.046, 0.12, 0.055), Vector3(0, -0.06, 0.11), dark_mat, Vector3(16, 0, 0))
			mag_node = Node3D.new()
			add_child(mag_node)
		"marksman_bolt":
			barrel_len = 0.78
			add_box(self, Vector3(0.068, 0.105, 0.44), Vector3(0, 0.03, 0.0), body_mat)
			add_cyl(self, 0.017, 0.62, Vector3(0, 0.055, -0.44), dark_mat) # fluted barrel
			add_box(self, Vector3(0.055, 0.115, 0.26), Vector3(0, 0.01, 0.30), dark_mat) # heavy stock
			add_box(self, Vector3(0.046, 0.12, 0.055), Vector3(0, -0.06, 0.12), dark_mat, Vector3(16, 0, 0))
			mag_node = add_box(self, Vector3(0.038, 0.11, 0.085), Vector3(0, -0.06, -0.08), dark_mat)
			bolt_node = add_box(self, Vector3(0.05, 0.025, 0.04), Vector3(0.042, 0.06, 0.05), rail_mat)
			# Bipod legs tucked forward
			add_cyl(self, 0.008, 0.18, Vector3(-0.04, -0.04, -0.40), dark_mat, Vector3(58, 0, 12))
			add_cyl(self, 0.008, 0.18, Vector3(0.04, -0.04, -0.40), dark_mat, Vector3(58, 0, -12))
			# Magnified Scope
			add_cyl(self, 0.028, 0.26, Vector3(0, 0.125, -0.02), dark_mat)
			add_box(self, Vector3(0.028, 0.028, 0.012), Vector3(0, 0.125, -0.155), glass_mat)
			if with_suppressor:
				add_cyl(self, 0.026, 0.19, Vector3(0, 0.055, -0.78), dark_mat)
				barrel_len = 0.88
		_: # carbine_tac
			barrel_len = 0.56
			add_box(self, Vector3(0.065, 0.105, 0.34), Vector3(0, 0.035, 0.0), body_mat) # receiver
			add_box(self, Vector3(0.058, 0.072, 0.26), Vector3(0, 0.042, -0.26), dark_mat) # vented handguard
			add_cyl(self, 0.016, 0.28, Vector3(0, 0.045, -0.38), rail_mat) # barrel
			add_box(self, Vector3(0.046, 0.125, 0.052), Vector3(0, -0.055, 0.11), dark_mat, Vector3(16, 0, 0)) # grip
			add_box(self, Vector3(0.052, 0.10, 0.22), Vector3(0, 0.02, 0.27), dark_mat) # adjustable stock
			add_box(self, Vector3(0.044, 0.025, 0.06), Vector3(0, -0.015, -0.22), dark_mat, Vector3(32, 0, 0)) # angled foregrip
			mag_node = add_box(self, Vector3(0.036, 0.16, 0.062), Vector3(0, -0.078, -0.075), dark_mat, Vector3(-12, 0, 0))
			bolt_node = add_box(self, Vector3(0.018, 0.026, 0.065), Vector3(0.038, 0.058, -0.02), rail_mat)
			if with_optic:
				add_box(self, Vector3(0.046, 0.048, 0.075), Vector3(0, 0.11, -0.02), dark_mat)
				add_box(self, Vector3(0.030, 0.030, 0.008), Vector3(0, 0.11, -0.06), glass_mat)
			if with_suppressor or bool(def["default_suppressed"]):
				add_cyl(self, 0.024, 0.17, Vector3(0, 0.045, -0.56), dark_mat)
				barrel_len = 0.65

	# Picatinny top rail
	add_box(self, Vector3(0.028, 0.012, 0.24), Vector3(0, 0.088, -0.05), rail_mat)

	if bolt_node != null:
		_bolt_rest_z = bolt_node.position.z
	if mag_node != null:
		_mag_rest_y = mag_node.position.y

	# Standardized sockets
	muzzle_point = Node3D.new()
	muzzle_point.name = "MuzzlePoint"
	muzzle_point.position = Vector3(0, 0.045, -barrel_len)
	add_child(muzzle_point)

	foregrip_anchor = Node3D.new()
	foregrip_anchor.name = "ForegripAnchor"
	foregrip_anchor.position = Vector3(0, -0.02, -0.22 if id != "pistol_9mm" else -0.02)
	add_child(foregrip_anchor)

	if enable_light:
		flashlight_spot = SpotLight3D.new()
		flashlight_spot.name = "FlashlightSpot"
		flashlight_spot.position = Vector3(0.04, 0.04, -0.22)
		flashlight_spot.light_color = Color(0.88, 0.94, 1.0)
		flashlight_spot.light_energy = 4.2
		flashlight_spot.spot_range = 32.0
		flashlight_spot.spot_angle = 32.0
		flashlight_spot.shadow_enabled = false
		add_child(flashlight_spot)

func trigger_fire_kick() -> void:
	_recoil_t = 1.0

func set_reload_progress(p: float) -> void:
	if mag_node == null:
		return
	if p <= 0.0 or p >= 1.0:
		mag_node.position.y = _mag_rest_y
		return
	# Pull out during first half, insert during second half
	var drop := sin(p * PI) * 0.22
	mag_node.position.y = _mag_rest_y - drop

func _process(delta: float) -> void:
	if _recoil_t > 0.0:
		_recoil_t = maxf(0.0, _recoil_t - delta * 9.5)
		if bolt_node != null:
			bolt_node.position.z = _bolt_rest_z + _recoil_t * 0.065
		if pump_node != null:
			pump_node.position.z = -0.24 + sin(_recoil_t * PI) * 0.09
