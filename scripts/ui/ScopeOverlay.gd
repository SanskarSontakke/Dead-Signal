class_name ScopeOverlay
extends Control

var optic_id: String = "red_dot"
var active: bool = false
var current_zoom: float = 1.25

func set_optic(oid: String, is_ads: bool, zoom: float) -> void:
	optic_id = oid
	active = is_ads
	current_zoom = zoom
	visible = is_ads
	queue_redraw()

func _draw() -> void:
	if not active:
		return
	var c := size * 0.5
	var col := GameCatalog.get_reticle_color(str(SettingsManager.get_val("reticle_color", "Red")))
	var dark := Color(0.02, 0.03, 0.04, 0.94)
	var min_dim := minf(size.x, size.y)

	match optic_id:
		"iron":
			draw_line(c + Vector2(0, 2), c + Vector2(0, 18), Color(0.95, 0.97, 1.0, 0.9), 2.5, true)
			draw_line(c + Vector2(-18, 0), c + Vector2(-5, 0), Color(0.95, 0.97, 1.0, 0.8), 2.0, true)
			draw_line(c + Vector2(5, 0), c + Vector2(18, 0), Color(0.95, 0.97, 1.0, 0.8), 2.0, true)
		"red_dot":
			# Wide open peripheral vision — no black border!
			draw_circle(c, 3.2, col)
			draw_arc(c, 28.0, 0.0, TAU, 36, Color(0.1, 0.14, 0.18, 0.55), 3.0, true)
		"holo":
			# EOTech concentric circle + 4 ticks + fine center dot
			draw_circle(c, 2.2, col)
			draw_arc(c, 22.0, 0.0, TAU, 36, col, 1.6, true)
			for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c + dir * 22.0, c + dir * 31.0, col, 1.8, true)
			draw_rect(Rect2(c.x - 42, c.y - 34, 84, 68), Color(0.08, 0.10, 0.12, 0.55), false, 3.0)
		"2x", "3x", "4x", "6x", "8x":
			var r := min_dim * (0.38 if optic_id == "2x" else (0.41 if optic_id == "3x" else 0.44))
			# Full peripheral vignette outside tube
			var outer := Rect2(Vector2.ZERO, size)
			draw_rect(Rect2(0, 0, c.x - r, size.y), dark, true)
			draw_rect(Rect2(c.x + r, 0, size.x - (c.x + r), size.y), dark, true)
			draw_rect(Rect2(c.x - r, 0, r * 2.0, c.y - r), dark, true)
			draw_rect(Rect2(c.x - r, c.y + r, r * 2.0, size.y - (c.y + r)), dark, true)
			# Circular lens rim mask arcs
			for i in range(6):
				draw_arc(c, r + 14.0 + i * 26.0, 0.0, TAU, 64, dark, 28.0, false)
			draw_arc(c, r, 0.0, TAU, 64, Color(0.08, 0.10, 0.12, 1.0), 6.0, true)

			# Fine tactical crosshairs + bullet-drop BDC stadia ladder
			draw_line(Vector2(c.x - r, c.y), Vector2(c.x - 8, c.y), Color(0.08, 0.10, 0.12, 0.92), 1.6, true)
			draw_line(Vector2(c.x + 8, c.y), Vector2(c.x + r, c.y), Color(0.08, 0.10, 0.12, 0.92), 1.6, true)
			draw_line(Vector2(c.x, c.y - r), Vector2(c.x, c.y - 8), Color(0.08, 0.10, 0.12, 0.92), 1.4, true)
			draw_line(Vector2(c.x, c.y + 8), Vector2(c.x, c.y + r), Color(0.08, 0.10, 0.12, 0.92), 1.6, true)
			draw_circle(c, 2.4, col)

			# Calibrated drop ticks (100m, 200m, 300m)
			var fnt := get_theme_default_font()
			for i in range(1, 5):
				var ty := c.y + float(i) * (20.0 if optic_id != "8x" else 24.0)
				var tw := 14.0 - float(i) * 2.0
				draw_line(Vector2(c.x - tw, ty), Vector2(c.x + tw, ty), col if i == 1 else Color(0.1, 0.12, 0.14, 0.9), 1.6, true)
				if fnt != null and (optic_id == "4x" or optic_id == "6x" or optic_id == "8x") and i <= 3:
					draw_string(fnt, Vector2(c.x + tw + 6.0, ty + 4.0), "%d" % i, HORIZONTAL_ALIGNMENT_LEFT, 24, 10, Color(0.95, 0.97, 1.0, 0.78))

			if fnt != null and (optic_id == "6x" or optic_id == "8x"):
				draw_string(fnt, Vector2(c.x - 24, c.y - r + 24), "%.1fX" % current_zoom, HORIZONTAL_ALIGNMENT_CENTER, 48, 12, TacticalTheme.COL_AMBER)
			# Suppress unused var warning
			if outer.size.x < 0:
				pass
