class_name CharacterRig
extends Node3D

# Joint skeleton strictly anchored at RigRoot.position.y == 0.0
var pelvis: Node3D
var lower_spine: Node3D
var upper_chest: Node3D
var neck: Node3D
var head: Node3D

var shoulder_l: Node3D
var elbow_l: Node3D
var wrist_l: Node3D

var shoulder_r: Node3D
var elbow_r: Node3D
var wrist_r: Node3D
var weapon_socket: Node3D
var weapon_model: WeaponModel

var hip_l: Node3D
var knee_l: Node3D
var ankle_l: Node3D

var hip_r: Node3D
var knee_r: Node3D
var ankle_r: Node3D

var safe_case_led: MeshInstance3D

func build(char_id: String, weapon_id: String, with_sup: bool = true, with_optic: bool = true, with_light: bool = false) -> void:
	for c in get_children():
		c.queue_free()

	var role: Dictionary = GameCatalog.CHARACTERS.get(char_id, GameCatalog.CHARACTERS["scout"])
	var suit_mat := WeaponModel.make_mat(role["primary_suit"], 0.1, 0.78)
	var vest_mat := WeaponModel.make_mat(role["vest"], 0.2, 0.70)
	var dark_mat := WeaponModel.make_mat(Color(0.08, 0.10, 0.12), 0.25, 0.72)
	var pad_mat := WeaponModel.make_mat(Color(0.14, 0.17, 0.20), 0.35, 0.55)
	var accent_mat := WeaponModel.make_mat(role["accent"], 0.2, 0.4, role["accent"], 0.85)
	var visor_mat := WeaponModel.make_mat(Color(0.05, 0.07, 0.10), 0.8, 0.2, role["accent"], 0.65)
	var led_mat := WeaponModel.make_mat(Color(0.06, 0.73, 0.51), 0.0, 0.2, Color(0.06, 0.73, 0.51), 1.4)

	# Ground-anchor invariant: RigRoot stays strictly at y = 0.0
	pelvis = Node3D.new()
	pelvis.name = "PelvisPivot"
	pelvis.position = Vector3(0.0, 0.96, 0.0)
	add_child(pelvis)

	# Tactical belt + pouches + leg drop-holster
	WeaponModel.add_box(pelvis, Vector3(0.38, 0.12, 0.24), Vector3(0, 0, 0), dark_mat)
	WeaponModel.add_box(pelvis, Vector3(0.08, 0.10, 0.11), Vector3(-0.21, -0.02, 0), vest_mat)
	WeaponModel.add_box(pelvis, Vector3(0.08, 0.10, 0.11), Vector3(0.21, -0.02, 0), vest_mat)

	# Spine & Upper Chest
	lower_spine = Node3D.new()
	lower_spine.name = "LowerSpinePivot"
	lower_spine.position = Vector3(0, 0.07, 0)
	pelvis.add_child(lower_spine)
	WeaponModel.add_box(lower_spine, Vector3(0.34, 0.20, 0.21), Vector3(0, 0.10, 0), suit_mat)

	upper_chest = Node3D.new()
	upper_chest.name = "UpperChestPivot"
	upper_chest.position = Vector3(0, 0.21, 0)
	lower_spine.add_child(upper_chest)

	# Ballistic plate carrier vest
	var chest_w := 0.48 if char_id == "vanguard" else 0.42
	WeaponModel.add_box(upper_chest, Vector3(chest_w, 0.34, 0.26), Vector3(0, 0.16, 0), vest_mat)
	WeaponModel.add_box(upper_chest, Vector3(chest_w + 0.015, 0.04, 0.27), Vector3(0, 0.24, 0), accent_mat)
	# 3 Front Magazine Pouches
	for px in [-0.11, 0.0, 0.11]:
		WeaponModel.add_box(upper_chest, Vector3(0.075, 0.11, 0.055), Vector3(px, 0.08, -0.145), dark_mat)
	# Collar guard & straps
	WeaponModel.add_box(upper_chest, Vector3(0.24, 0.06, 0.22), Vector3(0, 0.35, 0.01), pad_mat)
	WeaponModel.add_box(upper_chest, Vector3(0.05, 0.34, 0.28), Vector3(-0.14, 0.17, 0), dark_mat)
	WeaponModel.add_box(upper_chest, Vector3(0.05, 0.34, 0.28), Vector3(0.14, 0.17, 0), dark_mat)

	# Rear Tactical Backpack (role-customized modules)
	WeaponModel.add_box(upper_chest, Vector3(0.32, 0.36, 0.18), Vector3(0, 0.16, 0.21), dark_mat)
	WeaponModel.add_box(upper_chest, Vector3(0.26, 0.14, 0.05), Vector3(0, 0.08, 0.305), vest_mat)
	safe_case_led = WeaponModel.add_box(upper_chest, Vector3(0.07, 0.025, 0.015), Vector3(0.09, 0.28, 0.305), led_mat)

	if char_id == "medic":
		WeaponModel.add_box(upper_chest, Vector3(0.12, 0.035, 0.02), Vector3(0, 0.22, 0.31), accent_mat)
		WeaponModel.add_box(upper_chest, Vector3(0.035, 0.12, 0.02), Vector3(0, 0.22, 0.31), accent_mat)
	elif char_id == "technician" or char_id == "scout":
		# Radio whip antenna
		WeaponModel.add_cyl(upper_chest, 0.008, 0.42, Vector3(-0.12, 0.48, 0.24), dark_mat, Vector3(0, 0, 0))
		WeaponModel.add_box(upper_chest, Vector3(0.03, 0.03, 0.03), Vector3(-0.12, 0.68, 0.24), accent_mat)

	# Neck & Detailed Tactical Helmet
	neck = Node3D.new()
	neck.name = "NeckPivot"
	neck.position = Vector3(0, 0.35, 0)
	upper_chest.add_child(neck)
	WeaponModel.add_cyl(neck, 0.068, 0.11, Vector3(0, 0.05, 0), dark_mat, Vector3(0, 0, 0))

	head = Node3D.new()
	head.name = "HeadPivot"
	head.position = Vector3(0, 0.10, 0)
	neck.add_child(head)

	# Face/jaw + helmet shell
	WeaponModel.add_box(head, Vector3(0.20, 0.22, 0.22), Vector3(0, 0.11, -0.01), dark_mat)
	WeaponModel.add_box(head, Vector3(0.24, 0.17, 0.26), Vector3(0, 0.17, 0.0), pad_mat)
	WeaponModel.add_box(head, Vector3(0.18, 0.065, 0.035), Vector3(0, 0.12, -0.125), visor_mat) # recessed visor
	WeaponModel.add_box(head, Vector3(0.25, 0.025, 0.27), Vector3(0, 0.20, 0.0), accent_mat) # telemetry strip
	WeaponModel.add_box(head, Vector3(0.05, 0.06, 0.045), Vector3(0, 0.23, -0.135), dark_mat) # NVG mount
	# Ear-pro cups
	WeaponModel.add_box(head, Vector3(0.04, 0.09, 0.08), Vector3(-0.135, 0.12, 0.01), vest_mat)
	WeaponModel.add_box(head, Vector3(0.04, 0.09, 0.08), Vector3(0.135, 0.12, 0.01), vest_mat)

	# Arms
	var p_scale := 1.25 if char_id == "vanguard" else 1.0
	var arm_l := _build_arm("L", -0.26, suit_mat, pad_mat, dark_mat, accent_mat, p_scale)
	shoulder_l = arm_l["shoulder"]
	elbow_l = arm_l["elbow"]
	wrist_l = arm_l["wrist"]
	# Tactical wrist display on left forearm
	WeaponModel.add_box(elbow_l, Vector3(0.06, 0.045, 0.07), Vector3(-0.02, -0.16, -0.045), visor_mat)

	var arm_r := _build_arm("R", 0.26, suit_mat, pad_mat, dark_mat, accent_mat, p_scale)
	shoulder_r = arm_r["shoulder"]
	elbow_r = arm_r["elbow"]
	wrist_r = arm_r["wrist"]

	weapon_socket = Node3D.new()
	weapon_socket.name = "WeaponSocket_R"
	weapon_socket.position = Vector3(0.0, -0.04, -0.08)
	wrist_r.add_child(weapon_socket)

	weapon_model = WeaponModel.new()
	weapon_socket.add_child(weapon_model)
	weapon_model.build(weapon_id, with_sup, with_optic, with_light)

	# Legs
	var leg_l := _build_leg("L", -0.115, suit_mat, pad_mat, dark_mat, vest_mat)
	hip_l = leg_l["hip"]
	knee_l = leg_l["knee"]
	ankle_l = leg_l["ankle"]

	var leg_r := _build_leg("R", 0.115, suit_mat, pad_mat, dark_mat, vest_mat)
	hip_r = leg_r["hip"]
	knee_r = leg_r["knee"]
	ankle_r = leg_r["ankle"]
	# Drop-leg holster on right thigh
	WeaponModel.add_box(hip_r, Vector3(0.065, 0.17, 0.11), Vector3(0.11, -0.22, 0.0), dark_mat)

