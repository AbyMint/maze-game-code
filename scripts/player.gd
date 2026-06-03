extends CharacterBody3D


const VIEW_FIRST_PERSON := 0
const VIEW_THIRD_PERSON := 1
const VIEW_ISOMETRIC := 2

const CAMERA_ROTATION_STEPS := [0.0, 90.0, 180.0, 270.0]


var maze_origin := Vector3.ZERO
var cell_size := 2.0
var player_height := 0.95

var current_cell := Vector2i.ZERO
var target_cell := Vector2i.ZERO
var target_position := Vector3.ZERO
var moving := false

var current_yaw := 0.0
var target_yaw := 0.0
var view_mode := VIEW_THIRD_PERSON
var camera_rotation_index := 0
var facing_direction := Vector2i(0, -1)

var body_mesh: MeshInstance3D
var camera_pivot: Node3D
var camera: Camera3D
var look_arrow_root: Node3D
var look_arrow: Node3D
var look_arrow_shaft: MeshInstance3D
var look_arrow_head: MeshInstance3D

var turn_speed := 8.0
var camera_lerp_speed := 10.0
var first_person_camera_position := Vector3(0.0, 1.55, 0.2)
var third_person_camera_position := Vector3(0.0, 2.1, 6.0)
var isometric_camera_position := Vector3(0.0, 14.0, 14.0)
var first_person_camera_rotation := Vector3(0.0, 0.0, 0.0)
var third_person_camera_rotation := Vector3(-14.0, 0.0, 0.0)
var isometric_camera_rotation := Vector3(-45.0, 0.0, 0.0)


func _ready() -> void:
	_build_player_body()


func _build_player_body() -> void:
	body_mesh = MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.45
	capsule.height = 1.3
	body_mesh.mesh = capsule
	body_mesh.position = Vector3(0.0, player_height, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.95, 0.95, 0.98)
	body_mesh.material_override = material
	add_child(body_mesh)

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.4
	collision.shape = shape
	collision.position = Vector3(0.0, player_height, 0.0)
	add_child(collision)

	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3.ZERO
	add_child(camera_pivot)

	camera = Camera3D.new()
	camera.current = true
	camera.position = third_person_camera_position
	camera.rotation_degrees = third_person_camera_rotation
	camera_pivot.add_child(camera)

	look_arrow_root = Node3D.new()
	look_arrow_root.position = Vector3(0.0, 2.4, 0.0)
	add_child(look_arrow_root)

	look_arrow = Node3D.new()
	look_arrow_root.add_child(look_arrow)

	look_arrow_shaft = MeshInstance3D.new()
	var shaft_mesh := CylinderMesh.new()
	shaft_mesh.top_radius = 0.05
	shaft_mesh.bottom_radius = 0.05
	shaft_mesh.height = 0.45
	look_arrow_shaft.mesh = shaft_mesh
	look_arrow_shaft.position = Vector3(0.0, 0.22, 0.0)
	var shaft_material := StandardMaterial3D.new()
	shaft_material.albedo_color = Color(1.0, 0.85, 0.15)
	look_arrow_shaft.material_override = shaft_material
	look_arrow.add_child(look_arrow_shaft)

	look_arrow_head = MeshInstance3D.new()
	var head_mesh := CylinderMesh.new()
	head_mesh.top_radius = 0.01
	head_mesh.bottom_radius = 0.16
	head_mesh.height = 0.38
	head_mesh.radial_segments = 12
	look_arrow_head.mesh = head_mesh
	look_arrow_head.position = Vector3(0.0, 0.56, 0.0)
	look_arrow_head.rotation_degrees = Vector3(0.0, 0.0, 180.0)
	look_arrow_head.material_override = shaft_material
	look_arrow.add_child(look_arrow_head)

	_apply_view_mode(true)


func configure_maze(new_cell_size: float, new_height: float) -> void:
	cell_size = new_cell_size
	player_height = new_height


func set_maze_origin(origin: Vector3) -> void:
	maze_origin = origin


func place_at_cell(cell: Vector2i) -> void:
	current_cell = cell
	target_cell = cell
	target_position = _cell_to_world(cell)
	global_position = target_position
	moving = false
	current_yaw = 0.0
	target_yaw = 0.0
	facing_direction = Vector2i(0, -1)
	rotation.y = 0.0
	_update_look_arrow()


func is_moving() -> bool:
	return moving


func get_current_cell() -> Vector2i:
	return current_cell


func get_facing_direction() -> Vector2i:
	return facing_direction


func move_to_cell(cell: Vector2i, direction: Vector2i, update_facing: bool = true) -> void:
	if moving:
		return
	target_cell = cell
	target_position = _cell_to_world(cell)
	moving = true
	if update_facing:
		_set_facing(direction)
	target_yaw = _direction_to_yaw(direction)


func move_relative(relative_direction: Vector2i) -> bool:
	var absolute_direction := _relative_to_absolute_direction(relative_direction)
	if absolute_direction == Vector2i.ZERO:
		return false
	var next_cell := current_cell + absolute_direction
	move_to_cell(next_cell, absolute_direction)
	return true


func rotate_left() -> void:
	_set_facing(_rotate_direction_left(facing_direction))


