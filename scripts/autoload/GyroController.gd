extends Node

const DEADZONE_RAD_S := 0.012

var raw_gyro: Vector3 = Vector3.ZERO
var is_reverse_landscape := false

func _process(_delta: float) -> void:
	raw_gyro = Input.get_gyroscope()
	var ori := DisplayServer.screen_get_orientation()
	if ori == DisplayServer.SCREEN_REVERSE_LANDSCAPE:
		is_reverse_landscape = true
	elif ori == DisplayServer.SCREEN_LANDSCAPE:
		is_reverse_landscape = false
	else:
		# Hardware gravity fallback when orientation returns sensor/unknown
		var grav := Input.get_gravity()
		if absf(grav.x) > 2.5:
			is_reverse_landscape = grav.x > 0.0

## Returns instantaneous (yaw_delta, pitch_delta) in radians for the current render frame.
## Polled directly from Input.get_gyroscope() with ZERO sluggish smoothing lag.
func sample_delta(delta: float, is_ads: bool) -> Vector2:
	var mode: String = str(SaveManager.get_setting("gyro_mode", "ads"))
	if mode == "off":
		return Vector2.ZERO
	if mode == "ads" and not is_ads:
		return Vector2.ZERO

	var g := raw_gyro
	if g.length_squared() < DEADZONE_RAD_S * DEADZONE_RAD_S:
		return Vector2.ZERO

	var gx := g.x if absf(g.x) >= DEADZONE_RAD_S else 0.0
	var gy := g.y if absf(g.y) >= DEADZONE_RAD_S else 0.0

	# Landscape vs Reverse-Landscape orientation sign flip
	var sign_flip := -1.0 if is_reverse_landscape else 1.0
	var swap_axes: bool = bool(SaveManager.get_setting("gyro_swap_axes", false))
	var yaw_rate := (gx if swap_axes else gy) * sign_flip
	var pitch_rate := (gy if swap_axes else gx) * sign_flip

	if bool(SaveManager.get_setting("gyro_invert_x", false)):
		yaw_rate = -yaw_rate
	if bool(SaveManager.get_setting("gyro_invert_y", false)):
		pitch_rate = -pitch_rate

	var sens: float = float(SaveManager.get_setting("gyro_ads_sens" if is_ads else "gyro_hip_sens", 0.8 if is_ads else 1.1))
	return Vector2(yaw_rate * sens * delta, pitch_rate * sens * delta)
