extends SceneTree
var failures := 0
func check(ok: bool, message: String) -> void:
 if not ok:
  failures += 1
  printerr("FAIL: ", message)
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 var game = preload("res://scenes/main.tscn").instantiate()
 game.skip_title_for_tests = true
 root.add_child(game)
 await process_frame
 game.achievements.path = ProjectSettings.globalize_path("res://build/snow_combo_test_%d.cfg" % Time.get_ticks_usec())
 game.player.map_index = 2
 game.update_hud()
 check(game.hud.hp_bar.has_theme_stylebox_override("background") and game.hud.hp_bar.has_theme_stylebox_override("fill"), "snow HP bar has contrasting colors")
 var fill: StyleBoxFlat = game.hud.hp_bar.get_theme_stylebox("fill")
 var background: StyleBoxFlat = game.hud.hp_bar.get_theme_stylebox("background")
 check(fill.bg_color.r > 0.8 and background.bg_color.get_luminance() < 0.2, "snow bar uses red fill and dark background")
 game.player.map_index = 0
 game.update_hud()
 check(game.hud.hp_bar.get_theme_stylebox("fill").bg_color == fill.bg_color and game.hud.exp_bar.get_theme_stylebox("background").bg_color == background.bg_color, "all stages use consistent high contrast bars")
 check(game.sound.sounds.has("combo_unlock"), "dedicated combo cue loaded")
 game.progress.ranks.speed = 5
 game.progress.ranks.radius = 4
 game.progress.pending_choices = 2
 game.selecting_upgrade = true
 game.state = "LEVEL_UP"
 game.current_choices = ["radius"]
 paused = true
 game.select_upgrade("radius")
 check(game.progress.convergence_unlocked and game.hud.combo_banner.visible and game.hud.combo_burst.visible, "combo effect begins during level up")
 await create_timer(0.5, true).timeout
 check(game.hud.combo_burst.progress > 0.0, "combo effect animates while paused")
 game.reset_game()
 check(not game.hud.combo_banner.visible and not game.hud.combo_burst.visible, "reset clears effect")
 game.hud.show_combo_unlock()
 paused = true
 await create_timer(3.2, true).timeout
 check(not game.hud.combo_banner.visible and not game.hud.combo_burst.visible, "combo effect completes while paused")
 var path: String = game.achievements.path
 game.queue_free()
 paused = false
 await process_frame
 if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
 if failures == 0: print("PASS: snow HP contrast, combo sound and paused effect lifecycle")
 quit(1 if failures else 0)

