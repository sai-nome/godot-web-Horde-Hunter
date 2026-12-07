extends Node
const ENEMY = preload("res://scenes/enemy.tscn")
signal enemy_spawned(enemy: Node)
@export_range(0.01, 10.0, 0.01) var spawn_interval: float = 0.5
@export_range(1, 100, 1) var enemies_per_batch: int = 5
@export var max_enemies: int = 100
@export var min_distance: float = 200.0
@export var max_distance: float = 350.0
@export var angular_spacing: float = 0.12
var player: Node2D
var container: Node2D
var arena: Node2D
var elapsed: float = 0.0
var rng := RandomNumberGenerator.new()
var type_weights := [100, 0, 0, 0, 0]
var map_index := 0
func _ready() -> void:
	rng.randomize()
func _process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(container) or spawn_interval <= 0.0 or enemies_per_batch <= 0:
		return
	var count := living_count()
	if count >= max_enemies:
		elapsed = 0.0
		return
	elapsed += delta
	while elapsed >= spawn_interval and count < max_enemies:
		elapsed -= spawn_interval
		var batch_size := mini(enemies_per_batch, max_enemies - count)
		count += spawn_batch(batch_size)
	if count >= max_enemies:
		elapsed = 0.0
func apply_difficulty(rate: float, maximum: int, weights: Array) -> void:
	if rate > 0.0:
		spawn_interval = float(enemies_per_batch) / rate
	max_enemies = maximum
	type_weights = weights
func choose_type() -> String:
	var total := 0
	for weight in type_weights:
		total += weight
	var roll := rng.randi_range(0, maxi(1, total) - 1)
	var types := ["normal", "fast", "tank", "exploder", "charger"]
	for i in range(types.size()):
		roll -= type_weights[i]
		if roll < 0:
			if i == 0 and map_index > 0:
				return "sand_runner" if map_index == 1 else "frost_stalker"
			return types[i]
	return "normal"
func living_count() -> int:
	var count := 0
	for enemy in container.get_children():
		if not enemy.is_queued_for_deletion():
			count += 1
	return count
func spawn_batch(count: int) -> int:
	# A short arc keeps each wave grouped without overlapping at the default spacing.
	var angle := rng.randf_range(0.0, TAU)
	var distance := rng.randf_range(min_distance, max_distance)
	var spawned := 0
	for i in range(count):
		var offset_angle := (i - (count - 1) / 2.0) * angular_spacing
		for attempt in range(12):
			var candidate_angle := angle + offset_angle if attempt == 0 else rng.randf_range(0.0, TAU)
			var candidate_distance := distance if attempt == 0 else rng.randf_range(min_distance, max_distance)
			var pos := player.global_position + Vector2.RIGHT.rotated(candidate_angle) * candidate_distance
			if not is_instance_valid(arena) or arena.is_spawn_valid(pos, player.global_position):
				spawn_enemy(pos, choose_type())
				spawned += 1
				break
	return spawned
func spawn_enemy(spawn_position: Vector2, type: String = "normal") -> void:
	var enemy = ENEMY.instantiate()
	enemy.configure(type)
	enemy.target = player
	enemy.arena = arena
	enemy.global_position = spawn_position
	container.add_child(enemy)
	enemy_spawned.emit(enemy)
	enemy.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(enemy, "modulate:a", 1.0, 0.3)
