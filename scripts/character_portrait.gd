extends Control
const Characters = preload("res://scripts/characters.gd")
var character_index := 0
var locked := false
func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
func _draw() -> void:
 var center := size * 0.5
 var color: Color = Color("151323") if locked else Characters.ROSTER[character_index].color
 draw_circle(center, minf(size.x, size.y) * 0.44, Color(0.05, 0.06, 0.13, 0.75))
 draw_set_transform(center, 0.0, Vector2(3.7, 3.7))
 draw_character(self, character_index, color, locked)
 draw_set_transform(Vector2.ZERO)
static func draw_character(canvas: CanvasItem, index: int, color: Color, silhouette: bool = false) -> void:
 var dark := color.darkened(0.62) if not silhouette else color
 var light := color.lightened(0.55) if not silhouette else color
 canvas.draw_circle(Vector2.ZERO, 12.0, dark)
 canvas.draw_colored_polygon(PackedVector2Array([Vector2(-8, 8), Vector2(-6, -3), Vector2(0, -7), Vector2(6, -3), Vector2(8, 8), Vector2(0, 11)]), color)
 canvas.draw_circle(Vector2(0, -5), 5.0, light)
 if index == 1:
  canvas.draw_colored_polygon(PackedVector2Array([Vector2(-10,-4),Vector2(-6,-12),Vector2(-2,-7),Vector2(2,-7),Vector2(6,-12),Vector2(10,-4)]), color)
 elif index == 2:
  canvas.draw_colored_polygon(PackedVector2Array([Vector2(-10,-6),Vector2(0,-15),Vector2(10,-6)]), color)
 elif index == 3:
  canvas.draw_colored_polygon(PackedVector2Array([Vector2(-9,-7),Vector2(1,-16),Vector2(8,-7)]), color)
 elif index == 4:
  canvas.draw_colored_polygon(PackedVector2Array([Vector2(-8,-7),Vector2(-8,-13),Vector2(-3,-10),Vector2(0,-15),Vector2(3,-10),Vector2(8,-13),Vector2(8,-7)]), color)
 if not silhouette:
  canvas.draw_line(Vector2(-4,-5), Vector2(4,-5), dark, 2.0)
  canvas.draw_line(Vector2(6,5), Vector2(9,-5), light, 2.0)
