extends Node3D

const CELL_WALL := 0
const CELL_PATH := 1

const DIRECTIONS := [
	Vector2i(0, -1),
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
]

@onready var level_root = $LevelRoot
@onready var player = $Player
@onready var level_label: Label = $CanvasLayer/LevelLabel
@onready var touch_controls = $CanvasLayer/TouchControls

var rng := RandomNumberGenerator.new()
var current_level := 0
var maze_width := 0
var maze_height := 0
var maze_grid: Array = []
var maze_start := Vector2i.ZERO
var maze_exit := Vector2i.ZERO
var maze_origin := Vector3.ZERO

var cell_size := 2.0
var wall_height := 1.8
var player_height := 0.95
var max_maze_size := 23
var base_maze_size := 11

var wall_material: StandardMaterial3D
var floor_light_material: StandardMaterial3D
var floor_dark_material: StandardMaterial3D
var entrance_material: StandardMaterial3D
var exit_material: StandardMaterial3D
var wall_mesh: BoxMesh
var floor_mesh: BoxMesh
var entrance_mesh: CylinderMesh
var exit_mesh: CylinderMesh

var level_transitioning := false


func _ready() -> void:
	rng.randomize()
	_setup_resources()
	touch_controls.move_forward_requested.connect(_on_move_forward_requested)
	touch_controls.move_back_requested.connect(_on_move_back_requested)
	touch_controls.rotate_left_requested.connect(_on_rotate_left_requested)
	touch_controls.rotate_right_requested.connect(_on_rotate_right_requested)
	touch_controls.view_requested.connect(_on_view_requested)
	touch_controls.camera_rotate_requested.connect(_on_camera_rotate_requested)
	touch_controls.exit_requested.connect(_on_exit_requested)
	_start_next_level()


func _setup_resources() -> void:
	wall_material = _create_material(Color(0.18, 0.42, 0.95))
	floor_light_material = _create_material(Color(0.88, 0.88, 0.83))
	floor_dark_material = _create_material(Color(0.23, 0.23, 0.26))
	entrance_material = _create_material(Color(0.2, 0.82, 0.35))
	exit_material = _create_material(Color(0.95, 0.8, 0.18))

	wall_mesh = BoxMesh.new()
	wall_mesh.size = Vector3(cell_size, wall_height, cell_size)

	floor_mesh = BoxMesh.new()
	floor_mesh.size = Vector3(cell_size, 0.16, cell_size)

	entrance_mesh = CylinderMesh.new()
	entrance_mesh.top_radius = 0.45
	entrance_mesh.bottom_radius = 0.45
	entrance_mesh.height = 0.9
	entrance_mesh.radial_segments = 10

	exit_mesh = CylinderMesh.new()
	exit_mesh.top_radius = 0.5
	exit_mesh.bottom_radius = 0.5
	exit_mesh.height = 1.0
	exit_mesh.radial_segments = 12

	player.call("configure_maze", cell_size, player_height)


func _create_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	material.metallic = 0.0
	return material


func _start_next_level() -> void:
	level_transitioning = false
	current_level += 1
	_clear_level_root()
	_generate_level_dimensions()
	_generate_maze()
	_build_maze_geometry()
	_place_player()
	level_label.text = "Level %d | Swipe or use arrows" % current_level


func _clear_level_root() -> void:
	for child in level_root.get_children():
		child.queue_free()


func _generate_level_dimensions() -> void:
	var size := base_maze_size + (current_level - 1) * 2
	size = min(size, max_maze_size)
	if size % 2 == 0:
		size += 1
	maze_width = size
	maze_height = size
	maze_origin = Vector3(-((maze_width - 1) * cell_size) * 0.5, 0.0, -((maze_height - 1) * cell_size) * 0.5)
	player.call("set_maze_origin", maze_origin)


func _generate_maze() -> void:
	maze_grid.clear()
	for x in range(maze_width):
		var column: Array = []
		for y in range(maze_height):
			column.append(CELL_WALL)
		maze_grid.append(column)

	maze_start = Vector2i(1, 1)
	var stack: Array = [maze_start]
	maze_grid[maze_start.x][maze_start.y] = CELL_PATH

	while stack.size() > 0:
		var current: Vector2i = stack[stack.size() - 1]
		var neighbors := _get_unvisited_neighbors(current)
		if neighbors.is_empty():
			stack.pop_back()
			continue

		neighbors.shuffle()
		var next_cell: Vector2i = neighbors[0]
		var between := Vector2i((current.x + next_cell.x) >> 1, (current.y + next_cell.y) >> 1)
		maze_grid[between.x][between.y] = CELL_PATH
		maze_grid[next_cell.x][next_cell.y] = CELL_PATH
		stack.append(next_cell)

	maze_exit = _find_farthest_path_cell(maze_start)


