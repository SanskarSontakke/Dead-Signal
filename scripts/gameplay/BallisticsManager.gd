class_name BallisticsManager
extends Node3D

const MAX_PROJECTILES := 96
const GRAVITY := 9.81

signal hit_entity(pos: Vector3, normal: Vector3, damage: float, weak: bool, is_enemy: bool, enemy_ref: Dictionary)
signal hit_world(pos: Vector3, normal: Vector3)

var _active: Array[bool] = []
var _pos: Array[Vector3] = []
var _vel: Array[Vector3] = []
var _drag: Array[float] = []
var _dmg: Array[float] = []
var _hs_mult: Array[float] = []
var _life: Array[float] = []
var _sup: Array[bool] = []
var _dist: Array[float] = []

var _enemies_ref: Array = []
var _dummies_ref: Array = []

func _ready() -> void:
	for i in range(MAX_PROJECTILES):
		_active.append(false)
		_pos.append(Vector3.ZERO)
		_vel.append(Vector3.ZERO)
		_drag.append(0.08)
		_dmg.append(30.0)
		_hs_mult.append(2.0)
		_life.append(0.0)
		_sup.append(false)
		_dist.append(0.0)

func bind_targets(enemies: Array, dummies: Array) -> void:
	_enemies_ref = enemies
	_dummies_ref = dummies

func spawn_round(origin: Vector3, dir: Vector3, wd: Dictionary, suppressed: bool) -> void:
	var idx := -1
	for i in range(MAX_PROJECTILES):
		if not _active[i]:
			idx = i
			break
	if idx == -1:
		return

	var v0: float = float(wd.get("velocity", 800.0))
	# 50m sight zeroing angle compensation: theta = g * 50 / (2 * v0^2)
	var zero_up := (GRAVITY * 50.0) / maxf(1000.0, 2.0 * v0 * v0)
	var launch_dir := (dir + Vector3.UP * zero_up).normalized()

	_active[idx] = true
	_pos[idx] = origin
	_vel[idx] = launch_dir * v0
	_drag[idx] = float(wd.get("drag", 0.08))
	_dmg[idx] = float(wd.get("damage", 35.0))
	_hs_mult[idx] = float(wd.get("headshot_mult", 2.0))
	_life[idx] = 2.6
	_sup[idx] = suppressed
	_dist[idx] = 0.0

func _physics_process(delta: float) -> void:
	var world := get_world_3d()
	if world == null:
		return
	var space := world.direct_space_state

	for i in range(MAX_PROJECTILES):
		if not _active[i]:
			continue
		_life[i] -= delta
		if _life[i] <= 0.0:
			_active[i] = false
			continue

		var p0 := _pos[i]
		var v := _vel[i]
		v.y -= GRAVITY * delta
		v *= maxf(0.0, 1.0 - _drag[i] * delta)
		var p1 := p0 + v * delta
		var step_v := p1 - p0
		var step_len := step_v.length()
		if step_len < 0.001:
			continue
		var step_dir := step_v / step_len

		# 1. Swept raycast against World geometry
		var q := PhysicsRayQueryParameters3D.create(p0, p1, 1)
		var hit := space.intersect_ray(q)
		var max_t := step_len
		var hit_w := false
		var hit_w_pos := p1
		var hit_w_norm := Vector3.UP
		if not hit.is_empty():
			hit_w_pos = hit["position"]
			hit_w_norm = hit["normal"]
			max_t = p0.distance_to(hit_w_pos)
			hit_w = true

		# 2. Check enemy hitboxes (Head/Core 2x vs Body 1x)
		var best_e: Dictionary = {}
		var best_weak := false
		var best_t := max_t
		for en in _enemies_ref:
			if en["state"] == "DEAD":
				continue
			var ep: Vector3 = en["pos"]
			var head_y := 2.0 if en["type"] == "patrol_drone" else (0.72 if en["type"] == "tunnel_lurker" else 1.62)
			var body_y := 2.0 if en["type"] == "patrol_drone" else (0.50 if en["type"] == "tunnel_lurker" else 1.05)
			var th := _ray_sphere(p0, step_dir, Vector3(ep.x, head_y, ep.z), 0.34, best_t)
			if th >= 0.0:
				best_t = th
				best_e = en
				best_weak = true
			else:
				var tb := _ray_sphere(p0, step_dir, Vector3(ep.x, body_y, ep.z), 0.62, best_t)
				if tb >= 0.0:
					best_t = tb
					best_e = en
					best_weak = false

		# 3. Check training dummies
		var hit_dummy := false
		var dummy_weak := false
		if best_e.is_empty():
			for dm in _dummies_ref:
				var thd := _ray_sphere(p0, step_dir, Vector3(dm["x"], 1.72, dm["z"]), 0.25, best_t)
				if thd >= 0.0:
					best_t = thd
					hit_dummy = true
					dummy_weak = true
				else:
					var tbd := _ray_sphere(p0, step_dir, Vector3(dm["x"], 1.15, dm["z"]), 0.45, best_t)
					if tbd >= 0.0:
						best_t = tbd
						hit_dummy = true
						dummy_weak = false

		var draw_end := p0 + step_dir * best_t
		PoolManager.spawn_tracer(p0, draw_end, _sup[i])

		if not best_e.is_empty():
			var falloff := clampf(1.0 - maxf(0.0, _dist[i] - 45.0) * 0.0022, 0.55, 1.0)
			var dmg := _dmg[i] * falloff * (_hs_mult[i] if best_weak else 1.0)
			PoolManager.spawn_spark(draw_end)
			hit_entity.emit(draw_end, -step_dir, dmg, best_weak, true, best_e)
			_active[i] = false
		elif hit_dummy:
			var dmg_d := _dmg[i] * (_hs_mult[i] if dummy_weak else 1.0)
			PoolManager.spawn_spark(draw_end)
			hit_entity.emit(draw_end, -step_dir, dmg_d, dummy_weak, false, {})
			_active[i] = false
		elif hit_w:
			PoolManager.spawn_spark(hit_w_pos)
			PoolManager.spawn_decal(hit_w_pos, hit_w_norm)
			hit_world.emit(hit_w_pos, hit_w_norm)
			_active[i] = false
		else:
			_pos[i] = p1
			_vel[i] = v
			_dist[i] += step_len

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
