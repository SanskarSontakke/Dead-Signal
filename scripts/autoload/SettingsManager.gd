extends Node

const SETTINGS_PATH := "user://settings.json"

const SENS_TIERS: Array[String] = [
	"tpp_no_scope", "fpp_no_scope", "red_dot", "2x", "3x", "4x", "6x", "8x"
]

const SENS_LABELS: Dictionary = {
	"tpp_no_scope": "TPP No Scope",
	"fpp_no_scope": "FPP No Scope",
	"red_dot": "Red Dot / Holo",
	"2x": "2x Scope",
	"3x": "3x Scope",
	"4x": "4x Scope",
	"6x": "6x Scope",
	"8x": "8x Scope"
}

var data: Dictionary = {}

func _ready() -> void:
	load_settings()

func _preset_sens(level: String) -> Dictionary:
	var mul := 1.0
	if level == "low":
		mul = 0.72
	elif level == "high":
		mul = 1.32
	return {
		"cam": {
			"tpp_no_scope": roundf(120.0 * mul), "fpp_no_scope": roundf(104.0 * mul),
			"red_dot": roundf(60.0 * mul), "2x": roundf(36.0 * mul),
			"3x": roundf(26.0 * mul), "4x": roundf(18.0 * mul),
			"6x": roundf(14.0 * mul), "8x": roundf(10.0 * mul)
		},
		"ads": {
			"tpp_no_scope": roundf(110.0 * mul), "fpp_no_scope": roundf(96.0 * mul),
			"red_dot": roundf(54.0 * mul), "2x": roundf(32.0 * mul),
			"3x": roundf(22.0 * mul), "4x": roundf(16.0 * mul),
			"6x": roundf(12.0 * mul), "8x": roundf(9.0 * mul)
		},
		"gyro": {
			"tpp_no_scope": roundf(220.0 * mul), "fpp_no_scope": roundf(200.0 * mul),
			"red_dot": roundf(180.0 * mul), "2x": roundf(135.0 * mul),
			"3x": roundf(100.0 * mul), "4x": roundf(76.0 * mul),
			"6x": roundf(55.0 * mul), "8x": roundf(42.0 * mul)
		},
		"ads_gyro": {
			"tpp_no_scope": roundf(210.0 * mul), "fpp_no_scope": roundf(195.0 * mul),
			"red_dot": roundf(175.0 * mul), "2x": roundf(130.0 * mul),
			"3x": roundf(95.0 * mul), "4x": roundf(70.0 * mul),
			"6x": roundf(50.0 * mul), "8x": roundf(38.0 * mul)
		}
	}

func _default_settings() -> Dictionary:
	return {
		# Tab 1: Basic Controls
		"left_fire_mode": "always", # always | scope_on | close
		"bolt_fire_mode": "tap", # tap | release
		"shotgun_fire_mode": "tap", # tap | release
		"right_fire_rotate": true,
		"scope_mode": "tap", # tap | hold | mixed
		"ads_camera_rotate": true,
		"quick_scope_switch": true,
		"focal_adjust_mode": "hold", # tap | hold
		"peek_enabled": true,
		"peek_mode": "tap", # tap | hold | mixed
		"peek_open_scope": false,
		"peek_camera_rotate": true,
		"aim_assist": true,
		"sprint_lock_sens": 85.0,
		"joystick_mode": "floating", # floating | fixed
		"auto_equip_optics": true,

		# Tab 2: Advanced Controls & Gyroscope
		"tpp_fov": 80.0,
		"fpp_fov": 90.0,
		"fpp_swap_button": true,
		"gyro_mode": "ads", # off | ads | always
		"gyro_orientation_lock": "auto", # auto | normal | reverse
		"gyro_invert_x": false,
		"gyro_invert_y": false,
		"gyro_swap_axes": false,
		"reticle_color": "Red", # White | Red | Green | Cyan | Yellow
		"hit_effects": true,
		"swipe_accel": false,

		# Tab 3: Sensitivity Matrix
		"sens_preset": "medium",
		"sens": _preset_sens("medium"),

		# Tab 4: Graphics & Audio
		"fps_cap": 60, # 30 | 45 | 60 | 90
		"render_scale": 0.85,
		"shadows": 1, # 0 | 1 | 2
		"color_style": "colorful", # classic | colorful | realistic
		"show_fps": true,
		"master_volume": 0.75,
		"gunfire_volume": 0.90,
		"env_volume": 0.65,
		"ui_volume": 0.70
	}

func load_settings() -> void:
	data = _default_settings()
	if not FileAccess.file_exists(SETTINGS_PATH):
		save_settings()
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			if k == "sens" and typeof(parsed[k]) == TYPE_DICTIONARY:
				for grp in parsed[k].keys():
					if data["sens"].has(grp) and typeof(parsed[k][grp]) == TYPE_DICTIONARY:
						for tk in parsed[k][grp].keys():
							data["sens"][grp][tk] = float(parsed[k][grp][tk])
			else:
				data[k] = parsed[k]

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

func get_val(key: String, default_val = null):
	if data.has(key):
		return data[key]
	return default_val

func set_val(key: String, val) -> void:
	data[key] = val
	save_settings()

func apply_sens_preset(level: String) -> void:
	data["sens_preset"] = level
	data["sens"] = _preset_sens(level)
	save_settings()

func set_sens(group: String, tier: String, val: float) -> void:
	if data["sens"].has(group):
		data["sens"][group][tier] = clampf(val, 1.0, 400.0)
		data["sens_preset"] = "custom"
		save_settings()

func get_sens(group: String, tier: String) -> float:
	if data["sens"].has(group) and data["sens"][group].has(tier):
		return float(data["sens"][group][tier])
	return 100.0

## Smoothly interpolates sensitivity for variable zoom optics (e.g. 6x dialed down to 3x uses 3x sens!)
func get_interpolated_sens(group: String, is_ads: bool, perspective: String, zoom: float) -> float:
	if not is_ads:
		var k := "fpp_no_scope" if perspective == "FPP" else "tpp_no_scope"
		return get_sens(group, k) / 100.0
	if zoom <= 1.38:
		return get_sens(group, "red_dot") / 100.0
	if zoom <= 2.0:
		return lerpf(get_sens(group, "red_dot"), get_sens(group, "2x"), (zoom - 1.35) / 0.65) / 100.0
	if zoom <= 3.0:
		return lerpf(get_sens(group, "2x"), get_sens(group, "3x"), zoom - 2.0) / 100.0
	if zoom <= 4.0:
		return lerpf(get_sens(group, "3x"), get_sens(group, "4x"), zoom - 3.0) / 100.0
	if zoom <= 6.0:
		return lerpf(get_sens(group, "4x"), get_sens(group, "6x"), (zoom - 4.0) / 2.0) / 100.0
	return lerpf(get_sens(group, "6x"), get_sens(group, "8x"), clampf((zoom - 6.0) / 2.0, 0.0, 1.0)) / 100.0

func export_sens_code() -> String:
	return "DSSENS-" + Marshalls.utf8_to_base64(JSON.stringify(data["sens"]))

func import_sens_code(code: String) -> bool:
	var clean := code.strip_edges().trim_prefix("DSSENS-")
	if clean.is_empty():
		return false
	var raw := Marshalls.base64_to_utf8(clean)
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("cam"):
		return false
	data["sens"] = parsed
	data["sens_preset"] = "custom"
	save_settings()
	return true
