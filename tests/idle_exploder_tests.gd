extends SceneTree
var failures := 0
func check(ok: bool, msg: String) -> void:
 if not ok:
  failures += 1
  printerr("FAIL: ", msg)
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 var game = preload("res://scenes/main.tscn").instantiate()
 game.skip_title_for_tests = true
 root.add_child(game)
 await process_frame
 game.spawner.set_process(false)
 game.achievements.path = ProjectSettings.globalize_path("res://build/idle_test_%d.cfg" % Time.get_ticks_usec())
 game.idle_kill_seconds = 0.0
 check(is_equal_approx(game.advance_idle_clock(60.0), 60.0) and is_equal_approx(game.idle_clock_rate(), 1.5), "first threshold")
 game.update_hud()
 check(game.hud.time_label.text.contains("x1.5") and not game.hud.time_label.text.contains("?"), "clock multiplier is legible")
 check(is_equal_approx(game.advance_idle_clock(60.0), 90.0) and is_equal_approx(game.idle_clock_rate(), 2.0), "second threshold")
 game.idle_kill_seconds = 59.0
 check(is_equal_approx(game.advance_idle_clock(2.0), 2.5), "step crossing threshold is frame independent")
 game.reset_game()
 await process_frame
 game.spawner.set_process(false)
 game.idle_kill_seconds = 125.0
 game.spawner.spawn_enemy(Vector2(180,0), "normal")
 game.enemies.get_child(0).take_damage(100)
 check(game.idle_kill_seconds == 0.0 and game.total_kills == 1, "player kill resets acceleration")
 game.reset_game()
 await process_frame
 game.spawner.set_process(false)
 game.idle_kill_seconds = 75.0
 game.spawner.spawn_enemy(Vector2(120,0), "exploder")
 game.spawner.spawn_enemy(Vector2(160,0), "exploder")
 game.spawner.spawn_enemy(Vector2(200,0), "normal")
 var first = game.enemies.get_child(0)
 var second = game.enemies.get_child(1)
 var normal = game.enemies.get_child(2)
 first._physics_process(0.1)
 check(not first.dead, "nearby exploder remains alive")
 first.global_position = Vector2(600, 0)
 second.global_position = Vector2(640, 0)
 normal.global_position = Vector2(680, 0)
 first._physics_process(0.01)
 check(first.dead and second.dead and normal.dead, "timed explosion chains to nearby enemies")
 check(game.player.hp == 100 and game.total_kills == 0 and game.progress.experience == 0.0 and game.score.total_score == 0, "automatic explosion does not damage player or grant kills, xp or score")
 check(game.idle_kill_seconds == 75.0 and game.spawner.living_count() == 0, "self explosion does not reset timer and maintains enemy tracking")
 check(game.attack.last_explosions.size() == 2, "each exploder detonates exactly once")
 game.reset_game()
 await process_frame
 game.spawner.set_process(false)
 game.spawner.spawn_enemy(Vector2(180,0), "exploder")
 var paused_enemy = game.enemies.get_child(0)
 game.idle_kill_seconds = 10.0
 game.toggle_pause()
 paused_enemy.global_position = Vector2(650, 0)
 await create_timer(0.15, true).timeout
 check(not paused_enemy.dead and game.idle_kill_seconds == 10.0, "pause stops distance detonation and idle timer")
 game.toggle_pause()
 game.reset_game()
 check(game.idle_kill_seconds == 0.0 and game.idle_clock_rate() == 1.0, "retry resets idle clock")
 var path: String = game.achievements.path
 game.queue_free()
 paused = false
 await process_frame
 if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
 if failures == 0: print("PASS: idle acceleration, player kill reset, distance explosions and pause")
 quit(1 if failures else 0)
