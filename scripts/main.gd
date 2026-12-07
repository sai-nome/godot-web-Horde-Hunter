extends Node2D
const RangerArrow = preload("res://scripts/ranger_arrow.gd")
const Geometry = preload("res://scripts/attack_geometry.gd")
const Characters = preload("res://scripts/characters.gd")
const Effect = preload("res://scripts/effect.gd")
const Score = preload("res://scripts/score_manager.gd")
const Attack = preload("res://scripts/attack_system.gd")
const Progression = preload("res://scripts/progression.gd")
const Hud = preload("res://scripts/game_hud.gd")
const Difficulty = preload("res://scripts/difficulty_manager.gd")
const HighScore = preload("res://scripts/high_score.gd")
const AchievementManager = preload("res://scripts/achievement_manager.gd")
const I18n = preload("res://scripts/i18n.gd")
const Settings = preload("res://scripts/game_settings.gd")
const Sound = preload("res://scripts/sound_manager.gd")
const ARROW_INTERVAL := 10.0
const CHARGE_SECONDS := 2.0
const TIME_LIMIT := 300.0
const EXP_BONUS_10 := 1.05
const EXP_BONUS_30 := 1.10
const IDLE_CLOCK_INTERVAL := 60.0
const IDLE_CLOCK_STEP := 0.5
@onready var player = $Player
@onready var enemies = $Enemies
@onready var effects = $Effects
@onready var spawner = $EnemySpawner
@onready var arena = $Arena
var score = Score.new()
var attack = Attack.new()
var progress = Progression.new()
var difficulty = Difficulty.new()
var high_score = HighScore.new()
var achievements = AchievementManager.new()
var recent_achievements: Array = []
var damage_taken := false
var hud: CanvasLayer
var total_kills := 0
var max_chain_explosions := 0
var survival_time := 0.0
var game_over := false
var selecting_upgrade := false
var current_choices: Array = []
var base_speed: float
var base_radius: float
var base_cooldown: float
var next_attack_id := 0
var active_attack: Dictionary = {}
var free_pending_attacks: Array = []
var settings: Node
var sound: Node
var paused_menu := false
var shake_remaining := 0.0
var shake_amplitude := 0.0
var last_horde := false
var last_final := false
var effect_counter := 0
var state := "TITLE"
var skip_title_for_tests := false
var hitstop_active := false
var hitstop_generation := 0
var selected_map := 0
var selected_character := 0
var arrow_remaining := ARROW_INTERVAL
var charging := false
var charge_elapsed := 0.0
var charge_source := ""
var random_character_selected := false
var idle_kill_seconds := 0.0
var environment_explosion_active := false
var character_selection_ready := false
var no_cooldown_enabled := false
var run_achievements_before: Dictionary = {}
func _ready() -> void:
	I18n.install()
	sound = Sound.new()
	add_child(sound)
	settings = Settings.new()
	add_child(settings)
	if skip_title_for_tests:
		settings.hitstop = false
	setup_input()
	base_speed = player.speed
	base_radius = player.attack_radius
	base_cooldown = attack.cooldown_duration
	spawner.player = player
	spawner.container = enemies
	spawner.arena = arena
	arena.player = player
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = int(arena.ORIGIN.x)
	camera.limit_top = int(arena.ORIGIN.y)
	camera.limit_right = int(-arena.ORIGIN.x)
	camera.limit_bottom = int(-arena.ORIGIN.y)
	arena.rebuild_field(arena.nearest_open_index(player.global_position))
	spawner.enemy_spawned.connect(_on_enemy_spawned)
	player.health_depleted.connect(_on_game_over)
	player.damaged.connect(func(): damage_taken = true; sound.play_sound("hit"))
	high_score.load_score()
	achievements.load_data()
	hud = Hud.new()
	hud.settings = settings
	add_child(hud)
	hud.upgrade_selected.connect(select_upgrade)
	hud.upgrade_transition_finished.connect(_on_upgrade_transition_finished)
	hud.retry_requested.connect(_retry_requested)
	hud.character_selection_requested.connect(show_character_selection)
	hud.character_selected.connect(select_character)
	hud.no_cooldown_toggled.connect(set_no_cooldown)
	hud.map_selection_requested.connect(show_map_selection)
	hud.map_selected.connect(select_map)
	hud.title_requested.connect(return_to_title)
	hud.countdown_finished.connect(_on_countdown_finished)
	hud.settings_opened.connect(func(): state = "SETTINGS")
	hud.pause_shown.connect(func(): state = "PAUSED")
	hud.pause_requested.connect(toggle_pause)
	hud.resume_requested.connect(toggle_pause)
	settings.changed.connect(_on_settings_changed)
	update_hud()
	if skip_title_for_tests:
		state = "PLAYING"
	else:
		return_to_title()
	queue_redraw()
