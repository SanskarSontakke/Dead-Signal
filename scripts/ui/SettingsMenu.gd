class_name SettingsMenu
extends Control

signal closed

var active_tab: String = "controls"
var _body: VBoxContainer
var _gyro_dot: ColorRect
var _gyro_lbl: Label
var _tab_btns: Dictionary = {}

func _ready() -> void:
	theme = TacticalTheme.theme
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_shell()
	_render_tab()

func _build_shell() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.80)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var sr := HudLayoutManager.get_safe_rect(get_viewport_rect().size)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = sr.position.x + 28.0
	panel.offset_right = -(sr.position.x + 28.0)
	panel.offset_top = sr.position.y + 8.0
	panel.offset_bottom = -(sr.position.y + 8.0)
	add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	panel.add_child(root_v)

	# Header + 4 BGMI tabs
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	for tid in ["controls", "advanced", "sensitivity", "graphics"]:
		var b := Button.new()
		b.text = "CONTROLS" if tid == "controls" else ("ADVANCED & GYRO" if tid == "advanced" else ("SENSITIVITY" if tid == "sensitivity" else "GRAPHICS & AUDIO"))
		b.custom_minimum_size = Vector2(148, 38)
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			active_tab = tid
			_render_tab()
		)
		head.add_child(b)
		_tab_btns[tid] = b

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)

	var close_b := Button.new()
	close_b.text = "CLOSE"
	close_b.custom_minimum_size = Vector2(88, 38)
	TacticalTheme.style_danger_button(close_b)
	close_b.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		closed.emit()
		queue_free()
	)
	head.add_child(close_b)
	root_v.add_child(head)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(scroll)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)

func _render_tab() -> void:
	for k in _tab_btns.keys():
		var b: Button = _tab_btns[k]
		if k == active_tab:
			TacticalTheme.style_primary_button(b)
		else:
			b.remove_theme_stylebox_override("normal")
			b.remove_theme_color_override("font_color")

	for c in _body.get_children():
		c.queue_free()
	_gyro_dot = null
	_gyro_lbl = null

	match active_tab:
		"controls": _build_controls()
		"advanced": _build_advanced()
		"sensitivity": _build_sensitivity()
		"graphics": _build_graphics()

func _sec(title: String) -> void:
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", TacticalTheme.COL_AMBER)
	_body.add_child(l)

func _seg_row(label: String, key: String, opts: Array) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(260, 0)
	lbl.add_theme_font_size_override("font_size", 13)
	hb.add_child(lbl)

	var cur = SettingsManager.get_val(key, opts[0]["val"])
	for o in opts:
		var b := Button.new()
		b.text = o["lbl"]
		b.custom_minimum_size = Vector2(96, 36)
		if cur == o["val"]:
			TacticalTheme.style_primary_button(b)
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			SettingsManager.set_val(key, o["val"])
			_render_tab()
		)
		hb.add_child(b)
	_body.add_child(hb)

func _slider_row(label: String, mn: float, mx: float, st: float, val: float, suffix: String, cb: Callable) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(240, 0)
	lbl.add_theme_font_size_override("font_size", 13)
	hb.add_child(lbl)

	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = st
	sl.value = val
	sl.custom_minimum_size = Vector2(240, 28)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vl := Label.new()
	vl.text = "%.0f%s" % [val, suffix] if st >= 1.0 else "%.2f%s" % [val, suffix]
	vl.custom_minimum_size = Vector2(64, 0)
	vl.add_theme_color_override("font_color", TacticalTheme.COL_CYAN)
	sl.value_changed.connect(func(v: float) -> void:
		vl.text = "%.0f%s" % [v, suffix] if st >= 1.0 else "%.2f%s" % [v, suffix]
		cb.call(v)
	)
	hb.add_child(sl)
	hb.add_child(vl)
	_body.add_child(hb)

