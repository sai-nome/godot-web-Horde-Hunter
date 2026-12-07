extends RefCounted

# Each entry is [start time, enemies/second, cap, normal, fast, tank, exploder, charger weights].
const STAGES := [
	[0.0, 10.0, 100, 100, 0, 0, 0, 0],
	[60.0, 11.0, 110, 75, 15, 0, 10, 0],
	[120.0, 12.0, 120, 60, 20, 10, 10, 0],
	[180.0, 13.0, 130, 50, 20, 10, 15, 5],
	[240.0, 14.0, 140, 40, 20, 10, 20, 10],
]
const RUSH_START := 180.0
const RUSH_DURATION := 15.0
const RUSH_MULTIPLIER := 2.0
const FINAL_START := 270.0
const FINAL_END := 300.0
const FINAL_MULTIPLIER := 3.0
const FINAL_MAX_ENEMIES := 180
var elapsed := 0.0
var stage_index := 0
func tick(delta: float) -> void:
	elapsed += maxf(delta, 0.0)
	while stage_index + 1 < STAGES.size() and elapsed >= STAGES[stage_index + 1][0]:
		stage_index += 1
func stage() -> Array:
	return STAGES[stage_index]
func is_rush_active() -> bool:
	return elapsed >= RUSH_START and elapsed < RUSH_START + RUSH_DURATION
func rush_remaining() -> float:
	return maxf(0.0, RUSH_START + RUSH_DURATION - elapsed) if is_rush_active() else 0.0
func spawn_rate() -> float:
	return stage()[1] * (FINAL_MULTIPLIER if is_final_rush() else (RUSH_MULTIPLIER if is_rush_active() else 1.0))
func is_final_rush() -> bool:
	return elapsed >= FINAL_START and elapsed < FINAL_END
func max_enemies() -> int:
	return FINAL_MAX_ENEMIES if is_final_rush() else stage()[2]
func reset() -> void:
	elapsed = 0.0
	stage_index = 0
