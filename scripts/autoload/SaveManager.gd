extends Node

const SAVE_PATH := "user://save_data.json"

var data: Dictionary = {}

func _ready() -> void:
	load_save()

func _default_save() -> Dictionary:
	return {
		"version": 2,
		"level": 1,
		"xp": 0,
		"credits": 2400,
		"research_cores": 4,
		"unlocked_chars": ["scout"],
		"selected_char": "scout",
		"selected_primary": "m416",
		"selected_primary_2": "kar98k",
		"selected_secondary": "p18c",
		"optic_primary": "red_dot",
		"optic_primary_2": "6x",
		"optic_pistol": "red_dot",
		"armor_tier": 2,
		"armor_dur": 90.0,
		"has_suppressor": true,
		"has_optic": true,
		"has_ext_mag": false,
		"stash": [
			{ "uid": "seed_1", "template_id": "relay_chip", "name": "Signal Relay Chip", "kind": "salvage", "value": 220, "cores": 0 },
			{ "uid": "seed_2", "template_id": "optic_lens", "name": "Encrypted Optic Lens", "kind": "salvage", "value": 420, "cores": 0 }
		],
		"lock_box": [
			{ "uid": "lock_1", "template_id": "research_core", "name": "Research Core", "kind": "core", "value": 500, "cores": 2 }
		],
		"mail": [
			{
				"id": "mail_welcome",
				"title": "Sector 04 Clearance Issued",
				"sender": "Command Post",
				"body": "Native Android build verified. Pack high-value salvage into your Lock Box — it survives KIA 100% of the time.",
				"credits": 250,
				"items": []
			}
		],
		"extracted_logs": ["log_01"],
		"workshop": {
			"lock_box_level": 1,
			"drone_rank": 0,
			"stamina_rank": 0,
			"weapon_bench": 1
		},
		"throwables": { "flare": 2, "frag": 2, "emp": 2 },
		"medkits": 3,
		"self_injectors": 1,
		"settings": {
			"fps_cap": 60,
			"render_scale": 0.85,
			"shadows": 1, # 0=Off, 1=Low, 2=Medium
			"show_fps": true,
			"master_volume": 0.7,
			"touch_sens": 1.0,
			"ads_sens": 0.65,
			"ads_hold": false,
			"peek_hold": false,
			"gyro_mode": "ads", # off | ads | always
			"gyro_hip_sens": 1.1,
			"gyro_ads_sens": 0.8,
			"gyro_invert_x": false,
			"gyro_invert_y": false,
			"gyro_swap_axes": false
		}
	}

func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		data = _default_save()
		save()
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		data = _default_save()
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		var def := _default_save()
		data = def
		for k in parsed.keys():
			if k == "settings" or k == "workshop" or k == "throwables":
				if typeof(parsed[k]) == TYPE_DICTIONARY:
					for sk in parsed[k].keys():
						data[k][sk] = parsed[k][sk]
			else:
				data[k] = parsed[k]
	else:
		data = _default_save()

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

func get_setting(key: String, default_val = null):
	if data.has("settings") and data["settings"].has(key):
		return data["settings"][key]
	return default_val

func set_setting(key: String, val) -> void:
	data["settings"][key] = val
	save()

func get_lock_box_slots() -> int:
	var lvl: int = int(data["workshop"].get("lock_box_level", 1))
	if lvl == 2:
		return 6
	if lvl >= 3:
		return 9
	return 4

func get_recovery_chance() -> float:
	var rank: int = int(data["workshop"].get("drone_rank", 0))
	var ch_id: String = str(data.get("selected_char", "scout"))
	var bonus: float = float(GameCatalog.CHARACTERS.get(ch_id, {}).get("recovery_bonus", 0.0))
	return minf(0.75, 0.30 + float(rank) * 0.10 + bonus)

func export_code() -> String:
	var json_str := JSON.stringify(data)
	return "DS4-" + Marshalls.utf8_to_base64(json_str)

func import_code(code: String) -> bool:
	var clean := code.strip_edges().trim_prefix("DS4-")
	if clean.is_empty():
		return false
	var raw := Marshalls.base64_to_utf8(clean)
	if raw.is_empty():
		return false
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("credits"):
		return false
	data = parsed
	save()
	return true
