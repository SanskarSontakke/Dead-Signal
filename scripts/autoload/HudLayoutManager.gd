extends Node

const LAYOUT_PATH := "user://hud_layout.json"

const BASE_SIZES: Dictionary = {
	"joystick": Vector2(116, 116),
	"fire_right": Vector2(68, 68),
	"fire_left": Vector2(60, 60),
	"ads": Vector2(52, 52),
	"peek_left": Vector2(44, 44),
	"peek_right": Vector2(44, 44),
	"jump": Vector2(48, 48),
	"crouch": Vector2(46, 46),
	"prone": Vector2(44, 44),
	"reload": Vector2(46, 46),
	"skill": Vector2(46, 46),
	"throwable": Vector2(44, 44),
	"bag": Vector2(40, 40),
	"interact": Vector2(76, 40),
	"fpp_tpp": Vector2(36, 36),
	"flashlight": Vector2(36, 36),
	"minimap": Vector2(92, 92),
	"vitals": Vector2(190, 34),
	"weapon_strip": Vector2(128, 48)
}

const LABELS: Dictionary = {
	"joystick": "JOYSTICK",
	"fire_right": "FIRE",
	"fire_left": "FIRE L",
	"ads": "ADS",
	"peek_left": "PK L",
	"peek_right": "PK R",
	"jump": "JMP",
	"crouch": "CRH",
	"prone": "PRN",
	"reload": "RLD",
	"skill": "SKILL",
	"throwable": "THRW",
	"bag": "BAG",
	"interact": "USE",
	"fpp_tpp": "F/T",
	"flashlight": "LAMP",
	"minimap": "MAP",
	"vitals": "VITALS",
	"weapon_strip": "AMMO"
}

var preset_name: String = "3finger"
var global_opacity: float = 0.65
var items: Dictionary = {}

func _ready() -> void:
	load_layout()

func get_preset(name: String) -> Dictionary:
	var p := {
		"joystick": { "nx": 0.14, "ny": 0.72, "scale": 1.0, "opacity": 0.72, "visible": true },
		"fire_right": { "nx": 0.86, "ny": 0.68, "scale": 1.05, "opacity": 0.74, "visible": true },
		"fire_left": { "nx": 0.12, "ny": 0.30, "scale": 1.0, "opacity": 0.74, "visible": name != "2finger" },
		"ads": { "nx": 0.92, "ny": 0.48, "scale": 0.95, "opacity": 0.72, "visible": true },
		"peek_left": { "nx": 0.79, "ny": 0.42, "scale": 0.92, "opacity": 0.68, "visible": true },
		"peek_right": { "nx": 0.86, "ny": 0.42, "scale": 0.92, "opacity": 0.68, "visible": true },
		"jump": { "nx": 0.94, "ny": 0.66, "scale": 0.92, "opacity": 0.72, "visible": true },
		"crouch": { "nx": 0.83, "ny": 0.85, "scale": 0.92, "opacity": 0.70, "visible": true },
		"prone": { "nx": 0.75, "ny": 0.87, "scale": 0.90, "opacity": 0.68, "visible": true },
		"reload": { "nx": 0.78, "ny": 0.66, "scale": 0.92, "opacity": 0.70, "visible": true },
		"skill": { "nx": 0.72, "ny": 0.49, "scale": 0.92, "opacity": 0.72, "visible": true },
		"throwable": { "nx": 0.67, "ny": 0.86, "scale": 0.90, "opacity": 0.70, "visible": true },
		"bag": { "nx": 0.36, "ny": 0.92, "scale": 0.90, "opacity": 0.72, "visible": true },
		"interact": { "nx": 0.62, "ny": 0.56, "scale": 1.0, "opacity": 0.88, "visible": true },
		"fpp_tpp": { "nx": 0.83, "ny": 0.11, "scale": 0.95, "opacity": 0.76, "visible": true },
		"flashlight": { "nx": 0.83, "ny": 0.21, "scale": 0.95, "opacity": 0.76, "visible": true },
		"minimap": { "nx": 0.92, "ny": 0.16, "scale": 1.0, "opacity": 0.88, "visible": true },
		"vitals": { "nx": 0.50, "ny": 0.93, "scale": 1.0, "opacity": 0.80, "visible": true },
		"weapon_strip": { "nx": 0.92, "ny": 0.89, "scale": 1.0, "opacity": 0.88, "visible": true }
	}
	if name == "4finger":
		p["ads"]["nx"] = 0.89
		p["ads"]["ny"] = 0.29
		p["fire_left"]["nx"] = 0.11
		p["fire_left"]["ny"] = 0.28
		p["fire_right"]["nx"] = 0.87
		p["fire_right"]["ny"] = 0.72
		p["fire_right"]["scale"] = 0.92
		p["peek_left"]["nx"] = 0.76
		p["peek_left"]["ny"] = 0.32
		p["peek_right"]["nx"] = 0.82
		p["peek_right"]["ny"] = 0.39
		p["jump"]["nx"] = 0.94
		p["jump"]["ny"] = 0.53
	elif name == "2finger":
		p["peek_left"]["nx"] = 0.14
		p["peek_left"]["ny"] = 0.44
		p["peek_right"]["nx"] = 0.21
		p["peek_right"]["ny"] = 0.44
		p["fire_right"]["scale"] = 1.15
	return p

