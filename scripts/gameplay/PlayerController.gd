class_name PlayerController
extends CharacterBody3D

const GRAVITY := 24.0
const JUMP_VELOCITY := 8.2
const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.12

const STAND_SPEED := 4.8
const SPRINT_SPEED := 7.0
const CROUCH_SPEED := 2.4
const PRONE_SPEED := 1.2

const STAND_H := 1.80
const STAND_R := 0.34
const STAND_EYE := 1.62
const CROUCH_H := 1.15
const CROUCH_R := 0.34
const CROUCH_EYE := 1.05
const PRONE_H := 0.52
const PRONE_R := 0.25
const PRONE_EYE := 0.38

signal shot_spawned(origin: Vector3, dir: Vector3, weapon_def: Dictionary, suppressed: bool)
signal noise_emitted(pos: Vector3, radius: float)
signal interact_requested
signal throwable_requested(id: String)
signal skill_requested

var collider: CollisionShape3D
var capsule: CapsuleShape3D
var headroom_cast: ShapeCast3D
var rig: CharacterRig
var animator: CharacterAnimator
var spring_arm: SpringArm3D
var camera: Camera3D
var flashlight: SpotLight3D
var fpp_weapon: WeaponModel

# Loadout: 2 Primary + 1 Pistol
var slots: Array[String] = ["m416", "kar98k", "p18c"]
var slot_optics: Array[String] = ["red_dot", "6x", "red_dot"]
var slot_zooms: Array[float] = [1.25, 6.0, 1.25]
var slot_modes: Array[int] = [0, 0, 0]
var active_slot: int = 0

var weapon_id: String = "m416"
var optic_id: String = "red_dot"
var current_zoom: float = 1.25
var fire_mode: String = "AUTO"
var ammo_mag: Dictionary = {}
var ammo_res: Dictionary = {}
var reloading := false
var reload_timer := 0.0
var fire_cd := 0.0
var fire_held := false
var burst_left := 0
var burst_timer := 0.0
var _shot_streak := 0

var yaw := 0.0
var pitch := 0.0
var stance: String = "stand"
var target_stance: String = "stand"
var lean_target := 0.0
var lean_current := 0.0
var is_ads := false
var flashlight_on := false
var perspective: String = "TPP"
var low_ceiling_blocked := false

var hp := 100.0
var max_hp := 100.0
var armor := 90.0
var max_armor := 90.0
var stamina := 100.0
var max_stamina := 100.0
var surface_type: String = "CONCRETE"
var noise_radius := 2.0
var skill_cd := 0.0
var active_throwable: String = "frag"

var move_input := Vector2.ZERO
var sprint_input := false
var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _was_grounded := true
var _step_timer := 0.0
var _cur_h := STAND_H
var _cur_eye := STAND_EYE
var _cam_land_dip := 0.0
var _recoil_kick := 0.0
var _puddles: Array = []

