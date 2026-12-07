extends RefCounted

const Progression = preload("res://scripts/progression.gd")
const IDS := ["survive", "kills100", "kills150", "stage_skill", "combo", "all_stages", "all_skills", "all_max", "no_damage", "no_kills"]
var path := "user://horde_hunter_achievements.cfg"
var unlocked: Dictionary = {}
var cleared_maps: Dictionary = {}
var best_ranks: Dictionary = {}
var acquired: Dictionary = {}

func load_data() -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	for id in IDS:
		if config.get_value("achievements", id, false) == true:
			unlocked[id] = true
	for map in range(3):
		if config.get_value("maps", str(map), false) == true:
			cleared_maps[map] = true
	for id in Progression.OPTIONS + Progression.SPECIAL.keys() + ["convergence"]:
		var rank = config.get_value("skills", id, 0)
		if rank is int and rank > 0:
			best_ranks[id] = rank
			acquired[id] = true

func save_data() -> bool:
	var config := ConfigFile.new()
	for id in unlocked:
		config.set_value("achievements", id, true)
	for map in cleared_maps:
		config.set_value("maps", str(map), true)
	for id in best_ranks:
		config.set_value("skills", id, best_ranks[id])
	var error := config.save(path)
	if error != OK:
		push_warning("Could not save achievements: %s" % error_string(error))
	return error == OK

func all_completed() -> bool:
	for id in IDS:
		if not unlocked.has(id):
			return false
	return true

func unlock(id: String) -> bool:
	if id not in IDS or unlocked.has(id):
		return false
	unlocked[id] = true
	return true

func record_attack(kills: int) -> Array:
	var newly: Array = []
	if kills >= 100 and unlock("kills100"):
		newly.append("kills100")
	if kills >= 150 and unlock("kills150"):
		newly.append("kills150")
	if not newly.is_empty():
		save_data()
	return newly

func record_skill(id: String, progress: RefCounted) -> Array:
	var rank := 1
	if id in progress.ranks:
		rank = progress.ranks[id]
	elif id in progress.special_ranks:
		rank = progress.special_ranks[id]
	best_ranks[id] = maxi(int(best_ranks.get(id, 0)), rank)
	acquired[id] = true
	var newly: Array = []
	if id in progress.SPECIAL and progress.SPECIAL[id].has("map") and unlock("stage_skill"):
		newly.append("stage_skill")
	if progress.convergence_unlocked:
		best_ranks["convergence"] = 1
		acquired["convergence"] = true
		if unlock("combo"):
			newly.append("combo")
	var all_owned := true
	var all_maxed := true
	for key in Progression.OPTIONS:
		all_owned = all_owned and acquired.has(key)
		if key != "heal":
			all_maxed = all_maxed and int(best_ranks.get(key, 0)) >= Progression.MAX_RANK
	for key in Progression.SPECIAL:
		all_owned = all_owned and acquired.has(key)
		all_maxed = all_maxed and int(best_ranks.get(key, 0)) >= Progression.SPECIAL[key].max
	all_owned = all_owned and acquired.has("convergence")
	all_maxed = all_maxed and acquired.has("convergence")
	if all_owned and unlock("all_skills"):
		newly.append("all_skills")
	if all_maxed and unlock("all_max"):
		newly.append("all_max")
	save_data()
	return newly

func record_clear(map: int, damage_taken: bool, kills: int) -> Array:
	var newly: Array = []
	cleared_maps[map] = true
	for id in ["survive", "all_stages" if cleared_maps.size() == 3 else "", "no_damage" if not damage_taken else "", "no_kills" if kills == 0 else ""]:
		if unlock(id):
			newly.append(id)
	save_data()
	return newly
