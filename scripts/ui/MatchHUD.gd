class_name MatchHUD
extends Control

var world: MatchWorld
var safe_rect: Rect2

var widgets: Dictionary = {} # id -> Control
var status_label: Label
var noise_label: Label
var ammo_label: Label
var weapon_label: Label
var hp_bar: ProgressBar
var armor_bar: ProgressBar
var stamina_bar: ProgressBar
var ceiling_label: Label
var hit_rect: Control
var _hit_timer := 0.0
var _hit_color := Color.WHITE

# Floating joystick visual
var joy_base: Panel
var joy_knob: Panel
var _joy_finger := -1
var _joy_origin := Vector2.ZERO
var _look_finger := -1
var _fire_r_finger := -1
var _fire_l_finger := -1
var _active_buttons: Dictionary = {} # finger_id -> widget_id
var _ui_accum := 0.0

func setup(match_world: MatchWorld) -> void:
	world = match_world
	world.hit_marker_callback = _on_hit_marker
	theme = TacticalTheme.theme
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_refresh_layout()

func _make_badge(id: String, text: String, bg: Color, border: Color, is_round: bool = true) -> Panel:
	var p := Panel.new()
	p.name = id
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sz: Vector2 = HudLayoutManager.BASE_SIZES.get(id, Vector2(46, 46))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(int(sz.y * 0.5) if is_round else 8)
	p.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", TacticalTheme.COL_TEXT)
	p.add_child(lbl)

	add_child(p)
	widgets[id] = p
	return p

