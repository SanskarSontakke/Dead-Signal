class_name WeaponModel
extends Node3D

# Strict Canonical Weapon Space:
#   Vector3.ZERO = Trigger / Rear Pistol Grip center
#   -Z (FORWARD) = Barrel & Muzzle direction
#   +Y (UP)      = Top Picatinny Rail & Optic mount
#   +X (RIGHT)   = Ejection port side

var weapon_id: String = "m416"
var optic_id: String = "red_dot"

var mag_node: Node3D
var bolt_node: Node3D
var pump_node: Node3D
var muzzle_flash: MeshInstance3D

var grip_anchor_r: Marker3D
var foregrip_anchor_l: Marker3D
var optic_socket: Marker3D
var muzzle_point: Marker3D
var ejection_port: Marker3D
var stock_butt: Marker3D

var _bolt_rest_z := 0.0
var _mag_rest_y := 0.0
var _recoil_t := 0.0
var _cycle_t := 0.0
var _flash_t := 0.0
var _action_type: String = "auto"
var _suppressed := false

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

func build(id: String, with_suppressor: bool = false, p_optic_id: String = "red_dot", _unused_light: bool = false) -> void:
	weapon_id = GameCatalog.normalize_weapon_id(id)
	optic_id = p_optic_id
	for c in get_children():
		c.queue_free()

	var def: Dictionary = GameCatalog.WEAPONS[weapon_id]
	_action_type = str(def.get("action", "auto"))
	_suppressed = with_suppressor or bool(def.get("default_suppressed", false))

	var dark_mat := make_mat(Color(0.08, 0.10, 0.12), 0.45, 0.55)
	var body_mat := make_mat(def["color"], 0.35, 0.62)
	var wood_mat := make_mat(Color(0.42, 0.25, 0.13), 0.08, 0.72)
	var rail_mat := make_mat(Color(0.36, 0.40, 0.45), 0.6, 0.45)

	var barrel_end_z := -0.58
	var optic_y := 0.105
	var optic_z := -0.04
	var foregrip_z := -0.24
	var stock_z := 0.26

	match weapon_id:
		"p18c":
			barrel_end_z = -0.22
			optic_y = 0.085
			optic_z = -0.02
			foregrip_z = -0.06
			stock_z = 0.06
			add_box(self, Vector3(0.044, 0.046, 0.19), Vector3(0, 0.02, -0.04), dark_mat)
			bolt_node = add_box(self, Vector3(0.046, 0.040, 0.185), Vector3(0, 0.056, -0.04), body_mat)
			add_box(self, Vector3(0.038, 0.12, 0.052), Vector3(0, -0.045, 0.01), dark_mat, Vector3(14, 0, 0))
			mag_node = add_box(self, Vector3(0.030, 0.12, 0.038), Vector3(0, -0.05, 0.015), rail_mat, Vector3(14, 0, 0))
			if _suppressed:
				add_cyl(self, 0.018, 0.16, Vector3(0, 0.052, -0.21), dark_mat)
				barrel_end_z = -0.30
		"ump45":
			barrel_end_z = -0.38
			foregrip_z = -0.18
			add_box(self, Vector3(0.062, 0.105, 0.30), Vector3(0, 0.035, -0.04), body_mat)
			add_cyl(self, 0.017, 0.18, Vector3(0, 0.042, -0.28), dark_mat)
			add_box(self, Vector3(0.046, 0.125, 0.052), Vector3(0, -0.048, 0.04), dark_mat, Vector3(14, 0, 0))
			add_box(self, Vector3(0.036, 0.06, 0.22), Vector3(0, 0.02, 0.21), dark_mat)
			mag_node = add_box(self, Vector3(0.036, 0.20, 0.048), Vector3(0, -0.10, -0.11), dark_mat)
			add_box(self, Vector3(0.032, 0.09, 0.034), Vector3(0, -0.05, -0.19), dark_mat)
			bolt_node = add_box(self, Vector3(0.022, 0.026, 0.06), Vector3(0.036, 0.055, -0.06), rail_mat)
			if _suppressed:
				add_cyl(self, 0.025, 0.16, Vector3(0, 0.042, -0.40), dark_mat)
				barrel_end_z = -0.49
		"vector":
			barrel_end_z = -0.34
			foregrip_z = -0.16
			add_box(self, Vector3(0.064, 0.12, 0.28), Vector3(0, 0.02, -0.04), body_mat)
			add_box(self, Vector3(0.060, 0.09, 0.14), Vector3(0, -0.06, -0.11), dark_mat)
			add_cyl(self, 0.016, 0.16, Vector3(0, 0.048, -0.24), dark_mat)
			add_box(self, Vector3(0.044, 0.115, 0.05), Vector3(0, -0.042, 0.05), dark_mat, Vector3(14, 0, 0))
			add_box(self, Vector3(0.035, 0.05, 0.20), Vector3(0, 0.03, 0.20), dark_mat)
			mag_node = add_box(self, Vector3(0.030, 0.19, 0.040), Vector3(0, -0.11, -0.09), rail_mat, Vector3(-16, 0, 0))
			bolt_node = add_box(self, Vector3(0.022, 0.024, 0.055), Vector3(0.036, 0.055, -0.05), rail_mat)
			if _suppressed:
				add_cyl(self, 0.022, 0.15, Vector3(0, 0.048, -0.34), dark_mat)
				barrel_end_z = -0.42
		"akm":
			barrel_end_z = -0.62
			add_box(self, Vector3(0.066, 0.105, 0.34), Vector3(0, 0.035, -0.04), body_mat)
			add_box(self, Vector3(0.056, 0.072, 0.22), Vector3(0, 0.040, -0.28), wood_mat)
			add_cyl(self, 0.016, 0.28, Vector3(0, 0.048, -0.48), dark_mat)
			add_box(self, Vector3(0.048, 0.125, 0.054), Vector3(0, -0.05, 0.04), wood_mat, Vector3(16, 0, 0))
			add_box(self, Vector3(0.052, 0.11, 0.24), Vector3(0, 0.005, 0.23), wood_mat, Vector3(-8, 0, 0))
			mag_node = add_box(self, Vector3(0.038, 0.18, 0.068), Vector3(0, -0.085, -0.11), dark_mat, Vector3(-22, 0, 0))
			bolt_node = add_box(self, Vector3(0.026, 0.024, 0.07), Vector3(0.040, 0.055, -0.02), rail_mat)
		"m870":
			barrel_end_z = -0.66
			foregrip_z = -0.28
			add_box(self, Vector3(0.066, 0.10, 0.34), Vector3(0, 0.035, -0.03), body_mat)
			add_cyl(self, 0.020, 0.56, Vector3(0, 0.062, -0.34), dark_mat)
			add_cyl(self, 0.018, 0.44, Vector3(0, 0.022, -0.28), rail_mat)
			pump_node = add_box(self, Vector3(0.070, 0.058, 0.18), Vector3(0, 0.018, -0.28), wood_mat)
			bolt_node = add_box(self, Vector3(0.018, 0.036, 0.07), Vector3(0.036, 0.055, -0.02), rail_mat)
			add_box(self, Vector3(0.052, 0.11, 0.26), Vector3(0, -0.005, 0.24), wood_mat, Vector3(-10, 0, 0))
			add_box(self, Vector3(0.046, 0.12, 0.055), Vector3(0, -0.05, 0.04), dark_mat, Vector3(16, 0, 0))
			mag_node = Node3D.new()
			add_child(mag_node)
		"kar98k":
			barrel_end_z = -0.82
			stock_z = 0.30
			add_box(self, Vector3(0.058, 0.088, 0.72), Vector3(0, 0.015, -0.10), wood_mat)
			add_cyl(self, 0.016, 0.72, Vector3(0, 0.062, -0.46), dark_mat)
			add_box(self, Vector3(0.054, 0.11, 0.24), Vector3(0, -0.01, 0.26), wood_mat, Vector3(-10, 0, 0))
			add_box(self, Vector3(0.044, 0.11, 0.052), Vector3(0, -0.05, 0.03), wood_mat, Vector3(18, 0, 0))
			bolt_node = add_box(self, Vector3(0.058, 0.022, 0.036), Vector3(0.046, 0.068, 0.02), rail_mat)
			mag_node = Node3D.new()
			add_child(mag_node)
		"awm":
			barrel_end_z = -0.92
			stock_z = 0.32
			add_box(self, Vector3(0.068, 0.108, 0.48), Vector3(0, 0.032, -0.06), body_mat)
			add_cyl(self, 0.019, 0.72, Vector3(0, 0.058, -0.54), dark_mat)
			add_box(self, Vector3(0.056, 0.12, 0.28), Vector3(0, 0.01, 0.28), body_mat)
			add_box(self, Vector3(0.046, 0.125, 0.055), Vector3(0, -0.05, 0.03), dark_mat, Vector3(14, 0, 0))
			mag_node = add_box(self, Vector3(0.040, 0.12, 0.088), Vector3(0, -0.065, -0.10), dark_mat)
			bolt_node = add_box(self, Vector3(0.058, 0.024, 0.038), Vector3(0.048, 0.068, 0.02), rail_mat)
			# Bipod
			add_cyl(self, 0.008, 0.20, Vector3(-0.042, -0.04, -0.44), dark_mat, Vector3(60, 0, 14))
			add_cyl(self, 0.008, 0.20, Vector3(0.042, -0.04, -0.44), dark_mat, Vector3(60, 0, -14))
		"mini14", "slr":
			barrel_end_z = -0.74
			add_box(self, Vector3(0.064, 0.10, 0.38), Vector3(0, 0.034, -0.05), body_mat)
			add_box(self, Vector3(0.052, 0.062, 0.28), Vector3(0, 0.040, -0.34), dark_mat)
			add_cyl(self, 0.015, 0.38, Vector3(0, 0.048, -0.54), dark_mat)
			add_box(self, Vector3(0.046, 0.12, 0.052), Vector3(0, -0.05, 0.04), dark_mat, Vector3(14, 0, 0))
			add_box(self, Vector3(0.052, 0.105, 0.24), Vector3(0, 0.015, 0.24), body_mat)
			mag_node = add_box(self, Vector3(0.036, 0.14 if weapon_id == "mini14" else 0.11, 0.068), Vector3(0, -0.075, -0.10), dark_mat)
			bolt_node = add_box(self, Vector3(0.024, 0.026, 0.065), Vector3(0.038, 0.055, -0.03), rail_mat)
		_: # m416, scar_l, m16a4
			barrel_end_z = -0.60 if weapon_id != "m16a4" else -0.68
			add_box(self, Vector3(0.064, 0.104, 0.32), Vector3(0, 0.035, -0.04), body_mat)
			add_box(self, Vector3(0.058, 0.074, 0.26), Vector3(0, 0.040, -0.28), dark_mat if weapon_id != "scar_l" else body_mat)
			add_cyl(self, 0.016, 0.28 if weapon_id != "m16a4" else 0.36, Vector3(0, 0.046, -0.44), rail_mat)
			add_box(self, Vector3(0.046, 0.122, 0.052), Vector3(0, -0.048, 0.04), dark_mat, Vector3(15, 0, 0))
			add_box(self, Vector3(0.052, 0.10, 0.22), Vector3(0, 0.020, 0.23), body_mat)
			add_box(self, Vector3(0.036, 0.06, 0.05), Vector3(0, -0.025, -0.24), dark_mat, Vector3(26, 0, 0))
			mag_node = add_box(self, Vector3(0.036, 0.16, 0.062), Vector3(0, -0.080, -0.10), dark_mat, Vector3(-12, 0, 0))
			bolt_node = add_box(self, Vector3(0.020, 0.026, 0.065), Vector3(0.038, 0.058, -0.04), rail_mat)
			if _suppressed:
				add_cyl(self, 0.024, 0.17, Vector3(0, 0.046, barrel_end_z - 0.04), dark_mat)
				barrel_end_z -= 0.12

	# Top Picatinny Rail
	add_box(self, Vector3(0.028, 0.012, 0.24), Vector3(0, optic_y - 0.014, optic_z), rail_mat)

	# Mount 3D Optic Model onto OpticSocket
	optic_socket = Marker3D.new()
	optic_socket.name = "OpticSocket"
	optic_socket.position = Vector3(0, optic_y, optic_z)
	add_child(optic_socket)
	_build_optic_mesh(optic_socket, optic_id, dark_mat)

	if bolt_node != null:
		_bolt_rest_z = bolt_node.position.z
	if mag_node != null:
		_mag_rest_y = mag_node.position.y

	# Explicit Canonical Marker3D Anchors
	grip_anchor_r = Marker3D.new()
	grip_anchor_r.name = "GripAnchor_R"
	grip_anchor_r.position = Vector3(0, -0.03, 0.02)
	add_child(grip_anchor_r)

	foregrip_anchor_l = Marker3D.new()
	foregrip_anchor_l.name = "ForegripAnchor_L"
	foregrip_anchor_l.position = Vector3(0, -0.015, foregrip_z)
	add_child(foregrip_anchor_l)

	muzzle_point = Marker3D.new()
	muzzle_point.name = "MuzzlePoint"
	muzzle_point.position = Vector3(0, 0.048, barrel_end_z)
	add_child(muzzle_point)

	ejection_port = Marker3D.new()
	ejection_port.name = "EjectionPort"
	ejection_port.position = Vector3(0.042, 0.055, -0.04)
	add_child(ejection_port)

	stock_butt = Marker3D.new()
	stock_butt.name = "StockButt"
	stock_butt.position = Vector3(0, 0.02, stock_z)
	add_child(stock_butt)

	# 3D Star Muzzle Flash Mesh
	var flash_mat := make_mat(Color(1.0, 0.85, 0.35, 0.92), 0.0, 0.2, Color(1.0, 0.72, 0.22), 2.4)
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	muzzle_flash = add_box(self, Vector3(0.16, 0.16, 0.04), Vector3(0, 0.048, barrel_end_z - 0.05), flash_mat)
	muzzle_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	muzzle_flash.visible = false

