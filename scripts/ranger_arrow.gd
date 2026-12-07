extends Node2D
signal hit(enemy: Node, arrow: Node)
signal finished(arrow: Node)
const SPEED := 650.0
const MAX_DISTANCE := 560.0
var direction := Vector2.UP
var traveled := 0.0
var enemies: Node
var hit_ids: Dictionary = {}
var transaction: Dictionary = {}
func _physics_process(delta: float) -> void:
 var start := global_position
 var step := minf(SPEED * delta, MAX_DISTANCE - traveled)
 var target := start + direction * step
 var space := get_world_2d().direct_space_state
 var query := PhysicsRayQueryParameters2D.create(start, target, 1)
 var collision := space.intersect_ray(query)
 if not collision.is_empty(): target = collision.position
 var segment := target - start
 for enemy in enemies.get_children():
  if enemy.dead or enemy.is_queued_for_deletion() or hit_ids.has(enemy.get_instance_id()): continue
  var t := clampf((enemy.global_position-start).dot(segment) / maxf(segment.length_squared(), 0.0001), 0.0, 1.0)
  if enemy.global_position.distance_squared_to(start + segment*t) <= pow(enemy.half_size + 4.0, 2):
   hit_ids[enemy.get_instance_id()] = true
   hit.emit(enemy, self)
 global_position = target
 traveled += step
 if traveled >= MAX_DISTANCE or not collision.is_empty():
  finished.emit(self)
  queue_free()
func _draw() -> void:
 draw_line(-direction * 18.0, direction * 6.0, Color("d9f8ff"), 3.0)
 draw_line(direction * 6.0, -direction.orthogonal() * 4.0, Color("86dbff"), 2.0)
 draw_line(direction * 6.0, direction.orthogonal() * 4.0, Color("86dbff"), 2.0)
