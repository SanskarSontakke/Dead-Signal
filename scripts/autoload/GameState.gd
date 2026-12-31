extends Node

signal screen_changed(new_screen: String)
signal toast_requested(msg: String)

var screen: String = "lobby" # lobby | playing | result | layout_editor
var mode: String = "scavenge" # story | scavenge | training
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
	"weapon_id": "carbine_tac",
	"ammo": 30,
	"reserve": 150,
	"reloading": false,
	"kills": 0,
	"headshots": 0,
	"bag_count": 0,
	"bag_max": 10,
	"lock_count": 0,
	"lock_max": 4,
	"zone": "Zone A",
	"time_left": 900.0,
	"alert": "clear",
	"skill_cd": 0.0,
	"throwable": "flare",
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
	# Priority 0: Zero-latency input & wake lock
	Input.use_accumulated_input = false
	DisplayServer.screen_set_keep_on(true)
	apply_graphics_settings()

func apply_graphics_settings() -> void:
	var fps_cap: int = int(SaveManager.get_setting("fps_cap", 60))
	Engine.max_fps = fps_cap
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = clampf(float(SaveManager.get_setting("render_scale", 0.85)), 0.60, 1.0)

func go_to(new_screen: String) -> void:
	screen = new_screen
	screen_changed.emit(new_screen)

func notify(msg: String) -> void:
	toast_requested.emit(msg)
