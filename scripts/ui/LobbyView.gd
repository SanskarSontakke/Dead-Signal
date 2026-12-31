class_name LobbyView
extends Node3D

var stage: Node3D
var camera: Camera3D
var rigs: Array[Dictionary] = []
var stage_yaw := 0.25
var _drag_active := false
var _last_x := 0.0
var _emote := "none"
var _emote_timer := 0.0

var ui_layer: CanvasLayer
var modal_host: Control
var active_modal: String = ""
var credits_lbl: Label
var cores_lbl: Label
var squad_lbl: Label
var start_btn: Button
var gyro_readout_lbl: Label

func _ready() -> void:
	_build_3d_stage()
	_build_lobby_ui()
	_sync_squad_rigs()
	NetworkManager.squad_changed.connect(_sync_squad_rigs)

func _build_3d_stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.047, 0.066, 0.086)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.50, 0.62, 0.76)
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_light_color = env.background_color
	env.fog_density = 0.032
	we.environment = env
	add_child(we)

	camera = Camera3D.new()
	camera.fov = 38.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 2.05, 5.4), Vector3(0.0, 1.05, 0.0), Vector3.UP)
	camera.make_current()

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 32, 0)
	key.light_energy = 1.25
	key.shadow_enabled = true
	add_child(key)

	var rim_amber := OmniLight3D.new()
	rim_amber.position = Vector3(-3.8, 2.8, -2.6)
	rim_amber.light_color = TacticalTheme.COL_AMBER
	rim_amber.light_energy = 4.2
	rim_amber.omni_range = 12.0
	add_child(rim_amber)

	var rim_cyan := OmniLight3D.new()
	rim_cyan.position = Vector3(3.8, 2.4, -2.2)
	rim_cyan.light_color = TacticalTheme.COL_CYAN
	rim_cyan.light_energy = 3.6
	rim_cyan.omni_range = 12.0
	add_child(rim_cyan)

	stage = Node3D.new()
	add_child(stage)

	var pad := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.6
	cm.bottom_radius = 3.9
	cm.height = 0.24
	cm.radial_segments = 28
	pad.mesh = cm
	pad.material_override = WeaponModel.make_mat(Color(0.11, 0.14, 0.18), 0.3, 0.72)
	pad.position.y = -0.12
	stage.add_child(pad)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.35
	tm.outer_radius = 3.48
	tm.rings = 40
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = WeaponModel.make_mat(TacticalTheme.COL_AMBER, 0.2, 0.4, TacticalTheme.COL_AMBER, 1.0)
	ring.position.y = 0.015
	stage.add_child(ring)

func _sync_squad_rigs() -> void:
	for entry in rigs:
		entry["rig"].queue_free()
	rigs.clear()

	var slots := [
		Vector3(0.0, 0.0, 0.35),
		Vector3(-1.25, 0.0, -0.35),
		Vector3(1.25, 0.0, -0.35),
		Vector3(-2.25, 0.0, -1.05),
		Vector3(2.25, 0.0, -1.05),
		Vector3(0.0, 0.0, -1.65)
	]
	var count := mini(NetworkManager.squad.size(), 6)
	for i in range(count):
		var m: Dictionary = NetworkManager.squad[i]
		var r := CharacterRig.new()
		r.build(str(m["char_id"]), str(m["weapon_id"]), bool(SaveManager.data.get("has_suppressor", true)), bool(SaveManager.data.get("has_optic", true)), false)
		r.position = slots[i]
		r.rotation.y = PI + (0.0 if i == 0 else (-0.2 if slots[i].x < 0 else 0.2))
		stage.add_child(r)
		rigs.append({ "rig": r, "anim": CharacterAnimator.new(), "is_self": bool(m.get("is_self", false)) })

	if squad_lbl != null:
		squad_lbl.text = "SQUAD %d/6" % NetworkManager.squad.size()