func setup_input() -> void:
	var bindings := {"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT], "move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN], "attack": [KEY_SPACE], "reset_game": [KEY_R]}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)
func _process(delta: float) -> void:
	if state != "PLAYING" or hitstop_active:
		return
	if player.hp <= 0:
		_on_game_over()
		return
	difficulty.tick(minf(advance_idle_clock(delta), maxf(0.0, TIME_LIMIT - difficulty.elapsed)))
	survival_time = difficulty.elapsed
	if difficulty.is_rush_active() and not last_horde:
		sound.play_sound("horde")
	if difficulty.is_final_rush() and not last_final:
		sound.play_sound("final")
		sound.play_music("final")
	last_horde = difficulty.is_rush_active()
	last_final = difficulty.is_final_rush()
	apply_difficulty()
	if survival_time >= TIME_LIMIT:
		_finish_game("TIME UP")
		return
	attack.tick(delta)
	update_shake(delta)
	if selected_character == 2:
		arrow_remaining -= delta
		if arrow_remaining <= 0.0:
			arrow_remaining += ARROW_INTERVAL
			fire_ranger_arrow()
	if charging:
		charge_elapsed = minf(CHARGE_SECONDS, charge_elapsed + delta)
		player.charge_scale = 1.0 + charge_elapsed / CHARGE_SECONDS
	if not active_attack.is_empty() and active_attack.pending > 0.0:
		active_attack.pending = maxf(0.0, active_attack.pending - delta)
		if active_attack.pending <= 0.0:
			apply_wave(false)
			finalize_attack()
	for i in range(free_pending_attacks.size() - 1, -1, -1):
		var pending: Dictionary = free_pending_attacks[i]
		pending.pending = maxf(0.0, pending.pending - delta)
		if pending.pending <= 0.0:
			active_attack = free_pending_attacks.pop_at(i)
			apply_wave(false)
			finalize_attack()
	if selected_character != 3 and Input.is_action_just_pressed("attack") and attack.cooldown_remaining <= 0.0:
		perform_attack()
	if progress.pending_choices > 0 and not selecting_upgrade and not game_over:
		show_next_upgrade()
	update_hud()
func _physics_process(_delta: float) -> void:
	queue_redraw()
	# Circle against each enemy's 16x16 rectangle; no physical blocking.
	if player.invulnerability_remaining > 0.0 or player.dodge_remaining > 0.0 or game_over:
		return
	for enemy in enemies.get_children():
		if enemy.is_queued_for_deletion() or enemy.dead:
			continue
		var difference: Vector2 = (player.global_position - enemy.global_position).abs()
		var closest := Vector2(maxf(difference.x - enemy.half_size, 0.0), maxf(difference.y - enemy.half_size, 0.0))
		if closest.length_squared() <= 12.0 * 12.0 and enemy.can_hit_player():
			if player.blocks_enemy(enemy.global_position):
				continue
			if player.take_damage(enemy.current_contact_damage()):
				enemy.register_player_hit()
				break
func apply_difficulty() -> void:
	var stage_data: Array = difficulty.stage()
	spawner.apply_difficulty(difficulty.spawn_rate(), difficulty.max_enemies(), stage_data.slice(3, 8))
func idle_clock_rate() -> float:
	return 1.0 + IDLE_CLOCK_STEP * floori(idle_kill_seconds / IDLE_CLOCK_INTERVAL)
