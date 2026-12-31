class_name LayoutEditor
extends Control

var safe_rect: Rect2
var preview_widgets: Dictionary = {}
var selected_id: String = "fire_right"
var dragging_id: String = ""
var size_slider: HSlider
var op_slider: HSlider
var global_slider: HSlider
var sel_label: Label
var vis_check: CheckButton
var code_edit: LineEdit

func _ready() -> void:
	theme = TacticalTheme.theme
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_all()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.07, 0.90)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	safe_rect = HudLayoutManager.get_safe_rect(get_viewport_rect().size)

	# Build editable widgets using EXACT SAME base sizes & apply_layout_to_control() as MatchHUD
	for id in HudLayoutManager.BASE_SIZES.keys():
		var p := Panel.new()
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.12, 0.17, 0.65)
		sb.border_color = TacticalTheme.COL_BORDER
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		p.add_theme_stylebox_override("panel", sb)

		var lbl := Label.new()
		lbl.text = str(HudLayoutManager.LABELS.get(id, id.to_upper()))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.add_theme_font_size_override("font_size", 10)
		p.add_child(lbl)

		p.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				if ev.pressed:
					selected_id = id
					dragging_id = id
					_sync_inspector()
				else:
					dragging_id = ""
			elif ev is InputEventScreenTouch:
				if ev.pressed:
					selected_id = id
					dragging_id = id
					_sync_inspector()
				else:
					dragging_id = ""
		)
		add_child(p)
		preview_widgets[id] = p

	# Compact top toolbar
	var pad_x := safe_rect.position.x
	var pad_y := safe_rect.position.y
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = pad_x
	top.offset_right = -pad_x
	top.offset_top = pad_y
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)

	var title := Label.new()
	title.text = "LAYOUT EDITOR (1:1)"
	title.add_theme_color_override("font_color", TacticalTheme.COL_AMBER)
	hb.add_child(title)

	for pr in ["2finger", "3finger", "4finger"]:
		var b := Button.new()
		b.text = pr.to_upper()
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			HudLayoutManager.apply_preset(pr)
			_refresh_all()
		)
		hb.add_child(b)

	var save_b := Button.new()
	save_b.text = "SAVE & EXIT"
	TacticalTheme.style_primary_button(save_b)
	save_b.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		HudLayoutManager.save_layout()
		GameState.notify("Layout saved")
		GameState.go_to("lobby")
	)
	hb.add_child(save_b)

	var close_b := Button.new()
	close_b.text = "BACK"
	close_b.pressed.connect(func() -> void: GameState.go_to("lobby"))
	hb.add_child(close_b)

	top.add_child(hb)
	add_child(top)

	# Bottom compact inspector bar
	var bot := PanelContainer.new()
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_left = pad_x
	bot.offset_right = -pad_x
	bot.offset_top = -(pad_y + 46)
	bot.offset_bottom = -pad_y
	var bb := HBoxContainer.new()
	bb.add_theme_constant_override("separation", 10)

	sel_label = Label.new()
	sel_label.text = "FIRE"
	sel_label.add_theme_color_override("font_color", TacticalTheme.COL_AMBER)
	bb.add_child(sel_label)

	bb.add_child(_lbl("Size"))
	size_slider = HSlider.new()
	size_slider.min_value = 0.6
	size_slider.max_value = 1.6
	size_slider.step = 0.05
	size_slider.custom_minimum_size = Vector2(90, 20)
	size_slider.value_changed.connect(func(v: float) -> void:
		if HudLayoutManager.items.has(selected_id):
			HudLayoutManager.items[selected_id]["scale"] = v
			_refresh_all()
	)
	bb.add_child(size_slider)

	bb.add_child(_lbl("Op"))
	op_slider = HSlider.new()
	op_slider.min_value = 0.15
	op_slider.max_value = 1.0
	op_slider.step = 0.05
	op_slider.custom_minimum_size = Vector2(90, 20)
	op_slider.value_changed.connect(func(v: float) -> void:
		if HudLayoutManager.items.has(selected_id):
			HudLayoutManager.items[selected_id]["opacity"] = v
			_refresh_all()
	)
	bb.add_child(op_slider)

	bb.add_child(_lbl("Global"))
	global_slider = HSlider.new()
	global_slider.min_value = 0.20
	global_slider.max_value = 1.0
	global_slider.step = 0.05
	global_slider.custom_minimum_size = Vector2(90, 20)
	global_slider.value_changed.connect(func(v: float) -> void:
		HudLayoutManager.global_opacity = v
		_refresh_all()
	)
	bb.add_child(global_slider)

	vis_check = CheckButton.new()
	vis_check.text = "Vis"
	vis_check.toggled.connect(func(on: bool) -> void:
		if HudLayoutManager.items.has(selected_id):
			HudLayoutManager.items[selected_id]["visible"] = on
			_refresh_all()
	)
	bb.add_child(vis_check)

	code_edit = LineEdit.new()
	code_edit.placeholder_text = "DSHUD-..."
	code_edit.custom_minimum_size = Vector2(96, 26)
	bb.add_child(code_edit)

	var exp_b := Button.new()
	exp_b.text = "EXP"
	exp_b.pressed.connect(func() -> void:
		var c := HudLayoutManager.export_code()
		code_edit.text = c
		DisplayServer.clipboard_set(c)
		GameState.notify("Layout code copied")
	)
	bb.add_child(exp_b)

	var imp_b := Button.new()
	imp_b.text = "IMP"
	imp_b.pressed.connect(func() -> void:
		if HudLayoutManager.import_code(code_edit.text):
			GameState.notify("Layout imported")
			_refresh_all()
		else:
			GameState.notify("Invalid layout code")
	)
	bb.add_child(imp_b)

	bot.add_child(bb)
	add_child(bot)
	_sync_inspector()

