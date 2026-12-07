extends Control
func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
func _draw() -> void:
 var points := PackedVector2Array([Vector2(1,3),Vector2(7,8),Vector2(12,1),Vector2(17,8),Vector2(23,3),Vector2(20,16),Vector2(4,16)])
 draw_colored_polygon(points, Color("ffd45a"))
 points.append(points[0])
 draw_polyline(points, Color("fff3b0"), 1.5)
 draw_line(Vector2(4,19), Vector2(20,19), Color("ffd45a"), 2.0)