func advance_idle_clock(delta: float) -> float:
	var remaining := maxf(delta, 0.0)
	var advanced := 0.0
	while remaining > 0.000001:
		var rate := idle_clock_rate()
		var next_boundary := (floori(idle_kill_seconds / IDLE_CLOCK_INTERVAL) + 1) * IDLE_CLOCK_INTERVAL
		var step := minf(remaining, next_boundary - idle_kill_seconds)
		advanced += step * rate
		idle_kill_seconds += step
		remaining -= step
	return advanced
func _on_enemy_spawned(enemy: Node) -> void:
	enemy.died.connect(_on_enemy_died)
	enemy.fuse_expired.connect(_on_exploder_fuse)
func _on_enemy_died(experience: int) -> void:
	if environment_explosion_active:
		return
	idle_kill_seconds = 0.0
	total_kills += 1
	if active_attack.is_empty():
		progress.award(experience)
	else:
		active_attack.xp += experience
func _on_exploder_fuse(enemy: Node) -> void:
	if game_over or state != "PLAYING" or enemy.dead or enemy.is_queued_for_deletion():
		return
	environment_explosion_active = true
	var radius_scale: float = 1.0 + 0.15 * progress.special_ranks.chain_master
	var destroyed: Array = attack.detonate(enemy, enemies, radius_scale)
	environment_explosion_active = false
	for kill in destroyed:
		add_effect(kill.position, "death", 0.35)
	for origin in attack.last_explosions:
		add_effect(origin, "explosion", 0.35, 100.0 * radius_scale)
	if not attack.last_explosions.is_empty():
		sound.play_sound("explosion")
func _unhandled_input(event: InputEvent) -> void:
	if state != "PLAYING" or get_tree().paused:
		return
	if selected_character == 4 and event is InputEventKey and event.physical_keycode == KEY_N and event.pressed and not event.echo:
		player.start_dodge()
		get_viewport().set_input_as_handled()
		return
	if selected_character == 3:
		var source := ""
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			source = "mouse"
		elif event is InputEventKey and event.is_action("attack") and not event.echo:
			source = "keyboard"
		if source != "":
			if event.pressed and not charging and attack.cooldown_remaining <= 0.0 and active_attack.is_empty():
				charging = true
				charge_source = source
				charge_elapsed = 0.0
			elif not event.pressed and charging and charge_source == source:
				var multiplier := 1.0 + charge_elapsed / CHARGE_SECONDS
				cancel_charge()
				perform_attack(multiplier)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and not event.double_click:
		if selected_character == 4 and event.button_index == MOUSE_BUTTON_RIGHT:
			player.start_dodge()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			perform_attack()
			get_viewport().set_input_as_handled()
func cancel_charge() -> void:
	charging = false
	charge_elapsed = 0.0
	charge_source = ""
	player.charge_scale = 1.0
func new_attack_context() -> Dictionary:
	next_attack_id += 1
	return {"id": next_attack_id, "kills": [], "xp": 0, "pending": 0.0, "direct": 0, "second": 0, "chain": 0, "base_score": 0, "explosions": 0, "complete": false, "charge_scale": 1.0}
func perform_attack(charge_multiplier: float = 1.0) -> void:
	if game_over or selecting_upgrade or attack.cooldown_remaining > 0.0 or not active_attack.is_empty():
		return
	if selected_character == 4:
		player.aim_towards(player.get_global_mouse_position())
	active_attack = new_attack_context()
	active_attack.charge_scale = clampf(charge_multiplier, 1.0, 2.0)
	if progress.special_ranks.magnet > 0 or progress.convergence_unlocked:
		apply_magnet()
	apply_wave(true)
	if progress.special_ranks.double > 0:
		active_attack.pending = 0.3
		if attack.no_cooldown:
			free_pending_attacks.append(active_attack)
			active_attack = {}
	else:
		finalize_attack()
