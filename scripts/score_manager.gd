class_name ScoreManager
extends RefCounted
const POINTS_PER_KILL := 10
var total_score: int = 0
var max_kills: int = 0
var last_kills: int = 0
var last_multiplier: float = 1.0
static func multiplier_for(kills: int) -> float:
	return minf(3.5, 1.0 + 0.5 * floori(maxi(kills, 0) / 10.0))
static func points_for(kills: int) -> int:
	return roundi(POINTS_PER_KILL * maxi(kills, 0) * multiplier_for(kills))
func record_attack(kills: int, base_score: int = -1) -> int:
	last_kills = maxi(kills, 0)
	last_multiplier = multiplier_for(last_kills)
	max_kills = maxi(max_kills, last_kills)
	var points := points_for(last_kills) if base_score < 0 else roundi(maxi(0, base_score) * last_multiplier)
	total_score += points
	return points
func reset() -> void:
	total_score = 0
	max_kills = 0
	last_kills = 0
	last_multiplier = 1.0