func _build_arm(side: String, x_off: float, suit: Material, pad: Material, dark: Material, accent: Material, pauldron_scale: float) -> Dictionary:
	var sh := Node3D.new()
	sh.name = "ShoulderPivot_" + side
	sh.position = Vector3(x_off, 0.28, 0.0)
	upper_chest.add_child(sh)

	# Armored shoulder pauldron
	WeaponModel.add_box(sh, Vector3(0.13 * pauldron_scale, 0.13 * pauldron_scale, 0.14 * pauldron_scale), Vector3(signf(x_off) * 0.03, -0.02, 0), pad)
	WeaponModel.add_box(sh, Vector3(0.105, 0.26, 0.11), Vector3(0, -0.15, 0), suit)

	var el := Node3D.new()
	el.name = "ElbowPivot_" + side
	el.position = Vector3(0, -0.28, 0)
	sh.add_child(el)
	WeaponModel.add_box(el, Vector3(0.095, 0.085, 0.10), Vector3(0, 0, 0.02), pad)
	WeaponModel.add_box(el, Vector3(0.09, 0.24, 0.095), Vector3(0, -0.12, 0), suit)

	var wr := Node3D.new()
	wr.name = "WristPivot_" + side
	wr.position = Vector3(0, -0.24, 0)
	el.add_child(wr)
	WeaponModel.add_box(wr, Vector3(0.082, 0.095, 0.09), Vector3(0, -0.04, 0), dark)
	WeaponModel.add_box(wr, Vector3(0.084, 0.02, 0.092), Vector3(0, 0.0, 0), accent)
	return { "shoulder": sh, "elbow": el, "wrist": wr }

