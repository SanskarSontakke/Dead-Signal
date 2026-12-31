extends Node

const DEADZONE_RAD_S := 0.012
const MAX_SPIKE_RAD_S := 12.0

var raw_gyro: Vector3 = Vector3.ZERO
var orientation_sign: float = 1.0 # +1 Normal Landscape, -1 Reverse Landscape
var _last_os_ori: int = -999

func _ready() -> void:
	_refresh_orientation_sign()

func _refresh_orientation_sign() -> void:
	var lock: String = str(SettingsManager.get_val("gyro_orientation_lock", "auto"))
	if lock == "normal":
		orientation_sign = 1.0
		return
	if lock == "reverse":
		orientation_sign = -1.0
		return

	# Exclusively use OS screen orientation — NEVER Input.get_gravity() which flips on fast flicks!
	var ori := DisplayServer.screen_get_orientation()
	if ori != _last_os_ori:
		if ori == DisplayServer.SCREEN_LANDSCAPE:
			orientation_sign = 1.0
			_last_os_ori = ori
		elif ori == DisplayServer.SCREEN_REVERSE_LANDSCAPE:
			orientation_sign = -1.0
			_last_os_ori = ori

func _process(_delta: float) -> void:
	_refresh_orientation_sign()
	var g := Input.get_gyroscope()
	raw_gyro = Vector3(
		clampf(g.x, -MAX_SPIKE_RAD_S, MAX_SPIKE_RAD_S),
		clampf(g.y, -MAX_SPIKE_RAD_S, MAX_SPIKE_RAD_S),
		clampf(g.z, -MAX_SPIKE_RAD_S, MAX_SPIKE_RAD_S)
	)

## Returns instantaneous (yaw_delta, pitch_delta) in radians.
## Zero sluggish smoothing, spike-clamped, OS-locked orientation sign, optic-interpolated sens.
func sample_delta(delta: float, is_ads: bool, is_firing: bool, perspective: String, zoom: float) -> Vector2:
	var mode: String = str(SettingsManager.get_val("gyro_mode", "ads"))
	if mode == "off":
		return Vector2.ZERO
	if mode == "ads" and not is_ads:
		return Vector2.ZERO

	var g := raw_gyro
	if g.length_squared() < DEADZONE_RAD_S * DEADZONE_RAD_S:
		return Vector2.ZERO

	var gx := g.x if absf(g.x) >= DEADZONE_RAD_S else 0.0
	var gy := g.y if absf(g.y) >= DEADZONE_RAD_S else 0.0

	var swap_axes: bool = bool(SettingsManager.get_val("gyro_swap_axes", false))
	var yaw_rate := (gx if swap_axes else gy) * orientation_sign
	var pitch_rate := (gy if swap_axes else gx) * orientation_sign

	if bool(SettingsManager.get_val("gyro_invert_x", false)):
		yaw_rate = -yaw_rate
	if bool(SettingsManager.get_val("gyro_invert_y", false)):
		pitch_rate = -pitch_rate

	var group := "ads_gyro" if (is_firing and is_ads) else "gyro"
	var sens_mul := SettingsManager.get_interpolated_sens(group, is_ads, perspective, zoom)
	# Normalize BGMI 100%-400% scale to comfortable rad/s multiplier
	var eff := sens_mul * 0.55
	return Vector2(yaw_rate * eff * delta, pitch_rate * eff * delta)
