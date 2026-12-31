class_name MatchWorld
extends Node3D

var player: PlayerController
var map_data: Dictionary = {}
var enemies: Array[Dictionary] = []
var loot_crates: Array[Dictionary] = []
var dummies: Array[Dictionary] = []
var flares: Array[Dictionary] = []

var elapsed := 0.0
var time_left := 900.0
var kills := 0
var headshots := 0
var backpack: Array[Dictionary] = []
var terminal_hacked := false
var holdout_active := false
var holdout_timer := 60.0
var main_open := false
var extract_progress := 0.0
var ai_accum := 0.0
var hud_accum := 0.0
var hit_marker_callback: Callable

func start_match(mode: String) -> void:
	map_data = MapBuilder.build_world(self, mode)
	PoolManager.bind_world(self)

	player = PlayerController.new()
	player.name = "Player"
	add_child(player)
	player.setup(map_data["player_spawn"], map_data["puddles"], mode == "training")
	player.fired_shot.connect(_on_player_fired)
	player.noise_emitted.connect(_on_noise)
	player.interact_requested.connect(_on_interact)
	player.throwable_requested.connect(_on_throw)
	player.skill_requested.connect(_on_skill)

	# Spawn loot crates
	for ls in map_data["loot_spawns"]:
		var crate := Node3D.new()
		crate.position = Vector3(ls["x"], 0, ls["z"])
		var col := Color(0.13, 0.83, 0.93) if bool(ls["relic"]) else Color(0.96, 0.65, 0.14)
		WeaponModel.add_box(crate, Vector3(0.9, 0.54, 0.62), Vector3(0, 0.27, 0), WeaponModel.make_mat(Color(0.24, 0.28, 0.26)))
		WeaponModel.add_box(crate, Vector3(0.94, 0.08, 0.66), Vector3(0, 0.54, 0), WeaponModel.make_mat(col, 0.0, 0.3, col, 1.0))
		add_child(crate)
		loot_crates.append({ "x": ls["x"], "z": ls["z"], "relic": ls["relic"], "log": ls["log"], "opened": false, "node": crate })

	# Spawn training dummies
	for ds in map_data["dummy_spawns"]:
		var d := Node3D.new()
		d.position = Vector3(ds["x"], 0, ds["z"])
		WeaponModel.add_box(d, Vector3(0.55, 0.1, 0.55), Vector3(0, 0.05, 0), WeaponModel.make_mat(Color(0.18, 0.22, 0.26)))
		WeaponModel.add_box(d, Vector3(0.52, 0.72, 0.22), Vector3(0, 1.15, 0), WeaponModel.make_mat(Color(0.75, 0.42, 0.12) if bool(ds["moving"]) else Color(0.42, 0.48, 0.54)))
		WeaponModel.add_box(d, Vector3(0.28, 0.28, 0.24), Vector3(0, 1.72, 0), WeaponModel.make_mat(Color(0.94, 0.27, 0.27), 0.0, 0.4, Color(0.94, 0.27, 0.27), 0.5))
		add_child(d)
		dummies.append({ "base_x": ds["x"], "x": ds["x"], "z": ds["z"], "moving": ds["moving"], "range": ds["range"], "phase": randf() * TAU, "node": d })

	# Spawn AI enemies with dynamic squad scaling
	if mode != "training":
		var n := clampi(NetworkManager.squad.size(), 1, 6)
		var hp_mult := (1.0 + 0.55 * float(n - 1)) * (1.35 if GameState.difficulty == "hardcore" else 1.0)
		for sp in map_data["enemy_spawns"]:
			_spawn_enemy(sp["type"], Vector3(sp["x"], 0, sp["z"]), sp["pts"], hp_mult)

