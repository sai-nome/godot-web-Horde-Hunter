extends SceneTree
const Main = preload("res://scenes/main.tscn")
var failures := 0
func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = Main.instantiate()
	root.add_child(game)
	await create_timer(0.1, true).timeout
	check(game.state == "TITLE" and paused and game.spawner.living_count() == 0 and game.difficulty.elapsed == 0.0, "title freezes game")
	game.hud.character_selection_requested.emit()
	game.hud.character_selected.emit(0)
	game.hud.map_selection_requested.emit()
	check(game.state == "MAP_SELECT" and paused, "start opens stage selection")
	game.hud.map_selected.emit(0)
	check(game.state == "COUNTDOWN" and paused and game.hud.countdown_remaining == 3.0, "start begins countdown")
	game.hud._process(1.0)
	check(game.state == "COUNTDOWN" and game.difficulty.elapsed == 0.0 and game.spawner.living_count() == 0, "countdown freezes simulation")
	game.hud._process(2.0)
	check(game.state == "PLAYING" and not paused, "countdown starts game")
	game.settings.hitstop = true
	game.start_hitstop(100)
	check(game.hitstop_active and paused and is_equal_approx(game.impact_stop_duration(100), 0.08), "100 kill hitstop")
	game.toggle_pause()
	check(game.state == "PAUSED" and paused, "pause during hitstop")
	game._end_hitstop(game.hitstop_generation)
	check(game.state == "PAUSED" and paused, "hitstop cannot cancel pause")
	game.toggle_pause()
	check(game.state == "PLAYING" and not paused, "resume after hitstop")
	for pair in [[10, 0.0, 0.0], [30, 0.025, 3.0], [50, 0.045, 6.0], [100, 0.08, 10.0], [150, 0.10, 12.0]]:
		check(is_equal_approx(game.impact_stop_duration(pair[0]), pair[1]) and game.impact_amplitude(pair[0]) == pair[2], "impact tier %d" % pair[0])
	game._finish_game("TIME UP")
	check(game.state == "RESULT" and paused, "result state")
	game.hud.title_requested.emit()
	check(game.state == "TITLE" and paused and game.difficulty.elapsed == 0.0, "result to title")
	game.hud.character_selection_requested.emit()
	game.hud.character_selected.emit(0)
	game.hud.map_selection_requested.emit()
	game.hud.map_selected.emit(0)
	check(game.state == "COUNTDOWN" and paused, "retry countdown")
	game.queue_free()
	paused = false
	await process_frame
	if failures == 0:
		print("PASS: title, countdown, hitstop, pause, result and retry")
	quit(1 if failures else 0)
