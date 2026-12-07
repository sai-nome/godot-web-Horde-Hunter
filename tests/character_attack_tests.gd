extends SceneTree
const Geometry = preload("res://scripts/attack_geometry.gd")
const I18n = preload("res://scripts/i18n.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
 if not ok:
  failures += 1
  printerr("FAIL: ", message)
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 I18n.install()
 TranslationServer.set_locale("ja")
 for key in ["choose_character", "character_hunter", "character_vanguard", "character_ranger", "character_mystic", "character_champion", "character_random", "character_unlock"]:
  check(not TranslationServer.translate(key).contains("?"), "Japanese translation: " + key)
 check(Geometry.contains("circle", Vector2(50,0), 80, Vector2.UP) and not Geometry.contains("circle", Vector2(81,0), 80, Vector2.UP), "circle")
 check(Geometry.contains("fan", Vector2(0,-80), 110, Vector2.UP) and not Geometry.contains("fan", Vector2(0,80), 110, Vector2.UP), "fan direction")
 check(Geometry.contains("line", Vector2(0,-150), 180, Vector2.UP) and not Geometry.contains("line", Vector2(50,-100), 180, Vector2.UP), "line width")
 check(Geometry.contains("cross", Vector2(0,-200), 125, Vector2.UP) and not Geometry.contains("cross", Vector2(0,30), 125, Vector2.UP) and Geometry.contains("cross", Vector2(200,0), 125, Vector2.RIGHT) and not Geometry.contains("cross", Vector2(-30,0), 125, Vector2.RIGHT), "forward cross rotates with aim")
 check(Geometry.target(Vector2.ZERO, Vector2(1000,0)) == Vector2(320,0), "lightning target clamped")
 var game = preload("res://scenes/main.tscn").instantiate()
 game.skip_title_for_tests = true
 root.add_child(game)
 await process_frame
 game.achievements.path = ProjectSettings.globalize_path("res://build/attack_test_%d.cfg" % Time.get_ticks_usec())
 game.spawner.set_process(false)
 game.selected_character = 1
 game.player.character_index = 1
 game.player.attack_radius = 110.0
 game.player.facing = Vector2.UP
 game.spawner.spawn_enemy(Vector2(0,-70), "normal")
 game.spawner.spawn_enemy(Vector2(0,70), "normal")
 var front = game.enemies.get_child(0)
 var back = game.enemies.get_child(1)
 game.perform_attack()
 check(front.dead and not back.dead and game.total_kills == 1 and game.score.total_score == 10 and is_equal_approx(game.progress.experience, 1.0), "fan scores only front enemy")
 game.perform_attack()
 check(game.total_kills == 1, "cooldown prevents another attack")
 game.reset_game()
 await process_frame
 game.spawner.set_process(false)
 game.selected_character = 2
 game.player.character_index = 2
 game.player.attack_radius = 180.0
 game.player.facing = Vector2.UP
 game.spawner.spawn_enemy(Vector2(0,-120), "exploder")
 game.spawner.spawn_enemy(Vector2(60,-120), "normal")
 game.perform_attack()
 check(game.total_kills == 2 and game.score.total_score == 20 and is_equal_approx(game.progress.experience, 2.0), "line explosion chain shares score and xp")
 game.reset_game()
 await process_frame
 game.spawner.set_process(false)
 game.selected_character = 4
 game.player.character_index = 4
 game.player.attack_radius = 125.0
 game.progress.special_ranks.double = 1
 var aim: Vector2 = (game.player.get_global_mouse_position() - game.player.global_position).normalized()
 if aim.is_zero_approx(): aim = Vector2.UP
 game.player.facing = aim
 game.spawner.spawn_enemy(game.player.global_position + aim * 100, "tank")
 var tank = game.enemies.get_child(0)
 game.perform_attack()
 check(game.total_kills == 0 and tank.hp == 100 and not game.active_attack.is_empty(), "double wave first hit and pending")
 game._process(0.31)
 check(game.total_kills == 0 and tank.hp == 50 and game.active_attack.is_empty(), "double wave finishes once without defeating durable enemy")
 game.reset_game()
 await process_frame
 game.spawner.set_process(false)
 game.selected_character = 3
 game.player.character_index = 3
 game.player.attack_radius = 50.0
 var location: Vector2 = Geometry.target(game.player.global_position, game.player.get_global_mouse_position())
 game.spawner.spawn_enemy(location, "normal")
 var click := InputEventMouseButton.new()
 click.button_index = MOUSE_BUTTON_LEFT
 click.pressed = true
 game._unhandled_input(click)
 click.pressed = false
 game._unhandled_input(click)
 check(game.total_kills == 1 and game.attack.cooldown_remaining > 0.0, "click casts lightning at cursor")
 game.reset_game()
 game.state = "PAUSED"
 paused = true
 game._unhandled_input(click)
 check(game.attack.cooldown_remaining == 0.0 and game.total_kills == 0, "paused click does not attack")
 paused = false
 var path: String = game.achievements.path
 game.queue_free()
 await process_frame
 if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
 if failures == 0: print("PASS: translations, attack shapes, chain, double wave and lightning input")
 quit(1 if failures else 0)