func fire_ranger_arrow() -> void:
	var arrow = RangerArrow.new()
	arrow.direction = player.facing
	arrow.enemies = enemies
	arrow.position = player.global_position
	arrow.transaction = new_attack_context()
	arrow.hit.connect(_on_arrow_hit)
	arrow.finished.connect(_on_arrow_finished)
	effects.add_child(arrow)
func _on_arrow_hit(enemy: Node, arrow: Node) -> void:
	if game_over:
		return
	var previous := active_attack
	active_attack = arrow.transaction
	var radius_scale: float = 1.0 + 0.15 * progress.special_ranks.chain_master
	var kills: Array = attack.hit_target(enemy, enemies, attack.damage, radius_scale)
	for kill in kills:
		active_attack.kills.append(kill)
		active_attack.base_score += kill.base_score
		active_attack.chain += 1 if kill.chained else 0
		active_attack.direct += 0 if kill.chained else 1
		add_effect(kill.position, "death", 0.35)
	for origin in attack.last_explosions:
		add_effect(origin, "explosion", 0.35, 100.0 * radius_scale)
	active_attack.explosions += attack.last_explosions.size()
	active_attack = previous
func _on_arrow_finished(arrow: Node) -> void:
	if arrow.transaction.get("complete", true) or arrow.transaction.get("kills", []).is_empty():
		return
	var previous := active_attack
	active_attack = arrow.transaction
	finalize_attack(not game_over)
	active_attack = previous
func apply_magnet() -> void:
	var center: Vector2 = player.global_position
	var reach: float = player.attack_radius + 40.0
	var pulled := false
	for enemy in enemies.get_children():
		if enemy.dead or enemy.is_queued_for_deletion():
			continue
		var offset: Vector2 = center - enemy.global_position
		var distance := offset.length()
		if distance <= reach and distance > 25.0:
			var before: Vector2 = enemy.global_position
			var pull_distance: float = 20.0 * progress.special_ranks.magnet + (30.0 if progress.convergence_unlocked else 0.0)
			enemy.move_and_collide(offset.normalized() * minf(pull_distance, distance - 25.0))
			pulled = pulled or enemy.global_position.distance_squared_to(before) > 0.01
	if pulled:
		add_effect(center + Vector2(0, -100), "text", 0.8, 0.0, tr("magnet"))
func apply_wave(primary: bool) -> void:
	var shape: String = Characters.ROSTER[selected_character].shape
	var center: Vector2 = player.global_position
	if shape == "lightning":
		center = Geometry.target(player.global_position, player.get_global_mouse_position())
	var wave_damage: int = attack.damage if primary else roundi(attack.damage * 0.5)
	var radius_scale: float = 1.0 + 0.15 * progress.special_ranks.chain_master
	var damage_scale: float = 1.0
	var current_radius: float = player.attack_radius * float(active_attack.get("charge_scale", 1.0))
	var killed: Array = attack.attack(center, current_radius, enemies, wave_damage, primary, radius_scale, damage_scale, shape, player.facing)
	for kill in killed:
		active_attack.kills.append(kill)
		active_attack.base_score += kill.base_score
		if kill.chained:
			active_attack.chain += 1
		elif primary:
			active_attack.direct += 1
		else:
			active_attack.second += 1
	if shape == "circle":
		add_effect(center, "shockwave", 0.25, current_radius)
	else:
		var wave = Effect.new()
		wave.kind = "attack_shape"
		wave.shape = shape
		wave.facing = player.facing
		wave.duration = 0.35
		wave.radius = current_radius
		wave.position = center
		effects.add_child(wave)
	for kill in killed:
		add_effect(kill.position, "death", 0.35)
	if (attack.last_hits > 0 or primary) and killed.size() < 30:
		sound.play_sound("kill")
	for explosion in attack.last_explosions:
		add_effect(explosion, "explosion", 0.35, 100.0 * radius_scale)
	if not attack.last_explosions.is_empty() and progress.special_ranks.chain_master > 0:
		add_effect(center + Vector2(0, -160), "text", 0.8, 0.0, tr("blast_upgraded"))
	active_attack.explosions += attack.last_explosions.size()
	if not primary:
		add_effect(center + Vector2(0, -75), "text", 0.8, 0.0, tr("double"))