func setup(spawn_pos: Vector3, puddles: Array, is_training: bool, start_dark: bool) -> void:
	collision_layer = 2
	collision_mask = 1
	up_direction = Vector3.UP
	floor_max_angle = deg_to_rad(45.0)
	floor_snap_length = 0.25
	global_position = spawn_pos
	_puddles = puddles
	flashlight_on = start_dark

	collider = CollisionShape3D.new()
	capsule = CapsuleShape3D.new()
	capsule.height = STAND_H
	capsule.radius = STAND_R
	collider.shape = capsule
	collider.position = Vector3(0.0, STAND_H * 0.5, 0.0)
	add_child(collider)

	headroom_cast = ShapeCast3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.30
	headroom_cast.shape = sphere
	headroom_cast.collision_mask = 1
	headroom_cast.position = Vector3(0.0, 0.45, 0.0)
	headroom_cast.target_position = Vector3(0.0, 1.35, 0.0)
	add_child(headroom_cast)

	slots = [
		GameCatalog.normalize_weapon_id(str(SaveManager.data.get("selected_primary", "m416"))),
		GameCatalog.normalize_weapon_id(str(SaveManager.data.get("selected_primary_2", "kar98k"))),
		GameCatalog.normalize_weapon_id(str(SaveManager.data.get("selected_secondary", "p18c")))
	]
	slot_optics = [
		str(SaveManager.data.get("optic_primary", "red_dot")),
		str(SaveManager.data.get("optic_primary_2", "6x")),
		str(SaveManager.data.get("optic_pistol", "red_dot"))
	]
	for i in range(3):
		var od: Dictionary = GameCatalog.OPTICS.get(slot_optics[i], GameCatalog.OPTICS["red_dot"])
		slot_zooms[i] = float(od["max_zoom"])
		ammo_mag[i] = int(GameCatalog.WEAPONS[slots[i]]["mag_size"])
		ammo_res[i] = 999 if is_training else int(GameCatalog.WEAPONS[slots[i]]["reserve_ammo"])

	active_slot = 0
	weapon_id = slots[0]
	optic_id = slot_optics[0]
	current_zoom = slot_zooms[0]
	fire_mode = str(GameCatalog.WEAPONS[weapon_id]["modes"][0])

	var ch_id: String = str(SaveManager.data.get("selected_char", "scout"))
	rig = CharacterRig.new()
	add_child(rig)
	rig.build(ch_id, weapon_id, bool(SaveManager.data.get("has_suppressor", false)), optic_id, false)
	rig.position = Vector3.ZERO
	animator = CharacterAnimator.new()

	spring_arm = SpringArm3D.new()
	spring_arm.collision_mask = 1
	spring_arm.spring_length = 3.05
	spring_arm.margin = 0.18
	spring_arm.position = Vector3(0.62, STAND_EYE + 0.34, 0.0)
	add_child(spring_arm)

	camera = Camera3D.new()
	camera.fov = float(SettingsManager.get_val("tpp_fov", 80.0))
	camera.near = 0.08
	camera.far = 360.0
	spring_arm.add_child(camera)
	camera.make_current()

	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0.16, -0.08, -0.2)
	flashlight.light_color = Color(0.90, 0.95, 1.0)
	flashlight.light_energy = 5.5 if flashlight_on else 0.0
	flashlight.spot_range = 36.0
	flashlight.spot_angle = 30.0
	camera.add_child(flashlight)

	fpp_weapon = WeaponModel.new()
	fpp_weapon.position = Vector3(0.22, -0.20, -0.44)
	camera.add_child(fpp_weapon)
	fpp_weapon.build(weapon_id, bool(SaveManager.data.get("has_suppressor", false)), optic_id, false)

	var tier: int = int(SaveManager.data.get("armor_tier", 2))
	var ch_def: Dictionary = GameCatalog.CHARACTERS.get(ch_id, GameCatalog.CHARACTERS["scout"])
	max_armor = float(GameCatalog.ARMORS[tier]["max_dur"]) * float(ch_def["armor_mult"])
	armor = minf(max_armor, float(SaveManager.data.get("armor_dur", max_armor)))
	max_stamina = 100.0 * (1.0 + float(SaveManager.data["workshop"].get("stamina_rank", 0)) * 0.1)
	stamina = max_stamina
	perspective = GameState.perspective

func set_look_delta(dx: float, dy: float) -> void:
	var group := "ads" if (fire_held and is_ads) else "cam"
	var sens_mul := SettingsManager.get_interpolated_sens(group, is_ads, perspective, current_zoom)
	var base := 0.0030 * sens_mul
	yaw -= dx * base
	# Strict pitch clamp [-82, +82] prevents ever crossing ±90° and flipping yaw!
	pitch = clampf(pitch - dy * base, deg_to_rad(-82.0), deg_to_rad(82.0))

func request_jump() -> void:
	_jump_buffer_timer = JUMP_BUFFER_TIME

func toggle_stance(new_s: String) -> void:
	var desired := "stand" if target_stance == new_s else new_s
	if _can_transition_to(desired):
		target_stance = desired
		low_ceiling_blocked = false
		if desired == "prone":
			lean_target = 0.0
	else:
		low_ceiling_blocked = true