func _build_optic_mesh(parent: Node3D, oid: String, dark_mat: Material) -> void:
	var ret_col := GameCatalog.get_reticle_color(str(SettingsManager.get_val("reticle_color", "Red")))
	var glass_mat := make_mat(ret_col, 0.0, 0.1, ret_col, 1.5)
	match oid:
		"iron":
			add_box(parent, Vector3(0.014, 0.026, 0.014), Vector3(0, 0.012, -0.18), dark_mat)
		"red_dot":
			add_box(parent, Vector3(0.042, 0.012, 0.068), Vector3(0, 0.004, 0), dark_mat)
			add_box(parent, Vector3(0.006, 0.036, 0.05), Vector3(-0.02, 0.022, 0), dark_mat)
			add_box(parent, Vector3(0.006, 0.036, 0.05), Vector3(0.02, 0.022, 0), dark_mat)
			add_box(parent, Vector3(0.046, 0.006, 0.05), Vector3(0, 0.042, 0), dark_mat)
			add_box(parent, Vector3(0.010, 0.010, 0.004), Vector3(0, 0.024, -0.02), glass_mat)
		"holo":
			add_box(parent, Vector3(0.054, 0.050, 0.088), Vector3(0, 0.024, 0), dark_mat)
			add_box(parent, Vector3(0.024, 0.024, 0.005), Vector3(0, 0.028, -0.045), glass_mat)
		"2x", "3x", "4x":
			var l := 0.11 if oid == "2x" else (0.14 if oid == "3x" else 0.17)
			add_cyl(parent, 0.026, l, Vector3(0, 0.028, 0), dark_mat)
			add_cyl(parent, 0.022, 0.01, Vector3(0, 0.028, -l * 0.5), glass_mat)
		"6x", "8x":
			var sl := 0.24 if oid == "6x" else 0.30
			add_cyl(parent, 0.028, sl, Vector3(0, 0.030, -0.02), dark_mat)
			add_cyl(parent, 0.034, 0.04, Vector3(0, 0.030, -sl * 0.45), dark_mat)
			add_cyl(parent, 0.026, 0.01, Vector3(0, 0.030, -sl * 0.5 - 0.02), glass_mat)