func finalize_attack(allow_benefits: bool = true) -> void:
	if active_attack.is_empty() or active_attack.complete:
		return
	active_attack.complete = true
	var kills: int = active_attack.kills.size()
	recent_achievements.append_array(achievements.record_attack(kills))
	var points: int = score.record_attack(kills, active_attack.base_score)
	var exp_multiplier := EXP_BONUS_30 if kills >= 30 else (EXP_BONUS_10 if kills >= 10 else 1.0)
	progress.award(float(active_attack.xp) * exp_multiplier)
	max_chain_explosions = maxi(max_chain_explosions, active_attack.explosions)
	if allow_benefits and kills >= 20 and progress.special_ranks.blood > 0:
		player.heal(5 * progress.special_ranks.blood)
		add_effect(player.global_position + Vector2(0, -100), "text", 1.0, 0.0, tr("blood"))
	if allow_benefits and kills >= 30 and progress.special_ranks.momentum > 0:
		attack.cooldown_remaining = maxf(0.0, attack.cooldown_remaining - 0.5 * progress.special_ranks.momentum)
		add_effect(player.global_position + Vector2(0, -130), "text", 1.0, 0.0, tr("momentum"))
	if active_attack.chain >= 2:
		add_effect(player.global_position + Vector2(0, -75), "text", 1.2, 0.0, "%s × %d" % [tr("chain"), active_attack.chain])
	if kills > 0:
		var category := kill_category(kills)
		var message := "%s × %d\n%s × %.1f\n+%d %s" % [tr(category), kills, tr("bonus"), score.last_multiplier, points, tr("points")]
		if kills >= 30:
			add_celebration(message, kills)
			hud.show_impact(kills)
			sound.play_sound("mass150" if kills >= 150 else ("mass100" if kills >= 100 else ("mass50" if kills >= 50 else "mass30")))
			start_shake(kills)
			if allow_benefits:
				start_hitstop(kills)
		else:
			add_effect(player.global_position, "text", 1.2, 0.0, message)
	active_attack.clear()
func add_celebration(message: String, kills: int) -> void:
	var effect = Effect.new()
	effect.kind = "celebration"
	effect.duration = 0.7 if kills < 100 else 1.0
	effect.position = player.global_position
	effect.message = message
	effect.tier = 4 if kills >= 150 else (3 if kills >= 100 else (2 if kills >= 50 else 1))
	effect.detail = settings.quality
	effects.add_child(effect)
static func kill_category(kills: int) -> String:
	return "crusher" if kills >= 100 else ("massacre" if kills >= 50 else ("mega" if kills >= 30 else ("multi" if kills >= 10 else "kill")))
func show_next_upgrade() -> void:
	current_choices = progress.candidates(player.hp, player.max_hp)
	if current_choices.is_empty():
		# All permanent upgrades are capped and healing is unnecessary.
		progress.pending_choices = 0
		selecting_upgrade = false
		state = "PLAYING"
		get_tree().paused = hitstop_active
		hud.hide_overlay()
		return
	cancel_charge()
	selecting_upgrade = true
	state = "LEVEL_UP"
	sound.play_sound("level")
	get_tree().paused = true
	hud.show_choices(current_choices, progress)
