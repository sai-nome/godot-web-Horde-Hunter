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
 var path := ProjectSettings.globalize_path("res://build/cleanup_test_%d.cfg" % Time.get_ticks_usec())
 game.achievements.path = path
 root.add_child(game)
 await process_frame
 check(game.achievements.unlocked.is_empty(), "new save has no automatically unlocked achievements")
 check(not game.achievements.all_completed(), "new save does not unlock completion reward")
 check(not InputMap.has_action("toggle_debug") and not InputMap.has_action("preview_100"), "debug shortcuts removed")
 check(not game.achievements.has_method("set_debug_unlock_all"), "achievement debug override removed")
 game.show_character_selection()
 var cards: GridContainer = game.hud.dialog.get_node("CharacterCards")
 check(not cards.get_node("CharacterCard0").disabled and cards.get_node("CharacterCard1").disabled, "normal character unlocks remain enforced")
 check(game.hud.dialog.get_node_or_null("NoCooldownToggle") == null, "completion reward remains locked")
 game.return_to_title()
 game.hud.show_how_to()
 check(game.hud.GUIDE_PAGE_COUNT == 7, "updated guide has seven pages")
 for i in 7:
  game.hud.guide_page = i
  game.hud.show_guide_page()
  var body: Label = game.hud.dialog.get_child(2)
  check(not body.text.is_empty() and not body.text.begins_with("guide_"), "guide page %d has translated text" % i)
 game.hud.show_settings()
 check(not game.hud.has_method("show_audio_test"), "development sound test removed")
 game.queue_free()
 paused = false
 await process_frame
 if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
 if failures == 0: print("PASS: debug removal, real unlocks, updated guide and settings")
 quit(1 if failures else 0)
