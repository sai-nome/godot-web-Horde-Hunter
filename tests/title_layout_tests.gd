extends SceneTree

const Main = preload("res://scenes/main.tscn")
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", message)

func _initialize() -> void:
	call_deferred("run")

func settle() -> void:
	for i in 5:
		await process_frame

func check_center(hud: Node, label: String) -> void:
	var screen_center: Vector2 = hud.overlay.get_global_rect().get_center()
	var content_center: Vector2 = hud.dialog.get_global_rect().get_center()
	check(screen_center.distance_to(content_center) < 2.0, "%s: screen %s, content %s" % [label, screen_center, content_center])

func run() -> void:
	var game = Main.instantiate()
	root.add_child(game)
	await settle()
	for language in ["ja", "en"]:
		game.settings.language = language
		game.settings.apply()
		for window_size in [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(1600, 900)]:
			root.size = window_size
			game.hud.show_title(0)
			await settle()
			check(not game.hud.gameplay_root.visible, "title hides gameplay HUD")
			check_center(game.hud, "title %s %s" % [language, window_size])
			game.hud.show_how_to()
			await settle()
			check(not game.hud.gameplay_root.visible, "how-to hides gameplay HUD")
			for page in range(game.hud.GUIDE_PAGE_COUNT):
				check(game.hud.guide_page == page, "guide page navigation forward")
				check_center(game.hud, "how-to page %d %s %s" % [page, language, window_size])
				var body: Label = game.hud.dialog.get_child(2)
				check(body.get_visible_line_count() == body.get_line_count(), "guide text fully visible page %d %s %s" % [page, language, window_size])
				var navigation: HBoxContainer = game.hud.dialog.get_child(game.hud.dialog.get_child_count() - 1)
				check(navigation.get_child(0).disabled == (page == 0), "previous page boundary")
				check(navigation.get_child(1).disabled == (page == game.hud.GUIDE_PAGE_COUNT - 1), "next page boundary")
				if page < game.hud.GUIDE_PAGE_COUNT - 1:
					navigation.get_child(1).pressed.emit()
					await settle()
			var navigation: HBoxContainer = game.hud.dialog.get_child(game.hud.dialog.get_child_count() - 1)
			navigation.get_child(0).pressed.emit()
			check(game.hud.guide_page == game.hud.GUIDE_PAGE_COUNT - 2, "guide page navigation backward")
	game.hud.show_settings()
	check(not game.hud.gameplay_root.visible, "title settings hide gameplay HUD")
	game.hud.show_countdown()
	check(game.hud.gameplay_root.visible, "countdown restores gameplay HUD")
	game.hud.hide_overlay()
	check(game.hud.gameplay_root.visible, "gameplay HUD stays visible")
	game.queue_free()
	paused = false
	await process_frame
	if failures == 0:
		print("PASS: title/how-to centering and HUD visibility")
	quit(1 if failures else 0)