func set_peek(dir: float, hold_mode: bool = false) -> void:
	if not bool(SettingsManager.get_val("peek_enabled", true)) or stance == "prone":
		lean_target = 0.0
		return
	if hold_mode:
		lean_target = dir
	else:
		lean_target = 0.0 if is_equal_approx(lean_target, dir) else dir
	if bool(SettingsManager.get_val("peek_open_scope", false)) and lean_target != 0.0:
		is_ads = true

func toggle_perspective() -> void:
	perspective = "FPP" if perspective == "TPP" else "TPP"
	GameState.perspective = perspective

func toggle_flashlight() -> void:
	flashlight_on = not flashlight_on
	AudioManager.play_flashlight()

func toggle_ads() -> void:
	is_ads = not is_ads

func set_ads(active: bool) -> void:
	is_ads = active

func cycle_fire_mode() -> void:
	var modes: Array = GameCatalog.WEAPONS[weapon_id]["modes"]
	if modes.size() <= 1:
		return
	slot_modes[active_slot] = (slot_modes[active_slot] + 1) % modes.size()
	fire_mode = str(modes[slot_modes[active_slot]])
	AudioManager.play_ui_click()
	GameState.notify("%s: %s" % [GameCatalog.WEAPONS[weapon_id]["short"], fire_mode])

func switch_slot(idx: int) -> void:
	if idx < 0 or idx >= 3 or idx == active_slot:
		return
	active_slot = idx
	weapon_id = slots[idx]
	optic_id = slot_optics[idx]
	current_zoom = slot_zooms[idx]
	var modes: Array = GameCatalog.WEAPONS[weapon_id]["modes"]
	fire_mode = str(modes[slot_modes[idx] % modes.size()])
	reloading = false
	reload_timer = 0.0
	burst_left = 0
	var sup: bool = bool(SaveManager.data.get("has_suppressor", false))
	rig.set_weapon(weapon_id, sup, optic_id)
	fpp_weapon.build(weapon_id, sup, optic_id, false)
	AudioManager.play_reload()

func equip_optic(new_optic_id: String) -> void:
	if not GameCatalog.OPTICS.has(new_optic_id):
		return
	optic_id = new_optic_id
	slot_optics[active_slot] = new_optic_id
	var od: Dictionary = GameCatalog.OPTICS[new_optic_id]
	current_zoom = float(od["max_zoom"])
	slot_zooms[active_slot] = current_zoom
	var sup: bool = bool(SaveManager.data.get("has_suppressor", false))
	rig.set_weapon(weapon_id, sup, optic_id)
	fpp_weapon.build(weapon_id, sup, optic_id, false)
	AudioManager.play_pickup()
	GameState.notify("Optic: %s" % od["name"])

func equip_weapon_in_slot(new_wid: String) -> void:
	var wid := GameCatalog.normalize_weapon_id(new_wid)
	slots[active_slot] = wid
	weapon_id = wid
	ammo_mag[active_slot] = int(GameCatalog.WEAPONS[wid]["mag_size"])
	ammo_res[active_slot] = 999
	var modes: Array = GameCatalog.WEAPONS[wid]["modes"]
	slot_modes[active_slot] = 0
	fire_mode = str(modes[0])
	var sup: bool = bool(SaveManager.data.get("has_suppressor", false))
	rig.set_weapon(wid, sup, optic_id)
	fpp_weapon.build(wid, sup, optic_id, false)
	AudioManager.play_reload()
	GameState.notify("Equipped %s" % GameCatalog.WEAPONS[wid]["name"])

func adjust_zoom_delta(delta_zoom: float) -> void:
	var od: Dictionary = GameCatalog.OPTICS.get(optic_id, GameCatalog.OPTICS["red_dot"])
	var mn := float(od["min_zoom"])
	var mx := float(od["max_zoom"])
	if mx <= mn + 0.05:
		return
	current_zoom = clampf(current_zoom + delta_zoom, mn, mx)
	slot_zooms[active_slot] = current_zoom

