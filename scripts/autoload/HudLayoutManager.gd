extends Node

const LAYOUT_PATH := "user://hud_layouts.json"

# Larger BGMI-scale default base sizes at 1280x720 virtual resolution
const BASE_SIZES: Dictionary = {
	"joystick": Vector2(176, 176),
	"fire_right": Vector2(108, 108),
	"fire_left": Vector2(100, 100),
	"ads": Vector2(78, 78),
	"peek_left": Vector2(74, 74),
	"peek_right": Vector2(74, 74),
	"jump": Vector2(78, 78),
	"crouch": Vector2(76, 76),
	"prone": Vector2(72, 72),
	"reload": Vector2(76, 76),
	"scope_adjust": Vector2(68, 68),
	"quick_scope": Vector2(68, 68),
	"skill": Vector2(68, 68),
	"throwable": Vector2(68, 68),
	"med": Vector2(64, 64),
	"bag": Vector2(64, 64),
	"interact": Vector2(96, 52),
	"fpp_tpp": Vector2(62, 62),
	"flashlight": Vector2(62, 62),
	"minimap": Vector2(142, 142),
	"vitals": Vector2(260, 34),
	"weapon_strip": Vector2(452, 68)
}

const LABELS: Dictionary = {
	"joystick": "JOYSTICK",
	"fire_right": "RIGHT FIRE",
	"fire_left": "LEFT FIRE",
	"ads": "ADS / SCOPE",
	"peek_left": "PEEK LEFT",
	"peek_right": "PEEK RIGHT",
	"jump": "JUMP",
	"crouch": "CROUCH",
	"prone": "PRONE",
	"reload": "RELOAD",
	"scope_adjust": "SCOPE ADJUST",
	"quick_scope": "QUICK SCOPE",
	"skill": "SKILL",
	"throwable": "THROWABLE",
	"med": "MEDKIT",
	"bag": "BACKPACK",
	"interact": "INTERACT",
	"fpp_tpp": "FPP / TPP",
	"flashlight": "FLASHLIGHT",
	"minimap": "MINIMAP",
	"vitals": "VITALS",
	"weapon_strip": "WEAPON SLOTS"
}

var active_plan: int = 0 # 0, 1, 2
var preset_name: String = "3finger"
var global_opacity: float = 0.80
var items: Dictionary = {}
var plans: Array[Dictionary] = [{}, {}, {}]

func _ready() -> void:
	load_layout()

func get_preset(name: String) -> Dictionary:
	var p := {
		"joystick": { "nx": 0.14, "ny": 0.72, "scale": 1.0, "opacity": 0.85, "visible": true },
		"fire_right": { "nx": 0.86, "ny": 0.67, "scale": 1.0, "opacity": 0.90, "visible": true },
		"fire_left": { "nx": 0.10, "ny": 0.30, "scale": 1.0, "opacity": 0.88, "visible": name != "2finger" },
		"ads": { "nx": 0.93, "ny": 0.44, "scale": 1.0, "opacity": 0.90, "visible": true },
		"peek_left": { "nx": 0.75, "ny": 0.44, "scale": 0.95, "opacity": 0.85, "visible": true },
		"peek_right": { "nx": 0.83, "ny": 0.44, "scale": 0.95, "opacity": 0.85, "visible": true },
		"jump": { "nx": 0.94, "ny": 0.62, "scale": 0.96, "opacity": 0.88, "visible": true },
		"crouch": { "nx": 0.92, "ny": 0.80, "scale": 0.95, "opacity": 0.88, "visible": true },
		"prone": { "nx": 0.83, "ny": 0.86, "scale": 0.95, "opacity": 0.85, "visible": true },
		"reload": { "nx": 0.76, "ny": 0.68, "scale": 0.95, "opacity": 0.88, "visible": true },
		"scope_adjust": { "nx": 0.93, "ny": 0.28, "scale": 0.96, "opacity": 0.92, "visible": true },
		"quick_scope": { "nx": 0.83, "ny": 0.28, "scale": 0.96, "opacity": 0.88, "visible": true },
		"skill": { "nx": 0.70, "ny": 0.56, "scale": 0.92, "opacity": 0.86, "visible": true },
		"throwable": { "nx": 0.73, "ny": 0.86, "scale": 0.92, "opacity": 0.86, "visible": true },
		"med": { "nx": 0.27, "ny": 0.88, "scale": 0.95, "opacity": 0.86, "visible": true },
		"bag": { "nx": 0.20, "ny": 0.88, "scale": 0.95, "opacity": 0.86, "visible": true },
		"interact": { "nx": 0.63, "ny": 0.52, "scale": 1.0, "opacity": 0.94, "visible": true },
		"fpp_tpp": { "nx": 0.77, "ny": 0.14, "scale": 0.92, "opacity": 0.84, "visible": true },
		"flashlight": { "nx": 0.70, "ny": 0.14, "scale": 0.92, "opacity": 0.84, "visible": true },
		"minimap": { "nx": 0.92, "ny": 0.15, "scale": 1.0, "opacity": 0.94, "visible": true },
		"vitals": { "nx": 0.50, "ny": 0.81, "scale": 1.0, "opacity": 0.90, "visible": true },
		"weapon_strip": { "nx": 0.50, "ny": 0.92, "scale": 0.92, "opacity": 0.94, "visible": true }
	}
	if name == "4finger":
		p["ads"]["nx"] = 0.89
		p["ads"]["ny"] = 0.30
		p["fire_left"]["nx"] = 0.10
		p["fire_left"]["ny"] = 0.28
		p["fire_right"]["nx"] = 0.87
		p["fire_right"]["ny"] = 0.70
		p["peek_left"]["nx"] = 0.74
		p["peek_left"]["ny"] = 0.30
		p["peek_right"]["nx"] = 0.81
		p["peek_right"]["ny"] = 0.36
		p["jump"]["nx"] = 0.94
		p["jump"]["ny"] = 0.54
	elif name == "2finger":
		p["peek_left"]["nx"] = 0.12
		p["peek_left"]["ny"] = 0.42
		p["peek_right"]["nx"] = 0.20
		p["peek_right"]["ny"] = 0.42
		p["fire_right"]["scale"] = 1.10
	return p