func _build_hud() -> void:
	# Crosshair
	var ch := Control.new()
	ch.set_anchors_preset(Control.PRESET_CENTER)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for rect in [
		Rect2(-1, -10, 2, 6), Rect2(-1, 4, 2, 6),
		Rect2(-10, -1, 6, 2), Rect2(4, -1, 6, 2)
	]:
		var cr := ColorRect.new()
		cr.position = rect.position
		cr.size = rect.size
		cr.color = Color(0.96, 0.98, 1.0, 0.9)
		ch.add_child(cr)
	var dot := ColorRect.new()
	dot.position = Vector2(-1.5, -1.5)
	dot.size = Vector2(3, 3)
	dot.color = TacticalTheme.COL_AMBER
	ch.add_child(dot)
	add_child(ch)

	hit_rect = Control.new()
	hit_rect.set_anchors_preset(Control.PRESET_CENTER)
	hit_rect.visible = false
	for off in [Vector2(-7, -7), Vector2(4, -7), Vector2(-7, 4), Vector2(4, 4)]:
		var hcr := ColorRect.new()
		hcr.position = off
		hcr.size = Vector2(3, 3)
		hcr.color = TacticalTheme.COL_AMBER
		hit_rect.add_child(hcr)
	add_child(hit_rect)

	var safe := HudLayoutManager.get_safe_rect(get_viewport().get_visible_rect().size)
	# Top-left slim status pill
	var top_pill := PanelContainer.new()
	top_pill.position = Vector2(safe.position.x, safe.position.y)
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.03, 0.05, 0.07, 0.45)
	p_sb.border_color = Color(1, 1, 1, 0.14)
	p_sb.set_border_width_all(1)
	p_sb.set_corner_radius_all(10)
	p_sb.content_margin_left = 10
	p_sb.content_margin_right = 10
	p_sb.content_margin_top = 3
	p_sb.content_margin_bottom = 3
	top_pill.add_theme_stylebox_override("panel", p_sb)
	status_label = Label.new()
	status_label.text = "Zone A | 15:00 | K:0 | B:0/10 | CLR"
	status_label.add_theme_font_size_override("font_size", 10)
	top_pill.add_child(status_label)
	add_child(top_pill)

	ceiling_label = Label.new()
	ceiling_label.text = "LOW CEILING"
	ceiling_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ceiling_label.position = Vector2(-42, safe.position.y + 26)
	ceiling_label.add_theme_font_size_override("font_size", 11)
	ceiling_label.add_theme_color_override("font_color", TacticalTheme.COL_AMBER)
	ceiling_label.visible = false
	add_child(ceiling_label)

	# Top-left compact Exit button
	var exit_btn := Button.new()
	exit_btn.text = "EXIT"
	exit_btn.position = Vector2(safe.position.x, safe.position.y + 28)
	exit_btn.custom_minimum_size = Vector2(54, 28)
	exit_btn.add_theme_font_size_override("font_size", 10)
	exit_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if world != null:
			world.finish_raid(true, "training" if GameState.mode == "training" else "early")
	)
	add_child(exit_btn)

	# Minimap widget (managed by HudLayoutManager)
	var mm := MinimapControl.new()
	noise_label = Label.new()
	noise_label.text = "2.0m"
	noise_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	noise_label.add_theme_font_size_override("font_size", 8)
	noise_label.position = Vector2(0, 76)
	noise_label.size = Vector2(92, 14)
	mm.add_child(noise_label)
	add_child(mm)
	widgets["minimap"] = mm

	# Vitals cluster (managed by HudLayoutManager)
	var vit := PanelContainer.new()
	vit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vit.add_theme_stylebox_override("panel", p_sb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	hp_bar = ProgressBar.new()
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(168, 6)
	armor_bar = ProgressBar.new()
	armor_bar.show_percentage = false
	armor_bar.custom_minimum_size = Vector2(168, 4)
	var arm_fill := StyleBoxFlat.new()
	arm_fill.bg_color = TacticalTheme.COL_CYAN
	armor_bar.add_theme_stylebox_override("fill", arm_fill)
	stamina_bar = ProgressBar.new()
	stamina_bar.show_percentage = false
	stamina_bar.custom_minimum_size = Vector2(168, 3)
	var st_fill := StyleBoxFlat.new()
	st_fill.bg_color = TacticalTheme.COL_AMBER
	stamina_bar.add_theme_stylebox_override("fill", st_fill)
	vb.add_child(hp_bar)
	vb.add_child(armor_bar)
	vb.add_child(stamina_bar)
	vit.add_child(vb)
	add_child(vit)
	widgets["vitals"] = vit

	# Weapon & Ammo strip (borderless, managed by HudLayoutManager)
	var ws := VBoxContainer.new()
	ws.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ws.alignment = BoxContainer.ALIGNMENT_END
	weapon_label = Label.new()
	weapon_label.text = "TAC-556"
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weapon_label.add_theme_font_size_override("font_size", 10)
	weapon_label.add_theme_color_override("font_color", TacticalTheme.COL_AMBER)
	ammo_label = Label.new()
	ammo_label.text = "30 / 150"
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_label.add_theme_font_size_override("font_size", 16)
	ws.add_child(weapon_label)
	ws.add_child(ammo_label)
	add_child(ws)
	widgets["weapon_strip"] = ws

	# Action badges — ALL driven by HudLayoutManager.apply_layout_to_control() & _input()
	var dark_bg := Color(0.05, 0.08, 0.11, 0.42)
	var bdr := Color(1, 1, 1, 0.25)
	_make_badge("joystick", "MOVE", Color(0.05, 0.08, 0.11, 0.22), Color(1, 1, 1, 0.18), true)
	_make_badge("fire_right", "FIRE", Color(0.94, 0.27, 0.27, 0.34), Color(0.98, 0.55, 0.55, 0.85), true)
	_make_badge("fire_left", "FIRE", Color(0.94, 0.27, 0.27, 0.34), Color(0.98, 0.55, 0.55, 0.85), true)
	_make_badge("ads", "ADS", dark_bg, bdr, true)
	_make_badge("peek_left", "PK L", dark_bg, bdr, true)
	_make_badge("peek_right", "PK R", dark_bg, bdr, true)
	_make_badge("jump", "JMP", dark_bg, bdr, true)
	_make_badge("crouch", "CRH", dark_bg, bdr, true)
	_make_badge("prone", "PRN", dark_bg, bdr, true)
	_make_badge("reload", "RLD", dark_bg, bdr, true)
	_make_badge("skill", "SKL", dark_bg, Color(0.13, 0.83, 0.93, 0.65), true)
	_make_badge("throwable", "THR", dark_bg, Color(0.96, 0.65, 0.14, 0.65), true)
	_make_badge("bag", "MED", dark_bg, Color(0.06, 0.73, 0.51, 0.65), true)
	_make_badge("interact", "USE", Color(0.96, 0.65, 0.14, 0.45), TacticalTheme.COL_AMBER, false)
	_make_badge("fpp_tpp", "TPP", dark_bg, bdr, true)
	_make_badge("flashlight", "LMP", dark_bg, Color(0.13, 0.83, 0.93, 0.65), true)

	# Floating joystick overlay
	joy_base = Panel.new()
	joy_base.size = Vector2(96, 96)
	joy_base.visible = false
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var jbsb := StyleBoxFlat.new()
	jbsb.bg_color = Color(0.04, 0.07, 0.10, 0.30)
	jbsb.border_color = Color(1, 1, 1, 0.30)
	jbsb.set_border_width_all(1)
	jbsb.set_corner_radius_all(48)
	joy_base.add_theme_stylebox_override("panel", jbsb)
	joy_knob = Panel.new()
	joy_knob.size = Vector2(38, 38)
	joy_knob.position = Vector2(29, 29)
	var jksb := StyleBoxFlat.new()
	jksb.bg_color = Color(0.96, 0.65, 0.14, 0.72)
	jksb.set_corner_radius_all(19)
	joy_knob.add_theme_stylebox_override("panel", jksb)
	joy_base.add_child(joy_knob)
	add_child(joy_base)

func _refresh_layout() -> void:
	safe_rect = HudLayoutManager.get_safe_rect(get_viewport_rect().size)
	for id in widgets.keys():
		HudLayoutManager.apply_layout_to_control(widgets[id], id, safe_rect)

func _hit_widget(pos: Vector2) -> String:
	var order := [
		"fire_right", "fire_left", "ads", "jump", "crouch", "prone",
		"reload", "peek_left", "peek_right", "skill", "throwable",
		"bag", "interact", "fpp_tpp", "flashlight"
	]
	for id in order:
		if not widgets.has(id):
			continue
		var c: Control = widgets[id]
		if not c.visible:
			continue
		var rect := Rect2(c.global_position, c.size * c.scale).grow(6.0)
		if rect.has_point(pos):
			return id
	return ""

# Zero-latency multi-touch input handling directly on InputEventScreenTouch / Drag
func _input(event: InputEvent) -> void:
	if world == null or world.player == null:
		return
	var p := world.player

	if event is InputEventScreenTouch:
		var idx: int = event.index
		var pos: Vector2 = event.position
		if event.pressed:
			var hit := _hit_widget(pos)
			if hit != "":
				_active_buttons[idx] = hit
				_trigger_action_down(hit, idx)
			elif pos.x < get_viewport_rect().size.x * 0.44 and _joy_finger == -1:
				_joy_finger = idx
				_joy_origin = pos
				joy_base.position = pos - joy_base.size * 0.5
				joy_knob.position = Vector2(29, 29)
				joy_base.visible = true
			elif _look_finger == -1:
				_look_finger = idx
		else:
			if _active_buttons.has(idx):
				var rel_id: String = _active_buttons[idx]
				_active_buttons.erase(idx)
				_trigger_action_up(rel_id, idx)
			if idx == _joy_finger:
				_joy_finger = -1
				joy_base.visible = false
				p.move_input = Vector2.ZERO
				p.sprint_input = false
			if idx == _look_finger:
				_look_finger = -1
	elif event is InputEventScreenDrag:
		var d_idx: int = event.index
		if d_idx == _joy_finger:
			var delta_v: Vector2 = event.position - _joy_origin
			var max_r := 44.0
			var clamped := delta_v.limit_length(max_r)
			joy_knob.position = Vector2(29, 29) + clamped
			p.move_input = clamped / max_r
			p.sprint_input = clamped.length() > max_r * 0.85 and clamped.y < -16.0
		elif d_idx == _look_finger or d_idx == _fire_r_finger:
			# Right Fire supports aim-drag while shooting (BGMI standard)
			p.set_look_delta(event.relative.x, event.relative.y)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: p.request_jump()
			KEY_C: p.toggle_stance("crouch")
			KEY_Z: p.toggle_stance("prone")
			KEY_Q: p.set_peek(-1.0, false)
			KEY_E: p.set_peek(1.0, false)
			KEY_V: p.toggle_perspective()
			KEY_F: p.toggle_flashlight()
			KEY_R: p.start_reload()
			KEY_H: p.use_medkit()
			KEY_T: p.skill_requested.emit()
			KEY_G: p.throwable_requested.emit(p.active_throwable)

func _trigger_action_down(id: String, finger_id: int) -> void:
	var p := world.player
	match id:
		"fire_right":
			_fire_r_finger = finger_id
			p.fire_held = true
			p.try_shoot()
		"fire_left":
			_fire_l_finger = finger_id
			p.fire_held = true
			p.try_shoot()
		"ads":
			if bool(SaveManager.get_setting("ads_hold", false)):
				p.set_ads(true)
			else:
				p.toggle_ads()
		"jump":
			p.request_jump() # Instant trigger on touch pressed!
		"crouch":
			p.toggle_stance("crouch")
		"prone":
			p.toggle_stance("prone")
		"reload":
			p.start_reload()
		"peek_left":
			p.set_peek(-1.0, bool(SaveManager.get_setting("peek_hold", false)))
		"peek_right":
			p.set_peek(1.0, bool(SaveManager.get_setting("peek_hold", false)))
		"skill":
			p.skill_requested.emit()
		"throwable":
			p.throwable_requested.emit(p.active_throwable)
		"bag":
			p.use_medkit()
		"interact":
			p.interact_requested.emit()
		"fpp_tpp":
			p.toggle_perspective()
			(widgets["fpp_tpp"].get_child(0) as Label).text = p.perspective
		"flashlight":
			p.toggle_flashlight()

func _trigger_action_up(id: String, finger_id: int) -> void:
	var p := world.player
	match id:
		"fire_right":
			if _fire_r_finger == finger_id:
				_fire_r_finger = -1
			if _fire_l_finger == -1:
				p.fire_held = false
		"fire_left":
			if _fire_l_finger == finger_id:
				_fire_l_finger = -1
			if _fire_r_finger == -1:
				p.fire_held = false
		"ads":
			if bool(SaveManager.get_setting("ads_hold", false)):
				p.set_ads(false)
		"peek_left", "peek_right":
			if bool(SaveManager.get_setting("peek_hold", false)):
				p.set_peek(0.0, true)

func _on_hit_marker(is_kill: bool, is_weak: bool) -> void:
	_hit_timer = 0.18
	_hit_color = TacticalTheme.COL_DANGER if is_kill else (TacticalTheme.COL_AMBER if is_weak else Color.WHITE)
	hit_rect.visible = true
	for c in hit_rect.get_children():
		(c as ColorRect).color = _hit_color

func _process(delta: float) -> void:
	if _hit_timer > 0.0:
		_hit_timer -= delta
		if _hit_timer <= 0.0:
			hit_rect.visible = false

	_ui_accum += delta
	if _ui_accum < 0.05:
		return
	_ui_accum = 0.0

	var h := GameState.hud
	var t := int(h.get("time_left", 900.0))
	var alert_txt := "CLR"
	if h.get("alert") == "combat": alert_txt = "CMBT"
	elif h.get("alert") == "suspicious": alert_txt = "ALRT"
	status_label.text = "%s | %02d:%02d | K:%d | B:%d/%d | %s" % [
		h.get("zone", "Zone A"), t / 60, t % 60,
		int(h.get("kills", 0)), int(h.get("bag_count", 0)), int(h.get("bag_max", 10)), alert_txt
	]
	noise_label.text = "%.1fm" % float(h.get("noise_radius", 2.0))
	hp_bar.value = float(h.get("hp", 100.0))
	hp_bar.max_value = float(h.get("max_hp", 100.0))
	armor_bar.value = float(h.get("armor", 90.0))
	armor_bar.max_value = maxf(1.0, float(h.get("max_armor", 90.0)))
	stamina_bar.value = float(h.get("stamina", 100.0))
	stamina_bar.max_value = maxf(1.0, float(h.get("max_stamina", 100.0)))

	var wid := str(h.get("weapon_id", "carbine_tac"))
	weapon_label.text = str(GameCatalog.WEAPONS.get(wid, {}).get("short", "TAC-556"))
	ammo_label.text = "RELOAD..." if bool(h.get("reloading", false)) else "%d / %d" % [int(h.get("ammo", 0)), int(h.get("reserve", 0))]
	ceiling_label.visible = bool(h.get("low_ceiling", false))
	if widgets.has("interact"):
		widgets["interact"].visible = str(h.get("prompt", "")) != ""
