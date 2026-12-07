extends Control
var page := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 110)
	resized.connect(queue_redraw)

func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.5)
	if page == 1:
		for i in 5:
			var pos := center + Vector2((i - 2) * 55, 0)
			draw_circle(pos, 20, [Color("2e8ad1"), Color("ed6d58"), Color("72cb84"), Color("bd85ed"), Color("f1bd50")][i])
			draw_circle(pos + Vector2(0, -5), 6, Color(0.9, 0.96, 1.0))
		return
	if page == 4:
		draw_circle(center + Vector2(-100, 0), 15, Color("f6a44e"))
		draw_arc(center + Vector2(-100, 0), 35, 0, TAU, 40, Color(1.0, 0.7, 0.3, 0.8), 3.0)
		for x in [0, 42, 84]:
			draw_rect(Rect2(center + Vector2(x - 8, -8), Vector2(16, 16)), Color("f16d73"))
		return
	if page == 5:
		draw_arc(center, 42, 0, TAU, 48, Color("68b6ff"), 4.0)
		draw_line(center, center + Vector2(0, -28), Color.WHITE, 3.0)
		draw_line(center, center + Vector2(22, 8), Color.WHITE, 3.0)
		return
	var visual_page := [0, 0, 1, 2, 0, 3, 3][page] as int
	if visual_page == 1:
		for group in 2:
			var origin := center + Vector2(-125 if group == 0 else 125, 0)
			draw_arc(origin, 43, 0, TAU, 48, Color(0.38, 0.89, 1.0, 0.75), 2.0, true)
			draw_circle(origin, 9, Color(0.25, 0.68, 1.0))
			var count := 5 if group == 0 else 20
			for i in count:
				var angle := TAU * float(i) / count
				var distance := 26.0 if group == 0 else (23.0 if i % 2 == 0 else 37.0)
				var p := origin + Vector2.from_angle(angle) * distance
				draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color(1.0, 0.30, 0.34))
		return
	if visual_page == 2:
		for i in 3:
			var pos := center + Vector2((i - 1) * 112 - 49, -43)
			draw_rect(Rect2(pos, Vector2(98, 86)), Color(0.12, 0.10, 0.25))
			draw_rect(Rect2(pos, Vector2(98, 86)), Color(0.47, 0.88, 1.0), false, 2.0)
			draw_circle(pos + Vector2(49, 28), 10, Color(0.95, 0.72, 0.27))
			draw_line(pos + Vector2(17, 57), pos + Vector2(81, 57), Color(0.65, 0.75, 0.93), 3.0)
			draw_line(pos + Vector2(27, 69), pos + Vector2(71, 69), Color(0.45, 0.56, 0.75), 2.0)
		return
	if visual_page == 3:
		var panel := Rect2(center - Vector2(150, 48), Vector2(300, 96))
		draw_rect(panel, Color(0.12, 0.10, 0.25))
		draw_rect(panel, Color(0.90, 0.70, 0.30), false, 2.0)
		for i in 3:
			draw_line(center + Vector2(-95, -23 + 23 * i), center + Vector2(95 - 18 * i, -23 + 23 * i), Color(0.65, 0.80, 0.95), 4.0)
		return
	# Player and attack radius use the same colors as the game.
	draw_circle(center, 32, Color(0.25, 0.80, 1.0, 0.12))
	draw_arc(center, 32, 0, TAU, 48, Color(0.38, 0.89, 1.0, 0.8), 2.0, true)
	draw_circle(center, 12, Color(0.25, 0.68, 1.0))
	for offset in [Vector2(-72, -14), Vector2(-61, 20), Vector2(61, -20), Vector2(75, 12)]:
		draw_rect(Rect2(center + offset - Vector2(7, 7), Vector2(14, 14)), Color(1.0, 0.30, 0.34))
	for side in [-1.0, 1.0]:
		var start: Vector2 = center + Vector2(side * 51, 0)
		var end: Vector2 = center + Vector2(side * 38, 0)
		draw_line(start, end, Color(1.0, 0.73, 0.39), 2.0, true)
		draw_line(end, end + Vector2(side * 5, -4), Color(1.0, 0.73, 0.39), 2.0, true)
		draw_line(end, end + Vector2(side * 5, 4), Color(1.0, 0.73, 0.39), 2.0, true)