func get_safe_rect(viewport_size: Vector2) -> Rect2:
	var pad_x := 36.0 if OS.has_feature("android") else 18.0
	var pad_y := 14.0 if OS.has_feature("android") else 10.0
	if OS.has_feature("android"):
		var safe := DisplayServer.get_display_safe_area()
		var win := Vector2(DisplayServer.window_get_size())
		if win.x > 1.0 and win.y > 1.0 and safe.size.x > 0:
			var sx := viewport_size.x / win.x
			var sy := viewport_size.y / win.y
			var left := maxf(pad_x, safe.position.x * sx + 8.0)
			var top := maxf(pad_y, safe.position.y * sy + 4.0)
			var right := maxf(pad_x, (win.x - safe.end.x) * sx + 8.0)
			var bottom := maxf(pad_y, (win.y - safe.end.y) * sy + 6.0)
			return Rect2(Vector2(left, top), viewport_size - Vector2(left + right, top + bottom))
	return Rect2(Vector2(pad_x, pad_y), viewport_size - Vector2(pad_x * 2.0, pad_y * 2.0))

func apply_layout_to_control(control: Control, id: String, container_rect: Rect2) -> void:
	if not items.has(id):
		return
	var cfg: Dictionary = items[id]
	var base_sz: Vector2 = BASE_SIZES.get(id, Vector2(68, 68))
	var nx: float = clampf(float(cfg.get("nx", 0.5)), 0.02, 0.98)
	var ny: float = clampf(float(cfg.get("ny", 0.5)), 0.04, 0.96)
	var s: float = clampf(float(cfg.get("scale", 1.0)), 0.5, 2.0)
	var op: float = clampf(float(cfg.get("opacity", 0.85)), 0.10, 1.0)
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
	var ny := clampf((screen_pos.y - container_rect.position.y) / maxf(1.0, container_rect.size.y), 0.04, 0.96)
	return Vector2(nx, ny)

func switch_plan(idx: int) -> void:
	plans[active_plan] = { "preset": preset_name, "global_opacity": global_opacity, "items": items.duplicate(true) }
	active_plan = clampi(idx, 0, 2)
	var p: Dictionary = plans[active_plan]
	if p.has("items") and not p["items"].is_empty():
		preset_name = str(p.get("preset", "3finger"))
		global_opacity = float(p.get("global_opacity", 0.80))
		items = p["items"].duplicate(true)
	else:
		items = get_preset("3finger")
	save_layout()

func apply_preset(name: String) -> void:
	preset_name = name
	items = get_preset(name)
	plans[active_plan] = { "preset": preset_name, "global_opacity": global_opacity, "items": items.duplicate(true) }
	save_layout()

func reset_item(id: String) -> void:
	var p := get_preset(preset_name)
	if p.has(id):
		items[id] = p[id].duplicate(true)

func load_layout() -> void:
	var def_items := get_preset("3finger")
	plans = [
		{ "preset": "3finger", "global_opacity": 0.80, "items": def_items.duplicate(true) },
		{ "preset": "2finger", "global_opacity": 0.80, "items": get_preset("2finger") },
		{ "preset": "4finger", "global_opacity": 0.80, "items": get_preset("4finger") }
	]
	if not FileAccess.file_exists(LAYOUT_PATH):
		active_plan = 0
		items = def_items
		global_opacity = 0.80
		save_layout()
		return
	var f := FileAccess.open(LAYOUT_PATH, FileAccess.READ)
	if f == null:
		items = def_items
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("plans"):
		active_plan = clampi(int(parsed.get("active_plan", 0)), 0, 2)
		var loaded_plans: Array = parsed["plans"]
		for i in range(mini(3, loaded_plans.size())):
			if typeof(loaded_plans[i]) == TYPE_DICTIONARY and loaded_plans[i].has("items"):
				plans[i] = loaded_plans[i]
		var cur: Dictionary = plans[active_plan]
		preset_name = str(cur.get("preset", "3finger"))
		global_opacity = clampf(float(cur.get("global_opacity", 0.80)), 0.20, 1.0)
		items = get_preset(preset_name)
		for k in cur["items"].keys():
			items[k] = cur["items"][k]
	else:
		items = def_items

func save_layout() -> void:
	plans[active_plan] = { "preset": preset_name, "global_opacity": global_opacity, "items": items.duplicate(true) }
	var f := FileAccess.open(LAYOUT_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({ "active_plan": active_plan, "plans": plans }, "\t"))
	f.close()

func export_code() -> String:
	var payload := { "preset": preset_name, "global_opacity": global_opacity, "items": items }
	return "DSHUD-" + Marshalls.utf8_to_base64(JSON.stringify(payload))

func import_code(code: String) -> bool:
	var clean := code.strip_edges().trim_prefix("DSHUD-")
	if clean.is_empty():
		return false
	var raw := Marshalls.base64_to_utf8(clean)
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("items"):
		return false
	preset_name = str(parsed.get("preset", "3finger"))
	global_opacity = clampf(float(parsed.get("global_opacity", 0.80)), 0.20, 1.0)
	items = parsed["items"]
	save_layout()
	return true