func _spawn_enemy(etype: String, pos: Vector3, pts: Array, hp_mult: float) -> void:
	var rig := EnemyRig.new()
	rig.build(etype)
	rig.position = pos
	add_child(rig)
	var base_hp := 180.0 if etype == "patrol_drone" else (115.0 if etype == "tunnel_lurker" else 130.0)
	enemies.append({
		"type": etype,
		"rig": rig,
		"pos": pos,
		"yaw": 0.0,
		"hp": base_hp * hp_mult,
		"max_hp": base_hp * hp_mult,
		"state": "PATROL",
		"pts": pts,
		"pt_idx": 0,
		"target": pos,
		"timer": 0.0,
		"stun": 0.0,
		"atk_cd": 0.0,
		"hearing": 1.6 if etype == "echo_stalker" else (1.0 if etype == "tunnel_lurker" else 0.45),
		"vision": 3.5 if etype == "echo_stalker" else (14.0 if etype == "tunnel_lurker" else 18.0),
		"speed": 5.2 if etype == "echo_stalker" else (4.6 if etype == "tunnel_lurker" else 3.2)
	})

func _on_player_fired(origin: Vector3, dir: Vector3, wd: Dictionary, suppressed: bool) -> void:
	var pellets := int(wd["pellets"])
	var spread := float(wd["spread_ads"] if player.is_ads else wd["spread_hip"])
	var range_m := float(wd["range"])
	var hit_any := false
	var hit_weak := false
	var hit_kill := false

	for p in range(pellets):
		var d := (dir + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()
		var max_t := range_m
		var space := get_world_3d().direct_space_state
		var query := PhysicsRayQueryParameters3D.create(origin, origin + d * range_m, 1)
		var res := space.intersect_ray(query)
		var end_pos := origin + d * range_m
		if not res.is_empty():
			end_pos = res["position"]
			max_t = origin.distance_to(end_pos)

		# Check enemy sphere hits (weak-point core/head = 2x)
		var best_e: Dictionary = {}
		var best_weak := false
		for en in enemies:
			if en["state"] == "DEAD":
				continue
			var ep: Vector3 = en["pos"]
			var head_y := 2.0 if en["type"] == "patrol_drone" else (0.72 if en["type"] == "tunnel_lurker" else 1.62)
			var body_y := 2.0 if en["type"] == "patrol_drone" else (0.50 if en["type"] == "tunnel_lurker" else 1.05)
			var th := _ray_sphere(origin, d, Vector3(ep.x, head_y, ep.z), 0.34, max_t)
			if th >= 0.0:
				max_t = th
				best_e = en
				best_weak = true
			else:
				var tb := _ray_sphere(origin, d, Vector3(ep.x, body_y, ep.z), 0.62, max_t)
				if tb >= 0.0:
					max_t = tb
					best_e = en
					best_weak = false

		# Check training dummies
		var hit_dummy := false
		if best_e.is_empty():
			for dm in dummies:
				var dp := Vector3(dm["x"], 1.72, dm["z"])
				if _ray_sphere(origin, d, dp, 0.25, max_t) >= 0.0:
					hit_dummy = true
					hit_weak = true
					break
				if _ray_sphere(origin, d, Vector3(dm["x"], 1.15, dm["z"]), 0.45, max_t) >= 0.0:
					hit_dummy = true
					break

		if p == 0:
			var tracer_end := origin + d * max_t
			PoolManager.spawn_tracer(origin + Vector3(0, -0.1, 0) + d * 0.7, tracer_end, suppressed)
			PoolManager.spawn_spark(tracer_end)

		if not best_e.is_empty():
			hit_any = true
			hit_weak = hit_weak or best_weak
			var dmg := float(wd["damage"]) * (float(wd["headshot_mult"]) if best_weak else 1.0)
			if best_e["type"] == "patrol_drone" and not best_weak:
				dmg *= 0.5
			best_e["hp"] = float(best_e["hp"]) - dmg
			best_e["state"] = "COMBAT"
			best_e["target"] = player.global_position
			best_e["timer"] = 12.0
			if float(best_e["hp"]) <= 0.0:
				best_e["state"] = "DEAD"
				best_e["rig"].queue_free()
				kills += 1
				if best_weak:
					headshots += 1
				hit_kill = true
		elif hit_dummy:
			hit_any = true

	if hit_any:
		AudioManager.play_hit(hit_weak, hit_kill)
		if hit_marker_callback.is_valid():
			hit_marker_callback.call(hit_kill, hit_weak)

func _ray_sphere(o: Vector3, d: Vector3, c: Vector3, r: float, max_t: float) -> float:
	var f := o - c
	var b := 2.0 * f.dot(d)
	var cc := f.length_squared() - r * r
	var disc := b * b - 4.0 * cc
	if disc < 0.0:
		return -1.0
	var t := (-b - sqrt(disc)) * 0.5
	if t >= 0.0 and t <= max_t:
		return t
	return -1.0

func _on_noise(pos: Vector3, radius: float) -> void:
	for en in enemies:
		if en["state"] == "DEAD" or en["state"] == "STUNNED":
			continue
		if Vector3(en["pos"]).distance_to(pos) <= radius * float(en["hearing"]):
			en["target"] = pos
			if en["state"] == "PATROL" or en["state"] == "SEARCH":
				en["state"] = "SUSPICIOUS"
				en["timer"] = 12.0
				if en["type"] == "echo_stalker":
					AudioManager.play_alert()

func _on_interact() -> void:
	var pp := player.global_position
	var tpos: Vector3 = map_data["terminal_pos"]
	if not terminal_hacked and pp.distance_to(tpos) < 3.6:
		terminal_hacked = true
		var ts = map_data["terminal_screen"]
		if ts is MeshInstance3D:
			ts.material_override = WeaponModel.make_mat(Color(0.06, 0.73, 0.51), 0.0, 0.3, Color(0.06, 0.73, 0.51), 1.4)
		AudioManager.play_pickup()
		GameState.notify("Vault Terminal hacked! Go to Zone D Blast Door.")
		return

	var mx: Vector3 = map_data["main_extract"]
	if not holdout_active and not main_open and pp.distance_to(mx) < 6.5:
		holdout_active = true
		holdout_timer = 60.0
		_on_noise(mx, 75.0)
		AudioManager.play_alert()
		GameState.notify("Blast Door Holdout started (60s)!")
		return

	for lc in loot_crates:
		if bool(lc["opened"]):
			continue
		if pp.distance_to(Vector3(lc["x"], 0, lc["z"])) < 3.4:
			lc["opened"] = true
			lc["node"].queue_free()
			AudioManager.play_pickup()
			var tpl: Dictionary = GameCatalog.LOOT_TEMPLATES[randi() % GameCatalog.LOOT_TEMPLATES.size()]
			backpack.append(tpl.duplicate())
			GameState.notify("Looted: %s" % tpl["name"])
			if str(lc["log"]) != "" and not SaveManager.data["extracted_logs"].has(lc["log"]):
				SaveManager.data["extracted_logs"].append(lc["log"])
			return

func _on_throw(id: String) -> void:
	var counts: Dictionary = SaveManager.data["throwables"]
	if GameState.mode != "training" and int(counts.get(id, 0)) <= 0:
		GameState.notify("No %s left" % id.to_upper())
		return
	if GameState.mode != "training":
		counts[id] = int(counts.get(id, 0)) - 1
	var fwd := -player.camera.global_basis.z
	var target := player.global_position + Vector3(fwd.x, 0, fwd.z).normalized() * 12.0
	if id == "flare":
		var fl := OmniLight3D.new()
		fl.position = target + Vector3(0, 1.0, 0)
		fl.light_color = Color(1.0, 0.42, 0.17)
		fl.light_energy = 5.0
		fl.omni_range = 20.0
		add_child(fl)
		flares.append({ "pos": target, "timer": 10.0, "node": fl })
		_on_noise(target, 28.0)
		GameState.notify("Flare deployed (luring Echo Stalkers)")
	elif id == "frag":
		AudioManager.play_explosion()
		for en in enemies:
			if en["state"] != "DEAD" and Vector3(en["pos"]).distance_to(target) <= 8.5:
				en["hp"] = float(en["hp"]) - 140.0
				if float(en["hp"]) <= 0.0:
					en["state"] = "DEAD"
					en["rig"].queue_free()
					kills += 1
		GameState.notify("Frag detonated!")
	else:
		AudioManager.play_emp()
		for en in enemies:
			if en["state"] != "DEAD" and en["type"] == "patrol_drone" and Vector3(en["pos"]).distance_to(target) <= 12.0:
				en["stun"] = 6.0
				en["state"] = "STUNNED"
		GameState.notify("EMP Pulse — Drones disabled (6s)")

func _on_skill() -> void:
	if player.skill_cd > 0.0:
		return
	var ch_id: String = str(SaveManager.data.get("selected_char", "scout"))
	var role: Dictionary = GameCatalog.CHARACTERS.get(ch_id, GameCatalog.CHARACTERS["scout"])
	player.skill_cd = float(role["cooldown"])
	AudioManager.play_pickup()
	if ch_id == "medic":
		player.hp = minf(player.max_hp, player.hp + 40.0)
		GameState.notify("Stim Injector +40 HP")
	elif ch_id == "technician":
		AudioManager.play_emp()
		for en in enemies:
			if en["type"] == "patrol_drone" and Vector3(en["pos"]).distance_to(player.global_position) <= 18.0:
				en["stun"] = 4.5
				en["state"] = "STUNNED"
		GameState.notify("Jammer Pulse active")
	else:
		GameState.notify("%s activated!" % role["active"])

func _process(delta: float) -> void:
	elapsed += delta
	if GameState.mode != "training":
		time_left = maxf(0.0, time_left - delta)
		if time_left <= 0.0:
			finish_raid(false, "kia")
			return
		if holdout_active:
			holdout_timer -= delta
			if holdout_timer <= 0.0:
				holdout_active = false
				main_open = true
				var door = map_data["main_door"]
				if door is Node3D:
					door.position.y = 7.0
				GameState.notify("BLAST DOOR OPEN! Extract now!")

	# Update training dummies
	for dm in dummies:
		if bool(dm["moving"]):
			dm["x"] = float(dm["base_x"]) + sin(elapsed * 1.4 + float(dm["phase"])) * float(dm["range"])
			dm["node"].position.x = dm["x"]

	# Update flares
	for i in range(flares.size() - 1, -1, -1):
		flares[i]["timer"] = float(flares[i]["timer"]) - delta
		if float(flares[i]["timer"]) <= 0.0:
			flares[i]["node"].queue_free()
			flares.remove_at(i)

	# 10 Hz AI tick
	ai_accum += delta
	if ai_accum >= 0.1:
		_tick_ai(ai_accum)
		ai_accum = 0.0

	# Extraction check
	var pp := player.global_position
	var ex_label := ""
	if GameState.mode != "training":
		if main_open and pp.distance_to(map_data["main_extract"]) <= 4.6:
			ex_label = "MAIN EXTRACT"
			extract_progress += delta
			if extract_progress >= 8.0:
				finish_raid(true, "main")
				return
		elif pp.distance_to(map_data["early_extract"]) <= 4.2:
			ex_label = "EARLY EXTRACT"
			extract_progress += delta
			if extract_progress >= 8.0:
				finish_raid(true, "early")
				return
		else:
			extract_progress = 0.0

	# Push HUD snapshot at ~20 Hz
	hud_accum += delta
	if hud_accum >= 0.05:
		_sync_hud(ex_label)
		hud_accum = 0.0

func _tick_ai(dt: float) -> void:
	var pp := player.global_position
	for en in enemies:
		if en["state"] == "DEAD":
			continue
		var rig: EnemyRig = en["rig"]
		if float(en["stun"]) > 0.0:
			en["stun"] = float(en["stun"]) - dt
			en["state"] = "STUNNED"
			rig.set_ai_state("STUNNED")
			continue

		var ep: Vector3 = en["pos"]
		var dist := ep.distance_to(pp)
		var eff_vis := float(en["vision"]) * (1.0 if player.flashlight_on else 0.35)
		if dist <= eff_vis:
			en["state"] = "COMBAT"
			en["target"] = pp
			en["timer"] = 12.0

		var dest := ep
		var spd := float(en["speed"]) * 0.55
		if en["state"] == "PATROL":
			var pts: Array = en["pts"]
			if pts.size() > 0:
				dest = pts[int(en["pt_idx"]) % pts.size()]
				if ep.distance_to(dest) < 1.2:
					en["pt_idx"] = (int(en["pt_idx"]) + 1) % pts.size()
		elif en["state"] == "SUSPICIOUS":
			dest = en["target"]
			spd = float(en["speed"]) * 0.85
			en["timer"] = float(en["timer"]) - dt
			if ep.distance_to(dest) < 1.5 or float(en["timer"]) <= 0.0:
				en["state"] = "SEARCH"
				en["timer"] = 8.0
		elif en["state"] == "COMBAT":
			dest = en["target"]
			spd = float(en["speed"]) * 1.15
			en["timer"] = float(en["timer"]) - dt
			if float(en["timer"]) <= 0.0:
				en["state"] = "SEARCH"
				en["timer"] = 8.0
		elif en["state"] == "SEARCH":
			en["timer"] = float(en["timer"]) - dt
			if float(en["timer"]) <= 0.0:
				en["state"] = "PATROL"

		var move_v := dest - ep
		move_v.y = 0.0
		if move_v.length() > 0.6 and en["state"] != "SEARCH":
			ep += move_v.normalized() * minf(move_v.length(), spd * dt)
			en["pos"] = ep
			rig.position = ep
			rig.rotation.y = atan2(-move_v.x, -move_v.z)

		rig.set_ai_state(en["state"])
		rig.animate(elapsed, en["state"])

		# Attack player
		en["atk_cd"] = maxf(0.0, float(en["atk_cd"]) - dt)
		var atk_r := 14.0 if en["type"] == "patrol_drone" else 2.4
		if en["state"] == "COMBAT" and dist <= atk_r and float(en["atk_cd"]) <= 0.0:
			en["atk_cd"] = 1.1
			var tier: int = int(SaveManager.data.get("armor_tier", 2))
			var mit := float(GameCatalog.ARMORS[tier]["mitigation"]) if player.armor > 0.0 else 0.0
			var raw := 14.0 if en["type"] == "patrol_drone" else 20.0
			player.armor = maxf(0.0, player.armor - raw * 0.45)
			player.hp = maxf(0.0, player.hp - raw * (1.0 - mit))
			if player.hp <= 0.0:
				finish_raid(false, "kia")
				return

func _sync_hud(ex_label: String) -> void:
	var pp := player.global_position
	var zone := "Zone A"
	if GameState.mode == "training":
		zone = "Range 01"
	elif pp.z < -16.0:
		zone = "Zone C" if pp.x < 0.0 else "Zone D"
	elif pp.z < 17.0:
		zone = "Zone B"

	var prompt := ""
	if not terminal_hacked and pp.distance_to(map_data["terminal_pos"]) < 3.6:
		prompt = "Hack Terminal"
	elif not holdout_active and not main_open and pp.distance_to(map_data["main_extract"]) < 6.5:
		prompt = "Blast Door (60s)"
	else:
		for lc in loot_crates:
			if not bool(lc["opened"]) and pp.distance_to(Vector3(lc["x"], 0, lc["z"])) < 3.4:
				prompt = "Open Crate"
				break

	var alert := "clear"
	var blips: Array = []
	for en in enemies:
		if en["state"] == "DEAD":
			continue
		if en["state"] == "COMBAT":
			alert = "combat"
		elif en["state"] == "SUSPICIOUS" and alert == "clear":
			alert = "suspicious"
		if Vector3(en["pos"]).distance_to(pp) <= 30.0 or en["state"] != "PATROL":
			blips.append({ "x": en["pos"].x, "z": en["pos"].z, "type": "enemy", "state": en["state"] })
	for lc in loot_crates:
		if not bool(lc["opened"]) and Vector3(lc["x"], 0, lc["z"]).distance_to(pp) <= 22.0:
			blips.append({ "x": lc["x"], "z": lc["z"], "type": "loot" })

	GameState.hud = {
		"hp": player.hp,
		"max_hp": player.max_hp,
		"armor": player.armor,
		"max_armor": player.max_armor,
		"stamina": player.stamina,
		"max_stamina": player.max_stamina,
		"stance": player.stance,
		"peek": player.lean_current,
		"is_ads": player.is_ads,
		"flashlight_on": player.flashlight_on,
		"noise_radius": player.noise_radius,
		"surface": player.surface_type,
		"weapon_id": player.weapon_id,
		"ammo": int(player.ammo_mag.get(player.weapon_id, 0)),
		"reserve": int(player.ammo_res.get(player.weapon_id, 0)),
		"reloading": player.reloading,
		"kills": kills,
		"headshots": headshots,
		"bag_count": backpack.size(),
		"bag_max": 10 + int(GameCatalog.CHARACTERS.get(str(SaveManager.data.get("selected_char", "scout")), {}).get("bonus_slots", 0)),
		"lock_count": SaveManager.data["lock_box"].size(),
		"lock_max": SaveManager.get_lock_box_slots(),
		"zone": zone,
		"time_left": time_left,
		"alert": alert,
		"skill_cd": player.skill_cd,
		"throwable": player.active_throwable,
		"throwable_count": int(SaveManager.data["throwables"].get(player.active_throwable, 0)),
		"medkits": int(SaveManager.data.get("medkits", 0)),
		"prompt": prompt,
		"low_ceiling": player.low_ceiling_blocked,
		"extract_label": ex_label,
		"extract_progress": extract_progress,
		"holdout_active": holdout_active,
		"holdout_timer": holdout_timer,
		"player_pos": pp,
		"player_yaw": player.yaw,
		"blips": blips
	}

func finish_raid(extracted: bool, ex_type: String) -> void:
	var credits := 0
	var cores := 0
	if extracted and GameState.mode != "training":
		credits = 180 + kills * 45 + (350 if ex_type == "main" else 120)
		cores = 2 if ex_type == "main" else 1
		for it in backpack:
			credits += int(it.get("value", 0))
			cores += int(it.get("cores", 0))
			SaveManager.data["stash"].append(it)
	elif not extracted and GameState.mode != "training":
		credits = kills * 25
		var chance := SaveManager.get_recovery_chance()
		var recovered: Array = []
		for it in backpack:
			if randf() <= chance:
				recovered.append(it)
		if recovered.size() > 0:
			SaveManager.data["mail"].push_front({
				"id": "rec_%d" % Time.get_ticks_msec(),
				"title": "Recovery Drone (%d items)" % recovered.size(),
				"sender": "Drone Network",
				"body": "Autonomous drone recovered %d item(s) (%.0f%% roll)." % [recovered.size(), chance * 100.0],
				"credits": 0,
				"items": recovered
			})

	SaveManager.data["credits"] = int(SaveManager.data.get("credits", 0)) + credits
	SaveManager.data["research_cores"] = int(SaveManager.data.get("research_cores", 0)) + cores
	SaveManager.data["armor_dur"] = player.armor
	SaveManager.save()

	GameState.last_result = {
		"extracted": extracted,
		"type": ex_type,
		"mode": GameState.mode,
		"duration": int(elapsed),
		"kills": kills,
		"headshots": headshots,
		"credits": credits,
		"cores": cores
	}
	GameState.go_to("result")