func _build_lobby_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	var root := Control.new()
	root.theme = TacticalTheme.theme
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root)

	var pad_x := 44.0
	var pad_y := 18.0
	if OS.has_feature("android"):
		var sr := HudLayoutManager.get_safe_rect(get_viewport().get_visible_rect().size)
		pad_x = maxf(44.0, sr.position.x)
		pad_y = maxf(18.0, sr.position.y)

	# Top Bar
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = pad_x
	top_bar.offset_right = -pad_x
	top_bar.offset_top = pad_y
	top_bar.add_theme_constant_override("separation", 8)

	var brand := PanelContainer.new()
	var bb := HBoxContainer.new()
	bb.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = "DEAD SIGNAL"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", TacticalTheme.COL_AMBER)
	bb.add_child(title)
	squad_lbl = Label.new()
	squad_lbl.text = "SQUAD %d/6" % NetworkManager.squad.size()
	squad_lbl.add_theme_color_override("font_color", TacticalTheme.COL_CYAN)
	bb.add_child(squad_lbl)
	var add_bot := Button.new()
	add_bot.text = "+BOT"
	add_bot.custom_minimum_size = Vector2(54, 34)
	add_bot.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		NetworkManager.add_sim_teammate()
	)
	bb.add_child(add_bot)
	var lan_btn := Button.new()
	lan_btn.text = "LAN ROOM"
	lan_btn.custom_minimum_size = Vector2(82, 34)
	lan_btn.pressed.connect(func() -> void: _open_modal("room"))
	bb.add_child(lan_btn)
	brand.add_child(bb)
	top_bar.add_child(brand)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer)

	var prof := PanelContainer.new()
	var pb := HBoxContainer.new()
	pb.add_theme_constant_override("separation", 10)
	credits_lbl = Label.new()
	credits_lbl.add_theme_color_override("font_color", TacticalTheme.COL_AMBER)
	cores_lbl = Label.new()
	cores_lbl.add_theme_color_override("font_color", TacticalTheme.COL_CYAN)
	pb.add_child(credits_lbl)
	pb.add_child(cores_lbl)
	var mail_btn := Button.new()
	mail_btn.text = "MAIL"
	mail_btn.custom_minimum_size = Vector2(56, 34)
	mail_btn.pressed.connect(func() -> void: _open_modal("mail"))
	pb.add_child(mail_btn)
	prof.add_child(pb)
	top_bar.add_child(prof)
	root.add_child(top_bar)
	_refresh_currencies()

	# Left Rail: Mode / Perspective
	var left := PanelContainer.new()
	left.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	left.offset_left = pad_x
	left.offset_top = -100
	left.custom_minimum_size = Vector2(186, 0)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	for m in [
		{ "id": "story", "label": "Story Operation" },
		{ "id": "scavenge", "label": "Free Scavenge" },
		{ "id": "training", "label": "Training Ground" }
	]:
		var mb := Button.new()
		mb.text = m["label"]
		mb.custom_minimum_size = Vector2(0, 34)
		mb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			GameState.mode = m["id"]
			start_btn.text = "ENTER TRAINING" if m["id"] == "training" else "START MATCH"
			GameState.notify("Mode: " + m["label"])
		)
		lv.add_child(mb)
	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 6)
	for pv in ["TPP", "FPP"]:
		var pvb := Button.new()
		pvb.text = pv
		pvb.custom_minimum_size = Vector2(0, 32)
		pvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pvb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			GameState.perspective = pv
			GameState.notify("Perspective: " + pv)
		)
		p_row.add_child(pvb)
	lv.add_child(p_row)
	left.add_child(lv)
	root.add_child(left)

	# Right Rail: Meta tabs
	var right := VBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	right.offset_right = -pad_x
	right.offset_left = -(pad_x + 166)
	right.offset_top = -108
	right.add_theme_constant_override("separation", 6)
	for item in [
		{ "id": "loadout", "label": "LOADOUT & STASH" },
		{ "id": "market", "label": "BLACK MARKET" },
		{ "id": "workshop", "label": "WORKSHOP" },
		{ "id": "characters", "label": "OPERATORS" },
		{ "id": "command", "label": "COMMAND POST" }
	]:
		var nb := Button.new()
		nb.text = item["label"]
		nb.custom_minimum_size = Vector2(0, 34)
		nb.pressed.connect(func() -> void: _open_modal(item["id"]))
		right.add_child(nb)
	root.add_child(right)

	# Bottom Row: START MATCH + Emotes + Layout Editor + Settings
	var bot := HBoxContainer.new()
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_left = pad_x
	bot.offset_right = -pad_x
	bot.offset_top = -(pad_y + 44)
	bot.offset_bottom = -pad_y
	bot.add_theme_constant_override("separation", 8)

	start_btn = Button.new()
	start_btn.text = "ENTER TRAINING" if GameState.mode == "training" else "START MATCH"
	start_btn.custom_minimum_size = Vector2(180, 44)
	start_btn.add_theme_font_size_override("font_size", 15)
	TacticalTheme.style_primary_button(start_btn)
	start_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		GameState.go_to("playing")
	)
	bot.add_child(start_btn)

	var bsp := Control.new()
	bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bsp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_child(bsp)

	for em in ["wave", "salute", "ready"]:
		var eb := Button.new()
		eb.text = em.to_upper()
		eb.custom_minimum_size = Vector2(64, 38)
		eb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_emote = em
			_emote_timer = 2.2
		)
		bot.add_child(eb)

	var le_btn := Button.new()
	le_btn.text = "HUD LAYOUT"
	le_btn.custom_minimum_size = Vector2(96, 38)
	le_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		GameState.go_to("layout_editor")
	)
	bot.add_child(le_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.custom_minimum_size = Vector2(82, 38)
	set_btn.pressed.connect(func() -> void: _open_modal("settings"))
	bot.add_child(set_btn)

	root.add_child(bot)

	# Modal host
	modal_host = Control.new()
	modal_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_host.visible = false
	root.add_child(modal_host)

func _refresh_currencies() -> void:
	if credits_lbl != null:
		credits_lbl.text = "%d CR" % int(SaveManager.data.get("credits", 0))
	if cores_lbl != null:
		cores_lbl.text = "%d CORES" % int(SaveManager.data.get("research_cores", 0))

func _close_modal() -> void:
	active_modal = ""
	modal_host.visible = false
	gyro_readout_lbl = null
	for c in modal_host.get_children():
		c.queue_free()

func _open_modal(id: String) -> void:
	AudioManager.play_ui_click()
	_close_modal()
	active_modal = id
	modal_host.visible = true

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_host.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(720, 400)
	panel.offset_left = -360
	panel.offset_top = -200
	panel.offset_right = 360
	panel.offset_bottom = 200
	modal_host.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var head := HBoxContainer.new()
	var t := Label.new()
	t.text = id.to_upper()
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", TacticalTheme.COL_AMBER)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var xbtn := Button.new()
	xbtn.text = "CLOSE"
	TacticalTheme.style_danger_button(xbtn)
	xbtn.pressed.connect(_close_modal)
	head.add_child(xbtn)
	vbox.add_child(head)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)

	match id:
		"loadout":
			for wid in GameCatalog.WEAPON_ORDER:
				var wd: Dictionary = GameCatalog.WEAPONS[wid]
				var row := HBoxContainer.new()
				var lbl := Label.new()
				lbl.text = "%s (DMG %.0f | MAG %d)" % [wd["name"], wd["damage"], wd["mag_size"]]
				lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(lbl)
				var eq := Button.new()
				eq.text = "EQUIPPED" if SaveManager.data["selected_primary"] == wid else "EQUIP"
				if SaveManager.data["selected_primary"] == wid:
					TacticalTheme.style_primary_button(eq)
				eq.pressed.connect(func() -> void:
					SaveManager.data["selected_primary"] = wid
					SaveManager.save()
					NetworkManager.refresh_self_member()
					_open_modal("loadout")
				)
				row.add_child(eq)
				body.add_child(row)
		"market":
			for tier in [1, 2, 3, 4]:
				var ad: Dictionary = GameCatalog.ARMORS[tier]
				var row := HBoxContainer.new()
				var lbl := Label.new()
				lbl.text = "%s — %.0f%% Mit | Dur %.0f" % [ad["name"], float(ad["mitigation"]) * 100.0, ad["max_dur"]]
				lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(lbl)
				var buy := Button.new()
				buy.text = "BUY %d CR" % ad["price"]
				buy.pressed.connect(func() -> void:
					if int(SaveManager.data["credits"]) >= int(ad["price"]):
						SaveManager.data["credits"] = int(SaveManager.data["credits"]) - int(ad["price"])
						SaveManager.data["armor_tier"] = tier
						SaveManager.data["armor_dur"] = ad["max_dur"]
						SaveManager.save()
						_refresh_currencies()
						GameState.notify("Equipped " + ad["name"])
					else:
						GameState.notify("Not enough credits")
				)
				row.add_child(buy)
				body.add_child(row)
		"workshop":
			var w: Dictionary = SaveManager.data["workshop"]
			for trk in [
				{ "key": "lock_box_level", "name": "Lock Box Expansion", "max": 3, "cost": 3 },
				{ "key": "drone_rank", "name": "Recovery Drone Network", "max": 4, "cost": 2 },
				{ "key": "stamina_rank", "name": "Stamina & Carry Weight", "max": 4, "cost": 2 },
				{ "key": "weapon_bench", "name": "Weapon Bench", "max": 3, "cost": 3 }
			]:
				var cur := int(w.get(trk["key"], 0))
				var row := HBoxContainer.new()
				var lbl := Label.new()
				lbl.text = "%s — Lv %d / %d" % [trk["name"], cur, trk["max"]]
				lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(lbl)
				var up := Button.new()
				up.text = "MAXED" if cur >= int(trk["max"]) else "UPGRADE (%d CORES)" % trk["cost"]
				up.disabled = cur >= int(trk["max"])
				up.pressed.connect(func() -> void:
					if int(SaveManager.data["research_cores"]) >= int(trk["cost"]):
						SaveManager.data["research_cores"] = int(SaveManager.data["research_cores"]) - int(trk["cost"])
						w[trk["key"]] = cur + 1
						SaveManager.save()
						_refresh_currencies()
						_open_modal("workshop")
					else:
						GameState.notify("Need more Research Cores")
				)
				row.add_child(up)
				body.add_child(row)
		"characters":
			var unlocked: Array = SaveManager.data["unlocked_chars"]
			for cid in GameCatalog.CHARACTER_ORDER:
				var ch: Dictionary = GameCatalog.CHARACTERS[cid]
				var row := HBoxContainer.new()
				var lbl := Label.new()
				lbl.text = "%s (%s) — %s | %s" % [ch["name"], ch["title"], ch["passive"], ch["active"]]
				lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(lbl)
				var btn := Button.new()
				if unlocked.has(cid):
					btn.text = "SELECTED" if SaveManager.data["selected_char"] == cid else "SELECT"
					if SaveManager.data["selected_char"] == cid:
						TacticalTheme.style_primary_button(btn)
					btn.pressed.connect(func() -> void:
						SaveManager.data["selected_char"] = cid
						SaveManager.save()
						NetworkManager.refresh_self_member()
						_open_modal("characters")
					)
				else:
					btn.text = "UNLOCK %d CORES" % ch["unlock_cores"]
					btn.pressed.connect(func() -> void:
						if int(SaveManager.data["research_cores"]) >= int(ch["unlock_cores"]):
							SaveManager.data["research_cores"] = int(SaveManager.data["research_cores"]) - int(ch["unlock_cores"])
							unlocked.append(cid)
							SaveManager.data["selected_char"] = cid
							SaveManager.save()
							NetworkManager.refresh_self_member()
							_refresh_currencies()
							_open_modal("characters")
						else:
							GameState.notify("Need more Research Cores")
					)
				row.add_child(btn)
				body.add_child(row)
		"command":
			for lg in GameCatalog.COMMAND_LOGS:
				var found: bool = SaveManager.data["extracted_logs"].has(lg["id"])
				var card := PanelContainer.new()
				var cv := VBoxContainer.new()
				var lh := Label.new()
				lh.text = "%s — %s (%s)" % [lg["code"], lg["title"], "DECRYPTED" if found else "LOCKED"]
				lh.add_theme_color_override("font_color", TacticalTheme.COL_AMBER if found else TacticalTheme.COL_MUTED)
				var lp := Label.new()
				lp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lp.text = lg["excerpt"] if found else "Extract crate in Sector 04 to recover log."
				cv.add_child(lh)
				cv.add_child(lp)
				card.add_child(cv)
				body.add_child(card)
		"mail":
			var mail: Array = SaveManager.data["mail"]
			if mail.is_empty():
				var e := Label.new()
				e.text = "Inbox empty."
				body.add_child(e)
			for i in range(mail.size()):
				var m: Dictionary = mail[i]
				var row := HBoxContainer.new()
				var lbl := Label.new()
				lbl.text = "%s — %s" % [m["title"], m["body"]]
				lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				row.add_child(lbl)
				var cl := Button.new()
				cl.text = "CLAIM"
				TacticalTheme.style_primary_button(cl)
				cl.pressed.connect(func() -> void:
					SaveManager.data["credits"] = int(SaveManager.data["credits"]) + int(m.get("credits", 0))
					for it in m.get("items", []):
						SaveManager.data["stash"].append(it)
					mail.remove_at(i)
					SaveManager.save()
					_refresh_currencies()
					_open_modal("mail")
				)
				row.add_child(cl)
				body.add_child(row)
		"room":
			var info := Label.new()
			info.text = "Native ENetMultiplayerPeer (port 7777) + UDP LAN Auto-Discovery (port 7778)."
			body.add_child(info)
			var hbtn := Button.new()
			hbtn.text = "HOST LOCAL ROOM"
			TacticalTheme.style_primary_button(hbtn)
			hbtn.pressed.connect(func() -> void:
				var ok := NetworkManager.host_room()
				GameState.notify("Hosting LAN Room on port 7777" if ok else "Failed to bind port 7777")
			)
			body.add_child(hbtn)
			var ip_edit := LineEdit.new()
			ip_edit.placeholder_text = "Enter Host IP (e.g. 192.168.43.1)"
			body.add_child(ip_edit)
			var jbtn := Button.new()
			jbtn.text = "JOIN IP"
			jbtn.pressed.connect(func() -> void:
				var ok := NetworkManager.join_room(ip_edit.text)
				GameState.notify("Connecting to %s..." % ip_edit.text if ok else "Invalid IP")
			)
			body.add_child(jbtn)
		"settings":
			_build_settings_body(body)