func _get_unvisited_neighbors(cell: Vector2i) -> Array:
	var result: Array = []
	for direction in DIRECTIONS:
		var candidate: Vector2i = cell + direction * 2
		if candidate.x <= 0 or candidate.y <= 0:
			continue
		if candidate.x >= maze_width - 1 or candidate.y >= maze_height - 1:
			continue
		if maze_grid[candidate.x][candidate.y] == CELL_WALL:
			result.append(candidate)
	return result


func _find_farthest_path_cell(start_cell: Vector2i) -> Vector2i:
	var distances: Dictionary = {start_cell: 0}
	var queue: Array = [start_cell]
	var farthest := start_cell

	while queue.size() > 0:
		var cell: Vector2i = queue.pop_front()
		var current_distance: int = distances[cell]
		if current_distance > distances[farthest]:
			farthest = cell

		for direction in DIRECTIONS:
			var neighbor: Vector2i = cell + direction
			if not _is_inside_maze(neighbor):
				continue
			if maze_grid[neighbor.x][neighbor.y] != CELL_PATH:
				continue
			if distances.has(neighbor):
				continue
			distances[neighbor] = current_distance + 1
			queue.append(neighbor)

	return farthest


func _build_maze_geometry() -> void:
	for x in range(maze_width):
		for y in range(maze_height):
			var world_position := _cell_to_world(Vector2i(x, y))
			_build_floor_tile(world_position, (x + y) % 2 == 0)
			if maze_grid[x][y] == CELL_WALL:
				_build_wall_tile(world_position)

	_build_marker(maze_start, entrance_mesh, entrance_material, 0.0)
	_build_exit_gate(maze_exit)


func _build_floor_tile(world_position: Vector3, use_light: bool) -> void:
	var tile := MeshInstance3D.new()
	tile.mesh = floor_mesh
	tile.material_override = floor_light_material if use_light else floor_dark_material
	tile.position = world_position + Vector3(0.0, -0.08, 0.0)
	level_root.add_child(tile)


func _build_wall_tile(world_position: Vector3) -> void:
	var wall := MeshInstance3D.new()
	wall.mesh = wall_mesh
	wall.material_override = wall_material
	wall.position = world_position + Vector3(0.0, wall_height * 0.5, 0.0)
	level_root.add_child(wall)


func _build_marker(cell: Vector2i, marker_mesh: Mesh, material: Material, height_offset: float) -> void:
	var marker := MeshInstance3D.new()
	marker.mesh = marker_mesh
	marker.material_override = material
	marker.position = _cell_to_world(cell) + Vector3(0.0, player_height + height_offset, 0.0)
	level_root.add_child(marker)


func _build_exit_gate(cell: Vector2i) -> void:
	var gate_root := Node3D.new()
	gate_root.position = _cell_to_world(cell)
	level_root.add_child(gate_root)

	var marker := MeshInstance3D.new()
	marker.mesh = exit_mesh
	marker.material_override = exit_material
	marker.position = Vector3(0.0, player_height, 0.0)
	gate_root.add_child(marker)

	var area := Area3D.new()
	gate_root.add_child(area)

	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.7
	cylinder.height = 2.0
	shape.shape = cylinder
	area.add_child(shape)
	area.body_entered.connect(_on_exit_body_entered)


func _place_player() -> void:
	player.call("place_at_cell", maze_start)


func _on_move_forward_requested() -> void:
	if level_transitioning:
		return
	if player.call("is_moving"):
		return

	var current_cell: Vector2i = player.call("get_current_cell")
	var absolute_direction: Vector2i = player.call("get_facing_direction")
	var next_cell := current_cell + absolute_direction
	if not _is_inside_maze(next_cell):
		return
	if maze_grid[next_cell.x][next_cell.y] != CELL_PATH:
		return

	player.call("move_to_cell", next_cell, absolute_direction, true)


func _on_move_back_requested() -> void:
	if level_transitioning:
		return
	if player.call("is_moving"):
		return

	var current_cell: Vector2i = player.call("get_current_cell")
	var facing_direction: Vector2i = player.call("get_facing_direction")
	var backward_direction := Vector2i(-facing_direction.x, -facing_direction.y)
	var next_cell := current_cell + backward_direction
	if not _is_inside_maze(next_cell):
		return
	if maze_grid[next_cell.x][next_cell.y] != CELL_PATH:
		return

	player.call("move_to_cell", next_cell, backward_direction, false)


func _on_rotate_left_requested() -> void:
	player.call("rotate_left")


func _on_rotate_right_requested() -> void:
	player.call("rotate_right")


func _on_view_requested() -> void:
	player.call("toggle_view_mode")


func _on_camera_rotate_requested() -> void:
	player.call("toggle_camera_rotation")


func _on_exit_requested() -> void:
	get_tree().quit()


func _on_exit_body_entered(body: Node) -> void:
	if level_transitioning:
		return
	if body != player:
		return
	level_transitioning = true
	_start_next_level()


func _is_inside_maze(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < maze_width and cell.y < maze_height


func _cell_to_world(cell: Vector2i) -> Vector3:
	return maze_origin + Vector3(cell.x * cell_size, 0.0, cell.y * cell_size)