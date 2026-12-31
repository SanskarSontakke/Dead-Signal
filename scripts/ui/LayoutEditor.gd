class_name LayoutEditor
extends Control

var safe_rect: Rect2
var preview_widgets: Dictionary = {}
var selected_id: String = "fire_right"
var _drag_id: String = ""
var _drag_finger: int = -1
var _drag_offset := Vector2.ZERO
var _inspector_collapsed := false

var inspector_panel: PanelContainer
var sel_label: Label
var size_slider: HSlider
var op_slider: HSlider
var global_slider: HSlider
var vis_check: CheckButton
var code_edit: LineEdit
var _backdrop_world: Node3D

func _ready() -> void:
	theme = TacticalTheme.theme
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_3d_backdrop()
	_build_ui()
	_refresh_all()

func _build_3d_backdrop() -> void:
	# Live sunlit 3D range behind editor so players can judge opacity over real daylight!
	_backdrop_world = Node3D.new()
	add_child(_backdrop_world)
	MapBuilder.build_world(_backdrop_world, "training", "day")
	var cam := Camera3D.new()
	cam.fov = 72.0
	_backdrop_world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.2, 22), Vector3(0, 1.5, -4), Vector3.UP)
	cam.make_current()

func _build_ui() -> void:
	safe_rect = HudLayoutManager.get_safe_rect(get_viewport_rect().size)

	# Build editable widgets using EXACT SAME BgmiIconButton visuals & apply_layout_to_control()!
	for id in HudLayoutManager.BASE_SIZES.keys():
		var w: Control
		if id == "minimap":
			w = MinimapControl.new()
		elif id == "vitals" or id == "weapon_strip":
			var p := Panel.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.05, 0.08, 0.12, 0.62)
			sb.border_color = Color(0.92, 0.96, 1.0, 0.65)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(6)
			p.add_theme_stylebox_override("panel", sb)
			var l := Label.new()
			l.text = str(HudLayoutManager.LABELS.get(id, id))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.set_anchors_preset(Control.PRESET_FULL_RECT)
			p.add_child(l)
			w = p
		else:
			var ic := BgmiIconButton.new()
			ic.icon_id = id
			if id == "scope_adjust":
				ic.sub_text = "6X"
			elif id == "quick_scope":
				ic.sub_text = "RD"
			w = ic
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(w)
		preview_widgets[id] = w

	# Top Toolbar (Plans, Presets, Global Opacity, Save, Exit)
	var pad_x := safe_rect.position.x
	var pad_y := safe_rect.position.y
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = pad_x
	top.offset_right = -pad_x
	top.offset_top = pad_y
	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 6)

	for i in range(3):
		var pb := Button.new()
		pb.text = "L%d" % (i + 1)
		pb.custom_minimum_size = Vector2(44, 34)
		if HudLayoutManager.active_plan == i:
			TacticalTheme.style_primary_button(pb)
		pb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			HudLayoutManager.switch_plan(i)
			_refresh_all()
			_sync_inspector()
		)
		thb.add_child(pb)

	for pr in ["2finger", "3finger", "4finger"]:
		var prb := Button.new()
		prb.text = "2F" if pr == "2finger" else ("3F" if pr == "3finger" else "4F")
		prb.custom_minimum_size = Vector2(44, 34)
		prb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			HudLayoutManager.apply_preset(pr)
			_refresh_all()
			_sync_inspector()
		)
		thb.add_child(prb)

	var gl_lbl := Label.new()
	gl_lbl.text = "HUD"
	thb.add_child(gl_lbl)
	global_slider = HSlider.new()
	global_slider.min_value = 0.20
	global_slider.max_value = 1.0
	global_slider.step = 0.05
	global_slider.custom_minimum_size = Vector2(96, 26)
	global_slider.value = HudLayoutManager.global_opacity
	global_slider.value_changed.connect(func(v: float) -> void:
		HudLayoutManager.global_opacity = v
		_refresh_all()
	)
	thb.add_child(global_slider)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)

	var reset_all := Button.new()
	reset_all.text = "RESET"
	reset_all.custom_minimum_size = Vector2(68, 34)
	reset_all.pressed.connect(func() -> void:
		HudLayoutManager.apply_preset(HudLayoutManager.preset_name)
		_refresh_all()
		_sync_inspector()
	)
	thb.add_child(reset_all)

	var save_b := Button.new()
	save_b.text = "SAVE"
	save_b.custom_minimum_size = Vector2(68, 34)
	TacticalTheme.style_primary_button(save_b)
	save_b.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		HudLayoutManager.save_layout()
		GameState.notify("HUD Layout Saved!")
		GameState.go_to("lobby")
	)
	thb.add_child(save_b)

	var exit_b := Button.new()
	exit_b.text = "EXIT"
	exit_b.custom_minimum_size = Vector2(60, 34)
	TacticalTheme.style_danger_button(exit_b)
	exit_b.pressed.connect(func() -> void: GameState.go_to("lobby"))
	thb.add_child(exit_b)

	top.add_child(thb)
	add_child(top)

	# Floating Collapsible Inspector Panel (Top-Center, clear of edge buttons)
	inspector_panel = PanelContainer.new()
	inspector_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	inspector_panel.offset_left = -250
	inspector_panel.offset_right = 250
	inspector_panel.offset_top = pad_y + 52
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)

	var ih := HBoxContainer.new()
	sel_label = Label.new()
	sel_label.text = "RIGHT FIRE"
	sel_label.add_theme_font_size_override("font_size", 14)
	sel_label.add_theme_color_override("font_color", TacticalTheme.COL_AMBER)
	sel_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ih.add_child(sel_label)

	vis_check = CheckButton.new()
	vis_check.text = "Show"
	vis_check.toggled.connect(func(on: bool) -> void:
		if HudLayoutManager.items.has(selected_id):
			HudLayoutManager.items[selected_id]["visible"] = on
			_refresh_all()
	)
	ih.add_child(vis_check)

	var rst_one := Button.new()
	rst_one.text = "RST"
	rst_one.custom_minimum_size = Vector2(46, 30)
	rst_one.pressed.connect(func() -> void:
		HudLayoutManager.reset_item(selected_id)
		_refresh_all()
		_sync_inspector()
	)
	ih.add_child(rst_one)

	var col_btn := Button.new()
	col_btn.text = "–"
	col_btn.custom_minimum_size = Vector2(36, 30)
	col_btn.pressed.connect(func() -> void:
		_inspector_collapsed = not _inspector_collapsed
		iv.get_child(1).visible = not _inspector_collapsed
		iv.get_child(2).visible = not _inspector_collapsed
		col_btn.text = "+" if _inspector_collapsed else "–"
	)
	ih.add_child(col_btn)
	iv.add_child(ih)

	var sliders_row := HBoxContainer.new()
	sliders_row.add_theme_constant_override("separation", 8)
	var sl_lbl := Label.new()
	sl_lbl.text = "Size"
	sliders_row.add_child(sl_lbl)
	size_slider = HSlider.new()
	size_slider.min_value = 0.5
	size_slider.max_value = 2.0
	size_slider.step = 0.05
	size_slider.custom_minimum_size = Vector2(118, 28)
	size_slider.value_changed.connect(func(v: float) -> void:
		if HudLayoutManager.items.has(selected_id):
			HudLayoutManager.items[selected_id]["scale"] = v
			_refresh_all()
	)
	sliders_row.add_child(size_slider)

	var op_lbl := Label.new()
	op_lbl.text = "Alpha"
	sliders_row.add_child(op_lbl)
	op_slider = HSlider.new()
	op_slider.min_value = 0.10
	op_slider.max_value = 1.0
	op_slider.step = 0.05
	op_slider.custom_minimum_size = Vector2(118, 28)
	op_slider.value_changed.connect(func(v: float) -> void:
		if HudLayoutManager.items.has(selected_id):
			HudLayoutManager.items[selected_id]["opacity"] = v
			_refresh_all()
	)
	sliders_row.add_child(op_slider)
	iv.add_child(sliders_row)

	# Micro-Nudge Arrows + Share Code row
	var nudge_row := HBoxContainer.new()
	nudge_row.add_theme_constant_override("separation", 4)
	for nd in [
		{ "t": "▲", "dx": 0.0, "dy": -2.0 },
		{ "t": "▼", "dx": 0.0, "dy": 2.0 },
		{ "t": "◄", "dx": -2.0, "dy": 0.0 },
		{ "t": "►", "dx": 2.0, "dy": 0.0 }
	]:
		var nb := Button.new()
		nb.text = nd["t"]
		nb.custom_minimum_size = Vector2(40, 32)
		nb.pressed.connect(func() -> void: _nudge(nd["dx"], nd["dy"]))
		nudge_row.add_child(nb)

	code_edit = LineEdit.new()
	code_edit.placeholder_text = "DSHUD-..."
	code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nudge_row.add_child(code_edit)

	var exp_b := Button.new()
	exp_b.text = "COPY"
	exp_b.custom_minimum_size = Vector2(56, 32)
	exp_b.pressed.connect(func() -> void:
		var c := HudLayoutManager.export_code()
		code_edit.text = c
		DisplayServer.clipboard_set(c)
		GameState.notify("Layout code copied")
	)
	nudge_row.add_child(exp_b)

	var imp_b := Button.new()
	imp_b.text = "IMP"
	imp_b.custom_minimum_size = Vector2(48, 32)
	imp_b.pressed.connect(func() -> void:
		if HudLayoutManager.import_code(code_edit.text):
			GameState.notify("Layout imported")
			_refresh_all()
			_sync_inspector()
		else:
			GameState.notify("Invalid code")
	)
	nudge_row.add_child(imp_b)
	iv.add_child(nudge_row)

	inspector_panel.add_child(iv)
	add_child(inspector_panel)
	_sync_inspector()

