extends Node

const SAMPLE_RATE := 22050.0

var _players: Array[AudioStreamPlayer] = []
var _next_idx := 0
var _cache: Dictionary = {}

func _ready() -> void:
	for i in range(12):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_pregenerate_sfx()
	apply_volumes()

func apply_volumes() -> void:
	var mv := float(SettingsManager.get_val("master_volume", 0.75))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.001, mv)))

func set_volume(v: float) -> void:
	SettingsManager.set_val("master_volume", clampf(v, 0.0, 1.0))
	apply_volumes()

func _play_cached(id: String, pitch_rand: float = 0.05, vol_db: float = 0.0, group: String = "env") -> void:
	if not _cache.has(id):
		return
	var gvol := float(SettingsManager.get_val("master_volume", 0.75))
	if group == "gun":
		gvol *= float(SettingsManager.get_val("gunfire_volume", 0.90))
	elif group == "ui":
		gvol *= float(SettingsManager.get_val("ui_volume", 0.70))
	else:
		gvol *= float(SettingsManager.get_val("env_volume", 0.65))
	if gvol <= 0.01:
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = _cache[id]
	p.pitch_scale = 1.0 + randf_range(-pitch_rand, pitch_rand)
	p.volume_db = vol_db + linear_to_db(clampf(gvol, 0.05, 1.2))
	p.play()

func play_ui_click() -> void: _play_cached("ui_click", 0.03, -6.0, "ui")
func play_dry_fire() -> void: _play_cached("dry_fire", 0.02, -5.0, "gun")
func play_gunshot_profile(profile: String, suppressed: bool) -> void:
	if suppressed:
		_play_cached("shot_sup", 0.07, -1.5, "gun")
		return
	match profile:
		"ar_762": _play_cached("ar_762", 0.06, 0.0, "gun")
		"smg": _play_cached("smg", 0.08, -2.5, "gun")
		"shotgun": _play_cached("shotgun", 0.05, 2.0, "gun")
		"sniper": _play_cached("sniper", 0.03, 2.5, "gun")
		_: _play_cached("ar_556", 0.06, -0.5, "gun")

func play_gunshot(suppressed: bool) -> void:
	play_gunshot_profile("ar_556", suppressed)

func play_footstep(puddle: bool) -> void: _play_cached("step_wet" if puddle else "step_dry", 0.12, -8.0, "env")
func play_hit(weak: bool, kill: bool) -> void:
	if kill:
		_play_cached("hit_kill", 0.03, -2.0, "ui")
	elif weak:
		_play_cached("hit_weak", 0.04, -3.0, "ui")
	else:
		_play_cached("hit_norm", 0.05, -5.0, "ui")
