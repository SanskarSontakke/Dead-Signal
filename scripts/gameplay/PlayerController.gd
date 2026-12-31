class_name PlayerController
extends CharacterBody3D

# Tuned tactical physics constants (Fix 4 & Fix 5)
const GRAVITY := 24.0
const JUMP_VELOCITY := 8.2
const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.12

const STAND_SPEED := 4.5
const SPRINT_SPEED := 6.8
const CROUCH_SPEED := 2.3
const PRONE_SPEED := 1.15

const STAND_H := 1.80
const STAND_R := 0.34
const STAND_EYE := 1.62

const CROUCH_H := 1.15
const CROUCH_R := 0.34
const CROUCH_EYE := 1.05

const PRONE_H := 0.52
const PRONE_R := 0.25
const PRONE_EYE := 0.38

signal fired_shot(origin: Vector3, dir: Vector3, weapon_def: Dictionary, suppressed: bool)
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

# State
var yaw := 0.0
var pitch := 0.0
var stance: String = "stand" # stand | crouch | prone
var target_stance: String = "stand"
var lean_target := 0.0
var lean_current := 0.0
var is_ads := false
var flashlight_on := true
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

var weapon_id: String = "carbine_tac"
var secondary_id: String = "pistol_9mm"
var ammo_mag: Dictionary = {}
var ammo_res: Dictionary = {}
var reloading := false
var reload_timer := 0.0
var fire_cd := 0.0
var fire_held := false
var skill_cd := 0.0
var active_throwable: String = "flare"

# Input vectors (written directly by zero-latency _input touch handlers or keyboard)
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

func setup(spawn_pos: Vector3, puddles: Array, is_training: bool) -> void:
	collision_layer = 2 # Player
	collision_mask = 1 # World
	up_direction = Vector3.UP
	floor_max_angle = deg_to_rad(45.0)
	floor_snap_length = 0.25
	global_position = spawn_pos
	_puddles = puddles

	# Dynamic floor-anchored CapsuleShape3D (bottom ALWAYS rests at y = 0.0)
	collider = CollisionShape3D.new()
	capsule = CapsuleShape3D.new()
	capsule.height = STAND_H
	capsule.radius = STAND_R
	collider.shape = capsule
	collider.position = Vector3(0.0, STAND_H * 0.5, 0.0)
	add_child(collider)

	# Upward headroom check ShapeCast3D for Crouch/Prone -> Stand
	headroom_cast = ShapeCast3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.30
	headroom_cast.shape = sphere
	headroom_cast.collision_mask = 1
	headroom_cast.position = Vector3(0.0, 0.45, 0.0)
	headroom_cast.target_position = Vector3(0.0, 1.35, 0.0)
	add_child(headroom_cast)

	# Articulated character rig strictly anchored at y = 0.0
	var ch_id: String = str(SaveManager.data.get("selected_char", "scout"))
	weapon_id = str(SaveManager.data.get("selected_primary", "carbine_tac"))
	secondary_id = str(SaveManager.data.get("selected_secondary", "pistol_9mm"))
	var with_sup: bool = bool(SaveManager.data.get("has_suppressor", true))
	var with_opt: bool = bool(SaveManager.data.get("has_optic", true))

	rig = CharacterRig.new()
	add_child(rig)
	rig.build(ch_id, weapon_id, with_sup, with_opt, false)
	rig.position = Vector3.ZERO

	animator = CharacterAnimator.new()

	# SpringArm3D for collision-safe TPP + Peek lateral offset
	spring_arm = SpringArm3D.new()
	spring_arm.collision_mask = 1 # World only
	spring_arm.spring_length = 3.05
	spring_arm.margin = 0.18
	spring_arm.position = Vector3(0.62, STAND_EYE + 0.36, 0.0)
	add_child(spring_arm)

	camera = Camera3D.new()
	camera.fov = 72.0
	camera.near = 0.08
	camera.far = 190.0
	spring_arm.add_child(camera)
	camera.make_current()

	# Flashlight attached to camera so it tracks BOTH touch-aim and gyro seamlessly
	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0.16, -0.08, -0.2)
	flashlight.light_color = Color(0.88, 0.94, 1.0)
	flashlight.light_energy = 5.5
	flashlight.spot_range = 34.0
	flashlight.spot_angle = 30.0
	flashlight.shadow_enabled = false
	camera.add_child(flashlight)

	# FPP Viewmodel Weapon attached to camera
	fpp_weapon = WeaponModel.new()
	fpp_weapon.position = Vector3(0.22, -0.21, -0.42)
	camera.add_child(fpp_weapon)
	fpp_weapon.build(weapon_id, with_sup, with_opt, false)

	# Stats & ammo
	var tier: int = int(SaveManager.data.get("armor_tier", 2))
	var ch_def: Dictionary = GameCatalog.CHARACTERS.get(ch_id, GameCatalog.CHARACTERS["scout"])
	max_armor = float(GameCatalog.ARMORS[tier]["max_dur"]) * float(ch_def["armor_mult"])
	armor = minf(max_armor, float(SaveManager.data.get("armor_dur", max_armor)))
	max_stamina = 100.0 * (1.0 + float(SaveManager.data["workshop"].get("stamina_rank", 0)) * 0.1)
	stamina = max_stamina

	var ext: float = 1.25 if bool(SaveManager.data.get("has_ext_mag", false)) else 1.0
	for wid in GameCatalog.WEAPON_ORDER:
		var wd: Dictionary = GameCatalog.WEAPONS[wid]
		ammo_mag[wid] = int(round(float(wd["mag_size"]) * ext))
		ammo_res[wid] = 999 if is_training else int(wd["reserve_ammo"])

	perspective = GameState.perspective

