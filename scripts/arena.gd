extends Node2D

const CELL := 40.0
const WIDTH := 64
const HEIGHT := 48
const ORIGIN := Vector2(-WIDTH * CELL / 2.0, -HEIGHT * CELL / 2.0)
const CLEARANCE := 16.0
# Direct motion uses the 12px body radius, not the more conservative grid margin.
const DIRECT_CLEARANCE := 11.5
const OBSTACLES := [
	Rect2(330, -280, 400, 180), Rect2(330, 100, 400, 180),
	Rect2(850, 180, 140, 140), Rect2(-778, -402, 180, 180),
	Rect2(-858, 144, 180, 160), Rect2(-542, 411, 220, 130),
	Rect2(-380, -350, 70, 290), Rect2(-380, 60, 70, 220),
]
const DESERT_OBSTACLES := [
	Rect2(320, -310, 360, 160), Rect2(320, 150, 360, 160),
	Rect2(-760, -350, 160, 200), Rect2(-820, 200, 200, 160), Rect2(-450, 430, 240, 120), Rect2(830, -120, 150, 180),
	Rect2(-300, -420, 70, 360), Rect2(-300, 60, 70, 340),
]
const SNOW_OBSTACLES := [
	Rect2(300, -300, 420, 160), Rect2(300, 140, 420, 160),
	Rect2(-780, -420, 200, 160), Rect2(-820, 150, 160, 200), Rect2(-480, 390, 160, 180), Rect2(800, 340, 180, 140),
	Rect2(-320, -400, 70, 340), Rect2(-320, 60, 70, 340),
]
var map_index := 0
var obstacles: Array = OBSTACLES
var blocked := PackedByteArray()
var distances := PackedInt32Array()
var player: Node2D
var update_remaining := 0.0
var last_target := -1
var last_forced_repath := -10000
func _ready() -> void:
	set_map(0)
func set_map(index: int) -> void:
	map_index = clampi(index, 0, 2)
	obstacles = [OBSTACLES, DESERT_OBSTACLES, SNOW_OBSTACLES][map_index]
	for child in get_children():
		if child is StaticBody2D:
			child.free()
	blocked.resize(WIDTH * HEIGHT)
	blocked.fill(0)
	distances.resize(WIDTH * HEIGHT)
	distances.fill(-1)
	last_target = -1
	for rect in obstacles:
		add_wall(rect)
	# Boundary walls keep every walkable cell in one connected arena.
	var bounds := Rect2(ORIGIN, Vector2(WIDTH, HEIGHT) * CELL)
	add_wall(Rect2(bounds.position.x - 64, bounds.position.y - 64, bounds.size.x + 128, 64))
	add_wall(Rect2(bounds.position.x - 64, bounds.end.y, bounds.size.x + 128, 64))
	add_wall(Rect2(bounds.position.x - 64, bounds.position.y, 64, bounds.size.y))
	add_wall(Rect2(bounds.end.x, bounds.position.y, 64, bounds.size.y))
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var cell_rect := Rect2(ORIGIN + Vector2(x, y) * CELL, Vector2(CELL, CELL))
			for rect in obstacles:
				if rect.grow(CLEARANCE).intersects(cell_rect):
					blocked[y * WIDTH + x] = 1
					break
	queue_redraw()
	if is_instance_valid(player):
		rebuild_field(nearest_open_index(player.global_position))
func add_wall(rect: Rect2) -> void:
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	wall.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	wall.add_child(collision)
	add_child(wall)
func _draw() -> void:
	for rect in obstacles:
		if map_index != 0:
			var dark := Color(0.36, 0.23, 0.15) if map_index == 1 else Color(0.29, 0.45, 0.54)
			var light := Color(0.64, 0.43, 0.25) if map_index == 1 else Color(0.63, 0.80, 0.87)
			draw_rect(rect, dark)
			draw_rect(rect.grow(-5), light)
			draw_rect(rect, dark.lightened(0.2), false, 3.0)
			continue
		# Forest silhouettes stay inside the actual rectangular collision area.
		draw_rect(rect, Color(0.08, 0.20, 0.10))
		draw_rect(rect.grow(-3), Color(0.11, 0.27, 0.12))
		var columns := maxi(1, floori(rect.size.x / 36.0))
		var rows := maxi(1, floori(rect.size.y / 36.0))
		var step := Vector2(rect.size.x / columns, rect.size.y / rows)
		var tree_radius := minf(step.x, step.y) * 0.46
		for row in rows:
			for column in columns:
				var tree_pos: Vector2 = rect.position + Vector2(column + 0.5, row + 0.5) * step
				var shade := 0.025 * ((column * 3 + row * 5) % 3)
				draw_circle(tree_pos, tree_radius, Color(0.09 + shade, 0.32 + shade, 0.14))
				draw_circle(tree_pos + Vector2(-tree_radius * 0.22, -tree_radius * 0.25), tree_radius * 0.53, Color(0.20 + shade, 0.44 + shade, 0.19, 0.8))
		draw_rect(rect, Color(0.26, 0.42, 0.18), false, 3.0)
	draw_rect(Rect2(ORIGIN, Vector2(WIDTH, HEIGHT) * CELL), Color(0.16, 0.30, 0.12), false, 4.0)