func _lbl(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 10)
	return l

func _input(ev: InputEvent) -> void:
	if dragging_id == "":
		return
	var pos := Vector2.ZERO
	var moved := false
	if ev is InputEventMouseMotion:
		pos = ev.position
		moved = true
	elif ev is InputEventScreenDrag:
		pos = ev.position
		moved = true
	if moved and HudLayoutManager.items.has(dragging_id):
		var norm := HudLayoutManager.screen_pos_to_normalized(pos, safe_rect)
		HudLayoutManager.items[dragging_id]["nx"] = norm.x
		HudLayoutManager.items[dragging_id]["ny"] = norm.y
		_refresh_all()

func _sync_inspector() -> void:
	if not HudLayoutManager.items.has(selected_id):
		return
	var cfg: Dictionary = HudLayoutManager.items[selected_id]
	sel_label.text = str(HudLayoutManager.LABELS.get(selected_id, selected_id)).to_upper()
	size_slider.set_value_no_signal(float(cfg.get("scale", 1.0)))
	op_slider.set_value_no_signal(float(cfg.get("opacity", 0.7)))
	global_slider.set_value_no_signal(HudLayoutManager.global_opacity)
	vis_check.set_pressed_no_signal(bool(cfg.get("visible", true)))

func _refresh_all() -> void:
	safe_rect = HudLayoutManager.get_safe_rect(get_viewport_rect().size)
	for id in preview_widgets.keys():
		var ctrl: Control = preview_widgets[id]
		HudLayoutManager.apply_layout_to_control(ctrl, id, safe_rect)
		var sb: StyleBoxFlat = ctrl.get_theme_stylebox("panel").duplicate()
		sb.border_color = TacticalTheme.COL_AMBER if id == selected_id else TacticalTheme.COL_BORDER
		ctrl.add_theme_stylebox_override("panel", sb)
		# Keep invisible items semi-visible in editor so they can be re-selected
		if not bool(HudLayoutManager.items.get(id, {}).get("visible", true)):
			ctrl.visible = true
			ctrl.modulate.a = 0.25
