extends RefCounted
# Radius is the unupgraded attack radius in pixels; unlock refers to an achievement ID.
const ROSTER := [
 {"id": "hunter", "speed": 180.0, "unlock": "", "radius": 80.0, "shape": "circle", "color": Color("2e8ad1")},
 {"id": "vanguard", "speed": 185.0, "unlock": "survive", "radius": 110.0, "shape": "fan", "color": Color("ed6d58")},
 {"id": "ranger", "speed": 195.0, "unlock": "kills100", "radius": 180.0, "shape": "line", "color": Color("72cb84")},
 {"id": "mystic", "speed": 190.0, "unlock": "combo", "radius": 50.0, "shape": "lightning", "color": Color("bd85ed")},
 {"id": "champion", "speed": 200.0, "unlock": "all_stages", "radius": 155.0, "shape": "cross", "color": Color("f1bd50")},
]
static func unlocked_indices(achievements: Dictionary) -> Array[int]:
 var result: Array[int] = []
 for i in ROSTER.size():
  if ROSTER[i].unlock == "" or achievements.has(ROSTER[i].unlock):
   result.append(i)
 return result