func _build_settings_body(body: VBoxContainer) -> void:
	# Graphics & Performance
	var gh := Label.new()
	gh.text = "PERFORMANCE & GRAPHICS"
	gh.add_theme_color_override("font_color", TacticalTheme.COL_AMBER)
	body.add_child(gh)

	var fps_row := HBoxContainer.new()
	fps_row.add_child(_mk_lbl("FPS Cap"))
	for fc in [30, 45, 60]:
		var fb := Button.new()
		fb.text = "%d" % fc
		if int(SaveManager.get_setting("fps_cap", 60)) == fc:
			TacticalTheme.style_primary_button(fb)
		fb.pressed.connect(func() -> void:
			SaveManager.set_setting("fps_cap", fc)
			GameState.apply_graphics_settings()
			_open_modal("settings")
		)
		fps_row.add_child(fb)
	body.add_child(fps_row)

	body.add_child(_slider_row("Render Scale", 0.65, 1.0, 0.05, float(SaveManager.get_setting("render_scale", 0.85)), func(v: float) -> void:
		SaveManager.set_setting("render_scale", v)
		GameState.apply_graphics_settings()
	))
	body.add_child(_slider_row("Touch Sens", 0.3, 2.5, 0.1, float(SaveManager.get_setting("touch_sens", 1.0)), func(v: float) -> void:
		SaveManager.set_setting("touch_sens", v)
	))
	body.add_child(_slider_row("ADS Sens", 0.2, 2.0, 0.05, float(SaveManager.get_setting("ads_sens", 0.65)), func(v: float) -> void:
		SaveManager.set_setting("ads_sens", v)
	))

	# Gyroscope section (Fix 1)
	var gyh := Label.new()
	gyh.text = "NATIVE GYROSCOPE (ZERO-LATENCY)"
	gyh.add_theme_color_override("font_color", TacticalTheme.COL_CYAN)
	body.add_child(gyh)

	var gmode_row := HBoxContainer.new()
	for gm in ["off", "ads", "always"]:
		var gb := Button.new()
		gb.text = gm.to_upper()
		if str(SaveManager.get_setting("gyro_mode", "ads")) == gm:
			TacticalTheme.style_primary_button(gb)
		gb.pressed.connect(func() -> void:
			SaveManager.set_setting("gyro_mode", gm)
			_open_modal("settings")
		)
		gmode_row.add_child(gb)
	body.add_child(gmode_row)

	body.add_child(_slider_row("Gyro Hip", 0.2, 3.0, 0.1, float(SaveManager.get_setting("gyro_hip_sens", 1.1)), func(v: float) -> void:
		SaveManager.set_setting("gyro_hip_sens", v)
	))
	body.add_child(_slider_row("Gyro ADS", 0.2, 3.0, 0.1, float(SaveManager.get_setting("gyro_ads_sens", 0.8)), func(v: float) -> void:
		SaveManager.set_setting("gyro_ads_sens", v)
	))

	var gtog := HBoxContainer.new()
	var invx := CheckButton.new()
	invx.text = "Invert X"
	invx.button_pressed = bool(SaveManager.get_setting("gyro_invert_x", false))
	invx.toggled.connect(func(on: bool) -> void: SaveManager.set_setting("gyro_invert_x", on))
	var invy := CheckButton.new()
	invy.text = "Invert Y"
	invy.button_pressed = bool(SaveManager.get_setting("gyro_invert_y", false))
	invy.toggled.connect(func(on: bool) -> void: SaveManager.set_setting("gyro_invert_y", on))
	var swap := CheckButton.new()
	swap.text = "Swap Axes"
	swap.button_pressed = bool(SaveManager.get_setting("gyro_swap_axes", false))
	swap.toggled.connect(func(on: bool) -> void: SaveManager.set_setting("gyro_swap_axes", on))
	gtog.add_child(invx)
	gtog.add_child(invy)
	gtog.add_child(swap)
	body.add_child(gtog)

	gyro_readout_lbl = Label.new()
	gyro_readout_lbl.text = "Gyro: X 0.000 | Y 0.000 | Z 0.000 rad/s"
	gyro_readout_lbl.add_theme_color_override("font_color", TacticalTheme.COL_CYAN)
	body.add_child(gyro_readout_lbl)