func select_upgrade(id: String) -> void:
	if not selecting_upgrade or id not in current_choices:
		return
	sound.play_sound("select")
	if id in progress.SPECIAL:
		if progress.special_ranks[id] >= progress.SPECIAL[id].max:
			return
		progress.special_ranks[id] += 1
		match id:
			"grass_stride": player.speed = base_speed * (1.0 + 0.08 * progress.ranks.speed + 0.08)
			"desert_wave":
				player.attack_radius = base_radius * (1.0 + 0.10 * progress.ranks.radius + 0.10)
				player.queue_redraw()
			"snow_vigor":
				player.max_hp += 20
				player.heal(20)
	elif id == "heal":
		player.heal(20)
	else:
		progress.ranks[id] += 1
		match id:
			"speed": player.speed = base_speed * (1.0 + 0.08 * progress.ranks[id] + 0.08 * progress.special_ranks.grass_stride)
			"radius":
				player.attack_radius = base_radius * (1.0 + 0.10 * progress.ranks[id] + 0.10 * progress.special_ranks.desert_wave)
				player.queue_redraw()
			"cooldown": attack.cooldown_duration = base_cooldown * (1.0 - 0.08 * progress.ranks[id])
			"vitality":
				player.max_hp += 20
				player.heal(20)
	if not progress.convergence_unlocked and progress.ranks.speed >= 5 and progress.ranks.radius >= 5:
		progress.convergence_unlocked = true
		hud.show_combo_unlock()
		sound.play_sound("combo_unlock")
	recent_achievements.append_array(achievements.record_skill(id, progress))
	progress.pending_choices -= 1
	update_hud()
	if progress.pending_choices > 0:
		selecting_upgrade = false
		current_choices.clear()
		hud.show_upgrade_transition(player, progress)
	else:
		selecting_upgrade = false
		state = "PLAYING"
		get_tree().paused = hitstop_active
		hud.hide_overlay()
func _on_upgrade_transition_finished() -> void:
	if state == "LEVEL_UP" and not game_over and progress.pending_choices > 0:
		update_hud()
		show_next_upgrade()
func _on_game_over() -> void:
	_finish_game("GAME OVER")
func _finish_game(reason: String) -> void:
	if game_over:
		return
	finalize_attack(false)
	for effect in effects.get_children():
		if effect is RangerArrow and not effect.transaction.get("complete", true) and not effect.transaction.get("kills", []).is_empty():
			active_attack = effect.transaction
			finalize_attack(false)
	while not free_pending_attacks.is_empty():
		active_attack = free_pending_attacks.pop_back()
		finalize_attack(false)
	game_over = true
	state = "RESULT"
	sound.play_sound("gameover" if reason == "GAME OVER" else "timeout")
	selecting_upgrade = false
	get_tree().paused = true
	if reason == "TIME UP":
		recent_achievements.append_array(achievements.record_clear(selected_map, damage_taken, total_kills))
	var newly_unlocked: Array = []
	for data in Characters.ROSTER:
		if data.unlock != "" and achievements.unlocked.has(data.unlock) and not run_achievements_before.has(data.unlock):
			newly_unlocked.append(data.id)
	var completed_before := true
	for id in achievements.IDS:
		if not run_achievements_before.has(id):
			completed_before = false
	var reward_unlocked: bool = achievements.all_completed() and not completed_before
	high_score.record(score.total_score)
	update_hud()
	hud.show_result(reason, score.total_score, high_score.best, total_kills, score.max_kills, max_chain_explosions, progress.level, survival_time)
	if not newly_unlocked.is_empty() or reward_unlocked:
		sound.play_sound("level")
		hud.show_unlock_celebration(newly_unlocked, reward_unlocked)
func add_effect(pos: Vector2, kind: String, duration: float, radius: float = 0.0, message: String = "") -> void:
	if settings and kind in ["death", "explosion"]:
		effect_counter += 1
		var divisor := 4 if settings.quality == 0 else (2 if settings.quality == 1 else 1)
		if effect_counter % divisor != 0:
			return
	var effect = Effect.new()
	effect.kind = kind
	effect.duration = duration
	effect.radius = radius
	effect.message = message
	effect.detail = settings.quality if settings else 1
	effect.map_index = selected_map
	effect.position = pos
	effects.add_child(effect)