func _build_controls() -> void:
	_sec("FIRE SETTINGS")
	_seg_row("Left Fire Button", "left_fire_mode", [
		{ "val": "always", "lbl": "ALWAYS ON" }, { "val": "scope_on", "lbl": "SCOPE ON" }, { "val": "close", "lbl": "CLOSE" }
	])
	_seg_row("Bolt-Action Sniper Fire", "bolt_fire_mode", [
		{ "val": "tap", "lbl": "TAP" }, { "val": "release", "lbl": "RELEASE" }
	])
	_seg_row("Shotgun Fire Mode", "shotgun_fire_mode", [
		{ "val": "tap", "lbl": "TAP" }, { "val": "release", "lbl": "RELEASE" }
	])
	_seg_row("Right Fire Camera Rotation", "right_fire_rotate", [
		{ "val": true, "lbl": "ENABLE" }, { "val": false, "lbl": "DISABLE" }
	])

	_sec("SCOPE SETTINGS")
	_seg_row("Scope Mode", "scope_mode", [
		{ "val": "tap", "lbl": "TAP" }, { "val": "hold", "lbl": "HOLD" }, { "val": "mixed", "lbl": "MIXED" }
	])
	_seg_row("Camera Rotation while ADS", "ads_camera_rotate", [
		{ "val": true, "lbl": "ENABLE" }, { "val": false, "lbl": "DISABLE" }
	])
	_seg_row("Quick Scope Switch", "quick_scope_switch", [
		{ "val": true, "lbl": "ENABLE" }, { "val": false, "lbl": "DISABLE" }
	])
	_seg_row("Focal Length Adjust", "focal_adjust_mode", [
		{ "val": "tap", "lbl": "TAP" }, { "val": "hold", "lbl": "HOLD" }
	])

	_sec("PEEK & COMBAT")
	_seg_row("Peek", "peek_enabled", [
		{ "val": true, "lbl": "ENABLE" }, { "val": false, "lbl": "DISABLE" }
	])
	_seg_row("Peek Mode", "peek_mode", [
		{ "val": "tap", "lbl": "TAP" }, { "val": "hold", "lbl": "HOLD" }, { "val": "mixed", "lbl": "MIXED" }
	])
	_seg_row("Peek & Open Scope", "peek_open_scope", [
		{ "val": true, "lbl": "ENABLE" }, { "val": false, "lbl": "DISABLE" }
	])
	_seg_row("Aim Assist", "aim_assist", [
		{ "val": true, "lbl": "ENABLE" }, { "val": false, "lbl": "DISABLE" }
	])
	_seg_row("Joystick Mode", "joystick_mode", [
		{ "val": "floating", "lbl": "FLOATING" }, { "val": "fixed", "lbl": "FIXED" }
	])
	_slider_row("Sprint Lock Sensitivity", 30.0, 100.0, 5.0, float(SettingsManager.get_val("sprint_lock_sens", 85.0)), "%", func(v: float) -> void:
		SettingsManager.set_val("sprint_lock_sens", v)
	)

func _build_advanced() -> void:
	_sec("CAMERA & FOV")
	_slider_row("TPP Camera FOV", 75.0, 95.0, 1.0, float(SettingsManager.get_val("tpp_fov", 80.0)), "°", func(v: float) -> void:
		SettingsManager.set_val("tpp_fov", v)
	)
	_slider_row("FPP Camera FOV", 80.0, 105.0, 1.0, float(SettingsManager.get_val("fpp_fov", 90.0)), "°", func(v: float) -> void:
		SettingsManager.set_val("fpp_fov", v)
	)
	_seg_row("FPP Swap Button", "fpp_swap_button", [
		{ "val": true, "lbl": "ENABLE" }, { "val": false, "lbl": "DISABLE" }
	])

	_sec("NATIVE GYROSCOPE (FIXED ORIENTATION SIGN)")
	_seg_row("Gyroscope Mode", "gyro_mode", [
		{ "val": "off", "lbl": "OFF" }, { "val": "ads", "lbl": "SCOPE ON" }, { "val": "always", "lbl": "ALWAYS ON" }
	])
	_seg_row("Orientation Lock", "gyro_orientation_lock", [
		{ "val": "auto", "lbl": "AUTO OS" }, { "val": "normal", "lbl": "NORMAL" }, { "val": "reverse", "lbl": "REVERSE" }
	])
	_seg_row("Invert Gyro X", "gyro_invert_x", [
		{ "val": true, "lbl": "ON" }, { "val": false, "lbl": "OFF" }
	])
	_seg_row("Invert Gyro Y", "gyro_invert_y", [
		{ "val": true, "lbl": "ON" }, { "val": false, "lbl": "OFF" }
	])
	_seg_row("Swap Pitch/Yaw Axes", "gyro_swap_axes", [
		{ "val": true, "lbl": "ON" }, { "val": false, "lbl": "OFF" }
	])

	# Live sensor telemetry box + dot preview
	var box := PanelContainer.new()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(96, 64)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.07, 1.0)
	bg.size = Vector2(96, 64)
	pad.add_child(bg)
	_gyro_dot = ColorRect.new()
	_gyro_dot.size = Vector2(10, 10)
	_gyro_dot.color = TacticalTheme.COL_CYAN
	_gyro_dot.position = Vector2(43, 27)
	pad.add_child(_gyro_dot)
	hb.add_child(pad)
	_gyro_lbl = Label.new()
	_gyro_lbl.text = "Gyro X:0.00 Y:0.00 Z:0.00 | Sign:+1"
	_gyro_lbl.add_theme_color_override("font_color", TacticalTheme.COL_CYAN)
	hb.add_child(_gyro_lbl)
	box.add_child(hb)
	_body.add_child(box)

	_sec("RETICLE & FEEDBACK")
	_seg_row("Crosshair & Optic Color", "reticle_color", [
		{ "val": "White", "lbl": "WHITE" }, { "val": "Red", "lbl": "RED" },
		{ "val": "Green", "lbl": "GREEN" }, { "val": "Cyan", "lbl": "CYAN" }, { "val": "Yellow", "lbl": "YELLOW" }
	])
	_seg_row("Hit Effects & Damage", "hit_effects", [
		{ "val": true, "lbl": "ENABLE" }, { "val": false, "lbl": "DISABLE" }
	])

