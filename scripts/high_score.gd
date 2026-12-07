extends RefCounted
var path := "user://horde_hunter_high_score.cfg"
var best := 0
func load_score() -> void:
	var config := ConfigFile.new()
	if config.load(path) == OK:
		best = maxi(0, int(config.get_value("score", "best", 0)))
func record(value: int) -> bool:
	if value <= best:
		return true
	best = value
	var config := ConfigFile.new()
	config.set_value("score", "best", best)
	var error := config.save(path)
	if error != OK:
		push_warning("Could not save high score: %s" % error_string(error))
	return error == OK