func rotate_right() -> void:
	_set_facing(_rotate_direction_right(facing_direction))


func _physics_process(delta: float) -> void:
	current_yaw = lerp_angle(current_yaw, target_yaw, turn_speed * delta)
	rotation.y = current_yaw
	_update_camera(delta)

	if not moving:
		return

	global_position = global_position.move_toward(target_position, 6.0 * delta)
	if global_position.distance_to(target_position) <= 0.01:
		global_position = target_position
		current_cell = target_cell
		moving = false


func toggle_view_mode() -> void:
	view_mode += 1
	if view_mode > VIEW_ISOMETRIC:
		view_mode = VIEW_FIRST_PERSON
	_apply_view_mode(false)


func set_view_mode(mode: int) -> void:
	view_mode = mode
	_apply_view_mode(false)


func get_view_mode() -> int:
	return view_mode


func toggle_camera_rotation() -> void:
	camera_rotation_index = (camera_rotation_index + 1) % CAMERA_ROTATION_STEPS.size()


func rotate_camera_left() -> void:
	camera_rotation_index = (camera_rotation_index + CAMERA_ROTATION_STEPS.size() - 1) % CAMERA_ROTATION_STEPS.size()


func rotate_camera_right() -> void:
	camera_rotation_index = (camera_rotation_index + 1) % CAMERA_ROTATION_STEPS.size()


func _apply_view_mode(force_snap: bool) -> void:
	if body_mesh:
		body_mesh.visible = view_mode != VIEW_FIRST_PERSON
	if look_arrow:
		look_arrow.visible = view_mode == VIEW_THIRD_PERSON

	if camera:
		if view_mode == VIEW_FIRST_PERSON:
			if force_snap:
				camera.position = first_person_camera_position
				camera.rotation_degrees = first_person_camera_rotation
		elif view_mode == VIEW_THIRD_PERSON:
			if force_snap:
				camera.position = third_person_camera_position
				camera.rotation_degrees = third_person_camera_rotation
		else:
			if force_snap:
				camera.position = isometric_camera_position
				camera.rotation_degrees = isometric_camera_rotation


func _update_camera(delta: float) -> void:
	if not camera:
		return

	var target_camera_position := first_person_camera_position
	var target_rotation := first_person_camera_rotation
	if view_mode == VIEW_THIRD_PERSON:
		target_camera_position = third_person_camera_position
		target_rotation = third_person_camera_rotation
	elif view_mode == VIEW_ISOMETRIC:
		target_camera_position = isometric_camera_position
		target_rotation = isometric_camera_rotation

	var target_world_yaw := current_yaw + deg_to_rad(CAMERA_ROTATION_STEPS[camera_rotation_index])
	if view_mode == VIEW_ISOMETRIC:
		target_world_yaw = deg_to_rad(CAMERA_ROTATION_STEPS[camera_rotation_index])

	camera_pivot.top_level = true
	camera_pivot.global_position = global_position
	var pivot_rotation := camera_pivot.global_rotation
	pivot_rotation.y = lerp_angle(pivot_rotation.y, target_world_yaw, camera_lerp_speed * delta)
	camera_pivot.global_rotation = pivot_rotation
	camera.position = camera.position.lerp(target_camera_position, camera_lerp_speed * delta)
	var current_rotation := camera.rotation_degrees
	current_rotation.x = lerp(current_rotation.x, target_rotation.x, camera_lerp_speed * delta)
	current_rotation.y = lerp(current_rotation.y, target_rotation.y, camera_lerp_speed * delta)
	current_rotation.z = lerp(current_rotation.z, target_rotation.z, camera_lerp_speed * delta)
	camera.rotation_degrees = current_rotation
	_update_look_arrow()


func _cell_to_world(cell: Vector2i) -> Vector3:
	return maze_origin + Vector3(cell.x * cell_size, player_height, cell.y * cell_size)


func _direction_to_yaw(direction: Vector2i) -> float:
	if direction == Vector2i(0, -1):
		return 0.0
	if direction == Vector2i(1, 0):
		return PI * 0.5
	if direction == Vector2i(0, 1):
		return PI
	if direction == Vector2i(-1, 0):
		return -PI * 0.5
	return rotation.y


func _relative_to_absolute_direction(relative_direction: Vector2i) -> Vector2i:
	var forward := facing_direction
	var right := Vector2i(-forward.y, forward.x)
	if relative_direction == Vector2i(0, -1):
		return forward
	if relative_direction == Vector2i(0, 1):
		return -forward
	if relative_direction == Vector2i(-1, 0):
		return -right
	if relative_direction == Vector2i(1, 0):
		return right
	return Vector2i.ZERO


func _set_facing(new_direction: Vector2i) -> void:
	if new_direction == Vector2i.ZERO:
		return
	facing_direction = new_direction
	target_yaw = _direction_to_yaw(new_direction)
	_update_look_arrow()


func _rotate_direction_left(direction: Vector2i) -> Vector2i:
	return Vector2i(-direction.y, direction.x)


func _rotate_direction_right(direction: Vector2i) -> Vector2i:
	return Vector2i(direction.y, -direction.x)


func _update_look_arrow() -> void:
	if not look_arrow:
		return
	look_arrow.rotation.y = _direction_to_yaw(facing_direction)