func _nudge(dx_px: float, dy_px: float) -> void:
	if not HudLayoutManager.items.has(selected_id):
		return
	var cfg: Dictionary = HudLayoutManager.items[selected_id]
	cfg["nx"] = clampf(float(cfg.get("nx", 0.5)) + dx_px / maxf(1.0, safe_rect.size.x), 0.03, 0.97)
	cfg["ny"] = clampf(float(cfg.get("ny", 0.5)) + dy_px / maxf(1.0, safe_rect.size.y), 0.04, 0.96)
	_refresh_all()

func _hit_test_widget(pos: Vector2) -> String:
	# Do not intercept taps inside the top toolbar or inspector panel
	if pos.y < safe_rect.position.y + 46.0:
		return ""
	if inspector_panel != null and inspector_panel.get_global_rect().has_point(pos):
		return ""
	var best_id := ""
	var best_d := 99999.0
	for id in preview_widgets.keys():
		var c: Control = preview_widgets[id]
		var center := c.position + c.size * 0.5
		var half := (c.size * c.scale) * 0.5
		var rect := Rect2(center - half, half * 2.0).grow(8.0)
		if rect.has_point(pos):
			var d := center.distance_to(pos)
			if d < best_d:
				best_d = d
				best_id = id
	return best_id

# Handles BOTH InputEventScreenTouch/Drag AND MouseButton/Motion reliably on Android!
func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			var hit := _hit_test_widget(ev.position)
			if hit != "":
				selected_id = hit
				_drag_id = hit
				_drag_finger = ev.index
				var c: Control = preview_widgets[hit]
				_drag_offset = (c.position + c.size * 0.5) - ev.position
				_sync_inspector()
				_refresh_all()
		elif ev.index == _drag_finger:
			_drag_id = ""
			_drag_finger = -1
	elif ev is InputEventScreenDrag and ev.index == _drag_finger and _drag_id != "":
		var norm := HudLayoutManager.screen_pos_to_normalized(ev.position + _drag_offset, safe_rect)
		HudLayoutManager.items[_drag_id]["nx"] = norm.x
		HudLayoutManager.items[_drag_id]["ny"] = norm.y
		_refresh_all()
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			var hit_m := _hit_test_widget(ev.position)
			if hit_m != "":
				selected_id = hit_m
				_drag_id = hit_m
				_drag_finger = -99
				var cm: Control = preview_widgets[hit_m]
				_drag_offset = (cm.position + cm.size * 0.5) - ev.position
				_sync_inspector()
				_refresh_all()
		elif _drag_finger == -99:
			_drag_id = ""
			_drag_finger = -1
	elif ev is InputEventMouseMotion and _drag_finger == -99 and _drag_id != "":
		var nm := HudLayoutManager.screen_pos_to_normalized(ev.position + _drag_offset, safe_rect)
		HudLayoutManager.items[_drag_id]["nx"] = nm.x
		HudLayoutManager.items[_drag_id]["ny"] = nm.y
		_refresh_all()

func _sync_inspector() -> void:
	if not HudLayoutManager.items.has(selected_id):
		return
	var cfg: Dictionary = HudLayoutManager.items[selected_id]
	sel_label.text = str(HudLayoutManager.LABELS.get(selected_id, selected_id)).to_upper()
	size_slider.set_value_no_signal(float(cfg.get("scale", 1.0)))
	op_slider.set_value_no_signal(float(cfg.get("opacity", 0.85)))
	global_slider.set_value_no_signal(HudLayoutManager.global_opacity)
	vis_check.set_pressed_no_signal(bool(cfg.get("visible", true)))

func _refresh_all() -> void:
	safe_rect = HudLayoutManager.get_safe_rect(get_viewport_rect().size)
	for id in preview_widgets.keys():
		var ctrl: Control = preview_widgets[id]
		HudLayoutManager.apply_layout_to_control(ctrl, id, safe_rect)
		if ctrl is BgmiIconButton:
			ctrl.set_state(id == selected_id, "", ctrl.sub_text, 0.0)
		if not bool(HudLayoutManager.items.get(id, {}).get("visible", true)):
			ctrl.visible = true
			ctrl.modulate.a = 0.22
