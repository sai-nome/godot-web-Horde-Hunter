extends Control

var map_index := 0
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
func _draw() -> void:
	var ground: Color = [Color("42723c"), Color("b58a51"), Color("a5c8d0")][map_index]
	var obstacle: Color = [Color("173f24"), Color("694329"), Color("577885")][map_index]
	draw_rect(Rect2(Vector2.ZERO, size), ground)
	var layouts := [
		[Rect2(.08, .10, .27, .25), Rect2(.08, .65, .27, .25), Rect2(.67, .22, .21, .25)],
		[Rect2(.10, .10, .30, .24), Rect2(.10, .66, .30, .24), Rect2(.62, .15, .22, .28), Rect2(.70, .65, .20, .19)],
		[Rect2(.12, .14, .22, .28), Rect2(.12, .62, .22, .24), Rect2(.65, .12, .25, .24), Rect2(.65, .64, .25, .24)],
	]
	for area in layouts[map_index]:
		draw_rect(Rect2(area.position * size, area.size * size), obstacle)
		if map_index == 0:
			var pos: Vector2 = (area.position + area.size * .5) * size
			draw_circle(pos, minf(area.size.x * size.x, area.size.y * size.y) * .3, Color("2e6837"))
	var center := size * .5
	draw_circle(center, minf(size.x, size.y) * .09, Color("63c9ff"))
	for point in [Vector2(.46, .25), Vector2(.62, .48), Vector2(.48, .76)]:
		draw_rect(Rect2(point * size - Vector2(4, 4), Vector2(8, 8)), Color("ee515b"))
