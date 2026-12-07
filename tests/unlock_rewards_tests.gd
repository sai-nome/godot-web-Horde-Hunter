extends SceneTree
const Main = preload("res://scenes/main.tscn")
const Characters = preload("res://scripts/characters.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
 if not ok:
  failures += 1
  printerr("FAIL: ", message)
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 var game = Main.instantiate()
 root.add_child(game)
 await process_frame
 game.achievements.path = ProjectSettings.globalize_path("res://build/reward_test_%d.cfg" % Time.get_ticks_usec())
 game.achievements.unlocked.clear()
 game.achievements.cleared_maps.clear()
 game.show_character_selection()
 check(game.hud.dialog.get_node_or_null("NoCooldownToggle") == null, "reward hidden before completion")
 game.set_no_cooldown(true)
 check(not game.no_cooldown_enabled, "reward cannot be enabled early")
 check(game.hud.dialog.get_node("StageButton").disabled, "stage requires selection")
 game.select_character(0)
 check(game.state == "CHARACTER_SELECT" and game.player.speed == 180.0 and not game.hud.dialog.get_node("StageButton").disabled, "selection shows speed and waits for stage")
 game.show_map_selection()
 check(game.hud.dialog.get_node("MapCards/MapCard0").get_node_or_null("ClearCrown") == null, "uncleared stage has no crown")
 game.achievements.cleared_maps[0] = true
 game.hud.show_map_selection()
 check(game.hud.dialog.get_node("MapCards/MapCard0").get_node_or_null("ClearCrown") != null and game.hud.dialog.get_node("MapCards/MapCard1").get_node_or_null("ClearCrown") == null, "only cleared stage gets crown")
 game.return_to_title()
 game.reset_game()
 game.achievements.unlocked["kills100"] = true
 game._finish_game("GAME OVER")
 check(is_instance_valid(game.hud.unlock_celebration), "new character announced at game over")
 game.hud.clear_unlock_celebration()
 game.return_to_title()
 game.achievements.unlocked.clear()
 for id in game.achievements.IDS:
  if id != "no_damage": game.achievements.unlocked[id] = true
 game.reset_game()
 game.damage_taken = false
 game._finish_game("TIME UP")
 check(game.achievements.all_completed() and is_instance_valid(game.hud.unlock_celebration), "last achievement announces reward on clear")
 game.hud.clear_unlock_celebration()
 game.return_to_title()
 game.show_character_selection()
 var toggle: CheckButton = game.hud.dialog.get_node("NoCooldownToggle")
 check(not toggle.button_pressed, "completion reward defaults off")
 toggle.button_pressed = true
 check(game.no_cooldown_enabled and game.attack.no_cooldown, "reward toggle on")
 game.select_character(0)
 game.show_map_selection()
 game.select_map(0)
 game._on_countdown_finished()
 game.spawner.set_process(false)
 game.perform_attack()
 check(game.attack.cooldown_remaining == 0.0, "attack has no cooldown")
 game.perform_attack()
 check(game.next_attack_id == 2, "repeated attacks accepted")
 game.progress.special_ranks.double = 1
 game.perform_attack()
 game.perform_attack()
 check(game.next_attack_id == 4 and game.free_pending_attacks.size() == 2, "double burst does not block zero-cooldown attacks")
 game._process(0.31)
 check(game.free_pending_attacks.is_empty(), "multiple delayed waves complete")
 game.reset_game()
 check(game.attack.no_cooldown and game.attack.cooldown_remaining == 0.0, "retry keeps reward choice")
 game.return_to_title()
 game.show_character_selection()
 toggle = game.hud.dialog.get_node("NoCooldownToggle")
 toggle.button_pressed = false
 check(not game.no_cooldown_enabled and not game.attack.no_cooldown, "reward toggle off")
 game.select_character(0)
 game.show_map_selection()
 game.select_map(0)
 game._on_countdown_finished()
 game.spawner.set_process(false)
 game.perform_attack()
 check(game.attack.cooldown_remaining == 8.0, "normal cooldown restored")
 var speeds: Array = []
 for i in [0, 1, 3, 2, 4]: speeds.append(Characters.ROSTER[i].speed)
 check(speeds == [180.0, 185.0, 190.0, 195.0, 200.0], "requested speed ordering")
 var path: String = game.achievements.path
 game.queue_free()
 paused = false
 await process_frame
 if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
 if failures == 0: print("PASS: unlock announcements, all-achievement reward, stage crown and speed")
 quit(1 if failures else 0)