func reset_game() -> void:
	hud.clear_unlock_celebration()
	hud.clear_combo_unlock()
	run_achievements_before = achievements.unlocked.duplicate()
	if not achievements.all_completed():
		no_cooldown_enabled = false
	attack.no_cooldown = no_cooldown_enabled
	get_tree().paused = false
	state = "PLAYING"
	hitstop_generation += 1
	hitstop_active = false
	idle_kill_seconds = 0.0
	environment_explosion_active = false
	paused_menu = false
	shake_remaining = 0.0
	player.get_node("Camera2D").offset = Vector2.ZERO
	last_horde = false
	last_final = false
	for node in enemies.get_children() + effects.get_children():
		node.queue_free()
	player.global_position = Vector2.ZERO
	player.velocity = Vector2.ZERO
	player.facing = Vector2.UP
	player.dodge_remaining = 0.0
	player.dodge_cooldown = 0.0
	cancel_charge()
	arrow_remaining = ARROW_INTERVAL
	player.get_node("Camera2D").reset_smoothing()
	player.speed = base_speed
	player.attack_radius = base_radius
	player.max_hp = player.starting_max_hp
	player.hp = player.max_hp
	player.invulnerability_remaining = 0.0
	player.queue_redraw()
	spawner.elapsed = 0.0
	attack.cooldown_duration = base_cooldown
	attack.cooldown_remaining = 0.0
	attack.last_explosions.clear()
	attack.chain_kills = 0
	active_attack.clear()
	free_pending_attacks.clear()
	next_attack_id = 0
	score.reset()
	progress = Progression.new()
	progress.map_index = selected_map
	difficulty.reset()
	apply_difficulty()
	total_kills = 0
	damage_taken = false
	recent_achievements.clear()
	max_chain_explosions = 0
	survival_time = 0.0
	game_over = false
	selecting_upgrade = false
	current_choices.clear()
	hud.hide_overlay()
	update_hud()
func update_hud() -> void:
	hud.update_state(player, progress, score, spawner.living_count(), spawner.max_enemies, attack.cooldown_remaining, attack.cooldown_duration, difficulty)
func toggle_pause() -> void:
	if game_over or selecting_upgrade or state in ["TITLE", "CHARACTER_SELECT", "MAP_SELECT", "COUNTDOWN", "LEVEL_UP"] or (state == "SETTINGS" and hud.settings_origin == "title"):
		return
	paused_menu = not paused_menu
	state = "PAUSED" if paused_menu else "PLAYING"
	get_tree().paused = paused_menu or hitstop_active
	if paused_menu:
		cancel_charge()
		hud.show_pause()
	else:
		hud.hide_overlay()
func return_to_title() -> void:
	reset_game()
	state = "TITLE"
	get_tree().paused = true
	hud.show_title(high_score.best)
	if sound.has_method("play_music"):
		sound.play_music("title")
func _retry_requested() -> void:
	if skip_title_for_tests:
		reset_game()
	else:
		start_run()
func start_run() -> void:
	reset_game()
	state = "COUNTDOWN"
	get_tree().paused = true
	hud.show_countdown()
func show_character_selection() -> void:
	if state not in ["TITLE", "MAP_SELECT"]:
		return
	if state == "TITLE":
		character_selection_ready = false
		random_character_selected = false
	state = "CHARACTER_SELECT"
	get_tree().paused = true
	sound.play_music("selection")
	hud.show_character_selection(achievements.unlocked)
func select_character(index: int) -> void:
	if state != "CHARACTER_SELECT":
		return
	var available := Characters.unlocked_indices(achievements.unlocked)
	if index == -1:
		if available.size() < 2:
			return
		random_character_selected = true
		character_selection_ready = true
		hud.update_character_selection(-1)
		return
	if index not in available:
		return
	random_character_selected = false
	apply_character(index)
	character_selection_ready = true
	hud.update_character_selection(index)
func apply_character(index: int) -> void:
	selected_character = index
	player.character_index = index
	base_speed = Characters.ROSTER[index].speed
	player.speed = base_speed
	base_radius = Characters.ROSTER[index].radius
	player.attack_radius = base_radius
	player.queue_redraw()
func set_no_cooldown(enabled: bool) -> void:
	no_cooldown_enabled = enabled and achievements.all_completed()
	attack.no_cooldown = no_cooldown_enabled
	if no_cooldown_enabled:
		attack.cooldown_remaining = 0.0
func show_map_selection() -> void:
	if state != "CHARACTER_SELECT" or not character_selection_ready:
		return
	state = "MAP_SELECT"
	get_tree().paused = true
	hud.show_map_selection()
