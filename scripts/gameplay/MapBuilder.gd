class_name MapBuilder
extends RefCounted

static func add_solid_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, collide: bool = true) -> Node3D:
	if not collide:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.material_override = mat
		mi.position = pos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		return mi

	var sb := StaticBody3D.new()
	sb.collision_layer = 1 # World
	sb.collision_mask = 0
	sb.position = pos
	parent.add_child(sb)

	var mi2 := MeshInstance3D.new()
	var bm2 := BoxMesh.new()
	bm2.size = sz
	mi2.mesh = bm2
	mi2.material_override = mat
	sb.add_child(mi2)

	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	cs.shape = box
	sb.add_child(cs)
	return sb

static func add_puddle(parent: Node3D, x: float, z: float, rx: float, rz: float, mat: Material) -> Dictionary:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	cm.radial_segments = 16
	mi.mesh = cm
	mi.material_override = mat
	mi.position = Vector3(x, 0.015, z)
	mi.scale = Vector3(rx, 1.0, rz)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return { "x": x, "z": z, "rx": rx, "rz": rz }

static func add_lamp(parent: Node3D, pos: Vector3, col: Color, energy: float = 3.0, range_m: float = 24.0) -> void:
	var bulb := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.45, 0.14, 0.18)
	bulb.mesh = bm
	bulb.material_override = WeaponModel.make_mat(col, 0.0, 0.2, col, 1.6)
	bulb.position = pos
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(bulb)

	var l := OmniLight3D.new()
	l.position = pos + Vector3(0, -0.4, 0)
	l.light_color = col
	l.light_energy = energy
	l.omni_range = range_m
	l.shadow_enabled = false
	parent.add_child(l)

