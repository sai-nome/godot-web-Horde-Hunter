extends CharacterBody2D
@export var speed: float = 125.0
@export var max_hp: int = 50
@export var contact_damage: int = 10
@export var experience_value: int = 1
@export var base_score: int = 10
@export var self_destruct_distance: float = 600.0
@export var stuck_check_seconds: float = 2.0
@export var stuck_min_motion: float = 10.0
@export var stuck_min_player_distance: float = 60.0
var enemy_type := "normal"
var half_size := 8.0
const EXPLOSION_RADIUS := 100.0
const EXPLOSION_DAMAGE := 100
const DASH_RANGE := 180.0
const WINDUP_DURATION := 0.6
const DASH_DURATION := 0.35
const RECOVERY_DURATION := 0.4
const DASH_COOLDOWN := 3.0
const DASH_SPEED := 320.0
enum ChargerState { CHASE, WINDUP, DASH, RECOVERY }
var charger_state := ChargerState.CHASE
var state_remaining := 0.0
var dash_cooldown := 0.0
var dash_direction := Vector2.RIGHT
var dash_hit_player := false
var explosion_processed := false
signal died(experience: int)
signal fuse_expired(enemy: Node)
var fuse_triggered := false
var hp: int
var target: Node2D
var arena: Node2D
var dead := false
var stuck_elapsed := 0.0
var stuck_origin := Vector2.ZERO
var stuck_active := false
var recovery_sign := 1.0
var shield_orbiting := false
var shield_orbit_sign := 1.0
func configure(type: String) -> void:
	enemy_type = type
	match type:
		"fast":
			max_hp = 35
			speed = 165.0
		"tank":
			max_hp = 200
			speed = 95.0
			experience_value = 2
			base_score = 20
			half_size = 12.0
		"exploder":
			speed = 115.0
		"charger":
			max_hp = 60
			speed = 110.0
			base_score = 15
			half_size = 10.0
		"sand_runner":
			max_hp = 45
			speed = 145.0
		"frost_stalker":
			max_hp = 50
			speed = 110.0
func _ready() -> void:
	hp = max_hp
	stuck_origin = global_position
	stuck_elapsed = randf_range(0.0, 0.6)
	recovery_sign = 1.0 if randi() % 2 == 0 else -1.0
func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or dead:
		return
	if enemy_type == "exploder" and not fuse_triggered and global_position.distance_squared_to(target.global_position) >= self_destruct_distance * self_destruct_distance:
		fuse_triggered = true
		fuse_expired.emit(self)
		return
	if move_around_shield(delta):
		return
	if enemy_type in ["charger", "frost_stalker"]:
		update_charger(delta)
		return
	chase(delta)
func move_around_shield(delta: float) -> bool:
	if not target.has_method("blocks_enemy") or target.character_index != 1:
		shield_orbiting = false
		return false
	var offset: Vector2 = global_position - target.global_position
	var distance := offset.length()
	var radius: float = target.SHIELD_RADIUS + half_size + 2.0
	if shield_orbiting:
		if distance > radius + 80.0 or offset.dot(target.facing) < -radius * 0.3:
			shield_orbiting = false
			return false
	elif distance <= radius + speed * delta and target.blocks_enemy(global_position):
		if is_instance_valid(arena) and not arena.has_clear_path(global_position, target.global_position):
			return false
		shield_orbiting = true
		var side: float = target.facing.cross(offset)
		shield_orbit_sign = signf(side) if absf(side) > 0.01 else (1.0 if get_instance_id() % 2 == 0 else -1.0)
		if enemy_type in ["charger", "frost_stalker"] and charger_state != ChargerState.CHASE:
			charger_state = ChargerState.CHASE
			state_remaining = 0.0
			dash_cooldown = DASH_COOLDOWN
	else:
		return false
	var outward: Vector2 = offset.normalized() if distance > 0.001 else target.facing
	var angle_step := minf(speed * delta / maxf(radius, 1.0), 0.3) * shield_orbit_sign
	var destination: Vector2 = target.global_position + outward.rotated(angle_step) * radius
	var motion := (destination - global_position).limit_length(speed * delta)
	var collision := move_and_collide(motion)
	if collision:
		var slide := collision.get_remainder().slide(collision.get_normal())
		if slide.length_squared() < 0.01:
			shield_orbit_sign = -shield_orbit_sign
		else:
			move_and_collide(slide)
	return true
