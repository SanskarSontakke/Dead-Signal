extends Node

const TRACER_POOL_SIZE := 48
const SPARK_POOL_SIZE := 24
const CASING_POOL_SIZE := 24
const DECAL_POOL_SIZE := 40

var _tracer_nodes: Array[MeshInstance3D] = []
var _tracer_timers: Array[float] = []
var _tracer_idx := 0

var _spark_nodes: Array[MeshInstance3D] = []
var _spark_timers: Array[float] = []
var _spark_idx := 0

var _casing_nodes: Array[MeshInstance3D] = []
var _casing_vels: Array[Vector3] = []
var _casing_timers: Array[float] = []
var _casing_idx := 0

var _decal_nodes: Array[MeshInstance3D] = []
var _decal_timers: Array[float] = []
var _decal_idx := 0

var _muzzle_light: OmniLight3D = null
var _muzzle_light_timer := 0.0

var _tracer_mesh: BoxMesh
var _tracer_mat_sup: StandardMaterial3D
var _tracer_mat_loud: StandardMaterial3D
var _spark_mesh: BoxMesh
var _spark_mat: StandardMaterial3D
var _casing_mesh: CylinderMesh
var _casing_mat: StandardMaterial3D
var _decal_mesh: BoxMesh
var _decal_mat: StandardMaterial3D
var _pool_root: Node3D

func _ready() -> void:
	_tracer_mesh = BoxMesh.new()
	_tracer_mesh.size = Vector3(0.028, 0.028, 1.0)
	_tracer_mat_sup = StandardMaterial3D.new()
	_tracer_mat_sup.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat_sup.albedo_color = Color(0.13, 0.88, 0.98, 0.85)
	_tracer_mat_sup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat_loud = StandardMaterial3D.new()
	_tracer_mat_loud.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat_loud.albedo_color = Color(1.0, 0.82, 0.28, 0.92)
	_tracer_mat_loud.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_spark_mesh = BoxMesh.new()
	_spark_mesh.size = Vector3(0.11, 0.11, 0.11)
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.albedo_color = Color(1.0, 0.72, 0.22)

	_casing_mesh = CylinderMesh.new()
	_casing_mesh.top_radius = 0.008
	_casing_mesh.bottom_radius = 0.008
	_casing_mesh.height = 0.036
	_casing_mesh.radial_segments = 6
	_casing_mat = StandardMaterial3D.new()
	_casing_mat.albedo_color = Color(0.86, 0.68, 0.24)
	_casing_mat.metallic = 0.85
	_casing_mat.roughness = 0.28

	_decal_mesh = BoxMesh.new()
	_decal_mesh.size = Vector3(0.09, 0.09, 0.02)
	_decal_mat = StandardMaterial3D.new()
	_decal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_decal_mat.albedo_color = Color(0.06, 0.06, 0.07, 0.9)

func bind_world(parent: Node3D) -> void:
	clear_world()
	_pool_root = Node3D.new()
	_pool_root.name = "PoolRoot"
	parent.add_child(_pool_root)

	for i in range(TRACER_POOL_SIZE):
		var m := MeshInstance3D.new()
		m.mesh = _tracer_mesh
		m.material_override = _tracer_mat_loud
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		_pool_root.add_child(m)
		_tracer_nodes.append(m)
		_tracer_timers.append(0.0)

	for i in range(SPARK_POOL_SIZE):
		var s := MeshInstance3D.new()
		s.mesh = _spark_mesh
		s.material_override = _spark_mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visible = false
		_pool_root.add_child(s)
		_spark_nodes.append(s)
		_spark_timers.append(0.0)

	for i in range(CASING_POOL_SIZE):
		var c := MeshInstance3D.new()
		c.mesh = _casing_mesh
		c.material_override = _casing_mat
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.visible = false
		_pool_root.add_child(c)
		_casing_nodes.append(c)
		_casing_vels.append(Vector3.ZERO)
		_casing_timers.append(0.0)

	for i in range(DECAL_POOL_SIZE):
		var d := MeshInstance3D.new()
		d.mesh = _decal_mesh
		d.material_override = _decal_mat
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.visible = false
		_pool_root.add_child(d)
		_decal_nodes.append(d)
		_decal_timers.append(0.0)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.light_color = Color(1.0, 0.78, 0.36)
	_muzzle_light.light_energy = 0.0
	_muzzle_light.omni_range = 8.5
	_muzzle_light.shadow_enabled = false
	_pool_root.add_child(_muzzle_light)

