extends Control
var progress := 0.0:
 set(value):
  progress = value
  queue_redraw()
func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
func _draw() -> void:
 var t := clampf(progress, 0.0, 1.0)
 var alpha := (1.0 - t) * (1.0 - t)
 var center := Vector2(size.x * 0.5, 72.0)
 var radius := 25.0 + 240.0 * t
 draw_circle(center, radius * 0.65, Color(1.0, 0.76, 0.20, 0.12 * alpha))
 for ring in 3:
  draw_arc(center, radius * (0.55 + 0.23 * ring), 0.0, TAU, 72, Color(1.0, 0.79 + 0.08 * ring, 0.30, alpha * (0.8 - ring * 0.17)), 5.0 - ring)
 for i in 24:
  var direction := Vector2.from_angle(TAU * i / 24.0 + 0.12)
  var start := center + direction * radius * (0.55 + 0.15 * (i % 3))
  draw_line(start, start + direction * (12.0 + 30.0 * (1.0 - t)), Color(1.0, 0.85, 0.42, alpha), 2.0 + float(i % 2))
