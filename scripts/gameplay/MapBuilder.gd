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
	sb.collision_layer = 1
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

static func add_tree(parent: Node3D, pos: Vector3, trunk_mat: Material, leaf_mat: Material) -> void:
	WeaponModel.add_cyl(parent, 0.28, 3.2, pos + Vector3(0, 1.6, 0), trunk_mat, Vector3.ZERO)
	WeaponModel.add_box(parent, Vector3(2.8, 2.2, 2.8), pos + Vector3(0, 3.8, 0), leaf_mat)
	WeaponModel.add_box(parent, Vector3(1.8, 1.5, 1.8), pos + Vector3(0, 5.2, 0), leaf_mat)

static func add_environment(root: Node3D, tod: String) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sun := DirectionalLight3D.new()
	var shadow_lvl: int = int(SettingsManager.get_val("shadows", 1))
	sun.shadow_enabled = shadow_lvl > 0

	if tod == "day":
		var sky := Sky.new()
		var sm := ProceduralSkyMaterial.new()
		sm.sky_top_color = Color(0.24, 0.56, 0.90)
		sm.sky_horizon_color = Color(0.76, 0.86, 0.96)
		sm.ground_bottom_color = Color(0.32, 0.36, 0.32)
		sm.ground_horizon_color = Color(0.68, 0.75, 0.82)
		sky.sky_material = sm
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.88
		env.fog_enabled = true
		env.fog_light_color = Color(0.74, 0.84, 0.94)
		env.fog_density = 0.0022
		sun.rotation_degrees = Vector3(-42, 34, 0)
		sun.light_color = Color(1.0, 0.96, 0.88)
		sun.light_energy = 1.45
	elif tod == "dusk":
		var sky_d := Sky.new()
		var sm_d := ProceduralSkyMaterial.new()
		sm_d.sky_top_color = Color(0.22, 0.24, 0.44)
		sm_d.sky_horizon_color = Color(0.95, 0.56, 0.32)
		sky_d.sky_material = sm_d
		env.background_mode = Environment.BG_SKY
		env.sky = sky_d
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.88, 0.62, 0.46)
		env.ambient_light_energy = 0.68
		env.fog_enabled = true
		env.fog_light_color = Color(0.78, 0.50, 0.36)
		env.fog_density = 0.0038
		sun.rotation_degrees = Vector3(-18, 68, 0)
		sun.light_color = Color(1.0, 0.66, 0.38)
		sun.light_energy = 1.15
	else: # night
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.08, 0.11, 0.16)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.45, 0.56, 0.70)
		env.ambient_light_energy = 0.68
		env.fog_enabled = true
		env.fog_light_color = Color(0.08, 0.11, 0.16)
		env.fog_density = 0.0082
		sun.rotation_degrees = Vector3(-52, 28, 0)
		sun.light_color = Color(0.74, 0.84, 0.96)
		sun.light_energy = 0.88

	we.environment = env
	root.add_child(we)
	root.add_child(sun)

