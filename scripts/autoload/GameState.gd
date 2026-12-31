extends Node

signal screen_changed(new_screen: String)
signal toast_requested(msg: String)

var screen: String = "lobby" # lobby | playing | result | layout_editor
var mode: String = "scavenge" # story | scavenge | training
var map_id: String = "outskirts" # outskirts | training | sector04
var time_of_day: String = "day" # day | dusk | night
var difficulty: String = "standard" # standard | hardcore
var perspective: String = "TPP" # TPP | FPP
var last_result: Dictionary = {}

# Live match telemetry read by MatchHUD
var hud: Dictionary = {
	"hp": 100.0,
	"max_hp": 100.0,
	"armor": 90.0,
	"max_armor": 90.0,
	"stamina": 100.0,
	"max_stamina": 100.0,
	"stance": "stand",
	"peek": 0.0,
	"is_ads": false,
	"flashlight_on": true,
	"noise_radius": 2.0,
	"surface": "CONCRETE",
	"weapon_id": "m416",
	"weapon_slot": 0,
	"optic_id": "red_dot",
	"zoom": 1.25,
	"fire_mode": "AUTO",
	"ammo": 30,
	"reserve": 180,
	"reloading": false,
	"reload_progress": 0.0,
	"kills": 0,
	"headshots": 0,
	"bag_count": 0,
	"bag_max": 10,
	"lock_count": 0,
	"lock_max": 4,
	"zone": "Outskirts",
	"time_left": 900.0,
	"alert": "clear",
	"skill_cd": 0.0,
	"skill_max_cd": 35.0,
	"throwable": "frag",
	"throwable_count": 2,
	"medkits": 3,
	"prompt": "",
	"low_ceiling": false,
	"extract_label": "",
	"extract_progress": 0.0,
	"holdout_active": false,
	"holdout_timer": 60.0,
	"player_pos": Vector3.ZERO,
	"player_yaw": 0.0,
	"blips": []
}

func _ready() -> void:
	Input.use_accumulated_input = false
	DisplayServer.screen_set_keep_on(true)
	apply_graphics_settings()

func apply_graphics_settings() -> void:
	var fps_cap: int = int(SettingsManager.get_val("fps_cap", 60))
	Engine.max_fps = 0 if fps_cap >= 90 else fps_cap
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = clampf(float(SettingsManager.get_val("render_scale", 0.85)), 0.60, 1.0)

func go_to(new_screen: String) -> void:
	screen = new_screen
	screen_changed.emit(new_screen)

func notify(msg: String) -> void:
	toast_requested.emit(msg)
