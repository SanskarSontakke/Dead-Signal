class_name CharacterAnimator
extends RefCounted

var _stride_phase := 0.0
var _breath_t := 0.0
var _recoil := 0.0
var _land_dip := 0.0

func trigger_recoil(amount: float = 1.0) -> void:
	_recoil = minf(1.5, _recoil + amount)

func trigger_land() -> void:
	_land_dip = 1.0

func update(
	rig: CharacterRig,
	delta: float,
	speed: float,
	stance: String,
	grounded: bool,
	vel_y: float,
	lean_current: float,
	is_ads: bool,
	reload_progress: float,
	emote: String = "none",
	aim_pitch: float = 0.0,
	in_lobby: bool = false
) -> void:
	if rig == null or rig.pelvis == null:
		return

	_breath_t += delta
	_recoil = maxf(0.0, _recoil - delta * 9.0)
	_land_dip = maxf(0.0, _land_dip - delta * 7.5)

	var blend := 1.0 - exp(-14.0 * delta)
	var moving := speed > 0.25
	if moving:
		_stride_phase += delta * clampf(speed * 2.1, 3.0, 12.5)

	# Ground-Anchor Invariant: RigRoot MUST remain at y = 0.0
	rig.position.y = 0.0

	var target_pelvis_y := 0.96
	var spine_pitch := 0.0
	var chest_pitch := 0.0
	var neck_pitch := 0.0
	var hip_l_x := 0.0
	var hip_r_x := 0.0
	var knee_l_x := 0.0
	var knee_r_x := 0.0
	var ankle_l_x := 0.0
	var ankle_r_x := 0.0
	var stride := sin(_stride_phase)

	if stance == "crouch":
		target_pelvis_y = 0.62 - _land_dip * 0.05
		spine_pitch = deg_to_rad(-16.0)
		hip_l_x = deg_to_rad(52.0) + (stride * 0.34 if moving else 0.0)
		hip_r_x = deg_to_rad(52.0) - (stride * 0.34 if moving else 0.0)
		knee_l_x = deg_to_rad(-95.0) - (maxf(0.0, stride) * 0.20 if moving else 0.0)
		knee_r_x = deg_to_rad(-95.0) - (maxf(0.0, -stride) * 0.20 if moving else 0.0)
		ankle_l_x = deg_to_rad(43.0)
		ankle_r_x = deg_to_rad(43.0)
		neck_pitch = deg_to_rad(14.0)
	elif stance == "prone":
		target_pelvis_y = 0.20
		spine_pitch = deg_to_rad(-80.0)
		neck_pitch = deg_to_rad(72.0)
		var crawl := sin(_stride_phase * 0.7) * 0.22 if moving else 0.0
		hip_l_x = deg_to_rad(-86.0) + crawl
		hip_r_x = deg_to_rad(-86.0) - crawl
		knee_l_x = deg_to_rad(-8.0) - maxf(0.0, crawl) * 0.5
		knee_r_x = deg_to_rad(-8.0) - maxf(0.0, -crawl) * 0.5
		ankle_l_x = deg_to_rad(25.0)
		ankle_r_x = deg_to_rad(25.0)
	else:
		var bob := absf(sin(_stride_phase)) * 0.045 if (moving and grounded) else sin(_breath_t * 2.2) * 0.012
		target_pelvis_y = 0.96 + bob - _land_dip * 0.14
		if not grounded:
			var tuck := clampf(absf(vel_y) * 0.08, 0.25, 0.55)
			hip_l_x = tuck + 0.15
			hip_r_x = tuck - 0.10
			knee_l_x = -0.85
			knee_r_x = -0.55
			ankle_l_x = 0.35
			ankle_r_x = 0.25
		elif moving:
			var amp := clampf(speed / 6.0, 0.35, 1.0)
			hip_l_x = stride * 0.58 * amp
			hip_r_x = -stride * 0.58 * amp
			knee_l_x = -maxf(0.0, stride) * 0.78 * amp
			knee_r_x = -maxf(0.0, -stride) * 0.78 * amp
			ankle_l_x = -hip_l_x * 0.35
			ankle_r_x = -hip_r_x * 0.35
			spine_pitch = deg_to_rad(-8.0 * amp)
			neck_pitch = deg_to_rad(6.0 * amp)

	rig.pelvis.position.y = lerpf(rig.pelvis.position.y, target_pelvis_y, blend)
	rig.hip_l.rotation.x = lerpf(rig.hip_l.rotation.x, hip_l_x, blend)
	rig.hip_r.rotation.x = lerpf(rig.hip_r.rotation.x, hip_r_x, blend)
	rig.knee_l.rotation.x = lerpf(rig.knee_l.rotation.x, knee_l_x, blend)
	rig.knee_r.rotation.x = lerpf(rig.knee_r.rotation.x, knee_r_x, blend)
	rig.ankle_l.rotation.x = lerpf(rig.ankle_l.rotation.x, ankle_l_x, blend)
	rig.ankle_r.rotation.x = lerpf(rig.ankle_r.rotation.x, ankle_r_x, blend)

	# Upper-body peek lean (pelvis & boots remain anchored on floor!)
	rig.lower_spine.position.x = lerpf(rig.lower_spine.position.x, lean_current * 0.11, blend)
	rig.lower_spine.rotation.x = lerpf(rig.lower_spine.rotation.x, spine_pitch, blend)
	rig.lower_spine.rotation.z = lerpf(rig.lower_spine.rotation.z, -lean_current * deg_to_rad(14.0), blend)
	rig.upper_chest.rotation.x = lerpf(rig.upper_chest.rotation.x, chest_pitch + sin(_breath_t * 2.2) * 0.015 - _recoil * 0.06, blend)
	rig.upper_chest.rotation.z = lerpf(rig.upper_chest.rotation.z, -lean_current * deg_to_rad(10.0), blend)
	rig.neck.rotation.x = lerpf(rig.neck.rotation.x, neck_pitch, blend)
	rig.head.rotation.z = lerpf(rig.head.rotation.z, lean_current * deg_to_rad(8.0), blend)

	# Decoupled WeaponMount orientation (ALWAYS forward -Z in gameplay, diagonal low-ready in Lobby!)
	if rig.weapon_mount != null:
		var wm_pos := Vector3(0.24, 0.14, -0.32)
		var wm_rot := Vector3(clampf(aim_pitch, -1.0, 1.0), 0.0, 0.0)
		if in_lobby:
			# Realistic diagonal parade/ready pose across chest — NEVER vertical!
			wm_pos = Vector3(0.10, 0.11, -0.30)
			wm_rot = Vector3(deg_to_rad(-22.0), deg_to_rad(42.0), deg_to_rad(10.0))
		elif reload_progress > 0.0 and reload_progress < 1.0:
			var r_ang := sin(reload_progress * PI)
			wm_pos = Vector3(0.16, 0.08 - r_ang * 0.06, -0.30)
			wm_rot = Vector3(deg_to_rad(-18.0 * r_ang), deg_to_rad(16.0 * r_ang), deg_to_rad(-18.0 * r_ang))
		elif speed > 5.5 and not is_ads and stance == "stand":
			# Tactical low-ready sprint carry across chest
			wm_pos = Vector3(0.14, 0.08, -0.30)
			wm_rot = Vector3(deg_to_rad(-24.0), deg_to_rad(32.0), deg_to_rad(12.0))
		elif is_ads:
			wm_pos = Vector3(0.12, 0.24, -0.34)
			wm_rot = Vector3(clampf(aim_pitch, -1.0, 1.0), 0.0, 0.0)

		wm_pos.z += _recoil * 0.075
		wm_rot.x += _recoil * 0.09
		rig.weapon_mount.position = rig.weapon_mount.position.lerp(wm_pos, blend)
		rig.weapon_mount.rotation = Vector3(
			lerpf(rig.weapon_mount.rotation.x, wm_rot.x, blend),
			lerpf(rig.weapon_mount.rotation.y, wm_rot.y, blend),
			lerpf(rig.weapon_mount.rotation.z, wm_rot.z, blend)
		)

	# Arm placement (cleanly supports weapon without twisting rifle transform!)
	if emote == "wave":
		rig.shoulder_l.rotation = Vector3(deg_to_rad(16), 0, deg_to_rad(-148 + sin(_breath_t * 10.0) * 20.0))
		rig.elbow_l.rotation = Vector3(deg_to_rad(25), 0, 0)
	elif emote == "salute":
		rig.shoulder_l.rotation = Vector3(deg_to_rad(52), 0, deg_to_rad(-118))
		rig.elbow_l.rotation = Vector3(deg_to_rad(92), 0, 0)
	elif emote == "ready":
		rig.shoulder_r.rotation = Vector3(deg_to_rad(72 + sin(_breath_t * 6.0) * 6.0), 0, 0)
		rig.elbow_r.rotation = Vector3(deg_to_rad(36), 0, 0)
		rig.shoulder_l.rotation = Vector3(deg_to_rad(55), deg_to_rad(28), 0)
		rig.elbow_l.rotation = Vector3(deg_to_rad(35), 0, 0)
	elif in_lobby:
		rig.shoulder_r.rotation = Vector3(deg_to_rad(52), deg_to_rad(10), deg_to_rad(-8))
		rig.elbow_r.rotation = Vector3(deg_to_rad(42), 0, 0)
		rig.shoulder_l.rotation = Vector3(deg_to_rad(58), deg_to_rad(-34), deg_to_rad(12))
		rig.elbow_l.rotation = Vector3(deg_to_rad(38), 0, 0)
	elif reload_progress > 0.0 and reload_progress < 1.0:
		var pull := sin(reload_progress * PI)
		rig.shoulder_r.rotation = Vector3(deg_to_rad(58), 0, 0)
		rig.elbow_r.rotation = Vector3(deg_to_rad(36), 0, 0)
		rig.shoulder_l.rotation = Vector3(deg_to_rad(40 - pull * 28.0), deg_to_rad(-24), 0)
		rig.elbow_l.rotation = Vector3(deg_to_rad(46 + pull * 30.0), 0, 0)
		if rig.weapon_model != null:
			rig.weapon_model.set_reload_progress(reload_progress)
	else:
		rig.shoulder_r.rotation.x = lerpf(rig.shoulder_r.rotation.x, deg_to_rad(66.0 + _recoil * 9.0), blend)
		rig.shoulder_r.rotation.y = lerpf(rig.shoulder_r.rotation.y, 0.0, blend)
		rig.shoulder_r.rotation.z = lerpf(rig.shoulder_r.rotation.z, 0.0, blend)
		rig.elbow_r.rotation.x = lerpf(rig.elbow_r.rotation.x, deg_to_rad(32.0 + _recoil * 6.0), blend)

		rig.shoulder_l.rotation.x = lerpf(rig.shoulder_l.rotation.x, deg_to_rad(64.0), blend)
		rig.shoulder_l.rotation.y = lerpf(rig.shoulder_l.rotation.y, deg_to_rad(-32.0), blend)
		rig.shoulder_l.rotation.z = lerpf(rig.shoulder_l.rotation.z, deg_to_rad(10.0), blend)
		rig.elbow_l.rotation.x = lerpf(rig.elbow_l.rotation.x, deg_to_rad(28.0), blend)
		if rig.weapon_model != null:
			rig.weapon_model.set_reload_progress(0.0)
