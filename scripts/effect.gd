extends Node2D
const Geometry = preload("res://scripts/attack_geometry.gd")
const UI_FONT = preload("res://assets/fonts/MPLUSRounded1c-Bold.ttf")
var kind := "shockwave"
var duration := 0.25
var age := 0.0
var radius := 80.0
var shape := "circle"
var facing := Vector2.UP
var message := ""
var tier := 0
var detail := 1
var map_index := 0
func _process(delta: float) -> void:
	age += delta
	if age >= duration:
		queue_free()
	else:
		queue_redraw()
func _draw() -> void:
	var t := age / duration
	if kind == "shockwave":
		var wave_color := Color(0.22, 0.18, 0.75) if map_index == 2 else Color(0.35, 0.85, 1.0)
		draw_circle(Vector2.ZERO, radius * (0.5 + 0.5 * t), Color(wave_color.r, wave_color.g, wave_color.b, 0.22 * (1.0 - t)))
		draw_arc(Vector2.ZERO, radius * (0.5 + 0.5 * t), 0, TAU, 64, Color(wave_color.r, wave_color.g, wave_color.b, 1.0 - t), 7.0)
		draw_arc(Vector2.ZERO, radius * (0.28 + 0.52 * t), 0, TAU, 48, Color(wave_color.r, wave_color.g, wave_color.b, 0.75 * (1.0 - t)), 3.0)
		for i in 6 + detail * 3:
			var direction := Vector2.from_angle(TAU * i / float(6 + detail * 3))
			var start := direction * radius * (0.35 + 0.55 * t)
			draw_line(start, start + direction * (12.0 + 10.0 * (1.0 - t)), Color(wave_color.r, wave_color.g, wave_color.b, 0.85 * (1.0 - t)), 2.5)
	elif kind == "attack_shape":
		var color := Color(1.0, 0.82, 0.28) if shape == "lightning" else Color(0.6, 0.9, 1.0)
		Geometry.draw_shape(self, shape, radius, facing, Color(color.r, color.g, color.b, 0.28 * (1.0 - t)), Color(color.r, color.g, color.b, 1.0 - t))
		if shape == "lightning":
			var bolt := PackedVector2Array([Vector2(5,-90),Vector2(-8,-48),Vector2(4,-48),Vector2(-5,-10),Vector2(12,-56),Vector2(0,-56)])
			draw_colored_polygon(bolt, Color(1.0, 0.96, 0.55, 1.0 - t))
	elif kind == "explosion":
		draw_circle(Vector2.ZERO, radius * (0.5 + 0.5 * t), Color(1.0, 0.48, 0.08, 0.20 * (1.0 - t)))
		draw_arc(Vector2.ZERO, radius * (0.5 + 0.5 * t), 0, TAU, 64, Color(1.0, 0.65, 0.18, 1.0 - t), 4.0)
		draw_arc(Vector2.ZERO, radius * (0.25 + 0.5 * t), 0, TAU, 32, Color(1.0, 0.85, 0.34, 0.7 * (1.0 - t)), 2.0)
	elif kind == "death":
		for i in range(6):
			var offset := Vector2.RIGHT.rotated(TAU * i / 6.0) * (5.0 + t * 20.0)
			draw_circle(offset, 3.0 * (1.0 - t), Color(1.0, 0.4, 0.3, 1.0 - t))
	elif kind == "celebration":
		var color := Color(1.0, 0.75, 0.22, 1.0 - t) if tier >= 3 else Color(0.35, 0.85, 1.0, 1.0 - t)
		if tier >= 4:
			color = Color(1.0, 0.42, 0.16, 1.0 - t)
		for ring in range(1, mini(tier + 1, 5)):
			var ring_radius := (40.0 + ring * 20.0) * (0.5 + t)
			draw_arc(Vector2.ZERO, ring_radius, 0, TAU, 64, Color(color.r, color.g, color.b, 0.7 * (1.0 - t)), 3.0)
		var sparks := 8 + tier * 3 + detail * 3
		for i in sparks:
			var angle := TAU * i / float(sparks) + float(i % 3) * 0.13
			var direction := Vector2.from_angle(angle)
			var distance := 25.0 + t * (95.0 + float(i % 4) * 16.0)
			var pos := direction * distance
			draw_line(pos, pos + direction * (12.0 + tier * 3.0), Color(color.r, color.g, color.b, 0.9 * (1.0 - t)), 2.0 + tier * 0.4)
		var font_size := 28 if tier < 3 else (38 if tier == 3 else 44)
		draw_multiline_string(UI_FONT, Vector2(-230, -70 - 20 * t), message, HORIZONTAL_ALIGNMENT_CENTER, 460, font_size, -1, color)
	else:
		draw_multiline_string(UI_FONT, Vector2(-140, -45 - t * 35), message, HORIZONTAL_ALIGNMENT_CENTER, 280, 18, -1, Color(0.85, 0.97, 1.0, 1.0 - t))