func _build_leg(side: String, x_off: float, suit: Material, pad: Material, dark: Material, vest: Material) -> Dictionary:
	var hip := Node3D.new()
	hip.name = "HipPivot_" + side
	hip.position = Vector3(x_off, -0.04, 0.0)
	pelvis.add_child(hip)

	WeaponModel.add_box(hip, Vector3(0.16, 0.42, 0.17), Vector3(0, -0.21, 0), suit)
	WeaponModel.add_box(hip, Vector3(0.04, 0.14, 0.12), Vector3(signf(x_off) * 0.09, -0.20, 0), vest) # cargo pocket

	var knee := Node3D.new()
	knee.name = "KneePivot_" + side
	knee.position = Vector3(0, -0.43, 0)
	hip.add_child(knee)

	WeaponModel.add_box(knee, Vector3(0.135, 0.11, 0.07), Vector3(0, 0.0, -0.08), pad) # molded knee pad
	WeaponModel.add_box(knee, Vector3(0.135, 0.39, 0.145), Vector3(0, -0.20, 0), suit)
	WeaponModel.add_box(knee, Vector3(0.125, 0.22, 0.04), Vector3(0, -0.21, -0.08), pad) # shin guard

	var ankle := Node3D.new()
	ankle.name = "AnklePivot_" + side
	ankle.position = Vector3(0, -0.40, 0)
	knee.add_child(ankle)

	# Tactical boot heel, sole, toe box flush with y = 0.0
	WeaponModel.add_box(ankle, Vector3(0.13, 0.08, 0.25), Vector3(0, -0.04, -0.055), dark)
	WeaponModel.add_box(ankle, Vector3(0.135, 0.03, 0.26), Vector3(0, -0.085, -0.055), pad)

	return { "hip": hip, "knee": knee, "ankle": ankle }

func set_weapon(weapon_id: String, with_sup: bool = true, with_optic: bool = true, with_light: bool = false) -> void:
	if weapon_model != null:
		weapon_model.build(weapon_id, with_sup, with_optic, with_light)