func chase(delta: float) -> void:
	var goal: Vector2 = target.global_position
	if is_instance_valid(arena):
		goal = arena.next_point(global_position, goal)
	var offset := goal - global_position
	var collision := move_and_collide(offset.normalized() * minf(speed * delta, offset.length()))
	if collision:
		var slide := collision.get_remainder().slide(collision.get_normal())
		if stuck_active and slide.length_squared() < 0.01:
			slide = collision.get_normal().orthogonal() * recovery_sign * speed * delta
		move_and_collide(slide)
	if global_position.distance_to(target.global_position) <= stuck_min_player_distance:
		stuck_elapsed = 0.0
		stuck_origin = global_position
		stuck_active = false
		return
	stuck_elapsed += delta
	if stuck_elapsed >= stuck_check_seconds:
		if global_position.distance_to(stuck_origin) < stuck_min_motion:
			stuck_active = true
			recovery_sign = -recovery_sign
			if is_instance_valid(arena):
				arena.request_repath()
		else:
			stuck_active = false
		stuck_origin = global_position
		stuck_elapsed = 0.0
func update_charger(delta: float) -> void:
	if charger_state != ChargerState.CHASE:
		stuck_elapsed = 0.0
		stuck_origin = global_position
		stuck_active = false
	var remaining := delta
	while remaining > 0.000001:
		if charger_state == ChargerState.CHASE:
			var offset := target.global_position - global_position
			if dash_cooldown <= 0.0 and offset.length_squared() <= DASH_RANGE * DASH_RANGE:
				stuck_elapsed = 0.0
				stuck_active = false
				dash_direction = offset.normalized() if offset.length_squared() > 0.0 else Vector2.RIGHT
				charger_state = ChargerState.WINDUP
				state_remaining = WINDUP_DURATION
				continue
			var chase_step := minf(remaining, dash_cooldown) if dash_cooldown > 0.0 else remaining
			dash_cooldown = maxf(0.0, dash_cooldown - chase_step)
			chase(chase_step)
			remaining -= chase_step
		else:
			var step := minf(remaining, state_remaining)
			if charger_state == ChargerState.DASH:
				var collision := move_and_collide(dash_direction * DASH_SPEED * step)
				if collision:
					state_remaining = step
			elif charger_state == ChargerState.RECOVERY:
				dash_cooldown = maxf(0.0, dash_cooldown - step)
			state_remaining -= step
			remaining -= step
			if state_remaining <= 0.000001:
				match charger_state:
					ChargerState.WINDUP:
						charger_state = ChargerState.DASH
						state_remaining = DASH_DURATION
						dash_hit_player = false
					ChargerState.DASH:
						charger_state = ChargerState.RECOVERY
						state_remaining = RECOVERY_DURATION
						dash_cooldown = DASH_COOLDOWN
					ChargerState.RECOVERY:
						charger_state = ChargerState.CHASE
	queue_redraw()
func can_hit_player() -> bool:
	return not (enemy_type in ["charger", "frost_stalker"] and charger_state == ChargerState.DASH and dash_hit_player)
func current_contact_damage() -> int:
	return 15 if enemy_type == "charger" and charger_state == ChargerState.DASH else contact_damage
func register_player_hit() -> void:
	if enemy_type in ["charger", "frost_stalker"] and charger_state == ChargerState.DASH:
		dash_hit_player = true
func take_damage(amount: int) -> bool:
	if dead:
		return false
	hp -= amount
	if hp <= 0:
		dead = true
		died.emit(experience_value)
		queue_free()
		return true
	return false