func get_safe_rect(viewport_size: Vector2) -> Rect2:
	var pad_x := 44.0 if OS.has_feature("android") else 24.0
	var pad_y := 18.0 if OS.has_feature("android") else 12.0
	if OS.has_feature("android"):
		var safe := DisplayServer.get_display_safe_area()
		var win := Vector2(DisplayServer.window_get_size())
		if win.x > 1.0 and win.y > 1.0 and safe.size.x > 0:
			var sx := viewport_size.x / win.x
			var sy := viewport_size.y / win.y
			var left := maxf(pad_x, safe.position.x * sx + 10.0)
			var top := maxf(pad_y, safe.position.y * sy + 6.0)
			var right := maxf(pad_x, (win.x - safe.end.x) * sx + 10.0)
			var bottom := maxf(pad_y, (win.y - safe.end.y) * sy + 8.0)
			return Rect2(Vector2(left, top), viewport_size - Vector2(left + right, top + bottom))
	return Rect2(Vector2(pad_x, pad_y), viewport_size - Vector2(pad_x * 2.0, pad_y * 2.0))

## Single Source of Truth positioning used by BOTH MatchHUD and LayoutEditor.
func apply_layout_to_control(control: Control, id: String, container_rect: Rect2) -> void:
	if not items.has(id):
		return
	var cfg: Dictionary = items[id]
	var base_sz: Vector2 = BASE_SIZES.get(id, Vector2(48, 48))
	var nx: float = clampf(float(cfg.get("nx", 0.5)), 0.02, 0.98)
	var ny: float = clampf(float(cfg.get("ny", 0.5)), 0.04, 0.96)
	var s: float = clampf(float(cfg.get("scale", 1.0)), 0.6, 1.6)
	var op: float = clampf(float(cfg.get("opacity", 0.7)), 0.15, 1.0)
	var vis: bool = bool(cfg.get("visible", true))

	control.size = base_sz
	control.custom_minimum_size = base_sz
	control.pivot_offset = base_sz * 0.5
	var center := Vector2(
		container_rect.position.x + nx * container_rect.size.x,
		container_rect.position.y + ny * container_rect.size.y
	)
	control.position = center - base_sz * 0.5
	control.scale = Vector2(s, s)
	control.modulate.a = clampf(op * global_opacity, 0.10, 1.0)
	control.visible = vis

func screen_pos_to_normalized(screen_pos: Vector2, container_rect: Rect2) -> Vector2:
	var nx := clampf((screen_pos.x - container_rect.position.x) / maxf(1.0, container_rect.size.x), 0.03, 0.97)
	var ny := clampf((screen_pos.y - container_rect.position.y) / maxf(1.0, container_rect.size.y), 0.05, 0.95)
	return Vector2(nx, ny)

func apply_preset(name: String) -> void:
	preset_name = name
	items = get_preset(name)
	save_layout()

func load_layout() -> void:
	if not FileAccess.file_exists(LAYOUT_PATH):
		items = get_preset("3finger")
		global_opacity = 0.65
		save_layout()
		return
	var f := FileAccess.open(LAYOUT_PATH, FileAccess.READ)
	if f == null:
		items = get_preset("3finger")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("items"):
		preset_name = str(parsed.get("preset", "3finger"))
		global_opacity = clampf(float(parsed.get("global_opacity", 0.65)), 0.20, 1.0)
		var defaults := get_preset(preset_name)
		items = defaults
		for k in parsed["items"].keys():
			items[k] = parsed["items"][k]
	else:
		items = get_preset("3finger")

func save_layout() -> void:
	var f := FileAccess.open(LAYOUT_PATH, FileAccess.WRITE)
	if f == null:
		return
	var payload := {
		"preset": preset_name,
		"global_opacity": global_opacity,
		"items": items
	}
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()

func export_code() -> String:
	var payload := {
		"preset": preset_name,
		"global_opacity": global_opacity,
		"items": items
	}
	return "DSHUD-" + Marshalls.utf8_to_base64(JSON.stringify(payload))

func import_code(code: String) -> bool:
	var clean := code.strip_edges().trim_prefix("DSHUD-")
	if clean.is_empty():
		return false
	var raw := Marshalls.base64_to_utf8(clean)
	if raw.is_empty():
		return false
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("items"):
		return false
	preset_name = str(parsed.get("preset", "3finger"))
	global_opacity = clampf(float(parsed.get("global_opacity", 0.65)), 0.20, 1.0)
	items = parsed["items"]
	save_layout()
	return true
