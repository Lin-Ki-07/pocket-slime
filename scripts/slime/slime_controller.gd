extends Node2D

@onready var body: Polygon2D = $Body

var is_pressed := false
var drag_offset := Vector2.ZERO
var drag_target_global_position := Vector2.ZERO
var previous_global_position := Vector2.ZERO
var release_velocity := Vector2.ZERO
var target_scale := Vector2.ONE
var scale_velocity := Vector2.ZERO

const REST_SCALE := Vector2.ONE
const PRESSED_SCALE := Vector2(1.06, 0.92)
const REST_COLOR := Color(0.18, 0.70, 0.96, 0.84)
const PRESSED_COLOR := Color(0.30, 0.82, 1.0, 0.90)

@export_group("Drag Feel")
@export_range(1.0, 40.0, 0.5) var follow_speed := 18.0
@export_range(0.0, 0.4, 0.01) var max_stretch := 0.10
@export_range(200.0, 3000.0, 50.0) var stretch_speed := 1250.0
@export_range(0.0, 1.0, 0.05) var pull_stretch_influence := 0.45
@export_range(80.0, 600.0, 10.0) var pull_stretch_distance := 260.0
@export_range(0.0, 0.2, 0.01) var max_pull_stretch := 0.08

@export_group("Deformation Feel")
@export_range(20.0, 200.0, 5.0) var deformation_stiffness := 95.0
@export_range(1.0, 30.0, 0.5) var deformation_damping := 12.0

@export_group("Release Feel")
@export_range(0.0, 1.0, 0.01) var release_power := 0.18
@export_range(100.0, 2000.0, 50.0) var max_release_speed := 650.0
@export_range(200.0, 6000.0, 100.0) var release_deceleration := 3200.0
@export_range(0.0, 100.0, 5.0) var stop_speed := 30.0

@export_group("Play Area")
@export_range(0.0, 500.0, 10.0) var screen_margin := 220.0

@export_group("Grounding")
@export var floor_node_path: NodePath = NodePath("../Floor")
@export_range(0.5, 1.0, 0.01) var fallback_floor_top_ratio := 0.82
@export_range(0.0, 0.8, 0.01) var floor_standing_depth_ratio := 0.50
@export_range(-80.0, 80.0, 1.0) var ground_overlap := 0.0


func _ready() -> void:
	_place_on_floor_at_start()
	drag_target_global_position = global_position
	previous_global_position = global_position


func _process(delta: float) -> void:
	if is_pressed:
		_follow_drag_target(delta)
	else:
		_apply_release_motion(delta)
	_apply_scale_spring(delta)
	body.color = body.color.lerp(PRESSED_COLOR if is_pressed else REST_COLOR, 12.0 * delta)
	previous_global_position = global_position


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_try_press(event.position)
		else:
			_release()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_try_press(event.position)
		else:
			_release()
	elif event is InputEventMouseMotion and is_pressed:
		_drag_to(event.position)
	elif event is InputEventScreenDrag and is_pressed:
		_drag_to(event.position)


func _try_press(screen_position: Vector2) -> void:
	var local_position := body.to_local(screen_position)
	if Geometry2D.is_point_in_polygon(local_position, body.polygon):
		is_pressed = true
		release_velocity = Vector2.ZERO
		scale_velocity = Vector2.ZERO
		drag_offset = global_position - screen_position
		drag_target_global_position = global_position
		target_scale = PRESSED_SCALE
		get_viewport().set_input_as_handled()


func _drag_to(screen_position: Vector2) -> void:
	drag_target_global_position = _clamp_to_play_area(screen_position + drag_offset)
	get_viewport().set_input_as_handled()


func _follow_drag_target(delta: float) -> void:
	global_position = global_position.lerp(
		drag_target_global_position,
		clampf(follow_speed * delta, 0.0, 1.0)
	)
	global_position = _clamp_to_play_area(global_position)

	var frame_movement := global_position - previous_global_position
	if delta > 0.0:
		release_velocity = frame_movement / delta
	target_scale = _get_drag_scale(frame_movement, delta)