func set_look_delta(dx: float, dy: float) -> void:
	var base_s := 0.0038 * float(SaveManager.get_setting("touch_sens", 1.0))
	var mult := float(SaveManager.get_setting("ads_sens", 0.65)) if is_ads else 1.0
	yaw -= dx * base_s * mult
	pitch = clampf(pitch - dy * base_s * mult, deg_to_rad(-65.0), deg_to_rad(68.0))

func request_jump() -> void:
	# Instant buffer trigger from touch or keyboard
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
	if stance == "prone":
		lean_target = 0.0
		return
	if hold_mode:
		lean_target = dir
	else:
		lean_target = 0.0 if is_equal_approx(lean_target, dir) else dir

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

func start_reload() -> void:
	var wd: Dictionary = GameCatalog.WEAPONS[weapon_id]
	var max_m := int(round(float(wd["mag_size"]) * (1.25 if bool(SaveManager.data.get("has_ext_mag", false)) else 1.0)))
	if reloading or int(ammo_mag[weapon_id]) >= max_m or int(ammo_res[weapon_id]) <= 0:
		return
	reloading = true
	reload_timer = float(wd["reload_time"])
	AudioManager.play_reload()

func switch_weapon(wid: String) -> void:
	if wid == weapon_id or not GameCatalog.WEAPONS.has(wid):
		return
	weapon_id = wid
	reloading = false
	reload_timer = 0.0
	var with_sup: bool = bool(SaveManager.data.get("has_suppressor", true))
	var with_opt: bool = bool(SaveManager.data.get("has_optic", true))
	rig.set_weapon(wid, with_sup, with_opt, false)
	fpp_weapon.build(wid, with_sup, with_opt, false)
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
	if desired == "prone" or desired == "crouch" and target_stance == "stand":
		return true
	headroom_cast.force_shapecast_update()
	if not headroom_cast.is_colliding():
		return true
	return false

func _process(delta: float) -> void:
	# Fix 1: Zero-latency native gyroscope polled directly inside _process (render rate)
	var gd := GyroController.sample_delta(delta, is_ads)
	if gd != Vector2.ZERO:
		yaw -= gd.x
		pitch = clampf(pitch + gd.y, deg_to_rad(-65.0), deg_to_rad(68.0))

	# Smooth peek lean interpolation
	var lean_spd := 1.0 - exp(-14.0 * delta)
	lean_current = lerpf(lean_current, lean_target, lean_spd)

	# Smooth camera land dip & recoil recovery
	_cam_land_dip = maxf(0.0, _cam_land_dip - delta * 3.8)
	_recoil_kick = maxf(0.0, _recoil_kick - delta * 0.45)

	# Update FOV (smooth ADS zoom)
	var wd: Dictionary = GameCatalog.WEAPONS[weapon_id]
	var aspect := get_viewport().get_visible_rect().size.x / maxf(1.0, get_viewport().get_visible_rect().size.y)
	var aspect_boost := maxf(0.0, (aspect - 1.78) * 5.0)
	var target_fov: float = float(wd["ads_fov"]) if is_ads else minf(84.0, 72.0 + aspect_boost)
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-12.0 * delta))

	# Rotate body yaw ONLY (NEVER tilt/rotate the world!)
	rotation.y = yaw

	# Camera framing (Fix 6: local lateral offset, level horizon in TPP, subtle ±3.5° roll in FPP)
	var lean_cam_x := lean_current * 0.44
	var eye_y := _cur_eye - _cam_land_dip * 0.18
	if perspective == "FPP" or is_ads:
		spring_arm.spring_length = 0.0
		spring_arm.position = Vector3(lean_cam_x, eye_y, 0.0)
		spring_arm.rotation = Vector3(pitch, 0.0, -lean_current * deg_to_rad(3.5))
		rig.visible = false
		fpp_weapon.visible = true
		fpp_weapon.position = Vector3(0.0 if is_ads else 0.22, -0.14 if is_ads else -0.21, -0.42 + _recoil_kick)
	else:
		# Elevated over-right-shoulder TPP framing above the slim bottom vitals bar
		spring_arm.spring_length = 3.05
		var shoulder_x := 0.62 + lean_cam_x
		spring_arm.position = Vector3(shoulder_x, eye_y + 0.34, 0.0)
		spring_arm.rotation = Vector3(pitch - 0.05, 0.0, 0.0) # Horizon stays strictly level!
		rig.visible = true
		fpp_weapon.visible = false

	flashlight.light_energy = 5.5 if flashlight_on else 0.0

	# Procedural animation update
	var h_speed := Vector2(velocity.x, velocity.z).length()
	var reload_p := 0.0
	if reloading:
		reload_p = 1.0 - clampf(reload_timer / maxf(0.1, float(wd["reload_time"])), 0.0, 1.0)
	animator.update(rig, delta, h_speed, stance, is_on_floor(), velocity.y, lean_current, is_ads, reload_p, "none")

