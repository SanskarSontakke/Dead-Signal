extends Node

var _active_scene: Node = null
var _ui_layer: CanvasLayer
var _fps_label: Label
var _toast_label: Label
var _toast_timer := 0.0

func _ready() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 50
	add_child(_ui_layer)

	var root := Control.new()
	root.theme = TacticalTheme.theme
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(root)

	# Micro FPS + Frame Time overlay (inside safe area)
	var sr := HudLayoutManager.get_safe_rect(get_viewport().get_visible_rect().size)
	_fps_label = Label.new()
	_fps_label.position = Vector2(sr.position.x, sr.position.y + 58)
	_fps_label.add_theme_font_size_override("font_size", 10)
	_fps_label.add_theme_color_override("font_color", Color(0.56, 0.64, 0.72, 0.85))
	root.add_child(_fps_label)

	# Toast banner
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.position = Vector2(-140, 12)
	_toast_label.custom_minimum_size = Vector2(280, 26)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.05, 0.08, 0.11, 0.92)
	tsb.border_color = TacticalTheme.COL_AMBER
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(4)
	_toast_label.add_theme_stylebox_override("normal", tsb)
	_toast_label.visible = false
	root.add_child(_toast_label)

	GameState.screen_changed.connect(_switch_screen)
	GameState.toast_requested.connect(_show_toast)
	_switch_screen("lobby")

func _switch_screen(target: String) -> void:
	if is_instance_valid(_active_scene):
		_active_scene.queue_free()
		_active_scene = null
	PoolManager.clear_world()

	match target:
		"lobby":
			var lv := LobbyView.new()
			add_child(lv)
			_active_scene = lv
		"playing":
			var holder := Node.new()
			add_child(holder)
			var mw := MatchWorld.new()
			holder.add_child(mw)
			mw.start_match(GameState.mode)
			var cl := CanvasLayer.new()
			holder.add_child(cl)
			var hud := MatchHUD.new()
			cl.add_child(hud)
			hud.setup(mw)
			_active_scene = holder
		"layout_editor":
			var cl := CanvasLayer.new()
			var le := LayoutEditor.new()
			cl.add_child(le)
			add_child(cl)
			_active_scene = cl
		"result":
			var cl := CanvasLayer.new()
			cl.add_child(_build_result_screen())
			add_child(cl)
			_active_scene = cl

func _build_result_screen() -> Control:
	var r := GameState.last_result
	var root := Control.new()
	root.theme = TacticalTheme.theme
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.07, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(440, 220)
	p.offset_left = -220
	p.offset_top = -110
	p.offset_right = 220
	p.offset_bottom = 110
	root.add_child(p)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)

	var hdr := Label.new()
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	var ex := bool(r.get("extracted", false))
	hdr.text = "EXTRACTION CONFIRMED" if ex else "SIGNAL LOST — KIA"
	hdr.add_theme_color_override("font_color", TacticalTheme.COL_EMERALD if ex else TacticalTheme.COL_DANGER)
	vb.add_child(hdr)

	var stats := Label.new()
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.text = "Time: %ds | Kills: %d (%d CRIT) | +%d CR | +%d Cores" % [
		int(r.get("duration", 0)), int(r.get("kills", 0)), int(r.get("headshots", 0)),
		int(r.get("credits", 0)), int(r.get("cores", 0))
	]
	vb.add_child(stats)

	var ret := Button.new()
	ret.text = "RETURN TO LOBBY"
	TacticalTheme.style_primary_button(ret)
	ret.pressed.connect(func() -> void: GameState.go_to("lobby"))
	vb.add_child(ret)
	return root

func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_label.visible = true
	_toast_timer = 2.6

func _process(delta: float) -> void:
	if _fps_label.visible:
		var fps := Engine.get_frames_per_second()
		var ms := 1000.0 / maxf(1.0, float(fps))
		_fps_label.text = "%d FPS · %.1f ms" % [fps, ms]
	_fps_label.visible = bool(SaveManager.get_setting("show_fps", true))

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false