func _get_drag_scale(frame_movement: Vector2, delta: float) -> Vector2:
	var drag_pull := drag_target_global_position - global_position
	var deformation_direction := frame_movement + drag_pull * pull_stretch_influence
	if deformation_direction.is_zero_approx() or delta <= 0.0:
		return PRESSED_SCALE

	var speed := frame_movement.length() / delta
	var movement_stretch := minf(speed / stretch_speed, 1.0) * max_stretch
	var pull_stretch := minf(drag_pull.length() / pull_stretch_distance, 1.0) * max_pull_stretch
	var stretch := movement_stretch + pull_stretch

	if absf(deformation_direction.x) > absf(deformation_direction.y):
		return Vector2(PRESSED_SCALE.x + stretch, PRESSED_SCALE.y - stretch)
	return Vector2(PRESSED_SCALE.x - stretch, PRESSED_SCALE.y + stretch)


func _apply_release_motion(delta: float) -> void:
	if release_velocity.length() <= stop_speed:
		release_velocity = Vector2.ZERO
		target_scale = REST_SCALE
		return

	var next_position := _clamp_to_play_area(global_position + release_velocity * release_power * delta)
	if not is_equal_approx(next_position.x, global_position.x + release_velocity.x * release_power * delta):
		release_velocity.x = 0.0
	if not is_equal_approx(next_position.y, global_position.y + release_velocity.y * release_power * delta):
		release_velocity.y = 0.0

	global_position = next_position
	target_scale = _get_release_scale(release_velocity)
	release_velocity = release_velocity.move_toward(Vector2.ZERO, release_deceleration * delta)


func _get_release_scale(velocity: Vector2) -> Vector2:
	var speed_ratio := minf(velocity.length() / max_release_speed, 1.0)
	var stretch := speed_ratio * max_stretch

	if absf(velocity.x) > absf(velocity.y):
		return Vector2(REST_SCALE.x + stretch, REST_SCALE.y - stretch)
	return Vector2(REST_SCALE.x - stretch, REST_SCALE.y + stretch)


func _apply_scale_spring(delta: float) -> void:
	var scale_delta := target_scale - scale
	scale_velocity += scale_delta * deformation_stiffness * delta
	scale_velocity *= exp(-deformation_damping * delta)
	scale += scale_velocity * delta


func _clamp_to_play_area(target_position: Vector2) -> Vector2:
	var viewport_size := get_viewport_rect().size
	var horizontal_margin := minf(screen_margin, viewport_size.x * 0.5)
	var vertical_margin := minf(screen_margin, viewport_size.y * 0.5)
	return Vector2(
		clampf(target_position.x, horizontal_margin, viewport_size.x - horizontal_margin),
		clampf(target_position.y, vertical_margin, viewport_size.y - vertical_margin)
	)


func _place_on_floor_at_start() -> void:
	var viewport_size := get_viewport_rect().size
	global_position.x = viewport_size.x * 0.5
	global_position.y = _get_floor_standing_y(viewport_size) - _get_body_bottom_offset() + ground_overlap
	global_position = _clamp_to_play_area(global_position)


func _get_floor_standing_y(viewport_size: Vector2) -> float:
	var floor_node := get_node_or_null(floor_node_path)
	if floor_node is Control:
		var floor_rect := (floor_node as Control).get_global_rect()
		return floor_rect.position.y + floor_rect.size.y * floor_standing_depth_ratio
	if floor_node is CanvasItem:
		var fallback_floor_height := viewport_size.y * (1.0 - fallback_floor_top_ratio)
		return (floor_node as CanvasItem).global_position.y + fallback_floor_height * floor_standing_depth_ratio
	return viewport_size.y * (fallback_floor_top_ratio + (1.0 - fallback_floor_top_ratio) * floor_standing_depth_ratio)


func _get_body_bottom_offset() -> float:
	var body_bottom := body.polygon[0].y
	for point in body.polygon:
		body_bottom = maxf(body_bottom, point.y)
	return body.position.y + body_bottom * body.scale.y


func _release() -> void:
	if not is_pressed:
		return
	is_pressed = false
	release_velocity = release_velocity.limit_length(max_release_speed)
	target_scale = REST_SCALE
	get_viewport().set_input_as_handled()
