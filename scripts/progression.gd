extends RefCounted

const MAX_RANK := 5
const OPTIONS := ["speed", "radius", "cooldown", "vitality", "heal", "experience"]
const SPECIAL := {
	"chain_master": {"max": 3},
	"magnet": {"max": 3},
	"double": {"max": 1},
	"blood": {"max": 3},
	"momentum": {"max": 3},
	"grass_stride": {"max": 1, "map": 0},
	"desert_wave": {"max": 1, "map": 1},
	"snow_vigor": {"max": 1, "map": 2},
}
var level := 1
var experience := 0.0
var pending_choices := 0
var ranks := {"speed": 0, "radius": 0, "cooldown": 0, "vitality": 0, "experience": 0}
var special_ranks := {"chain_master": 0, "magnet": 0, "double": 0, "blood": 0, "momentum": 0, "grass_stride": 0, "desert_wave": 0, "snow_vigor": 0}
var map_index := 0
var convergence_unlocked := false
var rng := RandomNumberGenerator.new()
func _init() -> void:
	rng.randomize()
func required_exp() -> float:
	return 10.0 + 5.0 * (level - 1)
func award(base_amount: float) -> void:
	experience += base_amount * (1.0 + 0.1 * ranks.experience)
	while experience + 0.000001 >= required_exp():
		experience = maxf(0.0, experience - required_exp())
		level += 1
		pending_choices += 1
func candidates(hp: int, max_hp: int) -> Array:
	var available: Array = []
	for id in OPTIONS:
		if id == "heal":
			if hp < max_hp:
				available.append(id)
		elif ranks[id] < MAX_RANK:
			available.append(id)
	var special: Array = []
	if level >= 5:
		for id in SPECIAL:
			if SPECIAL[id].has("map") and SPECIAL[id].map != map_index:
				continue
			if special_ranks[id] < SPECIAL[id].max:
				special.append(id)
	shuffle_options(available)
	shuffle_options(special)
	var result: Array = []
	if not special.is_empty():
		result.append(special.pop_back())
	while result.size() < 3 and not available.is_empty():
		result.append(available.pop_back())
	while result.size() < 3 and not special.is_empty():
		result.append(special.pop_back())
	return result
func shuffle_options(available: Array) -> void:
	# Fisher-Yates shuffle with this instance's RNG.
	for i in range(available.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var temp = available[i]
		available[i] = available[j]
		available[j] = temp
