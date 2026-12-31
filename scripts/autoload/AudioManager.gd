extends Node

const SAMPLE_RATE := 22050.0

var _players: Array[AudioStreamPlayer] = []
var _next_idx := 0
var _cache: Dictionary = {}
var _volume_linear := 0.7

func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_volume_linear = float(SaveManager.get_setting("master_volume", 0.7))
	_pregenerate_sfx()

func set_volume(v: float) -> void:
	_volume_linear = clampf(v, 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.001, _volume_linear)))

func _play_cached(id: String, pitch_rand: float = 0.06, vol_db: float = 0.0) -> void:
	if _volume_linear <= 0.01 or not _cache.has(id):
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = _cache[id]
	p.pitch_scale = 1.0 + randf_range(-pitch_rand, pitch_rand)
	p.volume_db = vol_db
	p.play()

func play_ui_click() -> void: _play_cached("ui_click", 0.03, -6.0)
func play_gunshot(suppressed: bool) -> void: _play_cached("shot_sup" if suppressed else "shot_loud", 0.07, -2.0)
func play_footstep(puddle: bool) -> void: _play_cached("step_wet" if puddle else "step_dry", 0.12, -10.0)
func play_hit(weak: bool, kill: bool) -> void:
	if kill:
		_play_cached("hit_kill", 0.03, -3.0)
	elif weak:
		_play_cached("hit_weak", 0.04, -4.0)
	else:
		_play_cached("hit_norm", 0.05, -6.0)
func play_reload() -> void: _play_cached("reload", 0.02, -5.0)
func play_jump() -> void: _play_cached("jump", 0.05, -8.0)
func play_emp() -> void: _play_cached("emp", 0.02, -2.0)
func play_explosion() -> void: _play_cached("explosion", 0.05, 0.0)
func play_alert() -> void: _play_cached("alert", 0.04, -5.0)
func play_pickup() -> void: _play_cached("pickup", 0.04, -4.0)
func play_flashlight() -> void: _play_cached("flash", 0.02, -9.0)

func _build_wav(duration: float, fn: Callable) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var s: float = clampf(float(fn.call(t, duration)), -1.0, 1.0)
		var v := int(s * 32767.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(SAMPLE_RATE)
	wav.stereo = false
	wav.data = bytes
	return wav

func _pregenerate_sfx() -> void:
	_cache["ui_click"] = _build_wav(0.055, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(720.0, 340.0, t / d) * t) * (1.0 - t / d) * 0.4)
	_cache["shot_sup"] = _build_wav(0.11, func(t: float, d: float) -> float:
		var env := exp(-t * 28.0)
		return (randf_range(-1.0, 1.0) * 0.55 + sin(TAU * 220.0 * t) * 0.45) * env)
	_cache["shot_loud"] = _build_wav(0.24, func(t: float, d: float) -> float:
		var env := exp(-t * 14.0)
		return (randf_range(-1.0, 1.0) * 0.7 + sin(TAU * lerpf(160.0, 48.0, t / d) * t) * 0.45) * env)
	_cache["step_dry"] = _build_wav(0.07, func(t: float, d: float) -> float:
		return randf_range(-1.0, 1.0) * exp(-t * 42.0) * 0.45)
	_cache["step_wet"] = _build_wav(0.14, func(t: float, d: float) -> float:
		return (randf_range(-1.0, 1.0) * 0.65 + sin(TAU * 1300.0 * t) * 0.2) * exp(-t * 18.0))
	_cache["hit_norm"] = _build_wav(0.06, func(t: float, d: float) -> float:
		return sin(TAU * 520.0 * t) * (1.0 - t / d) * 0.45)
	_cache["hit_weak"] = _build_wav(0.08, func(t: float, d: float) -> float:
		return sin(TAU * 1240.0 * t) * (1.0 - t / d) * 0.55)
	_cache["hit_kill"] = _build_wav(0.15, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(980.0, 440.0, t / d) * t) * (1.0 - t / d) * 0.65)
	_cache["reload"] = _build_wav(0.18, func(t: float, d: float) -> float:
		var f := 380.0 if t < 0.09 else 580.0
		return sin(TAU * f * t) * exp(-fmod(t, 0.09) * 32.0) * 0.35)
	_cache["jump"] = _build_wav(0.10, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(180.0, 90.0, t / d) * t) * (1.0 - t / d) * 0.35)
	_cache["emp"] = _build_wav(0.35, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(1300.0, 110.0, t / d) * t) * (1.0 - t / d) * 0.5)
	_cache["explosion"] = _build_wav(0.55, func(t: float, d: float) -> float:
		return (randf_range(-1.0, 1.0) * 0.8 + sin(TAU * 62.0 * t) * 0.4) * exp(-t * 5.0))
	_cache["alert"] = _build_wav(0.28, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(240.0, 82.0, t / d) * t) * (1.0 - t / d) * 0.45)
	_cache["pickup"] = _build_wav(0.14, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(540.0, 920.0, t / d) * t) * (1.0 - t / d) * 0.4)
	_cache["flash"] = _build_wav(0.04, func(t: float, d: float) -> float:
		return sin(TAU * 880.0 * t) * (1.0 - t / d) * 0.3)
