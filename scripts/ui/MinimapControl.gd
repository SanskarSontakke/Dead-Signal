class_name MinimapControl
extends Control

func _draw() -> void:
	var c := size * 0.5
	var r := minf(c.x, c.y) - 2.0
	draw_circle(c, r, Color(0.03, 0.05, 0.07, 0.62))
	draw_arc(c, r, 0.0, TAU, 36, Color(0.55, 0.65, 0.78, 0.35), 1.5, true)

	var noise_m: float = float(GameState.hud.get("noise_radius", 2.0))
	var scale_px := 1.45
	var ring_r := clampf(noise_m * scale_px, 6.0, r - 4.0)
	var ring_col := Color(0.96, 0.65, 0.14, 0.78) if noise_m >= 12.0 else Color(0.13, 0.83, 0.93, 0.65)
	draw_arc(c, ring_r, 0.0, TAU, 32, ring_col, 1.5, true)
	draw_circle(c, ring_r, Color(ring_col.r, ring_col.g, ring_col.b, 0.08))

	var ppos: Vector3 = GameState.hud.get("player_pos", Vector3.ZERO)
	for b in GameState.hud.get("blips", []):
		var dx := (float(b["x"]) - ppos.x) * scale_px
		var dz := (float(b["z"]) - ppos.z) * scale_px
		if Vector2(dx, dz).length() > r - 4.0:
			continue
		var col := Color(0.94, 0.27, 0.27) if b.get("type") == "enemy" else Color(0.96, 0.65, 0.14)
		draw_circle(c + Vector2(dx, dz), 3.0, col)

	# Player center dot
	draw_circle(c, 3.5, Color(0.13, 0.83, 0.93))

func _process(_delta: float) -> void:
	queue_redraw()