func start_reload() -> void:
	var wd: Dictionary = GameCatalog.WEAPONS[weapon_id]
	var max_m := int(wd["mag_size"])
	if reloading or int(ammo_mag[active_slot]) >= max_m or int(ammo_res[active_slot]) <= 0:
		return
	reloading = true
	reload_timer = float(wd["reload_time"])
	burst_left = 0
	AudioManager.play_reload()

func use_medkit() -> void:
	var meds: int = int(SaveManager.data.get("medkits", 0))
	if meds <= 0 or hp >= max_hp:
		return
	SaveManager.data["medkits"] = meds - 1
	hp = minf(max_hp, hp + 55.0)
	AudioManager.play_pickup()
	GameState.notify("Medkit +55 HP")

func _can_transition_to(desired: String) -> bool:
	if desired == "prone" or (desired == "crouch" and target_stance == "stand"):
		return true
	headroom_cast.force_shapecast_update()
	return not headroom_cast.is_colliding()

func _process(delta: float) -> void:
	# Fix 1: Pure OS-orientation-locked Gyro polled directly in _process()
	var gd := GyroController.sample_delta(delta, is_ads, fire_held, perspective, current_zoom)
	if gd != Vector2.ZERO:
		yaw = wrapf(yaw - gd.x, -PI, PI)
		pitch = clampf(pitch + gd.y, deg_to_rad(-82.0), deg_to_rad(82.0))

	var lean_spd := 1.0 - exp(-14.0 * delta)
	lean_current = lerpf(lean_current, lean_target, lean_spd)
	_cam_land_dip = maxf(0.0, _cam_land_dip - delta * 3.8)
	_recoil_kick = maxf(0.0, _recoil_kick - delta * 0.45)

	# Smooth variable-zoom FOV
	var base_fov := float(SettingsManager.get_val("fpp_fov" if perspective == "FPP" else "tpp_fov", 80.0))
	var target_fov := clampf(base_fov / maxf(1.0, current_zoom), 9.0, 105.0) if is_ads else base_fov
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-14.0 * delta))

	rotation.y = yaw

	var lean_cam_x := lean_current * 0.44
	var eye_y := _cur_eye - _cam_land_dip * 0.18
	if perspective == "FPP" or is_ads:
		spring_arm.spring_length = 0.0
		spring_arm.position = Vector3(lean_cam_x, eye_y, 0.0)
		spring_arm.rotation = Vector3(pitch, 0.0, -lean_current * deg_to_rad(3.5))
		rig.visible = false
		var od: Dictionary = GameCatalog.OPTICS.get(optic_id, GameCatalog.OPTICS["red_dot"])
		fpp_weapon.visible = not (is_ads and bool(od["vignette"]))
		fpp_weapon.position = Vector3(0.0 if is_ads else 0.22, -0.14 if is_ads else -0.20, -0.44 + _recoil_kick)
	else:
		spring_arm.spring_length = 3.05
		spring_arm.position = Vector3(0.62 + lean_cam_x, eye_y + 0.34, 0.0)
		spring_arm.rotation = Vector3(pitch - 0.05, 0.0, 0.0)
		rig.visible = true
		fpp_weapon.visible = false

	flashlight.light_energy = 5.5 if flashlight_on else 0.0

	var wd: Dictionary = GameCatalog.WEAPONS[weapon_id]
	var reload_p := 1.0 - clampf(reload_timer / maxf(0.1, float(wd["reload_time"])), 0.0, 1.0) if reloading else 0.0
	var h_speed := Vector2(velocity.x, velocity.z).length()
	animator.update(rig, delta, h_speed, stance, is_on_floor(), velocity.y, lean_current, is_ads, reload_p, "none", pitch, false)

