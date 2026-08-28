extends Node2D

@onready var body: Polygon2D = $Body

var is_pressed := false
var drag_offset := Vector2.ZERO
var drag_target_global_position := Vector2.ZERO
var previous_global_position := Vector2.ZERO
var release_velocity := Vector2.ZERO
var target_scale := Vector2.ONE

const REST_SCALE := Vector2.ONE
const PRESSED_SCALE := Vector2(1.06, 0.92)
const REST_COLOR := Color(0.22, 0.72, 0.96, 0.78)
const PRESSED_COLOR := Color(0.32, 0.80, 1.0, 0.84)
const FOLLOW_SPEED := 16.0
const MAX_STRETCH := 0.12
const STRETCH_SPEED := 1400.0
const RELEASE_POWER := 0.28
const MAX_RELEASE_SPEED := 850.0
const RELEASE_DECELERATION := 2600.0
const STOP_SPEED := 20.0


func _ready() -> void:
	drag_target_global_position = global_position
	previous_global_position = global_position


func _process(delta: float) -> void:
	if is_pressed:
		_follow_drag_target(delta)
	else:
		_apply_release_motion(delta)
	scale = scale.lerp(target_scale, 14.0 * delta)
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
		drag_offset = global_position - screen_position
		drag_target_global_position = global_position
		target_scale = PRESSED_SCALE
		get_viewport().set_input_as_handled()


func _drag_to(screen_position: Vector2) -> void:
	drag_target_global_position = screen_position + drag_offset
	get_viewport().set_input_as_handled()


func _follow_drag_target(delta: float) -> void:
	global_position = global_position.lerp(
		drag_target_global_position,
		clampf(FOLLOW_SPEED * delta, 0.0, 1.0)
	)

	var frame_movement := global_position - previous_global_position
	if delta > 0.0:
		release_velocity = frame_movement / delta
	target_scale = _get_drag_scale(frame_movement, delta)


func _get_drag_scale(frame_movement: Vector2, delta: float) -> Vector2:
	if frame_movement.is_zero_approx() or delta <= 0.0:
		return PRESSED_SCALE

	var speed := frame_movement.length() / delta
	var stretch := minf(speed / STRETCH_SPEED, 1.0) * MAX_STRETCH

	if absf(frame_movement.x) > absf(frame_movement.y):
		return Vector2(PRESSED_SCALE.x + stretch, PRESSED_SCALE.y - stretch)
	return Vector2(PRESSED_SCALE.x - stretch, PRESSED_SCALE.y + stretch)


func _apply_release_motion(delta: float) -> void:
	if release_velocity.length() <= STOP_SPEED:
		release_velocity = Vector2.ZERO
		target_scale = REST_SCALE
		return

	global_position += release_velocity * RELEASE_POWER * delta
	target_scale = _get_release_scale(release_velocity)
	release_velocity = release_velocity.move_toward(Vector2.ZERO, RELEASE_DECELERATION * delta)


func _get_release_scale(velocity: Vector2) -> Vector2:
	var speed_ratio := minf(velocity.length() / MAX_RELEASE_SPEED, 1.0)
	var stretch := speed_ratio * MAX_STRETCH

	if absf(velocity.x) > absf(velocity.y):
		return Vector2(REST_SCALE.x + stretch, REST_SCALE.y - stretch)
	return Vector2(REST_SCALE.x - stretch, REST_SCALE.y + stretch)


func _release() -> void:
	if not is_pressed:
		return
	is_pressed = false
	release_velocity = release_velocity.limit_length(MAX_RELEASE_SPEED)
	target_scale = REST_SCALE
	get_viewport().set_input_as_handled()
