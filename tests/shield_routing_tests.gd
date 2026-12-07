extends SceneTree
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
 game.player.set_physics_process(false)
 game.set_physics_process(false)
 game.selected_character = 1
 game.player.character_index = 1
 game.player.facing = Vector2.UP
 for type in ["normal", "charger"]:
  game.reset_game()
  await process_frame
  game.spawner.set_process(false)
  game.player.facing = Vector2.UP
  game.spawner.spawn_enemy(Vector2(0,-60), type)
  var enemy = game.enemies.get_child(0)
  enemy.set_physics_process(false)
  var touched := false
  var reached_back := false
  for i in 120:
   enemy._physics_process(1.0 / 60.0)
   if enemy.shield_orbiting: touched = true
   var offset: Vector2 = enemy.global_position - game.player.global_position
   if offset.dot(game.player.facing) >= 0.0:
    game._physics_process(1.0 / 60.0)
    check(game.player.hp == 100, type + " cannot damage from front")
   elif touched:
    reached_back = true
    break
  check(touched and reached_back, type + " circles shield toward rear")
  game._physics_process(1.0 / 60.0)
  for i in 60:
   enemy._physics_process(1.0 / 60.0)
   game._physics_process(1.0 / 60.0)
   if game.player.hp < 100: break
  check(game.player.hp < 100, type + " can hit from rear")
 game.queue_free()
 paused = false
 await process_frame
 if failures == 0: print("PASS: frontal shield and rear routing for normal and charging enemies")
 quit(1 if failures else 0)