static func build_world(root: Node3D, mode: String) -> Dictionary:
	var data := {
		"player_spawn": Vector3(0, 0, 52),
		"puddles": [],
		"loot_spawns": [],
		"enemy_spawns": [],
		"dummy_spawns": [],
		"early_extract": Vector3(-48, 0, 48),
		"main_extract": Vector3(38, 0, -56),
		"main_door": null,
		"terminal_pos": Vector3(-38, 0, -52),
		"terminal_screen": null,
		"world_half": 65.0
	}

	# Environment & Atmospheric Lighting
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.11, 0.15) if mode != "training" else Color(0.09, 0.12, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.54, 0.66)
	env.ambient_light_energy = 0.85 if mode == "training" else 0.72
	env.fog_enabled = true
	env.fog_light_color = env.background_color
	env.fog_density = 0.006 if mode == "training" else 0.0085
	we.environment = env
	root.add_child(we)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, 28, 0)
	moon.light_color = Color(0.76, 0.86, 0.96)
	moon.light_energy = 1.05 if mode == "training" else 0.92
	var shadow_lvl: int = int(SaveManager.get_setting("shadows", 1))
	moon.shadow_enabled = shadow_lvl > 0
	root.add_child(moon)

	var puddle_mat := WeaponModel.make_mat(Color(0.11, 0.22, 0.30, 0.78), 0.7, 0.12)
	puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	if mode == "training":
		data["player_spawn"] = Vector3(0, 0, 22)
		data["world_half"] = 36.0
		var floor_mat := WeaponModel.make_mat(Color(0.18, 0.21, 0.24), 0.05, 0.86)
		var wall_mat := WeaponModel.make_mat(Color(0.13, 0.16, 0.19), 0.1, 0.85)
		var cover_mat := WeaponModel.make_mat(Color(0.28, 0.33, 0.36), 0.2, 0.75)

		add_solid_box(root, Vector3(84, 0.4, 84), Vector3(0, -0.2, 0), floor_mat, true)
		add_solid_box(root, Vector3(76, 5, 1.5), Vector3(0, 2.5, -36), wall_mat, true)
		add_solid_box(root, Vector3(76, 5, 1.5), Vector3(0, 2.5, 36), wall_mat, true)
		add_solid_box(root, Vector3(1.5, 5, 74), Vector3(-38, 2.5, 0), wall_mat, true)
		add_solid_box(root, Vector3(1.5, 5, 74), Vector3(38, 2.5, 0), wall_mat, true)

		# Low cover for Peek / Crouch / Prone / Jump tests
		add_solid_box(root, Vector3(3.8, 1.1, 0.7), Vector3(-4, 0.55, 8), cover_mat, true)
		add_solid_box(root, Vector3(3.2, 1.8, 0.7), Vector3(4, 0.9, 8), cover_mat, true)
		add_solid_box(root, Vector3(4.2, 0.7, 0.7), Vector3(0, 0.35, 14), cover_mat, true)

		# Overhead low beam for headroom/ceiling test
		add_solid_box(root, Vector3(4.5, 0.4, 3.0), Vector3(-12, 1.55, 14), cover_mat, true)

		# Visual Sound-Radius Rings (3m, 8m, 18m)
		for entry in [
			{ "r": 3.0, "c": Color(0.06, 0.73, 0.51, 0.45) },
			{ "r": 8.0, "c": Color(0.13, 0.83, 0.93, 0.40) },
			{ "r": 18.0, "c": Color(0.96, 0.65, 0.14, 0.35) }
		]:
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = entry["r"] - 0.08
			tm.outer_radius = entry["r"]
			tm.rings = 32
			tm.ring_segments = 6
			ring.mesh = tm
			ring.material_override = WeaponModel.make_mat(entry["c"], 0.0, 0.5, entry["c"], 0.7)
			ring.position = Vector3(-14, 0.03, 10)
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(ring)

		data["puddles"].append(add_puddle(root, -14, 4, 4.5, 3.2, puddle_mat))
		data["dummy_spawns"] = [
			{ "x": -6.0, "z": -2.0, "moving": false, "range": 0.0 },
			{ "x": 0.0, "z": -8.0, "moving": false, "range": 0.0 },
			{ "x": 6.0, "z": -14.0, "moving": false, "range": 0.0 },
			{ "x": -4.0, "z": -18.0, "moving": true, "range": 6.0 },
			{ "x": 4.0, "z": -24.0, "moving": true, "range": 8.0 }
		]
		add_lamp(root, Vector3(0, 6, 8), Color(0.86, 0.92, 1.0), 3.6, 36.0)
		add_lamp(root, Vector3(0, 6, -16), Color(0.98, 0.85, 0.55), 3.6, 36.0)
		return data

	# ===== SECTOR 04 TEST BLOCK (~140m x 140m) =====
	var asphalt := WeaponModel.make_mat(Color(0.18, 0.21, 0.24), 0.05, 0.88)
	var metro_floor := WeaponModel.make_mat(Color(0.11, 0.13, 0.16), 0.1, 0.82)
	var vault_floor := WeaponModel.make_mat(Color(0.28, 0.33, 0.36), 0.2, 0.65)
	var holdout_floor := WeaponModel.make_mat(Color(0.19, 0.17, 0.16), 0.1, 0.85)
	var wall_dark := WeaponModel.make_mat(Color(0.12, 0.15, 0.18), 0.1, 0.86)
	var wall_metro := WeaponModel.make_mat(Color(0.16, 0.19, 0.22), 0.1, 0.84)
	var cover_mat := WeaponModel.make_mat(Color(0.32, 0.37, 0.42), 0.25, 0.72)

	# Solid ground plane
	add_solid_box(root, Vector3(144, 0.4, 144), Vector3(0, -0.2, 0), asphalt, true)
	add_solid_box(root, Vector3(128, 0.02, 34), Vector3(0, 0.01, 0), metro_floor, false)
	add_solid_box(root, Vector3(60, 0.02, 48), Vector3(-34, 0.012, -38), vault_floor, false)
	add_solid_box(root, Vector3(60, 0.02, 48), Vector3(34, 0.012, -38), holdout_floor, false)

	# Outer perimeter walls
	add_solid_box(root, Vector3(136, 7, 2), Vector3(0, 3.5, -66), wall_dark, true)
	add_solid_box(root, Vector3(136, 7, 2), Vector3(0, 3.5, 66), wall_dark, true)
	add_solid_box(root, Vector3(2, 7, 134), Vector3(-66, 3.5, 0), wall_dark, true)
	add_solid_box(root, Vector3(2, 7, 134), Vector3(66, 3.5, 0), wall_dark, true)

	# Zone A: Stalled cars for FPP/TPP Peek testing
	for car in [
		{ "pos": Vector3(-12, 0.72, 42), "sz": Vector3(2.3, 1.44, 4.8), "c": Color(0.26, 0.34, 0.42) },
		{ "pos": Vector3(10, 0.72, 36), "sz": Vector3(4.8, 1.44, 2.3), "c": Color(0.38, 0.26, 0.24) },
		{ "pos": Vector3(-24, 0.72, 30), "sz": Vector3(2.4, 1.44, 5.0), "c": Color(0.30, 0.34, 0.28) },
		{ "pos": Vector3(26, 0.72, 44), "sz": Vector3(2.3, 1.44, 4.6), "c": Color(0.29, 0.32, 0.36) },
		{ "pos": Vector3(0, 0.72, 26), "sz": Vector3(4.6, 1.44, 2.2), "c": Color(0.24, 0.28, 0.32) }
	]:
		var cmat := WeaponModel.make_mat(car["c"], 0.35, 0.6)
		add_solid_box(root, car["sz"], car["pos"], cmat, true)
		var cabin_sz := Vector3(car["sz"].x * 0.72, 0.55, car["sz"].z * 0.58)
		add_solid_box(root, cabin_sz, car["pos"] + Vector3(0, 0.96, 0), wall_dark, false)

	# Puddles (1.4x noise multiplier)
	data["puddles"].append(add_puddle(root, -4, 46, 5.2, 3.4, puddle_mat))
	data["puddles"].append(add_puddle(root, 14, 48, 4.6, 3.0, puddle_mat))
	data["puddles"].append(add_puddle(root, -18, 36, 4.0, 3.0, puddle_mat))
	data["puddles"].append(add_puddle(root, 2, 12, 5.8, 2.8, puddle_mat))

	# Early Extraction Gate (Zone A West)
	var early_beacon := MeshInstance3D.new()
	var ec := CylinderMesh.new()
	ec.top_radius = 3.8
	ec.bottom_radius = 3.8
	ec.height = 0.08
	early_beacon.mesh = ec
	var e_mat := WeaponModel.make_mat(Color(0.13, 0.83, 0.93, 0.45), 0.0, 0.3, Color(0.13, 0.83, 0.93), 1.2)
	e_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	early_beacon.material_override = e_mat
	early_beacon.position = Vector3(-48, 0.05, 48)
	root.add_child(early_beacon)
	add_lamp(root, Vector3(-48, 4.5, 48), Color(0.13, 0.83, 0.93), 3.0, 22.0)

	# Zone A moonlight street lamps
	add_lamp(root, Vector3(0, 6.2, 50), Color(0.84, 0.92, 1.0), 4.2, 34.0)
	add_lamp(root, Vector3(18, 5.8, 32), Color(0.96, 0.65, 0.14), 3.2, 26.0)
	add_lamp(root, Vector3(-24, 5.8, 24), Color(0.82, 0.88, 0.94), 2.8, 24.0)

	# Zone B: Metro Concourse walls & MultiMeshInstance3D pillars (low draw calls!)
	add_solid_box(root, Vector3(42, 5.2, 1.5), Vector3(-44, 2.6, 17), wall_metro, true)
	add_solid_box(root, Vector3(26, 5.2, 1.5), Vector3(0, 2.6, 17), wall_metro, true)
	add_solid_box(root, Vector3(42, 5.2, 1.5), Vector3(44, 2.6, 17), wall_metro, true)

	var pillar_xs := [-36.0, -18.0, 0.0, 18.0, 36.0]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = pillar_xs.size()
	var pm := BoxMesh.new()
	pm.size = Vector3(2.6, 5.2, 2.6)
	mm.mesh = pm
	for i in range(pillar_xs.size()):
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(pillar_xs[i], 2.6, 2.0)))
		var col_body := StaticBody3D.new()
		col_body.collision_layer = 1
		col_body.collision_mask = 0
		col_body.position = Vector3(pillar_xs[i], 2.6, 2.0)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.6, 5.2, 2.6)
		cs.shape = bs
		col_body.add_child(cs)
		root.add_child(col_body)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = cover_mat
	root.add_child(mmi)

	# Emissive floor guide strips inside dark Zone B
	var strip_amber := WeaponModel.make_mat(Color(0.96, 0.65, 0.14), 0.0, 0.3, Color(0.96, 0.65, 0.14), 1.0)
	var strip_red := WeaponModel.make_mat(Color(0.90, 0.20, 0.20), 0.0, 0.3, Color(0.90, 0.20, 0.20), 0.85)
	add_solid_box(root, Vector3(0.16, 0.02, 14), Vector3(-18, 0.03, 10), strip_amber, false)
	add_solid_box(root, Vector3(0.16, 0.02, 14), Vector3(18, 0.03, 10), strip_amber, false)
	add_solid_box(root, Vector3(30, 0.02, 0.14), Vector3(0, 0.03, -6), strip_red, false)

	add_lamp(root, Vector3(-16, 4.6, 2), Color(0.90, 0.18, 0.18), 2.0, 18.0)
	add_lamp(root, Vector3(16, 4.6, 2), Color(0.90, 0.18, 0.18), 2.0, 18.0)

	# North wing divider walls
	add_solid_box(root, Vector3(28, 5.6, 1.5), Vector3(-50, 2.8, -16), wall_metro, true)
	add_solid_box(root, Vector3(36, 5.6, 1.5), Vector3(0, 2.8, -16), wall_metro, true)
	add_solid_box(root, Vector3(28, 5.6, 1.5), Vector3(50, 2.8, -16), wall_metro, true)
	add_solid_box(root, Vector3(1.8, 6.0, 20), Vector3(0, 3.0, -34), wall_metro, true)
	add_solid_box(root, Vector3(1.8, 6.0, 14), Vector3(0, 3.0, -58), wall_metro, true)

	# Zone C: Vault props + Hackable Terminal
	add_solid_box(root, Vector3(4.5, 2.4, 4.5), Vector3(-30, 1.2, -36), cover_mat, true)
	add_solid_box(root, Vector3(3.5, 2.4, 6.5), Vector3(-48, 1.2, -30), cover_mat, true)
	add_solid_box(root, Vector3(1.4, 1.8, 1.0), Vector3(-38, 0.9, -52), wall_dark, true)
	var term_screen := add_solid_box(root, Vector3(1.1, 0.65, 0.08), Vector3(-38, 1.45, -51.45), strip_amber, false)
	data["terminal_screen"] = term_screen
	add_lamp(root, Vector3(-36, 5.2, -36), Color(0.88, 0.92, 0.96), 3.4, 30.0)

	# Zone D: Blast Door Holdout & Main Extract
	add_solid_box(root, Vector3(6.5, 1.3, 1.2), Vector3(26, 0.65, -34), cover_mat, true)
	add_solid_box(root, Vector3(5.5, 1.3, 1.2), Vector3(44, 0.65, -36), cover_mat, true)
	var door_mat := WeaponModel.make_mat(Color(0.72, 0.16, 0.16), 0.35, 0.55, Color(0.45, 0.08, 0.08), 0.5)
	data["main_door"] = add_solid_box(root, Vector3(9.5, 5.2, 1.2), Vector3(38, 2.6, -59.5), door_mat, true)
	var main_beacon := MeshInstance3D.new()
	var mc := CylinderMesh.new()
	mc.top_radius = 4.5
	mc.bottom_radius = 4.5
	mc.height = 0.08
	main_beacon.mesh = mc
	var m_mat := WeaponModel.make_mat(Color(0.94, 0.27, 0.27, 0.42), 0.0, 0.3, Color(0.94, 0.27, 0.27), 1.0)
	m_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	main_beacon.material_override = m_mat
	main_beacon.position = Vector3(38, 0.05, -56)
	root.add_child(main_beacon)
	add_lamp(root, Vector3(38, 5.4, -54), Color(0.94, 0.27, 0.27), 3.2, 26.0)

	data["loot_spawns"] = [
		{ "x": -16.0, "z": 46.0, "relic": false, "log": "" },
		{ "x": 18.0, "z": 40.0, "relic": false, "log": "log_01" },
		{ "x": -24.0, "z": 4.0, "relic": false, "log": "log_02" },
		{ "x": 22.0, "z": -2.0, "relic": false, "log": "" },
		{ "x": 2.0, "z": -10.0, "relic": true, "log": "" },
		{ "x": -46.0, "z": -48.0, "relic": true, "log": "log_03" },
		{ "x": -22.0, "z": -44.0, "relic": true, "log": "" },
		{ "x": 46.0, "z": -28.0, "relic": false, "log": "log_04" },
		{ "x": 24.0, "z": -50.0, "relic": true, "log": "" }
	]

	data["enemy_spawns"] = [
		{ "type": "echo_stalker", "x": -10.0, "z": 6.0, "pts": [Vector3(-12, 0, 8), Vector3(12, 0, 8), Vector3(8, 0, -8)] },
		{ "type": "echo_stalker", "x": 16.0, "z": -4.0, "pts": [Vector3(18, 0, 6), Vector3(10, 0, -10)] },
		{ "type": "tunnel_lurker", "x": -33.0, "z": -2.0, "pts": [Vector3(-33, 0, -2), Vector3(-33, 0, 10)] },
		{ "type": "tunnel_lurker", "x": 32.0, "z": -4.0, "pts": [Vector3(32, 0, -4), Vector3(32, 0, 8)] },
		{ "type": "patrol_drone", "x": -24.0, "z": -28.0, "pts": [Vector3(-20, 0, -26), Vector3(-42, 0, -26), Vector3(-42, 0, -44), Vector3(-20, 0, -44)] },
		{ "type": "patrol_drone", "x": -46.0, "z": -46.0, "pts": [Vector3(-46, 0, -48), Vector3(-20, 0, -48), Vector3(-20, 0, -32)] },
		{ "type": "echo_stalker", "x": 34.0, "z": -28.0, "pts": [Vector3(24, 0, -26), Vector3(48, 0, -26), Vector3(48, 0, -42)] }
	]
	return data
