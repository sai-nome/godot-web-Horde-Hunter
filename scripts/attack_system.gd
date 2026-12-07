class_name AttackSystem
extends RefCounted
const Geometry = preload("res://scripts/attack_geometry.gd")
var no_cooldown := false
var cooldown_duration: float = 8.0
var cooldown_remaining: float = 0.0
var damage: int = 100
var last_explosions: Array = []
var chain_kills := 0
var last_hits := 0
func tick(delta: float) -> void:
	cooldown_remaining = maxf(0.0, cooldown_remaining - delta)
func attack(center: Vector2, radius: float, enemies: Node, wave_damage: int = -1, consume_cooldown: bool = true, radius_scale: float = 1.0, damage_scale: float = 1.0, shape: String = "circle", facing: Vector2 = Vector2.UP) -> Array:
	last_explosions.clear()
	chain_kills = 0
	last_hits = 0
	if consume_cooldown and cooldown_remaining > 0.0:
		return []
	if consume_cooldown:
		cooldown_remaining = 0.0 if no_cooldown else cooldown_duration
	var actual_damage := damage if wave_damage < 0 else wave_damage
	var killed_positions: Array = []
	var explosion_queue: Array = []
	var snapshot := enemies.get_children()
	for enemy in snapshot:
		if not enemy.dead and not enemy.is_queued_for_deletion() and Geometry.contains(shape, enemy.global_position - center, radius, facing):
			last_hits += 1
			if enemy.take_damage(actual_damage):
				register_kill(enemy, killed_positions, explosion_queue, false)
	resolve_explosions(snapshot, killed_positions, explosion_queue, radius_scale, damage_scale)
	return killed_positions
func hit_target(enemy: Node, enemies: Node, wave_damage: int, radius_scale: float = 1.0) -> Array:
	last_explosions.clear()
	chain_kills = 0
	last_hits = 0
	var killed: Array = []
	var queue: Array = []
	if not enemy.dead and not enemy.is_queued_for_deletion():
		last_hits = 1
		if enemy.take_damage(wave_damage):
			register_kill(enemy, killed, queue, false)
	resolve_explosions(enemies.get_children(), killed, queue, radius_scale, 1.0)
	return killed
func detonate(enemy: Node, enemies: Node, radius_scale: float = 1.0, damage_scale: float = 1.0) -> Array:
	last_explosions.clear()
	chain_kills = 0
	last_hits = 0
	var killed_positions: Array = []
	var explosion_queue: Array = []
	if not enemy.dead and not enemy.is_queued_for_deletion() and enemy.take_damage(enemy.hp):
		register_kill(enemy, killed_positions, explosion_queue, false)
	resolve_explosions(enemies.get_children(), killed_positions, explosion_queue, radius_scale, damage_scale)
	return killed_positions
func resolve_explosions(snapshot: Array, killed_positions: Array, explosion_queue: Array, radius_scale: float, damage_scale: float) -> void:
	var next := 0
	while next < explosion_queue.size():
		var exploder = explosion_queue[next]
		next += 1
		if exploder.explosion_processed:
			continue
		exploder.explosion_processed = true
		var origin: Vector2 = exploder.global_position
		last_explosions.append(origin)
		for enemy in snapshot:
			if enemy.dead or enemy.is_queued_for_deletion():
				continue
			if enemy.global_position.distance_squared_to(origin) <= pow(exploder.EXPLOSION_RADIUS * radius_scale, 2):
				if enemy.take_damage(roundi(exploder.EXPLOSION_DAMAGE * damage_scale)):
					chain_kills += 1
					register_kill(enemy, killed_positions, explosion_queue, true)
func register_kill(enemy: Node, killed: Array, explosions: Array, chained: bool) -> void:
	killed.append({"position": enemy.global_position, "base_score": enemy.base_score, "chained": chained})
	if enemy.enemy_type == "exploder" and not enemy.explosion_processed:
		explosions.append(enemy)