func _physics_process(delta: float) -> void:
	if fire_cd > 0.0:
		fire_cd -= delta
	if skill_cd > 0.0:
		skill_cd = maxf(0.0, skill_cd - delta)

	if burst_left > 0:
		burst_timer -= delta
		if burst_timer <= 0.0:
			burst_left -= 1
			burst_timer = 0.072
			_fire_single_round()

	if reloading:
		reload_timer -= delta
		if reload_timer <= 0.0:
			reloading = false
			var max_m := int(GameCatalog.WEAPONS[weapon_id]["mag_size"])
			var need := max_m - int(ammo_mag[active_slot])
			var take := mini(need, int(ammo_res[active_slot]))
			ammo_mag[active_slot] = int(ammo_mag[active_slot]) + take
			if GameState.mode != "training":
				ammo_res[active_slot] = int(ammo_res[active_slot]) - take

	if fire_held and fire_mode == "AUTO":
		try_shoot()
	elif not fire_held:
		_shot_streak = 0

	if stance != target_stance:
		if _can_transition_to(target_stance):
			stance = target_stance
			low_ceiling_blocked = false
		else:
			low_ceiling_blocked = true

	var target_h := CROUCH_H if stance == "crouch" else (PRONE_H if stance == "prone" else STAND_H)
	var target_r := PRONE_R if stance == "prone" else STAND_R
	var target_eye := CROUCH_EYE if stance == "crouch" else (PRONE_EYE if stance == "prone" else STAND_EYE)
	var sb := 1.0 - exp(-12.0 * delta)
	_cur_h = lerpf(_cur_h, target_h, sb)
	_cur_eye = lerpf(_cur_eye, target_eye, sb)
	capsule.height = _cur_h
	capsule.radius = lerpf(capsule.radius, target_r, sb)
	collider.position.y = _cur_h * 0.5

	var inp := move_input
	if not OS.has_feature("android"):
		var kb := Vector2.ZERO
		if Input.is_key_pressed(KEY_W): kb.y -= 1.0
		if Input.is_key_pressed(KEY_S): kb.y += 1.0
		if Input.is_key_pressed(KEY_D): kb.x += 1.0
		if Input.is_key_pressed(KEY_A): kb.x -= 1.0
		if kb.length_squared() > 0.01:
			inp = kb.normalized()

	var moving := inp.length() > 0.08
	var want_sprint := (sprint_input or Input.is_key_pressed(KEY_SHIFT)) and inp.y < -0.15 and stance == "stand" and not is_ads
	var sprinting := want_sprint and stamina > 2.0 and moving
	if sprinting:
		lean_target = 0.0
		stamina = maxf(0.0, stamina - 15.0 * delta)
	else:
		stamina = minf(max_stamina, stamina + 14.0 * delta)

	var spd := CROUCH_SPEED if stance == "crouch" else (PRONE_SPEED if stance == "prone" else (SPRINT_SPEED if sprinting else STAND_SPEED))
	var world_dir := global_basis * Vector3(inp.x, 0.0, inp.y).limit_length(1.0)
	velocity.x = world_dir.x * spd
	velocity.z = world_dir.z * spd

	var grounded := is_on_floor()
	if grounded:
		_coyote_timer = COYOTE_TIME
		if not _was_grounded:
			animator.trigger_land()
			_cam_land_dip = 0.35
			AudioManager.play_footstep(surface_type == "PUDDLE")
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		velocity.y -= GRAVITY * delta

	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
		if _coyote_timer > 0.0:
			if stance != "stand":
				if _can_transition_to("stand"):
					stance = "stand"
					target_stance = "stand"
					velocity.y = JUMP_VELOCITY
					_coyote_timer = 0.0
					_jump_buffer_timer = 0.0
					AudioManager.play_jump()
				else:
					low_ceiling_blocked = true
					_jump_buffer_timer = 0.0
			else:
				velocity.y = JUMP_VELOCITY
				_coyote_timer = 0.0
				_jump_buffer_timer = 0.0
				AudioManager.play_jump()

	_was_grounded = grounded
	move_and_slide()

	var in_puddle := false
	for p in _puddles:
		var ex := (global_position.x - float(p["x"])) / float(p["rx"])
		var ez := (global_position.z - float(p["z"])) / float(p["rz"])
		if ex * ex + ez * ez <= 1.0:
			in_puddle = true
			break
	surface_type = "PUDDLE" if in_puddle else "CONCRETE"

	var ch_id: String = str(SaveManager.data.get("selected_char", "scout"))
	var role_mult: float = float(GameCatalog.CHARACTERS.get(ch_id, {}).get("noise_mult", 1.0))
	var r_base := 1.0
	if moving:
		r_base = 18.0 if sprinting else (3.0 if stance == "crouch" else (1.5 if stance == "prone" else 8.0))
	var target_noise := r_base * (1.4 if in_puddle else 1.0) * role_mult
	noise_radius = maxf(target_noise, noise_radius - delta * 18.0)

	if moving and grounded:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.28 if sprinting else (0.55 if stance == "crouch" else 0.42)
			AudioManager.play_footstep(in_puddle)
			noise_emitted.emit(global_position, target_noise)