static func build_world(root: Node3D, map_id: String, time_of_day: String = "day") -> Dictionary:
	var data := {
		"player_spawn": Vector3(0, 0, 52),
		"puddles": [],
		"loot_spawns": [],
		"enemy_spawns": [],
		"dummy_spawns": [],
		"early_extract": Vector3(-58, 0, 58),
		"main_extract": Vector3(48, 0, -58),
		"main_door": null,
		"terminal_pos": Vector3(-38, 0, -52),
		"terminal_screen": null,
		"world_half": 100.0
	}

	var tod := time_of_day
	if map_id == "sector04":
		tod = "night"
	add_environment(root, tod)

	var puddle_mat := WeaponModel.make_mat(Color(0.14, 0.30, 0.42, 0.76), 0.75, 0.10)
	puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# ===== MAP 2: SUNLIT MILITARY TRAINING GROUND (25m-200m lanes!) =====
	if map_id == "training":
		data["player_spawn"] = Vector3(0, 0, 12)
		data["world_half"] = 120.0
		var grass := WeaponModel.make_mat(Color(0.32, 0.42, 0.24), 0.02, 0.92)
		var lane := WeaponModel.make_mat(Color(0.28, 0.30, 0.32), 0.05, 0.86)
		var conc := WeaponModel.make_mat(Color(0.68, 0.66, 0.62), 0.05, 0.84)
		var yellow := WeaponModel.make_mat(Color(0.95, 0.74, 0.14), 0.05, 0.65)
		var container_red := WeaponModel.make_mat(Color(0.68, 0.28, 0.22), 0.25, 0.68)
		var container_olive := WeaponModel.make_mat(Color(0.30, 0.38, 0.26), 0.25, 0.68)
		var trunk := WeaponModel.make_mat(Color(0.36, 0.24, 0.14), 0.05, 0.9)
		var leaf := WeaponModel.make_mat(Color(0.22, 0.44, 0.20), 0.05, 0.85)

		add_solid_box(root, Vector3(260, 0.4, 280), Vector3(0, -0.2, -90), grass, true)
		add_solid_box(root, Vector3(44, 0.04, 230), Vector3(0, 0.02, -95), lane, false)

		# Recoil Control Wall (close left)
		add_solid_box(root, Vector3(8.0, 4.5, 0.8), Vector3(-16, 2.25, -4), conc, true)
		add_solid_box(root, Vector3(7.2, 0.16, 0.86), Vector3(-16, 2.2, -4), yellow, false)

		# Distance Markers & Target Lanes: 25m, 50m, 100m, 150m, 200m
		var dists := [25.0, 50.0, 100.0, 150.0, 200.0]
		for d in dists:
			var tz: float = 12.0 - float(d)
			add_solid_box(root, Vector3(44, 0.05, 0.35), Vector3(0, 0.03, tz), yellow, false)
			var sign_lbl := Label3D.new()
			sign_lbl.text = "%dm" % int(d)
			sign_lbl.font_size = 72
			sign_lbl.modulate = Color(1.0, 0.86, 0.25)
			sign_lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			sign_lbl.position = Vector3(-18, 2.6, tz)
			root.add_child(sign_lbl)
			data["dummy_spawns"].append({ "x": -6.0, "z": tz, "moving": false, "range": 0.0 })
			data["dummy_spawns"].append({ "x": 6.0, "z": tz, "moving": d <= 100.0, "range": 6.0 })

		# Cover / Peek / Jump Practice Containers
		add_solid_box(root, Vector3(2.8, 2.4, 6.2), Vector3(14, 1.2, 4), container_red, true)
		add_solid_box(root, Vector3(2.8, 2.4, 6.2), Vector3(18, 1.2, -6), container_olive, true)
		add_solid_box(root, Vector3(4.0, 1.15, 0.8), Vector3(8, 0.57, 6), conc, true)
		# Overhead beam for headroom crouch/prone test
		add_solid_box(root, Vector3(4.5, 0.4, 3.0), Vector3(-12, 1.45, 8), conc, true)

		# Sound-radius rings (3m, 8m, 18m)
		for entry in [
			{ "r": 3.0, "c": Color(0.06, 0.73, 0.51) },
			{ "r": 8.0, "c": Color(0.13, 0.83, 0.93) },
			{ "r": 18.0, "c": Color(0.96, 0.65, 0.14) }
		]:
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = entry["r"] - 0.10
			tm.outer_radius = entry["r"]
			tm.rings = 32
			tm.ring_segments = 6
			ring.mesh = tm
			ring.material_override = WeaponModel.make_mat(entry["c"], 0.0, 0.5, entry["c"], 0.7)
			ring.position = Vector3(22, 0.04, 14)
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(ring)

		data["puddles"].append(add_puddle(root, 22, 10, 4.0, 3.0, puddle_mat))
		for tp in [Vector3(-32, 0, -20), Vector3(-36, 0, -68), Vector3(34, 0, -34), Vector3(38, 0, -90), Vector3(-38, 0, -140), Vector3(36, 0, -150)]:
			add_tree(root, tp, trunk, leaf)
		return data

	# ===== MAP 1: QUARANTINE OUTSKIRTS (SUNLIT DAYTIME COMPOUND 220x220m) =====
	if map_id == "outskirts":
		data["player_spawn"] = Vector3(0, 0, 72)
		data["early_extract"] = Vector3(-68, 0, 62)
		data["main_extract"] = Vector3(62, 0, -72)
		data["terminal_pos"] = Vector3(0, 0, -4)
		data["world_half"] = 104.0

		var grass := WeaponModel.make_mat(Color(0.36, 0.43, 0.25), 0.02, 0.92)
		var road := WeaponModel.make_mat(Color(0.22, 0.24, 0.26), 0.05, 0.88)
		var stripe := WeaponModel.make_mat(Color(0.95, 0.76, 0.16), 0.05, 0.72)
		var wall_beige := WeaponModel.make_mat(Color(0.76, 0.70, 0.58), 0.05, 0.82)
		var roof_slate := WeaponModel.make_mat(Color(0.32, 0.36, 0.40), 0.15, 0.76)
		var cont_terra := WeaponModel.make_mat(Color(0.72, 0.31, 0.22), 0.25, 0.68)
		var cont_olive := WeaponModel.make_mat(Color(0.32, 0.42, 0.28), 0.25, 0.68)
		var sandbag := WeaponModel.make_mat(Color(0.68, 0.60, 0.42), 0.05, 0.92)
		var trunk := WeaponModel.make_mat(Color(0.36, 0.24, 0.14), 0.05, 0.9)
		var leaf := WeaponModel.make_mat(Color(0.24, 0.46, 0.22), 0.05, 0.85)

		add_solid_box(root, Vector3(230, 0.4, 230), Vector3(0, -0.2, 0), grass, true)
		# Main intersecting asphalt roads
		add_solid_box(root, Vector3(14, 0.04, 200), Vector3(0, 0.02, 0), road, false)
		add_solid_box(root, Vector3(200, 0.04, 14), Vector3(0, 0.02, 0), road, false)
		for sz in [-60, -30, 30, 60]:
			add_solid_box(root, Vector3(0.3, 0.05, 10), Vector3(0, 0.03, sz), stripe, false)

		# Perimeter fence
		add_solid_box(root, Vector3(212, 4, 2), Vector3(0, 2, -106), roof_slate, true)
		add_solid_box(root, Vector3(212, 4, 2), Vector3(0, 2, 106), roof_slate, true)
		add_solid_box(root, Vector3(2, 4, 212), Vector3(-106, 2, 0), roof_slate, true)
		add_solid_box(root, Vector3(2, 4, 212), Vector3(106, 2, 0), roof_slate, true)

		# Central plaza terminal & sandbag cover
		add_solid_box(root, Vector3(1.4, 1.8, 1.0), Vector3(0, 0.9, -4), roof_slate, true)
		data["terminal_screen"] = add_solid_box(root, Vector3(1.1, 0.65, 0.08), Vector3(0, 1.45, -3.45), stripe, false)
		add_solid_box(root, Vector3(6.0, 1.15, 1.2), Vector3(-10, 0.57, 14), sandbag, true)
		add_solid_box(root, Vector3(6.0, 1.15, 1.2), Vector3(10, 0.57, -14), sandbag, true)

		# Shipping container alleys (great for CQC & peeking!)
		for cpos in [
			{ "p": Vector3(-28, 1.3, 28), "s": Vector3(2.8, 2.6, 8.2), "m": cont_terra },
			{ "p": Vector3(-22, 1.3, 18), "s": Vector3(8.2, 2.6, 2.8), "m": cont_olive },
			{ "p": Vector3(28, 1.3, 30), "s": Vector3(2.8, 2.6, 8.2), "m": cont_olive },
			{ "p": Vector3(24, 1.3, -26), "s": Vector3(8.2, 2.6, 2.8), "m": cont_terra },
			{ "p": Vector3(-32, 1.3, -30), "s": Vector3(2.8, 2.6, 8.2), "m": cont_terra }
		]:
			add_solid_box(root, cpos["s"], cpos["p"], cpos["m"], true)

		# Compound buildings
		for b in [
			{ "p": Vector3(-48, 3.0, -48), "s": Vector3(18, 6, 14) },
			{ "p": Vector3(48, 3.0, -44), "s": Vector3(16, 6, 16) },
			{ "p": Vector3(-52, 2.4, 34), "s": Vector3(14, 4.8, 12) },
			{ "p": Vector3(50, 2.4, 38), "s": Vector3(14, 4.8, 12) }
		]:
			add_solid_box(root, b["s"], b["p"], wall_beige, true)
			add_solid_box(root, Vector3(b["s"].x + 0.8, 0.5, b["s"].z + 0.8), b["p"] + Vector3(0, b["s"].y * 0.5 + 0.25, 0), roof_slate, false)

		# Elevated sniper watchtower (East)
		add_solid_box(root, Vector3(5.5, 0.4, 5.5), Vector3(18, 5.2, -56), roof_slate, true)
		for lx in [-2.3, 2.3]:
			for lz in [-2.3, 2.3]:
				add_solid_box(root, Vector3(0.4, 5.2, 0.4), Vector3(18 + lx, 2.6, -56 + lz), trunk, true)

		# Trees
		for tp in [
			Vector3(-18, 0, 56), Vector3(22, 0, 58), Vector3(-74, 0, 12), Vector3(76, 0, 14),
			Vector3(-72, 0, -68), Vector3(78, 0, -18), Vector3(-16, 0, -76), Vector3(38, 0, -78)
		]:
			add_tree(root, tp, trunk, leaf)

		# Extraction beacons
		var e_mat := WeaponModel.make_mat(Color(0.13, 0.83, 0.93, 0.55), 0.0, 0.3, Color(0.13, 0.83, 0.93), 1.2)
		e_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var eb := WeaponModel.add_cyl(root, 4.2, 0.1, Vector3(-68, 0.06, 62), e_mat, Vector3.ZERO)
		eb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var m_mat := WeaponModel.make_mat(Color(0.96, 0.65, 0.14, 0.55), 0.0, 0.3, Color(0.96, 0.65, 0.14), 1.2)
		m_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var mb := WeaponModel.add_cyl(root, 4.8, 0.1, Vector3(62, 0.06, -72), m_mat, Vector3.ZERO)
		mb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		data["main_door"] = add_solid_box(root, Vector3(9.0, 5.0, 1.2), Vector3(62, 2.5, -78), cont_terra, true)

		data["puddles"].append(add_puddle(root, -4, 38, 4.8, 3.2, puddle_mat))
		data["puddles"].append(add_puddle(root, 6, -24, 4.6, 3.0, puddle_mat))

		data["loot_spawns"] = [
			{ "x": -22.0, "z": 24.0, "relic": false, "log": "log_01" },
			{ "x": 28.0, "z": 20.0, "relic": false, "log": "" },
			{ "x": -40.0, "z": -36.0, "relic": true, "log": "log_02" },
			{ "x": 38.0, "z": -34.0, "relic": true, "log": "log_03" },
			{ "x": 0.0, "z": -48.0, "relic": true, "log": "log_04" }
		]
		data["enemy_spawns"] = [
			{ "type": "echo_stalker", "x": -18.0, "z": 10.0, "pts": [Vector3(-20, 0, 12), Vector3(14, 0, 12)] },
			{ "type": "echo_stalker", "x": 20.0, "z": -16.0, "pts": [Vector3(24, 0, -18), Vector3(-16, 0, -18)] },
			{ "type": "tunnel_lurker", "x": -34.0, "z": 24.0, "pts": [Vector3(-34, 0, 24), Vector3(-20, 0, 10)] },
			{ "type": "patrol_drone", "x": 0.0, "z": -28.0, "pts": [Vector3(-28, 0, -28), Vector3(28, 0, -28), Vector3(28, 0, -54), Vector3(-28, 0, -54)] },
			{ "type": "patrol_drone", "x": -44.0, "z": -60.0, "pts": [Vector3(-44, 0, -60), Vector3(-12, 0, -60)] },
			{ "type": "echo_stalker", "x": 42.0, "z": -58.0, "pts": [Vector3(34, 0, -58), Vector3(58, 0, -40)] }
		]
		return data

	# ===== MAP 3: SECTOR 04 METRO & LAB (NIGHT STEALTH HORROR) =====
	data["player_spawn"] = Vector3(0, 0, 52)
	data["early_extract"] = Vector3(-48, 0, 48)
	data["main_extract"] = Vector3(38, 0, -56)
	data["terminal_pos"] = Vector3(-38, 0, -52)
	data["world_half"] = 65.0

	var asphalt := WeaponModel.make_mat(Color(0.18, 0.21, 0.24), 0.05, 0.88)
	var metro_floor := WeaponModel.make_mat(Color(0.11, 0.13, 0.16), 0.1, 0.82)
	var wall_dark := WeaponModel.make_mat(Color(0.12, 0.15, 0.18), 0.1, 0.86)
	var cover_mat := WeaponModel.make_mat(Color(0.32, 0.37, 0.42), 0.25, 0.72)
	var strip_amber := WeaponModel.make_mat(Color(0.96, 0.65, 0.14), 0.0, 0.3, Color(0.96, 0.65, 0.14), 1.0)
	var strip_red := WeaponModel.make_mat(Color(0.90, 0.20, 0.20), 0.0, 0.3, Color(0.90, 0.20, 0.20), 0.85)

	add_solid_box(root, Vector3(144, 0.4, 144), Vector3(0, -0.2, 0), asphalt, true)
	add_solid_box(root, Vector3(128, 0.02, 34), Vector3(0, 0.01, 0), metro_floor, false)
	add_solid_box(root, Vector3(136, 7, 2), Vector3(0, 3.5, -66), wall_dark, true)
	add_solid_box(root, Vector3(136, 7, 2), Vector3(0, 3.5, 66), wall_dark, true)
	add_solid_box(root, Vector3(2, 7, 134), Vector3(-66, 3.5, 0), wall_dark, true)
	add_solid_box(root, Vector3(2, 7, 134), Vector3(66, 3.5, 0), wall_dark, true)

	for px in [-36.0, -18.0, 0.0, 18.0, 36.0]:
		add_solid_box(root, Vector3(2.6, 5.2, 2.6), Vector3(px, 2.6, 2.0), cover_mat, true)
	add_solid_box(root, Vector3(0.16, 0.02, 14), Vector3(-18, 0.03, 10), strip_amber, false)
	add_solid_box(root, Vector3(0.16, 0.02, 14), Vector3(18, 0.03, 10), strip_amber, false)
	add_solid_box(root, Vector3(30, 0.02, 0.14), Vector3(0, 0.03, -6), strip_red, false)
	add_lamp(root, Vector3(0, 6.2, 50), Color(0.84, 0.92, 1.0), 4.0, 34.0)
	add_lamp(root, Vector3(-16, 4.6, 2), Color(0.90, 0.18, 0.18), 2.2, 18.0)
	add_lamp(root, Vector3(16, 4.6, 2), Color(0.90, 0.18, 0.18), 2.2, 18.0)

	add_solid_box(root, Vector3(1.4, 1.8, 1.0), Vector3(-38, 0.9, -52), wall_dark, true)
	data["terminal_screen"] = add_solid_box(root, Vector3(1.1, 0.65, 0.08), Vector3(-38, 1.45, -51.45), strip_amber, false)
	data["main_door"] = add_solid_box(root, Vector3(9.5, 5.2, 1.2), Vector3(38, 2.6, -59.5), strip_red, true)
	data["puddles"].append(add_puddle(root, -4, 46, 5.2, 3.4, puddle_mat))

	data["loot_spawns"] = [
		{ "x": -16.0, "z": 46.0, "relic": false, "log": "log_01" },
		{ "x": -24.0, "z": 4.0, "relic": false, "log": "log_02" },
		{ "x": -46.0, "z": -48.0, "relic": true, "log": "log_03" },
		{ "x": 46.0, "z": -28.0, "relic": false, "log": "log_04" }
	]
	data["enemy_spawns"] = [
		{ "type": "echo_stalker", "x": -10.0, "z": 6.0, "pts": [Vector3(-12, 0, 8), Vector3(12, 0, 8)] },
		{ "type": "tunnel_lurker", "x": -33.0, "z": -2.0, "pts": [Vector3(-33, 0, -2), Vector3(-33, 0, 10)] },
		{ "type": "patrol_drone", "x": -24.0, "z": -28.0, "pts": [Vector3(-20, 0, -26), Vector3(-42, 0, -26), Vector3(-42, 0, -44)] }
	]
	return data