func _draw() -> void:
	match enemy_type:
		"sand_runner":
			draw_colored_polygon(PackedVector2Array([Vector2(-10, 8), Vector2(0, -11), Vector2(10, 8)]), Color(0.20, 0.12, 0.43))
			draw_colored_polygon(PackedVector2Array([Vector2(-7, 6), Vector2(0, -7), Vector2(7, 6)]), Color(0.62, 0.18, 0.73))
			draw_circle(Vector2(-3, 2), 1.5, Color.WHITE)
			draw_circle(Vector2(3, 2), 1.5, Color.WHITE)
		"frost_stalker":
			if charger_state == ChargerState.WINDUP:
				draw_line(Vector2.ZERO, dash_direction * 100.0, Color(0.12, 0.25, 0.55, 0.95), 4.0)
			elif charger_state == ChargerState.DASH:
				draw_line(-dash_direction * 30.0, Vector2.ZERO, Color(0.25, 0.35, 0.85, 0.75), 6.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-9, -4), Vector2(0, -10), Vector2(9, -4), Vector2(9, 5), Vector2(0, 10), Vector2(-9, 5)]), Color(0.25, 0.50, 0.9))
			draw_circle(Vector2(-3, 0), 1.5, Color.WHITE)
			draw_circle(Vector2(3, 0), 1.5, Color.WHITE)
		"fast":
			draw_colored_polygon(PackedVector2Array([Vector2(0, -8), Vector2(8, 0), Vector2(0, 8), Vector2(-8, 0)]), Color(1.0, 0.83, 0.18))
			draw_circle(Vector2(-2, -1), 1.5, Color(0.2, 0.13, 0.06))
			draw_circle(Vector2(2, -1), 1.5, Color(0.2, 0.13, 0.06))
		"tank":
			draw_rect(Rect2(-12, -12, 24, 24), Color(0.65, 0.30, 0.86))
			draw_rect(Rect2(-12, -12, 24, 5), Color(0.82, 0.50, 1.0))
			draw_rect(Rect2(-8, -3, 16, 4), Color(0.27, 0.1, 0.37))
			draw_circle(Vector2(-4, -1), 1.5, Color.WHITE)
			draw_circle(Vector2(4, -1), 1.5, Color.WHITE)
		"exploder":
			draw_circle(Vector2.ZERO, 9.0, Color(1.0, 0.47, 0.09))
			draw_circle(Vector2(-3, -3), 3.0, Color(1.0, 0.8, 0.3))
			draw_circle(Vector2(3, 2), 2.0, Color(0.35, 0.12, 0.03))
		"charger":
			if charger_state == ChargerState.WINDUP:
				draw_line(Vector2.ZERO, dash_direction * 100.0, Color(1.0, 0.75, 0.25, 0.9), 3.0)
			elif charger_state == ChargerState.DASH:
				draw_line(-dash_direction * 35.0, Vector2.ZERO, Color(1.0, 0.3, 0.2, 0.55), 8.0)
			var color := Color(1.0, 0.68, 0.20) if charger_state == ChargerState.WINDUP else Color(0.8, 0.12, 0.15)
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -12), Vector2(-4, -7), Vector2(4, -7), Vector2(10, -12), Vector2(9, 9), Vector2(-9, 9)]), color)
			draw_line(Vector2(-5, -2), Vector2(-1, 0), Color(1.0, 0.85, 0.55), 2.0)
			draw_line(Vector2(5, -2), Vector2(1, 0), Color(1.0, 0.85, 0.55), 2.0)
		_:
			draw_rect(Rect2(-8, -8, 16, 16), Color(0.95, 0.24, 0.25))
			draw_rect(Rect2(-8, -8, 16, 4), Color(1.0, 0.48, 0.42))
			draw_circle(Vector2(-3, 0), 1.5, Color(0.2, 0.05, 0.08))
			draw_circle(Vector2(3, 0), 1.5, Color(0.2, 0.05, 0.08))

