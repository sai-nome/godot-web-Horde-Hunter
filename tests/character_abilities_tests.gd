extends SceneTree
const Arrow = preload("res://scripts/ranger_arrow.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
 if not ok:
  failures += 1
  printerr("FAIL: ", label)
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 var game = preload("res://scenes/main.tscn").instantiate()
 game.skip_title_for_tests = true
 root.add_child(game)
 await process_frame
 game.spawner.set_process(false)
 game.achievements.path = ProjectSettings.globalize_path("res://build/abilities_%d.cfg" % Time.get_ticks_usec())
 game.player.character_index = 1
 game.selected_character = 1
 game.player.facing = Vector2.UP
 game.spawner.spawn_enemy(Vector2(0,-12), "normal")
 game._physics_process(0.016)
 check(game.player.hp == 100, "vanguard blocks front contact")
 game.spawner.spawn_enemy(Vector2(0,12), "normal")
 game._physics_process(0.016)
 check(game.player.hp == 90, "vanguard can be hit from behind despite front enemy")
 game.reset_game()
 await process_frame
 game.spawner.set_process(false)
 game.selected_character = 4
 game.player.character_index = 4
 var attack_click := InputEventMouseButton.new()
 attack_click.button_index = MOUSE_BUTTON_LEFT
 attack_click.pressed = true
 game._unhandled_input(attack_click)
 check(game.attack.cooldown_remaining > 0.0 and game.player.dodge_remaining == 0.0, "champion left click attacks")
 var dodge_click := InputEventMouseButton.new()
 dodge_click.button_index = MOUSE_BUTTON_RIGHT
 dodge_click.pressed = true
 game._unhandled_input(dodge_click)
 check(game.player.dodge_remaining > 0.0 and not game.player.take_damage(10), "champion right click dodges")
 game.player.dodge_remaining = 0.0
 game.player._physics_process(0.49)
 check(not game.player.start_dodge(), "dodge remains unavailable before 0.5 seconds")
 game.player._physics_process(0.02)
 check(game.player.start_dodge(), "dodge becomes available after 0.5 seconds")
 game.player.dodge_remaining = 0.0
 game.player.dodge_cooldown = 0.0
 game.player.aim_towards(game.player.global_position + Vector2(100, 0))
 check(game.player.facing.is_equal_approx(Vector2.RIGHT), "champion faces mouse position")
 check(game.player.start_dodge() and game.player.dodge_remaining > 0.0 and not game.player.take_damage(10), "dodge grants temporary invulnerability")
 check(not game.player.start_dodge(), "dodge cooldown enforced")
 game.player.dodge_remaining = 0.0
 check(game.player.take_damage(10), "dodge immunity ends")
 game.reset_game()
 await process_frame
 game.spawner.set_process(false)
 game.selected_character = 3
 game.player.character_index = 3
 game.player.attack_radius = 50.0
 var center: Vector2 = preload("res://scripts/attack_geometry.gd").target(game.player.global_position, game.player.get_global_mouse_position())
 game.spawner.spawn_enemy(center + Vector2(75,0), "normal")
 var click := InputEventMouseButton.new()
 click.button_index = MOUSE_BUTTON_LEFT
 click.pressed = true
 game._unhandled_input(click)
 check(game.charging and game.total_kills == 0, "mystic starts charging on press")
 game._process(2.0)
 check(is_equal_approx(game.player.charge_scale, 2.0), "mystic reaches double range")
 click.pressed = false
 game._unhandled_input(click)
 check(game.total_kills == 1 and not game.charging and game.player.charge_scale == 1.0, "release casts charged lightning")
 game.attack.cooldown_remaining = 0.0
 click.pressed = true
 game._unhandled_input(click)
 game.toggle_pause()
 check(not game.charging and game.player.charge_scale == 1.0, "pausing cancels charge")
 game.toggle_pause()
 game.reset_game()
 await process_frame
 game.spawner.set_process(false)
 game.selected_character = 2
 game.player.character_index = 2
 game.player.facing = Vector2.RIGHT
 game.arrow_remaining = 0.01
 game._process(0.02)
 var arrow: Node = null
 for child in game.effects.get_children():
  if child is Arrow: arrow = child
 check(is_instance_valid(arrow), "ranger fires after 10-second timer")
 game.spawner.spawn_enemy(Vector2(45,0), "normal")
 game.spawner.spawn_enemy(Vector2(85,0), "normal")
 arrow._physics_process(0.18)
 check(game.total_kills == 2 and arrow.transaction.kills.size() == 2, "arrow pierces and records two kills")
 game.active_attack = game.new_attack_context()
 game.active_attack.pending = 0.3
 var original_id: int = game.active_attack.id
 game._on_arrow_finished(arrow)
 check(game.active_attack.get("id", -1) == original_id, "arrow scoring preserves pending player attack")
 check(game.score.total_score == 20 and is_equal_approx(game.progress.experience, 2.0), "arrow scores and awards experience once")
 game._on_arrow_finished(arrow)
 check(game.score.total_score == 20, "arrow does not score twice")
 game.reset_game()
 await process_frame
 game.spawner.set_process(false)
 game.selected_character = 0
 game.player.character_index = 0
 click.pressed = true
 game._unhandled_input(click)
 check(game.attack.cooldown_remaining > 0.0, "hunter can attack by clicking")
 game.reset_game()
 check(game.arrow_remaining == game.ARROW_INTERVAL and game.player.dodge_cooldown == 0.0, "retry resets abilities")
 var path: String = game.achievements.path
 game.queue_free()
 paused = false
 await process_frame
 if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
 if failures == 0: print("PASS: shield, dodge, charge, piercing arrow, scoring and mouse attack")
 quit(1 if failures else 0)