func select_map(index: int) -> void:
	if state != "MAP_SELECT":
		return
	if random_character_selected:
		var available := Characters.unlocked_indices(achievements.unlocked)
		if available.is_empty():
			return
		apply_character(available[randi() % available.size()])
	selected_map = clampi(index, 0, 2)
	spawner.map_index = selected_map
	arena.set_map(selected_map)
	player.map_index = selected_map
	player.queue_redraw()
	queue_redraw()
	start_run()
func _on_countdown_finished() -> void:
	if state != "COUNTDOWN":
		return
	state = "PLAYING"
	get_tree().paused = false
	hud.hide_overlay()
	if sound.has_method("play_music"):
		sound.play_music("battle")
func _on_settings_changed() -> void:
	if not settings.shake:
		shake_remaining = 0.0
		player.get_node("Camera2D").offset = Vector2.ZERO
	if is_instance_valid(hud):
		update_hud()
func start_shake(kills: int) -> void:
	if not settings.shake:
		return
	var amplitude := impact_amplitude(kills)
	amplitude *= 0.5 if settings.intensity == 0 else 1.0
	var duration := 0.25 if kills >= 100 else (0.18 if kills >= 50 else 0.12)
	shake_amplitude = maxf(shake_amplitude if shake_remaining > 0 else 0.0, amplitude)
	shake_remaining = maxf(shake_remaining, duration)
func start_hitstop(kills: int) -> void:
	if not settings.hitstop or kills < 30 or state != "PLAYING":
		return
	var duration := impact_stop_duration(kills)
	hitstop_active = true
	hitstop_generation += 1
	var generation := hitstop_generation
	get_tree().paused = true
	get_tree().create_timer(duration, true, false, true).timeout.connect(func(): _end_hitstop(generation))
static func impact_amplitude(kills: int) -> float:
	return 12.0 if kills >= 150 else (10.0 if kills >= 100 else (6.0 if kills >= 50 else (3.0 if kills >= 30 else 0.0)))
static func impact_stop_duration(kills: int) -> float:
	return 0.10 if kills >= 150 else (0.08 if kills >= 100 else (0.045 if kills >= 50 else (0.025 if kills >= 30 else 0.0)))
func _end_hitstop(generation: int) -> void:
	if generation != hitstop_generation:
		return
	hitstop_active = false
	if state == "PLAYING" and not game_over and not paused_menu and not selecting_upgrade:
		get_tree().paused = false
func update_shake(delta: float) -> void:
	if shake_remaining <= 0:
		return
	shake_remaining = maxf(0.0, shake_remaining - delta)
	var camera: Camera2D = player.get_node("Camera2D")
	camera.offset = Vector2(randf_range(-shake_amplitude, shake_amplitude), randf_range(-shake_amplitude, shake_amplitude)) if shake_remaining > 0 and settings.shake else Vector2.ZERO
func _draw() -> void:
	var center: Vector2 = player.position if is_instance_valid(player) else Vector2.ZERO
	var ground := [Color(0.20, 0.42, 0.19), Color(0.68, 0.51, 0.30), Color(0.62, 0.76, 0.80)][selected_map] as Color
	draw_rect(Rect2(center - Vector2(900, 650), Vector2(1800, 1300)), ground)
	var start_x := floori((center.x - 900.0) / 100.0) * 100
	var start_y := floori((center.y - 650.0) / 100.0) * 100
	for y in range(start_y, start_y + 1400, 100):
		var shift := 50 if int(y / 100) % 2 == 0 else 0
		for x in range(start_x + shift, start_x + 1900, 100):
			var tuft := Vector2(x, y)
			var mark := [Color(0.41, 0.63, 0.25, 0.55), Color(0.85, 0.68, 0.43, 0.55), Color(0.88, 0.97, 1.0, 0.6)][selected_map] as Color
			draw_line(tuft + Vector2(-3, 1), tuft + Vector2(-5, -5), mark, 1.5)
			draw_line(tuft + Vector2(1, 1), tuft + Vector2(3, -7), mark, 1.5)