func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	update_remaining -= delta
	if update_remaining <= 0.0:
		update_remaining = 0.5
		var target := nearest_open_index(player.global_position)
		if target != last_target:
			rebuild_field(target)
func cell_index(pos: Vector2) -> int:
	var cell := (pos - ORIGIN) / CELL
	var x := floori(cell.x)
	var y := floori(cell.y)
	return y * WIDTH + x if x >= 0 and x < WIDTH and y >= 0 and y < HEIGHT else -1
func cell_center(index: int) -> Vector2:
	return ORIGIN + Vector2(index % WIDTH + 0.5, index / WIDTH + 0.5) * CELL
func nearest_open_index(pos: Vector2) -> int:
	var idx := cell_index(pos)
	if idx < 0:
		return -1
	if blocked[idx] == 0:
		return idx
	var best := -1
	var best_dist := INF
	var cx := idx % WIDTH
	var cy := idx / WIDTH
	for y in range(maxi(0, cy - 4), mini(HEIGHT, cy + 5)):
		for x in range(maxi(0, cx - 4), mini(WIDTH, cx + 5)):
			var i := y * WIDTH + x
			var d := cell_center(i).distance_squared_to(pos)
			if blocked[i] == 0 and d < best_dist:
				best = i
				best_dist = d
	return best
func rebuild_field(target: int) -> void:
	last_target = target
	distances.fill(-1)
	if target < 0:
		return
	var queue := PackedInt32Array([target])
	distances[target] = 0
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		var x := current % WIDTH
		var y := current / WIDTH
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var nx: int = x + offset.x
			var ny: int = y + offset.y
			if nx < 0 or nx >= WIDTH or ny < 0 or ny >= HEIGHT:
				continue
			var next := ny * WIDTH + nx
			if blocked[next] == 0 and distances[next] < 0:
				distances[next] = distances[current] + 1
				queue.append(next)
func request_repath() -> void:
	# One shared rebuild at most per second, even when many enemies are stuck.
	var now := Time.get_ticks_msec()
	if now - last_forced_repath >= 1000 and is_instance_valid(player):
		last_forced_repath = now
		rebuild_field(nearest_open_index(player.global_position))
func is_spawn_valid(pos: Vector2, player_pos: Vector2) -> bool:
	var bounds := Rect2(ORIGIN, Vector2(WIDTH, HEIGHT) * CELL).grow(-CLEARANCE)
	if not bounds.has_point(pos):
		return false
	var idx := cell_index(pos)
	if idx < 0 or blocked[idx] != 0 or pos.distance_squared_to(player_pos) < 40.0 * 40.0:
		return false
	# Refresh if the scene has not yet had its first physics update.
	if last_target < 0:
		rebuild_field(nearest_open_index(player_pos))
	return distances[idx] >= 0
func has_clear_path(from: Vector2, to: Vector2) -> bool:
	for rect in obstacles:
		if segment_intersects_rect(from, to, rect.grow(DIRECT_CLEARANCE)):
			return false
	return true
func segment_intersects_rect(from: Vector2, to: Vector2, rect: Rect2) -> bool:
	var direction := to - from
	var enter := 0.0
	var leave := 1.0
	for axis in range(2):
		var origin: float = from[axis]
		var delta: float = direction[axis]
		var low: float = rect.position[axis]
		var high: float = rect.end[axis]
		if absf(delta) < 0.00001:
			if origin < low or origin > high:
				return false
		else:
			var a := (low - origin) / delta
			var b := (high - origin) / delta
			enter = maxf(enter, minf(a, b))
			leave = minf(leave, maxf(a, b))
			if enter > leave:
				return false
	return true
func next_point(from: Vector2, to: Vector2) -> Vector2:
	if has_clear_path(from, to):
		return to
	var index := cell_index(from)
	if index < 0:
		return from
	if blocked[index] != 0:
		var open := nearest_open_index(from)
		return cell_center(open) if open >= 0 else from
	if distances[index] < 0:
		return from
	var best := index
	var x := index % WIDTH
	var y := index / WIDTH
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var nx: int = x + offset.x
		var ny: int = y + offset.y
		if nx >= 0 and nx < WIDTH and ny >= 0 and ny < HEIGHT:
			var candidate := ny * WIDTH + nx
			if distances[candidate] >= 0 and distances[candidate] < distances[best]:
				best = candidate
	return cell_center(best)
