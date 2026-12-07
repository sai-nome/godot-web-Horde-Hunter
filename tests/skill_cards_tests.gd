extends SceneTree

var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func _initialize() -> void:
	call_deferred("run")
func settle() -> void:
	for i in 5:
		await process_frame
func run() -> void:
	var game = preload("res://scenes/main.tscn").instantiate()
	game.skip_title_for_tests = true
	root.add_child(game)
	await settle()
	for language in ["ja", "en"]:
		game.settings.language = language
		game.settings.apply()
		for rank in 5:
			game.progress.ranks.radius = rank
			game.hud.show_choices(["radius", "heal", "double"], game.progress)
			await settle()
			var cards: HBoxContainer = game.hud.dialog.get_node("SkillCards")
			var ranked: Button = cards.get_child(0)
			var border: StyleBoxFlat = ranked.get_theme_stylebox("normal")
			check(border.border_color.is_equal_approx(game.hud.SKILL_RANK_COLORS[rank]), "rank color %d in %s" % [rank + 1, language])
			var unranked: StyleBoxFlat = cards.get_child(1).get_theme_stylebox("normal")
			check(unranked.border_color.is_equal_approx(game.hud.SKILL_UNRANKED_COLOR), "healing color")
			for card in cards.get_children():
				var content: VBoxContainer = card.get_child(0).get_child(0)
				for label in content.get_children():
					check(card.get_global_rect().encloses(label.get_global_rect()), "text fits card in %s: %s" % [language, card.name])
		game.hud.show_choices(["grass_stride", "desert_wave", "snow_vigor"], game.progress)
		await settle()
		var map_cards: HBoxContainer = game.hud.dialog.get_node("SkillCards")
		for card in map_cards.get_children():
			var content: VBoxContainer = card.get_child(0).get_child(0)
			check(content.get_child(0).text.contains(game.hud.tr("stage_special")), "stage skill identified")
			for label in content.get_children():
				check(card.get_global_rect().encloses(label.get_global_rect()), "stage skill text fits card in %s: %s" % [language, card.name])
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: skill rank colors and card text bounds")
	quit(1 if failures else 0)
