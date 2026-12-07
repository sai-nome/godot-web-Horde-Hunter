extends Control

# Drawn in normalized coordinates so the title remains independent of resolution.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color("09051b"))
	# Layers of translucent violet create a soft central glow without textures.
	for i in 12:
		var width := w * (0.18 + i * 0.055)
		draw_rect(Rect2((w - width) * 0.5, 0, width, h), Color(0.23, 0.08, 0.50, 0.035))
	# Receding corridor and neon light strips frame the menu.
	for side in [-1.0, 1.0]:
		for i in 5:
			var x: float = w * (0.5 + side * (0.23 + i * 0.052))
			var bottom_x: float = w * (0.5 + side * (0.29 + i * 0.055))
			draw_line(Vector2(x, h * 0.15), Vector2(bottom_x, h * 0.88), Color(0.24, 0.13, 0.45, 0.55), maxf(2.0, w * 0.004))
		var neon_x: float = w * (0.5 + side * 0.275)
		for glow in range(4, 0, -1):
			draw_line(Vector2(neon_x, h * 0.28), Vector2(neon_x, h * 0.79), Color(0.97, 0.08, 0.68, 0.025), glow * 5.0)
		draw_line(Vector2(neon_x, h * 0.28), Vector2(neon_x, h * 0.79), Color(1.0, 0.20, 0.72, 0.8), 2.0)
	# Sparse stars and a foreground crowd suggest the horde without hiding text.
	for i in 55:
		var x := fposmod(float(i * 137 + 47), 1000.0) / 1000.0 * w
		var y := fposmod(float(i * 83 + 19), 690.0) / 1000.0 * h
		draw_circle(Vector2(x, y), 1.0 + float(i % 3) * 0.5, Color(0.54, 0.65, 1.0, 0.35))
	for i in 38:
		var x := float(i) / 37.0 * w
		var radius := w * (0.024 + float((i * 7) % 11) * 0.0013)
		var y := h * (0.98 - float((i * 7) % 13) * 0.003)
		draw_circle(Vector2(x, y), radius, Color(0.025, 0.016, 0.075, 0.96))
	draw_rect(Rect2(0, h * 0.975, w, h * 0.025), Color("060413"))