func try_shoot() -> void:
	if reloading or fire_cd > 0.0:
		return
	if int(ammo_mag[active_slot]) <= 0:
		AudioManager.play_dry_fire()
		start_reload()
		return
	if fire_mode == "BURST":
		burst_left = 2
		burst_timer = 0.072
		_fire_single_round()
	else:
		_fire_single_round()

func _fire_single_round() -> void:
	if int(ammo_mag[active_slot]) <= 0:
		return
	var wd: Dictionary = GameCatalog.WEAPONS[weapon_id]
	ammo_mag[active_slot] = int(ammo_mag[active_slot]) - 1
	fire_cd = float(wd["fire_rate"])
	_shot_streak += 1

	var suppressed: bool = bool(SaveManager.data.get("has_suppressor", false)) or bool(wd["default_suppressed"])
	AudioManager.play_gunshot_profile(str(wd["audio"]), suppressed)

	var n_rad := float(wd["sup_noise"] if suppressed else wd["noise"])
	noise_radius = maxf(noise_radius, n_rad)
	noise_emitted.emit(global_position, n_rad)

	# Stance recoil & spread modifiers
	var stance_rec := 0.55 if stance == "prone" else (0.75 if stance == "crouch" else 1.0)
	var first_m := float(wd["first_shot_mult"]) if _shot_streak == 1 else 1.0
	var v_kick := float(wd["v_recoil"]) * stance_rec * first_m
	var h_kick := randf_range(-1.0, 1.0) * float(wd["h_recoil"]) * stance_rec
	pitch = clampf(pitch + v_kick, deg_to_rad(-82.0), deg_to_rad(82.0))
	yaw = wrapf(yaw + h_kick, -PI, PI)

	_recoil_kick = minf(0.14, _recoil_kick + float(wd["v_recoil"]) * 2.2)
	animator.trigger_recoil(0.9)
	if fpp_weapon != null:
		fpp_weapon.trigger_fire_kick()
		if fpp_weapon.ejection_port != null and perspective == "FPP":
			PoolManager.spawn_casing(fpp_weapon.ejection_port.global_position, camera.global_basis.x, camera.global_basis.y)
	if rig != null and rig.weapon_model != null:
		rig.weapon_model.trigger_fire_kick()
		if rig.weapon_model.ejection_port != null and perspective == "TPP":
			PoolManager.spawn_casing(rig.weapon_model.ejection_port.global_position, rig.global_basis.x, rig.global_basis.y)

	var origin := camera.global_position
	var fwd := -camera.global_basis.z
	PoolManager.flash_muzzle_light(origin + fwd * 0.9, suppressed)

	var pellets := int(wd["pellets"])
	var sp := float(wd["spread_ads"] if is_ads else wd["spread_hip"]) * (0.75 if stance == "crouch" else (0.55 if stance == "prone" else 1.0))
	for _p in range(pellets):
		var d := (fwd + Vector3(randf_range(-sp, sp), randf_range(-sp, sp), randf_range(-sp, sp))).normalized()
		shot_spawned.emit(origin, d, wd, suppressed)
