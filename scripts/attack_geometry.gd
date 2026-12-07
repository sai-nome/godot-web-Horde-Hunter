extends RefCounted
const FAN_HALF_ANGLE := PI / 3.0
const LINE_HALF_WIDTH_RATIO := 0.22
const CROSS_HALF_WIDTH_RATIO := 0.24
const LIGHTNING_REACH := 320.0
static func target(origin: Vector2, mouse: Vector2) -> Vector2:
 return origin + (mouse - origin).limit_length(LIGHTNING_REACH)
static func contains(shape: String, offset: Vector2, radius: float, facing: Vector2) -> bool:
 if shape == "circle" or shape == "lightning":
  return offset.length_squared() <= radius * radius
 var local := offset.rotated(-facing.angle())
 if shape == "cross":
  var cross_offset := local - Vector2(radius, 0.0)
  return (absf(cross_offset.x) <= radius and absf(cross_offset.y) <= radius * CROSS_HALF_WIDTH_RATIO) or (absf(cross_offset.y) <= radius and absf(cross_offset.x) <= radius * CROSS_HALF_WIDTH_RATIO)
 if shape == "line":
  return local.x >= 0.0 and local.x <= radius and absf(local.y) <= radius * LINE_HALF_WIDTH_RATIO
 if shape == "fan":
  return offset.length_squared() <= radius * radius and (offset.is_zero_approx() or absf(local.angle()) <= FAN_HALF_ANGLE)
 return false
static func draw_shape(canvas: CanvasItem, shape: String, radius: float, facing: Vector2, fill: Color, outline: Color) -> void:
 if shape == "circle" or shape == "lightning":
  canvas.draw_circle(Vector2.ZERO, radius, fill)
  canvas.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, outline, 2.0)
 elif shape == "cross":
  var w := radius * CROSS_HALF_WIDTH_RATIO
  var points := PackedVector2Array([Vector2(-w,-radius),Vector2(w,-radius),Vector2(w,-w),Vector2(radius,-w),Vector2(radius,w),Vector2(w,w),Vector2(w,radius),Vector2(-w,radius),Vector2(-w,w),Vector2(-radius,w),Vector2(-radius,-w),Vector2(-w,-w)])
  for i in points.size():
   points[i] = (points[i] + Vector2(radius, 0.0)).rotated(facing.angle())
  canvas.draw_colored_polygon(points, fill)
  points.append(points[0])
  canvas.draw_polyline(points, outline, 2.0)
 elif shape == "line":
  var w := radius * LINE_HALF_WIDTH_RATIO
  var pts := PackedVector2Array([Vector2(0,-w), Vector2(radius,-w), Vector2(radius,w), Vector2(0,w)])
  for i in pts.size():
   pts[i] = pts[i].rotated(facing.angle())
  canvas.draw_colored_polygon(pts, fill)
  pts.append(pts[0])
  canvas.draw_polyline(pts, outline, 2.0)
 elif shape == "fan":
  var pts := PackedVector2Array([Vector2.ZERO])
  for i in 25:
   pts.append(Vector2.from_angle(facing.angle() - FAN_HALF_ANGLE + 2.0 * FAN_HALF_ANGLE * i / 24.0) * radius)
  canvas.draw_colored_polygon(pts, fill)
  pts.append(Vector2.ZERO)
  canvas.draw_polyline(pts, outline, 2.0)