func _physics_process(delta: float) -> void:
	if fire_cd > 0.0:
		fire_cd -= delta
	if skill_cd > 0.0:
		skill_cd = maxf(0.0, skill_cd - delta)

	# Reloading
	if reloading:
		reload_timer -= delta
		if reload_timer <= 0.0:
			reloading = false
			var wd: Dictionary = GameCatalog.WEAPONS[weapon_id]
			var max_m := int(round(float(wd["mag_size"]) * (1.25 if bool(SaveManager.data.get("has_ext_mag", false)) else 1.0)))
			var need := max_m - int(ammo_mag[weapon_id])
			var take := mini(need, int(ammo_res[weapon_id]))
			ammo_mag[weapon_id] = int(ammo_mag[weapon_id]) + take
			if GameState.mode != "training":
				ammo_res[weapon_id] = int(ammo_res[weapon_id]) - take

	# Continuous auto-fire
	if fire_held and bool(GameCatalog.WEAPONS[weapon_id]["auto"]):
		try_shoot()

	# Headroom check & stance smooth transition
	if stance != target_stance:
		if _can_transition_to(target_stance):
			stance = target_stance
			low_ceiling_blocked = false
		else:
			low_ceiling_blocked = true

	var target_h := STAND_H
	var target_r := STAND_R
	var target_eye := STAND_EYE
	if stance == "crouch":
		target_h = CROUCH_H
		target_r = CROUCH_R
		target_eye = CROUCH_EYE
	elif stance == "prone":
		target_h = PRONE_H
		target_r = PRONE_R
		target_eye = PRONE_EYE

	var sb := 1.0 - exp(-12.0 * delta)
	_cur_h = lerpf(_cur_h, target_h, sb)
	_cur_eye = lerpf(_cur_eye, target_eye, sb)
	capsule.height = _cur_h
	capsule.radius = lerpf(capsule.radius, target_r, sb)
	# Bottom of capsule ALWAYS sits at y = 0.0!
	collider.position.y = _cur_h * 0.5

	# Movement input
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

	var spd := STAND_SPEED
	if stance == "crouch":
		spd = CROUCH_SPEED
	elif stance == "prone":
		spd = PRONE_SPEED
	elif sprinting:
		spd = SPRINT_SPEED

	var local_dir := Vector3(inp.x, 0.0, inp.y)
	if local_dir.length() > 1.0:
		local_dir = local_dir.normalized()
	var world_dir := (global_basis * local_dir)
	velocity.x = world_dir.x * spd
	velocity.z = world_dir.z * spd

	# Fix 4: Coyote time + Jump Buffer + Gravity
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

	# Puddle surface & acoustic noise ring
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
	var wd: Dictionary = GameCatalog.WEAPONS[weapon_id]
	if int(ammo_mag[weapon_id]) <= 0:
		start_reload()
		return
	ammo_mag[weapon_id] = int(ammo_mag[weapon_id]) - 1
	fire_cd = float(wd["fire_rate"])
	var suppressed: bool = bool(SaveManager.data.get("has_suppressor", true)) or bool(wd["default_suppressed"])
	AudioManager.play_gunshot(suppressed)

	var n_rad: float = float(wd["sup_noise_radius"] if suppressed else wd["noise_radius"])
	noise_radius = maxf(noise_radius, n_rad)
	noise_emitted.emit(global_position, n_rad)

	var rec: float = float(wd["recoil"])
	_recoil_kick = minf(0.14, _recoil_kick + rec * 2.4)
	pitch = clampf(pitch + rec * 0.35, deg_to_rad(-65.0), deg_to_rad(68.0))
	animator.trigger_recoil(0.9)
	if fpp_weapon != null:
		fpp_weapon.trigger_fire_kick()
	if rig != null and rig.weapon_model != null:
		rig.weapon_model.trigger_fire_kick()

	var origin := camera.global_position
	var fwd := -camera.global_basis.z
	fired_shot.emit(origin, fwd, wd, suppressed)
