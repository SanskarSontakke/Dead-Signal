class_name BgmiIconButton
extends Control

var icon_id: String = "ads"
var is_active: bool = false
var is_pressed_visual: bool = false
var badge_text: String = ""
var sub_text: String = ""
var cooldown_ratio: float = 0.0 # 0 = ready, 1 = full cooldown

func _draw() -> void:
	var c := size * 0.5
	var r := minf(c.x, c.y) - 2.0
	var is_fire := icon_id == "fire_right" or icon_id == "fire_left"

	var bg := Color(0.05, 0.08, 0.12, 0.50)
	var border := Color(0.92, 0.96, 1.0, 0.72)
	var fg := Color(1.0, 1.0, 1.0, 0.96)

	if is_fire:
		bg = Color(0.85, 0.24, 0.18, 0.55 if is_pressed_visual else 0.36)
		border = Color(1.0, 0.72, 0.42, 0.92)
	elif is_active:
		bg = Color(0.96, 0.65, 0.14, 0.42)
		border = TacticalTheme.COL_AMBER
		fg = Color(1.0, 0.96, 0.85)

	draw_circle(c, r, bg)
	draw_arc(c, r, 0.0, TAU, 36, border, 2.0, true)

	if cooldown_ratio > 0.01:
		draw_arc(c, r - 3.0, -PI * 0.5, -PI * 0.5 + TAU * cooldown_ratio, 28, TacticalTheme.COL_CYAN, 3.0, true)

	var u := r * 0.56
	match icon_id:
		"fire_right", "fire_left":
			draw_arc(c, r * 0.68, 0.0, TAU, 28, Color(1, 1, 1, 0.32), 1.5, true)
			# Diagonal cartridge / bullet silhouette
			var dir := Vector2(0.707, -0.707)
			var perp := Vector2(0.707, 0.707)
			var p1 := c - dir * u * 0.75 + perp * u * 0.24
			var p2 := c - dir * u * 0.75 - perp * u * 0.24
			var p3 := c + dir * u * 0.30 - perp * u * 0.24
			var p4 := c + dir * u * 0.90
			var p5 := c + dir * u * 0.30 + perp * u * 0.24
			draw_colored_polygon(PackedVector2Array([p1, p2, p3, p4, p5]), fg)
		"ads":
			draw_arc(c, u * 0.78, 0.0, TAU, 28, fg, 2.2, true)
			draw_line(c + Vector2(0, -u * 1.15), c + Vector2(0, -u * 0.35), fg, 2.2, true)
			draw_line(c + Vector2(0, u * 0.35), c + Vector2(0, u * 1.15), fg, 2.2, true)
			draw_line(c + Vector2(-u * 1.15, 0), c + Vector2(-u * 0.35, 0), fg, 2.2, true)
			draw_line(c + Vector2(u * 0.35, 0), c + Vector2(u * 1.15, 0), fg, 2.2, true)
			draw_circle(c, 2.4, TacticalTheme.COL_AMBER if is_active else fg)
		"jump":
			# Leaping soldier silhouette
			draw_circle(c + Vector2(u * 0.15, -u * 0.72), u * 0.22, fg)
			draw_line(c + Vector2(u * 0.08, -u * 0.45), c + Vector2(-u * 0.12, u * 0.05), fg, 3.2, true)
			draw_line(c + Vector2(-u * 0.12, u * 0.05), c + Vector2(u * 0.45, u * 0.22), fg, 2.8, true)
			draw_line(c + Vector2(u * 0.45, u * 0.22), c + Vector2(u * 0.32, u * 0.68), fg, 2.6, true)
			draw_line(c + Vector2(-u * 0.12, u * 0.05), c + Vector2(-u * 0.62, u * 0.35), fg, 2.6, true)
			draw_line(c + Vector2(-u * 0.02, -u * 0.32), c + Vector2(u * 0.46, -u * 0.48), fg, 2.4, true)
			draw_line(c + Vector2(-u * 0.02, -u * 0.32), c + Vector2(-u * 0.46, -u * 0.10), fg, 2.4, true)
		"crouch":
			# Kneeling soldier silhouette
			draw_circle(c + Vector2(u * 0.10, -u * 0.52), u * 0.22, fg)
			draw_line(c + Vector2(0, -u * 0.28), c + Vector2(-u * 0.20, u * 0.25), fg, 3.4, true)
			draw_line(c + Vector2(-u * 0.20, u * 0.25), c + Vector2(u * 0.28, u * 0.30), fg, 2.8, true)
			draw_line(c + Vector2(u * 0.28, u * 0.30), c + Vector2(u * 0.24, u * 0.72), fg, 2.6, true)
			draw_line(c + Vector2(-u * 0.20, u * 0.25), c + Vector2(-u * 0.48, u * 0.70), fg, 2.6, true)
			draw_line(c + Vector2(-u * 0.05, -u * 0.12), c + Vector2(u * 0.48, -u * 0.05), fg, 2.4, true)
		"prone":
			# Horizontal prone soldier silhouette
			draw_circle(c + Vector2(u * 0.56, -u * 0.02), u * 0.20, fg)
			draw_line(c + Vector2(-u * 0.65, u * 0.28), c + Vector2(u * 0.32, u * 0.16), fg, 3.8, true)
			draw_line(c + Vector2(u * 0.26, u * 0.14), c + Vector2(u * 0.56, u * 0.38), fg, 2.4, true)
			draw_line(c + Vector2(-u * 0.68, u * 0.26), c + Vector2(-u * 0.88, u * 0.06), fg, 2.4, true)
			draw_line(c + Vector2(u * 0.42, u * 0.26), c + Vector2(u * 0.90, u * 0.24), TacticalTheme.COL_AMBER, 2.0, true)
		"peek_left", "peek_right":
			var sgn := -1.0 if icon_id == "peek_left" else 1.0
			draw_circle(c + Vector2(sgn * u * 0.34, -u * 0.58), u * 0.22, fg)
			draw_line(c + Vector2(-sgn * u * 0.12, u * 0.62), c + Vector2(sgn * u * 0.22, -u * 0.26), fg, 3.4, true)
			draw_line(c + Vector2(-sgn * u * 0.30, u * 0.62), c + Vector2(sgn * u * 0.38, u * 0.62), Color(1, 1, 1, 0.5), 1.8, true)
			draw_arc(c + Vector2(0, 0), u * 0.92, (-PI * 0.72 if sgn < 0 else -PI * 0.28), (-PI * 0.95 if sgn < 0 else -PI * 0.05), 12, TacticalTheme.COL_AMBER if is_active else fg, 2.0, true)
		"reload":
			draw_arc(c, u * 0.76, 0.25, PI * 1.15, 20, fg, 2.4, true)
			draw_arc(c, u * 0.76, PI + 0.25, TAU - 0.15, 20, fg, 2.4, true)
			draw_rect(Rect2(c.x - u * 0.18, c.y - u * 0.38, u * 0.36, u * 0.76), fg, true)
		"bag":
			draw_rect(Rect2(c.x - u * 0.52, c.y - u * 0.45, u * 1.04, u * 1.05), fg, false, 2.2)
			draw_arc(c + Vector2(0, -u * 0.45), u * 0.26, PI, TAU, 14, fg, 2.0, true)
			draw_line(c + Vector2(-u * 0.30, u * 0.10), c + Vector2(u * 0.30, u * 0.10), fg, 2.0, true)
		"med":
			draw_rect(Rect2(c.x - u * 0.58, c.y - u * 0.44, u * 1.16, u * 0.88), fg, false, 2.0)
			draw_rect(Rect2(c.x - u * 0.14, c.y - u * 0.30, u * 0.28, u * 0.60), TacticalTheme.COL_EMERALD, true)
			draw_rect(Rect2(c.x - u * 0.30, c.y - u * 0.14, u * 0.60, u * 0.28), TacticalTheme.COL_EMERALD, true)
		"throwable":
			draw_circle(c + Vector2(0, u * 0.12), u * 0.46, fg)
			draw_rect(Rect2(c.x - u * 0.20, c.y - u * 0.64, u * 0.40, u * 0.32), fg, true)
			draw_line(c + Vector2(u * 0.20, -u * 0.54), c + Vector2(u * 0.48, -u * 0.32), TacticalTheme.COL_AMBER, 2.2, true)
		"flashlight":
			draw_rect(Rect2(c.x - u * 0.65, c.y - u * 0.20, u * 0.72, u * 0.40), fg, true)
			draw_line(c + Vector2(u * 0.16, -u * 0.16), c + Vector2(u * 0.78, -u * 0.48), TacticalTheme.COL_CYAN if is_active else fg, 2.0, true)
			draw_line(c + Vector2(u * 0.18, 0.0), c + Vector2(u * 0.85, 0.0), TacticalTheme.COL_CYAN if is_active else fg, 2.0, true)
			draw_line(c + Vector2(u * 0.16, u * 0.16), c + Vector2(u * 0.78, u * 0.48), TacticalTheme.COL_CYAN if is_active else fg, 2.0, true)
		"fpp_tpp":
			draw_arc(c, u * 0.52, 0.0, TAU, 20, fg, 2.0, true)
			draw_circle(c, u * 0.20, TacticalTheme.COL_CYAN)
		"scope_adjust":
			draw_arc(c, u * 0.78, 0.0, TAU, 24, TacticalTheme.COL_AMBER if is_active else fg, 2.0, true)
			draw_line(c + Vector2(0, -u * 0.95), c + Vector2(0, -u * 0.55), fg, 2.0, true)
			draw_line(c + Vector2(0, u * 0.55), c + Vector2(0, u * 0.95), fg, 2.0, true)
		"quick_scope":
			draw_rect(Rect2(c.x - u * 0.62, c.y - u * 0.28, u * 1.24, u * 0.48), fg, false, 2.0)
			draw_line(c + Vector2(-u * 0.4, u * 0.34), c + Vector2(u * 0.4, u * 0.34), fg, 2.0, true)
		"skill":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(u * 0.15, -u * 0.82),
				c + Vector2(-u * 0.38, u * 0.06),
				c + Vector2(u * 0.06, u * 0.06),
				c + Vector2(-u * 0.18, u * 0.84),
				c + Vector2(u * 0.42, -u * 0.12),
				c + Vector2(-u * 0.02, -u * 0.12)
			]), TacticalTheme.COL_CYAN if cooldown_ratio <= 0.01 else Color(0.6, 0.7, 0.8, 0.6))
		"interact":
			draw_rect(Rect2(c.x - u * 0.58, c.y - u * 0.42, u * 1.16, u * 0.84), fg, false, 2.2)
			draw_line(c + Vector2(-u * 0.58, 0), c + Vector2(u * 0.58, 0), TacticalTheme.COL_AMBER, 2.0, true)
		"joystick":
			draw_arc(c, r * 0.88, 0.0, TAU, 36, Color(1, 1, 1, 0.25), 2.0, true)
			draw_circle(c, r * 0.38, Color(1, 1, 1, 0.18))
			draw_arc(c, r * 0.38, 0.0, TAU, 24, Color(1, 1, 1, 0.55), 1.8, true)

	# Crisp sub-tag / count pill
	var fnt := get_theme_default_font()
	if fnt != null:
		if sub_text != "":
			draw_string(fnt, Vector2(0, size.y - 6.0), sub_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, fg)
		if badge_text != "":
			var bpos := Vector2(size.x - 14.0, 12.0)
			draw_circle(bpos, 10.0, TacticalTheme.COL_AMBER)
			draw_string(fnt, Vector2(bpos.x - 10.0, bpos.y + 4.0), badge_text, HORIZONTAL_ALIGNMENT_CENTER, 20.0, 10, Color("120D04"))

func set_state(active: bool, badge: String = "", sub: String = "", cd: float = 0.0) -> void:
	is_active = active
	badge_text = badge
	sub_text = sub
	cooldown_ratio = cd
	queue_redraw()
