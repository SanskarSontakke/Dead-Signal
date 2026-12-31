extends Node

const TRACER_POOL_SIZE := 18
const SPARK_POOL_SIZE := 20

var _tracer_nodes: Array[MeshInstance3D] = []
var _tracer_timers: Array[float] = []
var _tracer_idx := 0

var _spark_nodes: Array[MeshInstance3D] = []
var _spark_timers: Array[float] = []
var _spark_idx := 0

var _tracer_mesh: BoxMesh
var _tracer_mat_sup: StandardMaterial3D
var _tracer_mat_loud: StandardMaterial3D
var _spark_mesh: BoxMesh
var _spark_mat: StandardMaterial3D
var _pool_root: Node3D

func _ready() -> void:
	_tracer_mesh = BoxMesh.new()
	_tracer_mesh.size = Vector3(0.025, 0.025, 1.0)

	_tracer_mat_sup = StandardMaterial3D.new()
	_tracer_mat_sup.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat_sup.albedo_color = Color(0.13, 0.83, 0.93, 0.85)
	_tracer_mat_sup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_tracer_mat_loud = StandardMaterial3D.new()
	_tracer_mat_loud.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat_loud.albedo_color = Color(0.98, 0.78, 0.25, 0.9)
	_tracer_mat_loud.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_spark_mesh = BoxMesh.new()
	_spark_mesh.size = Vector3(0.10, 0.10, 0.10)
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.albedo_color = Color(1.0, 0.72, 0.22)

func bind_world(parent: Node3D) -> void:
	clear_world()
	_pool_root = Node3D.new()
	_pool_root.name = "PoolRoot"
	parent.add_child(_pool_root)

	for i in range(TRACER_POOL_SIZE):
		var m := MeshInstance3D.new()
		m.mesh = _tracer_mesh
		m.material_override = _tracer_mat_sup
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

func clear_world() -> void:
	_tracer_nodes.clear()
	_tracer_timers.clear()
	_spark_nodes.clear()
	_spark_timers.clear()
	if is_instance_valid(_pool_root):
		_pool_root.queue_free()
	_pool_root = null

func spawn_tracer(start_pos: Vector3, end_pos: Vector3, suppressed: bool) -> void:
	if _tracer_nodes.is_empty():
		return
	var idx := _tracer_idx
	_tracer_idx = (_tracer_idx + 1) % _tracer_nodes.size()
	var m := _tracer_nodes[idx]
	var diff := end_pos - start_pos
	var dist := diff.length()
	if dist < 0.05:
		return
	var mid := (start_pos + end_pos) * 0.5
	m.material_override = _tracer_mat_sup if suppressed else _tracer_mat_loud
	m.global_position = mid
	m.look_at(end_pos, Vector3.UP)
	m.scale = Vector3(1.0, 1.0, dist)
	m.visible = true
	_tracer_timers[idx] = 0.065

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

func _process(delta: float) -> void:
	for i in range(_tracer_nodes.size()):
		if _tracer_timers[i] > 0.0:
			_tracer_timers[i] -= delta
			if _tracer_timers[i] <= 0.0:
				_tracer_nodes[i].visible = false
	for i in range(_spark_nodes.size()):
		if _spark_timers[i] > 0.0:
			_spark_timers[i] -= delta
			var t := _spark_timers[i] / 0.11
			_spark_nodes[i].scale = Vector3.ONE * maxf(0.1, t)
			if _spark_timers[i] <= 0.0:
				_spark_nodes[i].visible = false