func _build_sensitivity() -> void:
	_sec("SENSITIVITY PRESETS & SHARE CODE")
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	for pr in ["low", "medium", "high"]:
		var b := Button.new()
		b.text = pr.to_upper()
		b.custom_minimum_size = Vector2(92, 36)
		if str(SettingsManager.get_val("sens_preset", "medium")) == pr:
			TacticalTheme.style_primary_button(b)
		b.pressed.connect(func() -> void:
			SettingsManager.apply_sens_preset(pr)
			_render_tab()
		)
		prow.add_child(b)
	var ce := LineEdit.new()
	ce.placeholder_text = "DSSENS-..."
	ce.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prow.add_child(ce)
	var exp_b := Button.new()
	exp_b.text = "EXPORT"
	exp_b.pressed.connect(func() -> void:
		var c := SettingsManager.export_sens_code()
		ce.text = c
		DisplayServer.clipboard_set(c)
		GameState.notify("Sensitivity code copied")
	)
	prow.add_child(exp_b)
	var imp_b := Button.new()
	imp_b.text = "IMPORT"
	imp_b.pressed.connect(func() -> void:
		if SettingsManager.import_sens_code(ce.text):
			GameState.notify("Sensitivity imported")
			_render_tab()
		else:
			GameState.notify("Invalid sensitivity code")
	)
	prow.add_child(imp_b)
	_body.add_child(prow)

	for grp in [
		{ "id": "cam", "title": "1. CAMERA SENSITIVITY (SWIPE LOOK)" },
		{ "id": "ads", "title": "2. ADS SENSITIVITY (SWIPE WHILE FIRING)" },
		{ "id": "gyro", "title": "3. GYROSCOPE SENSITIVITY (CAMERA)" },
		{ "id": "ads_gyro", "title": "4. ADS GYROSCOPE SENSITIVITY (RECOIL CONTROL)" }
	]:
		_sec(grp["title"])
		for tk in SettingsManager.SENS_TIERS:
			var cur := SettingsManager.get_sens(grp["id"], tk)
			_slider_row(SettingsManager.SENS_LABELS[tk], 1.0, 400.0, 1.0, cur, "%", func(v: float) -> void:
				SettingsManager.set_sens(grp["id"], tk, v)
			)

func _build_graphics() -> void:
	_sec("GRAPHICS & PERFORMANCE")
	_seg_row("Frame Rate", "fps_cap", [
		{ "val": 30, "lbl": "30" }, { "val": 45, "lbl": "45" }, { "val": 60, "lbl": "60" }, { "val": 90, "lbl": "90 FPS" }
	])
	_seg_row("Resolution Scale", "render_scale", [
		{ "val": 0.65, "lbl": "0.65x" }, { "val": 0.80, "lbl": "0.80x" }, { "val": 0.90, "lbl": "0.90x" }, { "val": 1.00, "lbl": "1.00x" }
	])
	_seg_row("Shadows", "shadows", [
		{ "val": 0, "lbl": "OFF" }, { "val": 1, "lbl": "LOW" }, { "val": 2, "lbl": "MEDIUM" }
	])
	_seg_row("Color Style", "color_style", [
		{ "val": "classic", "lbl": "CLASSIC" }, { "val": "colorful", "lbl": "COLORFUL" }, { "val": "realistic", "lbl": "REALISTIC" }
	])
	_seg_row("Show FPS Counter", "show_fps", [
		{ "val": true, "lbl": "ENABLE" }, { "val": false, "lbl": "DISABLE" }
	])
	GameState.apply_graphics_settings()

	_sec("AUDIO")
	_slider_row("Master Volume", 0.0, 1.0, 0.05, float(SettingsManager.get_val("master_volume", 0.75)), "", func(v: float) -> void:
		AudioManager.set_volume(v)
	)
	_slider_row("Gunfire SFX", 0.0, 1.0, 0.05, float(SettingsManager.get_val("gunfire_volume", 0.90)), "", func(v: float) -> void:
		SettingsManager.set_val("gunfire_volume", v)
	)
	_slider_row("Footsteps / Env", 0.0, 1.0, 0.05, float(SettingsManager.get_val("env_volume", 0.65)), "", func(v: float) -> void:
		SettingsManager.set_val("env_volume", v)
	)
	_slider_row("UI Audio", 0.0, 1.0, 0.05, float(SettingsManager.get_val("ui_volume", 0.70)), "", func(v: float) -> void:
		SettingsManager.set_val("ui_volume", v)
	)

func _process(_delta: float) -> void:
	if _gyro_dot != null and _gyro_lbl != null:
		var g := GyroController.raw_gyro
		_gyro_dot.position = Vector2(
			clampf(43.0 + g.y * GyroController.orientation_sign * 9.0, 4.0, 82.0),
			clampf(27.0 + g.x * GyroController.orientation_sign * 9.0, 4.0, 50.0)
		)
		_gyro_lbl.text = "Gyro X:%.2f Y:%.2f Z:%.2f | Sign:%+d" % [g.x, g.y, g.z, int(GyroController.orientation_sign)]
