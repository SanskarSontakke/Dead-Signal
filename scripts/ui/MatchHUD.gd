class_name MatchHUD
extends Control

var world: MatchWorld
var safe_rect: Rect2

var widgets: Dictionary = {} # id -> Control
var scope_overlay: ScopeOverlay
var status_label: Label
var noise_label: Label
var hp_bar: ProgressBar
var armor_bar: ProgressBar
var stamina_bar: ProgressBar
var ceiling_label: Label
var hit_rect: Control
var reload_bar: ProgressBar
var slot_btns: Array[Button] = []
var quick_scope_drawer: HBoxContainer
var arsenal_drawer: Control
var settings_overlay: SettingsMenu = null

var _hit_timer := 0.0
var _joy_finger := -1
var _joy_origin := Vector2.ZERO
var _look_finger := -1
var _fire_r_finger := -1
var _fire_l_finger := -1
var _adjust_finger := -1
var _active_buttons: Dictionary = {}
var _ui_accum := 0.0
var joy_base: Panel
var joy_knob: Panel

func setup(match_world: MatchWorld) -> void:
	world = match_world
	world.hit_marker_callback = _on_hit_marker
	theme = TacticalTheme.theme
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_refresh_layout()

func _make_icon(id: String) -> BgmiIconButton:
	var ic := BgmiIconButton.new()
	ic.icon_id = id
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ic)
	widgets[id] = ic
	return ic

