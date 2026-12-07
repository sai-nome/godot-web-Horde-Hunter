extends SceneTree

const Manager = preload("res://scripts/achievement_manager.gd")
const Progression = preload("res://scripts/progression.gd")
var failures := 0
var path := ""
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	path = ProjectSettings.globalize_path("res://build/achievement_test_%d.cfg" % Time.get_ticks_usec())
	var manager = Manager.new()
	manager.path = path
	check(manager.record_attack(99).is_empty(), "99 kills is below the threshold")
	check(manager.record_attack(100) == ["kills100"], "100-kill achievement")
	check(manager.record_attack(150) == ["kills150"], "150-kill achievement without duplicate")
	check(manager.record_attack(150).is_empty(), "attack achievements awarded once")
	check(manager.record_clear(0, true, 5).has("survive"), "five minute clear")
	check(not manager.unlocked.has("no_damage") and not manager.unlocked.has("no_kills"), "clear conditions do not unlock incorrectly")
	manager.record_clear(1, false, 0)
	check(manager.unlocked.has("no_damage") and manager.unlocked.has("no_kills") and not manager.unlocked.has("all_stages"), "no damage and no kills clear")
	manager.record_clear(2, true, 1)
	check(manager.unlocked.has("all_stages"), "all three maps cleared")
	var progress = Progression.new()
	progress.special_ranks.grass_stride = 1
	manager.record_skill("grass_stride", progress)
	check(manager.unlocked.has("stage_skill"), "stage skill achievement")
	for id in progress.ranks:
		progress.ranks[id] = 5
		manager.record_skill(id, progress)
	manager.record_skill("heal", progress)
	for id in progress.SPECIAL:
		progress.special_ranks[id] = progress.SPECIAL[id].max
		manager.record_skill(id, progress)
	check(not manager.unlocked.has("all_skills") and not manager.unlocked.has("all_max"), "combo is required for all skills")
	progress.convergence_unlocked = true
	manager.record_skill("radius", progress)
	check(manager.unlocked.has("combo") and manager.unlocked.has("all_skills") and manager.unlocked.has("all_max"), "collection and maximums across runs")
	var loaded = Manager.new()
	loaded.path = path
	loaded.load_data()
	check(loaded.unlocked.size() == 10 and loaded.cleared_maps.size() == 3 and loaded.best_ranks.radius == 5, "achievement data persists")
	var game = preload("res://scenes/main.tscn").instantiate()
	game.achievements.path = path
	root.add_child(game)
	await process_frame
	check(game.achievements.unlocked.size() == 10, "game loads achievement data")
	game.hud.show_achievements("title")
	check(game.hud.menu_state == "achievements" and game.hud.dialog.get_child_count() == 3, "achievement list opens")
	for language in ["ja", "en"]:
		game.settings.language = language
		game.settings.apply()
		game.hud.show_achievements("title")
		await process_frame
		await process_frame
		var listing: RichTextLabel = game.hud.dialog.get_child(1)
		check(listing.get_content_height() <= listing.size.y, "achievement list fits in %s" % language)
	game.reset_game()
	game.player.take_damage(10)
	check(game.damage_taken, "taking damage is recorded")
	game.reset_game()
	check(not game.damage_taken and game.achievements.unlocked.size() == 10, "retry resets run but retains achievements")
	game.hud.show_choices(["heal", "grass_stride"], game.progress)
	var cards: HBoxContainer = game.hud.dialog.get_node("SkillCards")
	var healing: VBoxContainer = cards.get_child(0).get_child(0).get_child(0)
	check(healing.get_child(0).text == game.hud.tr("skill_healing"), "healing category")
	var unique_style: StyleBoxFlat = cards.get_child(1).get_theme_stylebox("normal")
	check(unique_style.border_color.is_equal_approx(Color("ffe375")), "stage skill card is gold")
	for id in game.progress.ranks:
		game.progress.ranks[id] = 5
	for id in game.progress.special_ranks:
		game.progress.special_ranks[id] = game.progress.SPECIAL[id].max
	game.progress.convergence_unlocked = true
	game.update_hud()
	check(game.hud.upgrades_container.get_child_count() > 2, "acquired skills have separate labels")
	check(game.hud.upgrades_container.get_node("Skill_convergence").get_theme_color("font_color") == Color("ffe375"), "unique skill display is gold")
	var skill_rows := {}
	for child in game.hud.upgrades_container.get_children():
		if child.name.begins_with("Skill_"):
			skill_rows[child.position.y] = true
			check(not child.text.contains("\n"), "skill names stay together")
			check(child.position.x + child.size.x <= game.hud.upgrades_container.size.x + 0.1, "skill remains inside list width")
	check(skill_rows.size() > 1, "acquired skills wrap to multiple rows")
	game.queue_free()
	paused = false
	await process_frame
	var fresh_path := path + ".fresh"
	var fresh = preload("res://scenes/main.tscn").instantiate()
	fresh.skip_title_for_tests = true
	fresh.achievements.path = fresh_path
	root.add_child(fresh)
	await process_frame
	fresh.player.take_damage(10)
	fresh._finish_game("TIME UP")
	check(fresh.achievements.unlocked.has("survive") and fresh.achievements.unlocked.has("no_kills") and not fresh.achievements.unlocked.has("no_damage"), "game clear records actual damage and kills")
	check(fresh.hud.dialog.get_child_count() >= 4 and not fresh.recent_achievements.is_empty(), "result shows new achievements")
	fresh.hud.show_achievements("result")
	var back: Button = fresh.hud.dialog.get_child(fresh.hud.dialog.get_child_count() - 1)
	back.pressed.emit()
	check(fresh.hud.menu_state == "result" and fresh.state == "RESULT", "achievement list returns to result")
	fresh.reset_game()
	fresh._finish_game("TIME UP")
	check(fresh.achievements.unlocked.has("no_damage"), "no-damage clear unlocks after retry")
	fresh.queue_free()
	paused = false
	await process_frame
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(fresh_path)
	if failures == 0:
		print("PASS: achievements, persistence, clear conditions and skill display")
	quit(1 if failures else 0)