func _mk_lbl(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.custom_minimum_size = Vector2(96, 0)
	return l

func _slider_row(label_text: String, mn: float, mx: float, st: float, val: float, cb: Callable) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_child(_mk_lbl(label_text))
	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = st
	sl.value = val
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vlbl := Label.new()
	vlbl.text = "%.2f" % val
	vlbl.custom_minimum_size = Vector2(44, 0)
	sl.value_changed.connect(func(v: float) -> void:
		vlbl.text = "%.2f" % v
		cb.call(v)
	)
	hb.add_child(sl)
	hb.add_child(vlbl)
	return hb

func _input(ev: InputEvent) -> void:
	if active_modal != "":
		return
	if ev is InputEventScreenTouch:
		_drag_active = ev.pressed
		_last_x = ev.position.x
	elif ev is InputEventScreenDrag and _drag_active:
		stage_yaw += ev.relative.x * 0.008
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_drag_active = ev.pressed
		_last_x = ev.position.x
	elif ev is InputEventMouseMotion and _drag_active:
		stage_yaw += (ev.position.x - _last_x) * 0.008
		_last_x = ev.position.x

func _process(delta: float) -> void:
	if stage != null:
		stage.rotation.y = lerpf(stage.rotation.y, stage_yaw, 1.0 - exp(-10.0 * delta))
	if _emote_timer > 0.0:
		_emote_timer -= delta
		if _emote_timer <= 0.0:
			_emote = "none"
	for entry in rigs:
		var anim: CharacterAnimator = entry["anim"]
		var em := _emote if bool(entry["is_self"]) else "none"
		anim.update(entry["rig"], delta, 0.0, "stand", true, 0.0, 0.0, false, 0.0, em)
	if gyro_readout_lbl != null:
		var g := GyroController.raw_gyro
		gyro_readout_lbl.text = "Gyro: X %.3f | Y %.3f | Z %.3f rad/s | Rev:%s" % [g.x, g.y, g.z, str(GyroController.is_reverse_landscape)]