func _build_hud() -> void:
	# Authentic ADS Scope Overlay (under buttons, over 3D world)
	scope_overlay = ScopeOverlay.new()
	scope_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	scope_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_overlay.visible = false
	add_child(scope_overlay)

	# Crosshair
	var ch := Control.new()
	ch.set_anchors_preset(Control.PRESET_CENTER)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for rect in [Rect2(-1, -11, 2, 7), Rect2(-1, 4, 2, 7), Rect2(-11, -1, 7, 2), Rect2(4, -1, 7, 2)]:
		var cr := ColorRect.new()
		cr.position = rect.position
		cr.size = rect.size
		cr.color = Color(0.96, 0.98, 1.0, 0.92)
		ch.add_child(cr)
	var dot := ColorRect.new()
	dot.position = Vector2(-2, -2)
	dot.size = Vector2(4, 4)
	dot.color = TacticalTheme.COL_AMBER
	ch.add_child(dot)
	add_child(ch)

	hit_rect = Control.new()
	hit_rect.set_anchors_preset(Control.PRESET_CENTER)
	hit_rect.visible = false
	for off in [Vector2(-8, -8), Vector2(5, -8), Vector2(-8, 5), Vector2(5, 5)]:
		var hcr := ColorRect.new()
		hcr.position = off
		hcr.size = Vector2(3, 3)
		hcr.color = TacticalTheme.COL_AMBER
		hit_rect.add_child(hcr)
	add_child(hit_rect)

	reload_bar = ProgressBar.new()
	reload_bar.set_anchors_preset(Control.PRESET_CENTER)
	reload_bar.position = Vector2(-44, 28)
	reload_bar.size = Vector2(88, 6)
	reload_bar.show_percentage = false
	reload_bar.visible = false
	add_child(reload_bar)

	var safe := HudLayoutManager.get_safe_rect(get_viewport_rect().size)
	# Top-left slim status pill
	var top_pill := PanelContainer.new()
	top_pill.position = Vector2(safe.position.x, safe.position.y)
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.03, 0.05, 0.07, 0.56)
	p_sb.border_color = Color(1, 1, 1, 0.16)
	p_sb.set_border_width_all(1)
	p_sb.set_corner_radius_all(10)
	p_sb.content_margin_left = 12
	p_sb.content_margin_right = 12
	p_sb.content_margin_top = 4
	p_sb.content_margin_bottom = 4
	top_pill.add_theme_stylebox_override("panel", p_sb)
	status_label = Label.new()
	status_label.text = "Outskirts | 15:00 | K:0 | CLR"
	status_label.add_theme_font_size_override("font_size", 12)
	top_pill.add_child(status_label)
	add_child(top_pill)

	# Top-left utility row (Exit, Settings, Arsenal in Training)
	var util := HBoxContainer.new()
	util.position = Vector2(safe.position.x, safe.position.y + 32)
	util.add_theme_constant_override("separation", 6)
	var exit_b := Button.new()
	exit_b.text = "EXIT"
	exit_b.custom_minimum_size = Vector2(60, 32)
	exit_b.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if world != null:
			world.finish_raid(true, "training" if GameState.mode == "training" else "early")
	)
	util.add_child(exit_b)
	var set_b := Button.new()
	set_b.text = "SET"
	set_b.custom_minimum_size = Vector2(54, 32)
	set_b.pressed.connect(func() -> void:
		if settings_overlay == null:
			settings_overlay = SettingsMenu.new()
			settings_overlay.closed.connect(func() -> void: settings_overlay = null)
			add_child(settings_overlay)
	)
	util.add_child(set_b)
	if GameState.mode == "training":
		var gun_b := Button.new()
		gun_b.text = "ARSENAL"
		gun_b.custom_minimum_size = Vector2(82, 32)
		TacticalTheme.style_primary_button(gun_b)
		gun_b.pressed.connect(func() -> void: arsenal_drawer.visible = not arsenal_drawer.visible)
		util.add_child(gun_b)
	add_child(util)

	ceiling_label = Label.new()
	ceiling_label.text = "LOW CEILING"
	ceiling_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ceiling_label.position = Vector2(-50, safe.position.y + 34)
	ceiling_label.add_theme_font_size_override("font_size", 13)
	ceiling_label.add_theme_color_override("font_color", TacticalTheme.COL_AMBER)
	ceiling_label.visible = false
	add_child(ceiling_label)

	# Minimap widget (142x142)
	var mm := MinimapControl.new()
	noise_label = Label.new()
	noise_label.text = "2.0m"
	noise_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	noise_label.add_theme_font_size_override("font_size", 10)
	noise_label.position = Vector2(0, 122)
	noise_label.size = Vector2(142, 16)
	mm.add_child(noise_label)
	add_child(mm)
	widgets["minimap"] = mm

	# Vitals cluster (260x34)
	var vit := PanelContainer.new()
	vit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vit.add_theme_stylebox_override("panel", p_sb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	hp_bar = ProgressBar.new()
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(236, 8)
	armor_bar = ProgressBar.new()
	armor_bar.show_percentage = false
	armor_bar.custom_minimum_size = Vector2(236, 5)
	var arm_fill := StyleBoxFlat.new()
	arm_fill.bg_color = TacticalTheme.COL_CYAN
	armor_bar.add_theme_stylebox_override("fill", arm_fill)
	stamina_bar = ProgressBar.new()
	stamina_bar.show_percentage = false
	stamina_bar.custom_minimum_size = Vector2(236, 4)
	var st_fill := StyleBoxFlat.new()
	st_fill.bg_color = TacticalTheme.COL_AMBER
	stamina_bar.add_theme_stylebox_override("fill", st_fill)
	vb.add_child(hp_bar)
	vb.add_child(armor_bar)
	vb.add_child(stamina_bar)
	vit.add_child(vb)
	add_child(vit)
	widgets["vitals"] = vit

	# Bottom-Center BGMI Weapon Slots (2 Primary + 1 Pistol!)
	var wstrip := HBoxContainer.new()
	wstrip.add_theme_constant_override("separation", 6)
	for i in range(3):
		var sb_btn := Button.new()
		sb_btn.custom_minimum_size = Vector2(166 if i < 2 else 104, 60)
		sb_btn.add_theme_font_size_override("font_size", 12)
		var slot_idx := i
		sb_btn.pressed.connect(func() -> void:
			if world.player.active_slot == slot_idx:
				world.player.cycle_fire_mode()
			else:
				world.player.switch_slot(slot_idx)
		)
		wstrip.add_child(sb_btn)
		slot_btns.append(sb_btn)
	add_child(wstrip)
	widgets["weapon_strip"] = wstrip

	# All BGMI Vector Action Icons (positioned 1:1 by HudLayoutManager!)
	for id in [
		"joystick", "fire_right", "fire_left", "ads", "peek_left", "peek_right",
		"jump", "crouch", "prone", "reload", "scope_adjust", "quick_scope",
		"skill", "throwable", "med", "bag", "interact", "fpp_tpp", "flashlight"
	]:
		_make_icon(id)

	# Quick Scope Switch Drawer (expandable)
	quick_scope_drawer = HBoxContainer.new()
	quick_scope_drawer.set_anchors_preset(Control.PRESET_CENTER_TOP)
	quick_scope_drawer.position = Vector2(-240, safe.position.y + 72)
	quick_scope_drawer.add_theme_constant_override("separation", 5)
	quick_scope_drawer.visible = false
	for oid in GameCatalog.OPTIC_ORDER:
		var ob := Button.new()
		ob.text = GameCatalog.OPTICS[oid]["short"]
		ob.custom_minimum_size = Vector2(56, 38)
		ob.pressed.connect(func() -> void:
			world.player.equip_optic(oid)
			quick_scope_drawer.visible = false
		)
		quick_scope_drawer.add_child(ob)
	add_child(quick_scope_drawer)

	# Training Ground Arsenal Drawer (all 12 guns!)
	arsenal_drawer = PanelContainer.new()
	arsenal_drawer.set_anchors_preset(Control.PRESET_CENTER)
	arsenal_drawer.offset_left = -330
	arsenal_drawer.offset_right = 330
	arsenal_drawer.offset_top = -150
	arsenal_drawer.offset_bottom = 150
	arsenal_drawer.visible = false
	var ag := GridContainer.new()
	ag.columns = 4
	ag.add_theme_constant_override("h_separation", 8)
	ag.add_theme_constant_override("v_separation", 8)
	for wid in GameCatalog.WEAPON_ORDER:
		var wb := Button.new()
		wb.text = "%s\n%s" % [GameCatalog.WEAPONS[wid]["short"], GameCatalog.WEAPONS[wid]["caliber"]]
		wb.custom_minimum_size = Vector2(150, 56)
		wb.pressed.connect(func() -> void:
			world.player.equip_weapon_in_slot(wid)
			arsenal_drawer.visible = false
		)
		ag.add_child(wb)
	arsenal_drawer.add_child(ag)
	add_child(arsenal_drawer)

	# Floating joystick visual
	joy_base = Panel.new()
	joy_base.size = Vector2(128, 128)
	joy_base.visible = false
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var jbsb := StyleBoxFlat.new()
	jbsb.bg_color = Color(0.05, 0.08, 0.12, 0.30)
	jbsb.border_color = Color(1, 1, 1, 0.35)
	jbsb.set_border_width_all(2)
	jbsb.set_corner_radius_all(64)
	joy_base.add_theme_stylebox_override("panel", jbsb)
	joy_knob = Panel.new()
	joy_knob.size = Vector2(52, 52)
	joy_knob.position = Vector2(38, 38)
	var jksb := StyleBoxFlat.new()
	jksb.bg_color = Color(0.96, 0.65, 0.14, 0.78)
	jksb.set_corner_radius_all(26)
	joy_knob.add_theme_stylebox_override("panel", jksb)
	joy_base.add_child(joy_knob)
	add_child(joy_base)

func _refresh_layout() -> void:
	safe_rect = HudLayoutManager.get_safe_rect(get_viewport_rect().size)
	for id in widgets.keys():
		HudLayoutManager.apply_layout_to_control(widgets[id], id, safe_rect)

func _hit_widget(pos: Vector2) -> String:
	var order := [
		"fire_right", "fire_left", "ads", "scope_adjust", "quick_scope",
		"jump", "crouch", "prone", "reload", "peek_left", "peek_right",
		"skill", "throwable", "med", "bag", "interact", "fpp_tpp", "flashlight"
	]
	for id in order:
		if not widgets.has(id):
			continue
		var c: Control = widgets[id]
		if not c.visible:
			continue
		var center := c.position + c.size * 0.5
		var half := (c.size * c.scale) * 0.5
		if Rect2(center - half, half * 2.0).grow(8.0).has_point(pos):
			return id
	return ""

func _input(event: InputEvent) -> void:
	if world == null or world.player == null or settings_overlay != null:
		return
	var p := world.player

	if event is InputEventScreenTouch:
		var idx: int = event.index
		var pos: Vector2 = event.position
		if event.pressed:
			var hit := _hit_widget(pos)
			if hit != "":
				_active_buttons[idx] = hit
				_trigger_down(hit, idx)
			elif pos.x < get_viewport_rect().size.x * 0.42 and _joy_finger == -1:
				_joy_finger = idx
				_joy_origin = pos
				joy_base.position = pos - joy_base.size * 0.5
				joy_knob.position = Vector2(38, 38)
				joy_base.visible = true
			elif _look_finger == -1:
				_look_finger = idx
		else:
			if _active_buttons.has(idx):
				var rel_id: String = _active_buttons[idx]
				_active_buttons.erase(idx)
				_trigger_up(rel_id, idx)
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
			var dv: Vector2 = event.position - _joy_origin
			var max_r := 54.0
			var cl := dv.limit_length(max_r)
			joy_knob.position = Vector2(38, 38) + cl
			p.move_input = cl / max_r
			var sl_pct := float(SettingsManager.get_val("sprint_lock_sens", 85.0)) / 100.0
			p.sprint_input = cl.length() > max_r * sl_pct and cl.y < -16.0
		elif d_idx == _adjust_finger:
			# Slide finger UP/DOWN directly on ADJUST button to dial 6x/8x zoom smoothly!
			p.adjust_zoom_delta(-event.relative.y * 0.025)
		elif d_idx == _look_finger or (d_idx == _fire_r_finger and bool(SettingsManager.get_val("right_fire_rotate", true))):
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
			KEY_1: p.switch_slot(0)
			KEY_2: p.switch_slot(1)
			KEY_3: p.switch_slot(2)

func _trigger_down(id: String, finger_id: int) -> void:
	var p := world.player
	if widgets.has(id) and widgets[id] is BgmiIconButton:
		(widgets[id] as BgmiIconButton).is_pressed_visual = true
		(widgets[id] as BgmiIconButton).queue_redraw()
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
			if str(SettingsManager.get_val("scope_mode", "tap")) == "hold":
				p.set_ads(true)
			else:
				p.toggle_ads()
		"scope_adjust":
			_adjust_finger = finger_id
			if str(SettingsManager.get_val("focal_adjust_mode", "hold")) == "tap":
				var od: Dictionary = GameCatalog.OPTICS.get(p.optic_id, GameCatalog.OPTICS["red_dot"])
				p.current_zoom = float(od["min_zoom"]) if p.current_zoom > (float(od["min_zoom"]) + float(od["max_zoom"])) * 0.5 else float(od["max_zoom"])
		"quick_scope":
			quick_scope_drawer.visible = not quick_scope_drawer.visible
		"jump": p.request_jump()
		"crouch": p.toggle_stance("crouch")
		"prone": p.toggle_stance("prone")
		"reload": p.start_reload()
		"peek_left": p.set_peek(-1.0, str(SettingsManager.get_val("peek_mode", "tap")) == "hold")
		"peek_right": p.set_peek(1.0, str(SettingsManager.get_val("peek_mode", "tap")) == "hold")
		"skill": p.skill_requested.emit()
		"throwable": p.throwable_requested.emit(p.active_throwable)
		"med": p.use_medkit()
		"interact": p.interact_requested.emit()
		"fpp_tpp": p.toggle_perspective()
		"flashlight": p.toggle_flashlight()

func _trigger_up(id: String, finger_id: int) -> void:
	var p := world.player
	if widgets.has(id) and widgets[id] is BgmiIconButton:
		(widgets[id] as BgmiIconButton).is_pressed_visual = false
		(widgets[id] as BgmiIconButton).queue_redraw()
	match id:
		"fire_right":
			if _fire_r_finger == finger_id: _fire_r_finger = -1
			if _fire_l_finger == -1: p.fire_held = false
		"fire_left":
			if _fire_l_finger == finger_id: _fire_l_finger = -1
			if _fire_r_finger == -1: p.fire_held = false
		"ads":
			if str(SettingsManager.get_val("scope_mode", "tap")) == "hold": p.set_ads(false)
		"scope_adjust":
			if _adjust_finger == finger_id: _adjust_finger = -1
		"peek_left", "peek_right":
			if str(SettingsManager.get_val("peek_mode", "tap")) == "hold": p.set_peek(0.0, true)

func _on_hit_marker(is_kill: bool, is_weak: bool) -> void:
	_hit_timer = 0.18
	var col := TacticalTheme.COL_DANGER if is_kill else (TacticalTheme.COL_AMBER if is_weak else Color.WHITE)
	hit_rect.visible = true
	for c in hit_rect.get_children():
		(c as ColorRect).color = col

func _process(delta: float) -> void:
	if _hit_timer > 0.0:
		_hit_timer -= delta
		if _hit_timer <= 0.0:
			hit_rect.visible = false

	_ui_accum += delta
	if _ui_accum < 0.05 or world == null or world.player == null:
		return
	_ui_accum = 0.0

	var p := world.player
	var h := GameState.hud
	var t := int(h.get("time_left", 900.0))
	var alert_txt := "CMBT" if h.get("alert") == "combat" else ("ALRT" if h.get("alert") == "suspicious" else "CLR")
	status_label.text = "%s | %02d:%02d | K:%d | B:%d/%d | %s" % [
		h.get("zone", "Outskirts"), t / 60, t % 60,
		int(h.get("kills", 0)), int(h.get("bag_count", 0)), int(h.get("bag_max", 10)), alert_txt
	]
	noise_label.text = "%.1fm" % float(h.get("noise_radius", 2.0))
	hp_bar.value = p.hp
	hp_bar.max_value = p.max_hp
	armor_bar.value = p.armor
	armor_bar.max_value = maxf(1.0, p.max_armor)
	stamina_bar.value = p.stamina
	stamina_bar.max_value = maxf(1.0, p.max_stamina)
	ceiling_label.visible = p.low_ceiling_blocked

	# Reload progress bar
	reload_bar.visible = p.reloading
	if p.reloading:
		reload_bar.value = float(h.get("reload_progress", 0.0)) * 100.0

	# Update Scope Overlay
	scope_overlay.set_optic(p.optic_id, p.is_ads, p.current_zoom)

	# Update BGMI Icon visual states
	(widgets["ads"] as BgmiIconButton).set_state(p.is_ads)
	(widgets["crouch"] as BgmiIconButton).set_state(p.stance == "crouch")
	(widgets["prone"] as BgmiIconButton).set_state(p.stance == "prone")
	(widgets["peek_left"] as BgmiIconButton).set_state(p.lean_target < -0.1)
	(widgets["peek_right"] as BgmiIconButton).set_state(p.lean_target > 0.1)
	(widgets["flashlight"] as BgmiIconButton).set_state(p.flashlight_on)
	(widgets["fpp_tpp"] as BgmiIconButton).set_state(p.perspective == "FPP", "", p.perspective)
	(widgets["quick_scope"] as BgmiIconButton).set_state(quick_scope_drawer.visible, "", str(GameCatalog.OPTICS[p.optic_id]["short"]))
	(widgets["med"] as BgmiIconButton).set_state(false, str(int(SaveManager.data.get("medkits", 0))))
	(widgets["throwable"] as BgmiIconButton).set_state(false, str(int(SaveManager.data["throwables"].get(p.active_throwable, 0))))
	var sk_max := maxf(1.0, float(h.get("skill_max_cd", 35.0)))
	(widgets["skill"] as BgmiIconButton).set_state(p.skill_cd <= 0.0, "", "", clampf(p.skill_cd / sk_max, 0.0, 1.0))

	# Show ADJUST button only when variable 6x or 8x optic is equipped!
	var is_var := p.optic_id == "6x" or p.optic_id == "8x"
	widgets["scope_adjust"].visible = is_var
	if is_var:
		(widgets["scope_adjust"] as BgmiIconButton).set_state(p.is_ads, "", "%.1fX" % p.current_zoom)

	widgets["interact"].visible = str(h.get("prompt", "")) != ""

	# Update Left Fire visibility from Settings
	var lfm := str(SettingsManager.get_val("left_fire_mode", "always"))
	widgets["fire_left"].visible = lfm == "always" or (lfm == "scope_on" and p.is_ads)

	# Update 2 Primary + 1 Pistol BGMI Weapon Slots
	for i in range(3):
		var wid := p.slots[i]
		var wshort := str(GameCatalog.WEAPONS[wid]["short"])
		var opt_s := str(GameCatalog.OPTICS[p.slot_optics[i]]["short"])
		var am := int(p.ammo_mag.get(i, 0))
		var ar := int(p.ammo_res.get(i, 0))
		var fm := p.fire_mode if i == p.active_slot else ""
		var b := slot_btns[i]
		b.text = "%s [%s] %s\n%d / %d" % [wshort, opt_s, fm, am, ar] if i < 2 else "%s\n%d/%d" % [wshort, am, ar]
		if i == p.active_slot:
			TacticalTheme.style_primary_button(b)
		else:
			b.remove_theme_stylebox_override("normal")
			b.remove_theme_color_override("font_color")