func play_reload() -> void: _play_cached("reload", 0.02, -4.0, "gun")
func play_jump() -> void: _play_cached("jump", 0.05, -7.0, "env")
func play_emp() -> void: _play_cached("emp", 0.02, -1.0, "gun")
func play_explosion() -> void: _play_cached("explosion", 0.05, 1.5, "gun")
func play_alert() -> void: _play_cached("alert", 0.04, -5.0, "env")
func play_pickup() -> void: _play_cached("pickup", 0.04, -4.0, "ui")
func play_flashlight() -> void: _play_cached("flash", 0.02, -8.0, "ui")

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
	_cache["ui_click"] = _build_wav(0.05, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(760.0, 380.0, t / d) * t) * (1.0 - t / d) * 0.4)
	_cache["dry_fire"] = _build_wav(0.04, func(t: float, _d: float) -> float:
		return randf_range(-0.6, 0.6) * exp(-t * 95.0))
	_cache["shot_sup"] = _build_wav(0.11, func(t: float, _d: float) -> float:
		return (randf_range(-1.0, 1.0) * 0.5 + sin(TAU * 230.0 * t) * 0.5) * exp(-t * 32.0))
	_cache["ar_556"] = _build_wav(0.22, func(t: float, d: float) -> float:
		var crack := randf_range(-1.0, 1.0) * exp(-t * 19.0) * 0.78
		var punch := sin(TAU * lerpf(210.0, 62.0, t / d) * t) * exp(-t * 24.0) * 0.55
		return crack + punch)
	_cache["ar_762"] = _build_wav(0.28, func(t: float, d: float) -> float:
		var crack := randf_range(-1.0, 1.0) * exp(-t * 14.0) * 0.85
		var thump := sin(TAU * lerpf(165.0, 42.0, t / d) * t) * exp(-t * 16.0) * 0.72
		return crack + thump)
	_cache["smg"] = _build_wav(0.13, func(t: float, d: float) -> float:
		return (randf_range(-1.0, 1.0) * 0.68 + sin(TAU * lerpf(280.0, 95.0, t / d) * t) * 0.42) * exp(-t * 26.0))
	_cache["shotgun"] = _build_wav(0.42, func(t: float, d: float) -> float:
		var boom := randf_range(-1.0, 1.0) * exp(-t * 8.5) * 0.9
		var low := sin(TAU * lerpf(140.0, 34.0, t / d) * t) * exp(-t * 10.0) * 0.75
		return boom + low)
	_cache["sniper"] = _build_wav(0.55, func(t: float, d: float) -> float:
		var crack := randf_range(-1.0, 1.0) * exp(-t * 11.0) * 0.92
		var echo := randf_range(-0.4, 0.4) * exp(-t * 4.5) * 0.45
		var sub := sin(TAU * lerpf(150.0, 32.0, t / d) * t) * exp(-t * 9.0) * 0.7
		return crack + echo + sub)
	_cache["step_dry"] = _build_wav(0.07, func(t: float, _d: float) -> float:
		return randf_range(-1.0, 1.0) * exp(-t * 42.0) * 0.45)
	_cache["step_wet"] = _build_wav(0.14, func(t: float, _d: float) -> float:
		return (randf_range(-1.0, 1.0) * 0.65 + sin(TAU * 1300.0 * t) * 0.2) * exp(-t * 18.0))
	_cache["hit_norm"] = _build_wav(0.055, func(t: float, d: float) -> float:
		return sin(TAU * 540.0 * t) * (1.0 - t / d) * 0.48)
	_cache["hit_weak"] = _build_wav(0.09, func(t: float, d: float) -> float:
		return (sin(TAU * 1380.0 * t) + sin(TAU * 2060.0 * t) * 0.4) * (1.0 - t / d) * 0.52)
	_cache["hit_kill"] = _build_wav(0.16, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(1040.0, 420.0, t / d) * t) * (1.0 - t / d) * 0.68)
	_cache["reload"] = _build_wav(0.20, func(t: float, _d: float) -> float:
		var f := 380.0 if t < 0.09 else 640.0
		return sin(TAU * f * t) * exp(-fmod(t, 0.09) * 32.0) * 0.4)
	_cache["jump"] = _build_wav(0.10, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(180.0, 90.0, t / d) * t) * (1.0 - t / d) * 0.35)
	_cache["emp"] = _build_wav(0.35, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(1300.0, 110.0, t / d) * t) * (1.0 - t / d) * 0.5)
	_cache["explosion"] = _build_wav(0.55, func(t: float, _d: float) -> float:
		return (randf_range(-1.0, 1.0) * 0.8 + sin(TAU * 62.0 * t) * 0.4) * exp(-t * 5.0))
	_cache["alert"] = _build_wav(0.28, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(240.0, 82.0, t / d) * t) * (1.0 - t / d) * 0.45)
	_cache["pickup"] = _build_wav(0.14, func(t: float, d: float) -> float:
		return sin(TAU * lerpf(540.0, 920.0, t / d) * t) * (1.0 - t / d) * 0.4)
	_cache["flash"] = _build_wav(0.04, func(t: float, d: float) -> float:
		return sin(TAU * 880.0 * t) * (1.0 - t / d) * 0.3)
