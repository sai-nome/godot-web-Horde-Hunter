extends CharacterBody2D
const Geometry = preload("res://scripts/attack_geometry.gd")
const Characters = preload("res://scripts/characters.gd")
const CharacterPortrait = preload("res://scripts/character_portrait.gd")
var character_index := 0
var facing := Vector2.UP
const SHIELD_RADIUS := 17.0
const DODGE_DURATION := 0.24
const DODGE_SPEED := 520.0
const DODGE_COOLDOWN := 0.5
var dodge_remaining := 0.0
var dodge_cooldown := 0.0
var dodge_direction := Vector2.UP
var charge_scale := 1.0
@export var speed: float = 180.0
@export var attack_radius: float = 80.0
@export var starting_max_hp: int = 100
@export var invulnerability_duration: float = 1.0
var max_hp: int
var hp: int
var invulnerability_remaining := 0.0
var map_index := 0
signal health_depleted
signal damaged
func _ready() -> void:
	max_hp = starting_max_hp
	hp = max_hp
func _physics_process(delta: float) -> void:
	invulnerability_remaining = maxf(0.0, invulnerability_remaining - delta)
	dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
	queue_redraw()
	if character_index == 4:
		aim_towards(get_global_mouse_position())
	if dodge_remaining > 0.0:
		velocity = dodge_direction * DODGE_SPEED
		move_and_slide()
		dodge_remaining = maxf(0.0, dodge_remaining - delta)
		return
	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * speed
	if character_index != 4 and not velocity.is_zero_approx():
		facing = velocity.normalized()
	move_and_slide()
func aim_towards(world_position: Vector2) -> void:
	if character_index != 4:
		return
	var offset := world_position - global_position
	if not offset.is_zero_approx():
		facing = offset.normalized()
func start_dodge() -> bool:
	if character_index != 4 or dodge_cooldown > 0.0 or hp <= 0:
		return false
	var input_direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	dodge_direction = input_direction.normalized() if not input_direction.is_zero_approx() else facing
	dodge_remaining = DODGE_DURATION
	dodge_cooldown = DODGE_COOLDOWN
	return true
func blocks_enemy(enemy_position: Vector2) -> bool:
	if character_index != 1:
		return false
	var to_enemy := enemy_position - global_position
	return to_enemy.is_zero_approx() or facing.dot(to_enemy.normalized()) >= 0.0
func take_damage(amount: int) -> bool:
	if hp <= 0 or invulnerability_remaining > 0.0 or dodge_remaining > 0.0 or amount <= 0:
		return false
	hp = maxi(0, hp - amount)
	invulnerability_remaining = invulnerability_duration
	damaged.emit()
	if hp == 0:
		health_depleted.emit()
	return true
func heal(amount: int) -> void:
	hp = mini(max_hp, hp + maxi(amount, 0))
func _draw() -> void:
	var guide := Color(0.22, 0.18, 0.75) if map_index == 2 else Color(0.4, 0.8, 1.0)
	var shape: String = Characters.ROSTER[character_index].shape
	var fill := Color(guide.r, guide.g, guide.b, 0.10)
	var outline := Color(guide.r, guide.g, guide.b, 0.5)
	if shape == "lightning":
		var offset := Geometry.target(global_position, get_global_mouse_position()) - global_position
		draw_set_transform(offset)
		Geometry.draw_shape(self, shape, attack_radius * charge_scale, facing, fill, outline)
		draw_set_transform(Vector2.ZERO)
	else:
		Geometry.draw_shape(self, shape, attack_radius, facing, fill, outline)
	if character_index == 1:
		draw_arc(Vector2.ZERO, SHIELD_RADIUS, facing.angle() - PI / 2.0, facing.angle() + PI / 2.0, 24, Color(0.45, 0.9, 1.0, 0.9), 3.0)
	if dodge_remaining > 0.0:
		draw_line(-dodge_direction * 24.0, Vector2.ZERO, Color(1.0, 0.82, 0.3, 0.7), 7.0)
	if invulnerability_remaining <= 0.0 or fmod(invulnerability_remaining, 0.2) < 0.1:
		CharacterPortrait.draw_character(self, character_index, Characters.ROSTER[character_index].color)