func trigger_fire_kick() -> void:
	_recoil_t = 1.0
	_cycle_t = 1.0
	_flash_t = 0.045
	if muzzle_flash != null:
		muzzle_flash.visible = true
		var s := 0.45 if _suppressed else randf_range(0.85, 1.35)
		muzzle_flash.scale = Vector3(s, s, 1.0)
		muzzle_flash.rotation.z = randf() * TAU

func set_reload_progress(p: float) -> void:
	if mag_node == null:
		return
	if p <= 0.0 or p >= 1.0:
		mag_node.position.y = _mag_rest_y
		return
	mag_node.position.y = _mag_rest_y - sin(p * PI) * 0.24

func _process(delta: float) -> void:
	if _recoil_t > 0.0:
		_recoil_t = maxf(0.0, _recoil_t - delta * 11.0)
		if bolt_node != null and _action_type != "bolt":
			bolt_node.position.z = _bolt_rest_z + _recoil_t * 0.065
	if _cycle_t > 0.0:
		if _action_type == "pump":
			_cycle_t = maxf(0.0, _cycle_t - delta * 2.4)
			if pump_node != null:
				pump_node.position.z = -0.28 + sin(_cycle_t * PI) * 0.11
		elif _action_type == "bolt":
			_cycle_t = maxf(0.0, _cycle_t - delta * 1.45)
			if bolt_node != null:
				bolt_node.position.z = _bolt_rest_z + sin(_cycle_t * PI) * 0.09
				bolt_node.rotation.z = sin(_cycle_t * PI) * -0.55
		else:
			_cycle_t = 0.0
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0 and muzzle_flash != null:
			muzzle_flash.visible = false