func clear_world() -> void:
	_tracer_nodes.clear()
	_tracer_timers.clear()
	_spark_nodes.clear()
	_spark_timers.clear()
	_casing_nodes.clear()
	_casing_vels.clear()
	_casing_timers.clear()
	_decal_nodes.clear()
	_decal_timers.clear()
	_muzzle_light = null
	if is_instance_valid(_pool_root):
		_pool_root.queue_free()
	_pool_root = null

func spawn_tracer(start_pos: Vector3, end_pos: Vector3, suppressed: bool) -> void:
	if _tracer_nodes.is_empty():
		return
	var idx := _tracer_idx
	_tracer_idx = (_tracer_idx + 1) % _tracer_nodes.size()
	var m := _tracer_nodes[idx]
	var dist := start_pos.distance_to(end_pos)
	if dist < 0.05:
		return
	m.material_override = _tracer_mat_sup if suppressed else _tracer_mat_loud
	m.global_position = (start_pos + end_pos) * 0.5
	m.look_at(end_pos, Vector3.UP)
	m.scale = Vector3(1.0, 1.0, minf(dist, 24.0))
	m.visible = true
	_tracer_timers[idx] = 0.055

func spawn_spark(pos: Vector3) -> void:
	if _spark_nodes.is_empty():
		return
	var idx := _spark_idx
	_spark_idx = (_spark_idx + 1) % _spark_nodes.size()
	var s := _spark_nodes[idx]
	s.global_position = pos
	s.scale = Vector3.ONE
	s.visible = true
	_spark_timers[idx] = 0.11

func spawn_decal(pos: Vector3, normal: Vector3) -> void:
	if _decal_nodes.is_empty():
		return
	var idx := _decal_idx
	_decal_idx = (_decal_idx + 1) % _decal_nodes.size()
	var d := _decal_nodes[idx]
	d.global_position = pos + normal * 0.015
	var up := Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT
	d.look_at(d.global_position + normal, up)
	d.visible = true
	_decal_timers[idx] = 18.0

func spawn_casing(pos: Vector3, right_dir: Vector3, up_dir: Vector3) -> void:
	if _casing_nodes.is_empty():
		return
	var idx := _casing_idx
	_casing_idx = (_casing_idx + 1) % _casing_nodes.size()
	var c := _casing_nodes[idx]
	c.global_position = pos
	c.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	c.visible = true
	_casing_vels[idx] = right_dir * randf_range(2.2, 3.6) + up_dir * randf_range(1.8, 2.8)
	_casing_timers[idx] = 1.1

func flash_muzzle_light(pos: Vector3, suppressed: bool) -> void:
	if _muzzle_light == null:
		return
	_muzzle_light.global_position = pos
	_muzzle_light.light_energy = 1.2 if suppressed else 4.5
	_muzzle_light_timer = 0.035

func _process(delta: float) -> void:
	for i in range(_tracer_nodes.size()):
		if _tracer_timers[i] > 0.0:
			_tracer_timers[i] -= delta
			if _tracer_timers[i] <= 0.0:
				_tracer_nodes[i].visible = false
	for i in range(_spark_nodes.size()):
		if _spark_timers[i] > 0.0:
			_spark_timers[i] -= delta
			_spark_nodes[i].scale = Vector3.ONE * maxf(0.1, _spark_timers[i] / 0.11)
			if _spark_timers[i] <= 0.0:
				_spark_nodes[i].visible = false
	for i in range(_casing_nodes.size()):
		if _casing_timers[i] > 0.0:
			_casing_timers[i] -= delta
			var v := _casing_vels[i]
			v.y -= 14.0 * delta
			_casing_vels[i] = v
			_casing_nodes[i].global_position += v * delta
			_casing_nodes[i].rotation += Vector3(11.0, 14.0, 7.0) * delta
			if _casing_timers[i] <= 0.0:
				_casing_nodes[i].visible = false
	for i in range(_decal_nodes.size()):
		if _decal_timers[i] > 0.0:
			_decal_timers[i] -= delta
			if _decal_timers[i] <= 0.0:
				_decal_nodes[i].visible = false
	if _muzzle_light != null and _muzzle_light_timer > 0.0:
		_muzzle_light_timer -= delta
		if _muzzle_light_timer <= 0.0:
			_muzzle_light.light_energy = 0.0
