extends Node2D

@onready var contact_shadow: Polygon2D = $ContactShadow
@onready var body: Polygon2D = $Body
@onready var left_eye: Polygon2D = $LeftEye
@onready var right_eye: Polygon2D = $RightEye
@onready var mouth: Line2D = $Mouth
@onready var left_blush: Polygon2D = $LeftBlush
@onready var right_blush: Polygon2D = $RightBlush

var is_pressed := false
var drag_offset := Vector2.ZERO
var drag_target_global_position := Vector2.ZERO
var press_screen_position := Vector2.ZERO
var did_drag_since_press := false
var press_hold_time := 0.0
var previous_global_position := Vector2.ZERO
var release_velocity := Vector2.ZERO
var fall_velocity := 0.0
var should_return_to_default_ground := false
var target_scale := Vector2.ONE
var scale_velocity := Vector2.ZERO
var grab_local_position := Vector2.ZERO
var rest_body_polygon := PackedVector2Array()
var air_body_polygon := PackedVector2Array()
var current_body_polygon := PackedVector2Array()
var tap_feedback_timer := 0.0
var landing_feedback_timer := 0.0
var landing_mouth_timer := 0.0
var idle_time := 0.0
var blink_cooldown := 0.0
var blink_timer := 0.0
var left_eye_rest_position := Vector2.ZERO
var right_eye_rest_position := Vector2.ZERO
var left_eye_rest_scale := Vector2.ONE
var right_eye_rest_scale := Vector2.ONE
var mouth_rest_position := Vector2.ZERO
var mouth_rest_scale := Vector2.ONE
var mouth_rest_points := PackedVector2Array()
var left_blush_rest_position := Vector2.ZERO
var right_blush_rest_position := Vector2.ZERO
var left_blush_rest_scale := Vector2.ONE
var right_blush_rest_scale := Vector2.ONE
var contact_shadow_rest_color := Color.TRANSPARENT
var contact_shadow_rest_position := Vector2.ZERO
var contact_shadow_rest_scale := Vector2.ONE
var contact_shadow_anchor_global_position := Vector2.ZERO

const REST_SCALE := Vector2.ONE
const PRESSED_SCALE := Vector2(1.06, 0.92)
const PRESS_SETTLED_SCALE := Vector2(1.12, 0.86)
const AIR_HELD_SCALE := Vector2(0.98, 1.02)
const LANDING_SCALE := Vector2(1.08, 0.90)
const LANDING_SQUASH_SCALE := Vector2(1.16, 0.82)
const LANDING_POP_SCALE := Vector2(0.97, 1.06)
const TAP_SQUASH_SCALE := Vector2(1.10, 0.88)
const TAP_POP_SCALE := Vector2(0.96, 1.05)
const REST_COLOR := Color(0.18, 0.70, 0.96, 0.84)
const PRESSED_COLOR := Color(0.30, 0.82, 1.0, 0.90)

@export_group("Press Feel")
@export_range(0.04, 0.5, 0.01) var press_feedback_duration := 0.14

@export_group("Idle Feel")
@export_range(0.0, 0.05, 0.005) var idle_breath_amount := 0.018
@export_range(1.0, 6.0, 0.1) var idle_breath_duration := 3.2
@export_range(0.04, 0.3, 0.01) var blink_duration := 0.12
@export_range(1.0, 8.0, 0.1) var min_blink_interval := 2.6
@export_range(1.0, 10.0, 0.1) var max_blink_interval := 5.4

@export_group("Tap Feel")
@export_range(4.0, 80.0, 1.0) var tap_drag_threshold := 30.0
@export_range(0.08, 0.8, 0.01) var tap_feedback_duration := 0.26

@export_group("Landing Feel")
@export_range(0.08, 0.8, 0.01) var landing_feedback_duration := 0.30
@export_range(0.2, 2.0, 0.05) var landing_mouth_hold_duration := 0.95

@export_group("Drag Feel")
@export_range(1.0, 40.0, 0.5) var follow_speed := 20.0
@export_range(0.0, 0.4, 0.01) var max_stretch := 0.10
@export_range(200.0, 3000.0, 50.0) var stretch_speed := 1250.0
@export_range(0.0, 1.0, 0.05) var pull_stretch_influence := 0.40
@export_range(80.0, 600.0, 10.0) var pull_stretch_distance := 260.0
@export_range(0.0, 0.2, 0.01) var max_pull_stretch := 0.07

@export_group("Deformation Feel")
@export_range(20.0, 200.0, 5.0) var deformation_stiffness := 95.0
@export_range(1.0, 30.0, 0.5) var deformation_damping := 12.5

@export_group("Fluid Body")
@export_range(0.0, 120.0, 5.0) var body_deformation_strength := 42.0
@export_range(1.0, 30.0, 0.5) var body_deformation_speed := 14.0
@export_range(40.0, 300.0, 10.0) var grab_deformation_radius := 160.0
@export_range(0.0, 0.35, 0.01) var body_pose_stretch := 0.16
@export_range(0.0, 0.35, 0.01) var body_pose_squash := 0.10
@export_range(0.0, 1.0, 0.05) var release_body_deformation := 0.30
@export_range(0.0, 220.0, 5.0) var air_pose_start_distance := 30.0
@export_range(80.0, 480.0, 10.0) var air_pose_full_distance := 180.0

@export_group("Release Feel")
@export_range(0.0, 1.0, 0.01) var release_power := 0.46
@export_range(100.0, 3000.0, 50.0) var max_release_speed := 900.0
@export_range(200.0, 6000.0, 100.0) var release_deceleration := 3200.0
@export_range(0.0, 100.0, 5.0) var stop_speed := 55.0
@export_range(200.0, 5000.0, 100.0) var fall_gravity := 2600.0
@export_range(200.0, 3000.0, 100.0) var max_fall_speed := 1400.0
@export_range(0.0, 20.0, 1.0) var ground_snap_distance := 4.0
@export_range(0.0, 1.0, 0.01) var ground_bounce := 0.42
@export_range(0.0, 1.0, 0.01) var wall_bounce := 0.28
@export_range(0.0, 2000.0, 25.0) var ground_friction := 1550.0
@export_range(0.0, 2000.0, 25.0) var air_drag := 220.0
@export_range(20.0, 500.0, 5.0) var min_bounce_speed := 180.0
@export_range(0.0, 200.0, 5.0) var settle_speed := 45.0

@export_group("Play Area")
@export_range(0.0, 200.0, 5.0) var screen_margin := 20.0

@export_group("Grounding")
@export var floor_node_path: NodePath = NodePath("../Floor")
@export_range(0.5, 1.0, 0.01) var fallback_floor_top_ratio := 0.82
@export_range(0.0, 0.8, 0.01) var floor_standing_depth_ratio := 0.50
@export_range(-80.0, 80.0, 1.0) var ground_overlap := 0.0


func _ready() -> void:
	rest_body_polygon = body.polygon
	air_body_polygon = _build_air_body_polygon(rest_body_polygon)
	current_body_polygon = body.polygon
	left_eye_rest_position = left_eye.position
	right_eye_rest_position = right_eye.position
	left_eye_rest_scale = left_eye.scale
	right_eye_rest_scale = right_eye.scale
	mouth_rest_position = mouth.position
	mouth_rest_scale = mouth.scale
	mouth_rest_points = mouth.points
	left_blush_rest_position = left_blush.position
	right_blush_rest_position = right_blush.position
	left_blush_rest_scale = left_blush.scale
	right_blush_rest_scale = right_blush.scale
	contact_shadow_rest_color = contact_shadow.color
	contact_shadow_rest_position = contact_shadow.position
	contact_shadow_rest_scale = contact_shadow.scale
	randomize()
	_schedule_next_blink()
	_place_on_floor_at_start()
	drag_target_global_position = global_position
	previous_global_position = global_position
	contact_shadow_anchor_global_position = contact_shadow.global_position


func _process(delta: float) -> void:
	if is_pressed:
		_follow_drag_target(delta)
	else:
		_apply_throw_motion(delta)
		_apply_landing_feedback(delta)
		_apply_tap_feedback(delta)
		_apply_idle_feedback(delta)
	_apply_scale_spring(delta)
	_apply_body_polygon_deformation(delta)
	body.color = body.color.lerp(PRESSED_COLOR if is_pressed else REST_COLOR, 12.0 * delta)
	_apply_face_feedback(delta)
	_apply_contact_shadow_feedback(delta)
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
		should_return_to_default_ground = false
		release_velocity = Vector2.ZERO
		fall_velocity = 0.0
		scale_velocity = Vector2.ZERO
		grab_local_position = local_position
		press_screen_position = screen_position
		did_drag_since_press = false
		press_hold_time = 0.0
		tap_feedback_timer = 0.0
		contact_shadow_anchor_global_position = contact_shadow.global_position
		drag_offset = global_position - screen_position
		drag_target_global_position = global_position
		target_scale = _get_held_base_scale()
		get_viewport().set_input_as_handled()


func _drag_to(screen_position: Vector2) -> void:
	if screen_position.distance_to(press_screen_position) > tap_drag_threshold:
		did_drag_since_press = true
	drag_target_global_position = _clamp_to_play_area(screen_position + drag_offset)
	get_viewport().set_input_as_handled()


func _follow_drag_target(delta: float) -> void:
	fall_velocity = 0.0
	press_hold_time += delta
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
	var base_scale := _get_held_base_scale()
	var drag_pull := drag_target_global_position - global_position
	var deformation_direction := frame_movement + drag_pull * pull_stretch_influence
	if deformation_direction.is_zero_approx() or delta <= 0.0:
		return base_scale

	var speed := frame_movement.length() / delta
	var movement_stretch := minf(speed / stretch_speed, 1.0) * max_stretch
	var pull_stretch := minf(drag_pull.length() / pull_stretch_distance, 1.0) * max_pull_stretch
	var stretch := movement_stretch + pull_stretch

	if absf(deformation_direction.x) > absf(deformation_direction.y):
		return Vector2(base_scale.x + stretch, base_scale.y - stretch)
	return Vector2(base_scale.x - stretch, base_scale.y + stretch)


func _apply_throw_motion(delta: float) -> void:
	if release_velocity.is_zero_approx() and is_zero_approx(fall_velocity):
		should_return_to_default_ground = false
		target_scale = REST_SCALE
		return

	var default_grounded_y := _get_grounded_global_y()
	if should_return_to_default_ground or global_position.y < default_grounded_y - ground_snap_distance:
		should_return_to_default_ground = true
		release_velocity.y = minf(release_velocity.y + fall_gravity * delta, max_fall_speed)
		fall_velocity = maxf(release_velocity.y, 0.0)

	var next_position := global_position + release_velocity * release_power * delta
	var clamped_position := _clamp_to_play_area(next_position)

	if not is_equal_approx(clamped_position.x, next_position.x):
		var wall_impact_speed := absf(release_velocity.x)
		release_velocity.x = -release_velocity.x * wall_bounce
		if wall_impact_speed >= min_bounce_speed:
			_trigger_landing_feedback()
		clamped_position.x = next_position.x
		clamped_position = _clamp_to_play_area(clamped_position)

	if should_return_to_default_ground and next_position.y >= default_grounded_y:
		clamped_position.y = default_grounded_y
		var impact_speed := absf(release_velocity.y)
		if impact_speed >= min_bounce_speed:
			release_velocity.y = -impact_speed * ground_bounce
			release_velocity.x = move_toward(release_velocity.x, 0.0, ground_friction * delta)
			_trigger_landing_feedback()
		else:
			release_velocity.y = 0.0
			release_velocity.x = move_toward(release_velocity.x, 0.0, ground_friction * delta)
			should_return_to_default_ground = false
			_trigger_landing_feedback()
		fall_velocity = 0.0
	else:
		release_velocity.x = move_toward(release_velocity.x, 0.0, air_drag * delta)
		release_velocity.y = move_toward(release_velocity.y, 0.0, air_drag * 0.25 * delta)
		if clamped_position.y >= default_grounded_y and release_velocity.y >= 0.0:
			should_return_to_default_ground = false
			fall_velocity = 0.0
			release_velocity.y = 0.0
		elif clamped_position.y >= default_grounded_y:
			release_velocity.x = move_toward(release_velocity.x, 0.0, ground_friction * delta)

	global_position = clamped_position
	if global_position.y >= default_grounded_y and absf(release_velocity.y) <= settle_speed:
		release_velocity.x = move_toward(release_velocity.x, 0.0, ground_friction * delta)
		release_velocity.y = 0.0
		fall_velocity = 0.0
		should_return_to_default_ground = false
	target_scale = _get_release_scale(release_velocity)
	if release_velocity.length() <= stop_speed and not should_return_to_default_ground:
		release_velocity = Vector2.ZERO
		target_scale = REST_SCALE


func _apply_tap_feedback(delta: float) -> void:
	if tap_feedback_timer <= 0.0:
		return

	tap_feedback_timer = maxf(tap_feedback_timer - delta, 0.0)
	var progress := 1.0 - tap_feedback_timer / maxf(tap_feedback_duration, 0.001)
	if progress < 0.35:
		target_scale = REST_SCALE.lerp(TAP_SQUASH_SCALE, sin(progress / 0.35 * PI * 0.5))
	else:
		var recover_progress := clampf((progress - 0.35) / 0.65, 0.0, 1.0)
		target_scale = TAP_POP_SCALE.lerp(REST_SCALE, recover_progress)


func _apply_landing_feedback(delta: float) -> void:
	if landing_feedback_timer <= 0.0:
		return

	landing_feedback_timer = maxf(landing_feedback_timer - delta, 0.0)
	var progress := 1.0 - landing_feedback_timer / maxf(landing_feedback_duration, 0.001)
	if progress < 0.32:
		target_scale = LANDING_SCALE.lerp(LANDING_SQUASH_SCALE, sin(progress / 0.32 * PI * 0.5))
	else:
		var recover_progress := clampf((progress - 0.32) / 0.68, 0.0, 1.0)
		target_scale = LANDING_POP_SCALE.lerp(REST_SCALE, recover_progress)


func _apply_idle_feedback(delta: float) -> void:
	if not _can_apply_idle_feedback():
		idle_time = 0.0
		blink_timer = 0.0
		return

	idle_time += delta
	var breath_progress := idle_time / maxf(idle_breath_duration, 0.001) * TAU
	var breath_weight := (sin(breath_progress) + 1.0) * 0.5
	var breath_amount := breath_weight * idle_breath_amount
	target_scale = Vector2(1.0 + breath_amount * 0.35, 1.0 - breath_amount)

	if blink_timer > 0.0:
		blink_timer = maxf(blink_timer - delta, 0.0)
		if blink_timer <= 0.0:
			_schedule_next_blink()
		return

	blink_cooldown = maxf(blink_cooldown - delta, 0.0)
	if blink_cooldown <= 0.0:
		blink_timer = blink_duration


func _apply_face_feedback(delta: float) -> void:
	landing_mouth_timer = maxf(landing_mouth_timer - delta, 0.0)
	var tap_weight := _get_tap_feedback_weight()
	var press_weight := _get_press_feedback_weight() * (1.0 - _get_air_pose_weight())
	var landing_weight := _get_landing_feedback_weight()
	var landing_mouth_weight := maxf(landing_weight, _get_landing_mouth_weight())
	var face_weight := maxf(tap_weight, press_weight * 0.85)
	var blink_weight := _get_blink_feedback_weight()
	var blend := clampf(16.0 * delta, 0.0, 1.0)
	var eye_target_scale := Vector2(1.08, 0.62)
	var blink_target_scale := Vector2(1.10, 0.08)
	var closed_eye_weight := maxf(blink_weight, landing_weight)
	var landing_face_drop := Vector2(0.0, 10.0) * landing_weight
	var landing_face_spread := 9.0 * landing_weight
	var landing_face_squash := Vector2(1.04, 0.76)
	var left_eye_target_position := left_eye_rest_position + landing_face_drop + Vector2(-landing_face_spread, 0.0)
	var right_eye_target_position := right_eye_rest_position + landing_face_drop + Vector2(landing_face_spread, 0.0)
	var mouth_target_position := (
		mouth_rest_position
		+ Vector2(0.0, -6.0) * tap_weight
		+ Vector2(0.0, 4.0) * press_weight
		+ landing_face_drop
	)
	var mouth_target_scale := mouth_rest_scale.lerp(Vector2(1.12, 0.72), landing_weight)
	var mouth_target_points := _get_mouth_landing_points(landing_mouth_weight)
	var left_blush_target_position := left_blush_rest_position + landing_face_drop + Vector2(-landing_face_spread * 1.6, 0.0)
	var right_blush_target_position := right_blush_rest_position + landing_face_drop + Vector2(landing_face_spread * 1.6, 0.0)
	var left_blush_target_scale := left_blush_rest_scale.lerp(landing_face_squash, landing_weight)
	var right_blush_target_scale := right_blush_rest_scale.lerp(landing_face_squash, landing_weight)
	var left_expressive_eye_scale := left_eye_rest_scale.lerp(eye_target_scale, face_weight)
	var right_expressive_eye_scale := right_eye_rest_scale.lerp(eye_target_scale, face_weight)
	left_eye.position = left_eye.position.lerp(left_eye_target_position, blend)
	right_eye.position = right_eye.position.lerp(right_eye_target_position, blend)
	left_eye.scale = left_eye.scale.lerp(left_expressive_eye_scale.lerp(blink_target_scale, closed_eye_weight), blend)
	right_eye.scale = right_eye.scale.lerp(right_expressive_eye_scale.lerp(blink_target_scale, closed_eye_weight), blend)
	mouth.position = mouth.position.lerp(mouth_target_position, blend)
	mouth.scale = mouth.scale.lerp(mouth_target_scale, blend)
	mouth.points = _lerp_points(mouth.points, mouth_target_points, blend)
	left_blush.position = left_blush.position.lerp(left_blush_target_position, blend)
	right_blush.position = right_blush.position.lerp(right_blush_target_position, blend)
	left_blush.scale = left_blush.scale.lerp(left_blush_target_scale, blend)
	right_blush.scale = right_blush.scale.lerp(right_blush_target_scale, blend)


func _apply_contact_shadow_feedback(delta: float) -> void:
	var air_weight := _get_air_pose_weight()
	if air_weight <= 0.01:
		contact_shadow_anchor_global_position = to_global(contact_shadow_rest_position)
		contact_shadow.global_position = contact_shadow_anchor_global_position
		contact_shadow.color = contact_shadow_rest_color
		contact_shadow.scale = contact_shadow_rest_scale
		return
	if air_weight < 0.03:
		contact_shadow.global_position = Vector2(global_position.x, contact_shadow_anchor_global_position.y)
		contact_shadow.color = contact_shadow_rest_color
		contact_shadow.scale = contact_shadow_rest_scale
		return

	var fade_weight := pow(air_weight, 2.2)
	var shadow_alpha := contact_shadow_rest_color.a * (1.0 - fade_weight)
	var shadow_scale := contact_shadow_rest_scale.lerp(Vector2(0.82, 0.72), pow(air_weight, 1.35))
	var blend := clampf(14.0 * delta, 0.0, 1.0)
	var shadow_global_position := Vector2(global_position.x, contact_shadow_anchor_global_position.y)
	contact_shadow.position = contact_shadow.position.lerp(to_local(shadow_global_position), blend)
	contact_shadow.color = contact_shadow.color.lerp(
		Color(
			contact_shadow_rest_color.r,
			contact_shadow_rest_color.g,
			contact_shadow_rest_color.b,
			shadow_alpha
		),
		blend
	)
	contact_shadow.scale = contact_shadow.scale.lerp(shadow_scale, blend)


func _get_tap_feedback_weight() -> float:
	if tap_feedback_timer <= 0.0:
		return 0.0

	var progress := 1.0 - tap_feedback_timer / maxf(tap_feedback_duration, 0.001)
	return sin(progress * PI)


func _get_press_feedback_weight() -> float:
	if not is_pressed:
		return 0.0

	var progress := clampf(press_hold_time / maxf(press_feedback_duration, 0.001), 0.0, 1.0)
	return sin(progress * PI * 0.5)


func _get_blink_feedback_weight() -> float:
	if blink_timer <= 0.0 or not _can_apply_idle_feedback():
		return 0.0

	var half_duration := maxf(blink_duration * 0.5, 0.001)
	if blink_timer > half_duration:
		var closing_progress := 1.0 - (blink_timer - half_duration) / half_duration
		return sin(clampf(closing_progress, 0.0, 1.0) * PI * 0.5)

	var opening_progress := 1.0 - blink_timer / half_duration
	return cos(clampf(opening_progress, 0.0, 1.0) * PI * 0.5)


func _get_landing_feedback_weight() -> float:
	if landing_feedback_timer <= 0.0:
		return 0.0

	var progress := 1.0 - landing_feedback_timer / maxf(landing_feedback_duration, 0.001)
	return sin(progress * PI)


func _get_landing_mouth_weight() -> float:
	if landing_mouth_timer <= 0.0:
		return 0.0

	var progress := 1.0 - landing_mouth_timer / maxf(landing_mouth_hold_duration, 0.001)
	if progress < 0.55:
		return 1.0

	var recover_progress := clampf((progress - 0.55) / 0.45, 0.0, 1.0)
	return cos(recover_progress * PI * 0.5)


func _get_mouth_landing_points(landing_weight: float) -> PackedVector2Array:
	if mouth_rest_points.size() != 5:
		return mouth_rest_points

	var landing_points := PackedVector2Array([
		Vector2(-30.0, 44.0),
		Vector2(-15.0, 43.0),
		Vector2(0.0, 42.0),
		Vector2(15.0, 43.0),
		Vector2(30.0, 44.0),
	])
	return _lerp_points(mouth_rest_points, landing_points, landing_weight)


func _lerp_points(from_points: PackedVector2Array, to_points: PackedVector2Array, weight: float) -> PackedVector2Array:
	if from_points.size() != to_points.size():
		return to_points

	var points := PackedVector2Array()
	for index in range(from_points.size()):
		points.append(from_points[index].lerp(to_points[index], weight))
	return points


func _can_apply_idle_feedback() -> bool:
	return (
		not is_pressed
		and tap_feedback_timer <= 0.0
		and landing_feedback_timer <= 0.0
		and release_velocity.is_zero_approx()
		and is_zero_approx(fall_velocity)
		and not should_return_to_default_ground
	)


func _schedule_next_blink() -> void:
	blink_cooldown = randf_range(
		minf(min_blink_interval, max_blink_interval),
		maxf(min_blink_interval, max_blink_interval)
	)


func _trigger_landing_feedback() -> void:
	landing_feedback_timer = landing_feedback_duration
	landing_mouth_timer = landing_mouth_hold_duration
	target_scale = LANDING_SCALE


func _get_release_scale(velocity: Vector2) -> Vector2:
	var speed_ratio := minf(velocity.length() / max_release_speed, 1.0)
	var stretch := speed_ratio * max_stretch

	if absf(velocity.x) > absf(velocity.y):
		return Vector2(REST_SCALE.x + stretch, REST_SCALE.y - stretch)
	return Vector2(REST_SCALE.x - stretch, REST_SCALE.y + stretch)


func _apply_scale_spring(delta: float) -> void:
	var should_keep_bottom_anchored := _should_keep_body_bottom_anchored()
	var bottom_before_scale := _get_body_global_bottom_y() if should_keep_bottom_anchored else 0.0
	var scale_delta := target_scale - scale
	scale_velocity += scale_delta * deformation_stiffness * delta
	scale_velocity *= exp(-deformation_damping * delta)
	scale += scale_velocity * delta
	if should_keep_bottom_anchored:
		global_position.y += bottom_before_scale - _get_body_global_bottom_y()


func _apply_body_polygon_deformation(delta: float) -> void:
	if rest_body_polygon.is_empty():
		return

	var target_polygon := _get_target_body_polygon()
	var blend := clampf(body_deformation_speed * delta, 0.0, 1.0)
	var next_polygon := PackedVector2Array()
	for index in range(rest_body_polygon.size()):
		var current_point := current_body_polygon[index] if index < current_body_polygon.size() else rest_body_polygon[index]
		next_polygon.append(current_point.lerp(target_polygon[index], blend))

	current_body_polygon = next_polygon
	body.polygon = current_body_polygon


func _get_target_body_polygon() -> PackedVector2Array:
	var base_polygon := _get_pose_base_polygon()
	var pull_vector := Vector2.ZERO
	var deformation_multiplier := 1.0
	if is_pressed:
		pull_vector = drag_target_global_position - global_position
	elif release_velocity.length() > stop_speed:
		pull_vector = release_velocity.normalized() * pull_stretch_distance * minf(release_velocity.length() / max_release_speed, 1.0)
		deformation_multiplier = release_body_deformation

	if pull_vector.length() <= 1.0 or body_deformation_strength <= 0.0:
		return base_polygon

	var pull_direction := pull_vector.normalized()
	var pull_ratio := minf(pull_vector.length() / pull_stretch_distance, 1.0)
	var pull_amount := pull_ratio * body_deformation_strength * deformation_multiplier
	var pose_stretch := pull_ratio * body_pose_stretch * deformation_multiplier
	var pose_squash := pull_ratio * body_pose_squash * deformation_multiplier
	var perpendicular_direction := Vector2(-pull_direction.y, pull_direction.x)
	var bounds := _get_body_bounds(base_polygon)
	var max_abs_x := maxf(absf(bounds.position.x), absf(bounds.end.x))
	var max_abs_y := maxf(absf(bounds.position.y), absf(bounds.end.y))
	var deformed_polygon := PackedVector2Array()

	for point in base_polygon:
		var parallel_position := point.dot(pull_direction)
		var perpendicular_position := point.dot(perpendicular_direction)
		var pose_point := (
			pull_direction * parallel_position * (1.0 + pose_stretch)
			+ perpendicular_direction * perpendicular_position * (1.0 - pose_squash)
		)
		var normalized_point := Vector2(
			point.x / maxf(max_abs_x, 1.0),
			point.y / maxf(max_abs_y, 1.0)
		)
		var leading_weight := clampf((normalized_point.dot(pull_direction) + 1.0) * 0.5, 0.0, 1.0)
		var grab_weight := 0.0
		if is_pressed:
			grab_weight = 1.0 - minf(point.distance_to(grab_local_position) / grab_deformation_radius, 1.0)
			grab_weight *= grab_weight

		var point_weight := clampf(0.20 + leading_weight * 0.55 + grab_weight * 0.45, 0.20, 1.15)
		deformed_polygon.append(pose_point + pull_direction * pull_amount * point_weight)

	return deformed_polygon


func _get_pose_base_polygon() -> PackedVector2Array:
	if air_body_polygon.size() != rest_body_polygon.size():
		return rest_body_polygon

	var air_weight := _get_air_pose_weight()
	if air_weight <= 0.0:
		return rest_body_polygon
	if air_weight >= 1.0:
		return air_body_polygon

	var blended_polygon := PackedVector2Array()
	for index in range(rest_body_polygon.size()):
		blended_polygon.append(rest_body_polygon[index].lerp(air_body_polygon[index], air_weight))
	return blended_polygon


func _get_air_pose_weight() -> float:
	var viewport_size := get_viewport_rect().size
	var standing_y := _get_floor_standing_y(viewport_size)
	var rest_bottom_y := global_position.y + _get_body_bottom_offset_for_polygon(rest_body_polygon) * scale.y
	var lift_distance := standing_y - rest_bottom_y
	var air_range := maxf(air_pose_full_distance - air_pose_start_distance, 1.0)
	return clampf((lift_distance - air_pose_start_distance) / air_range, 0.0, 1.0)


func _get_held_base_scale() -> Vector2:
	var air_weight := _get_air_pose_weight()
	var press_weight := _get_press_feedback_weight() * (1.0 - air_weight)
	var grounded_scale := PRESSED_SCALE.lerp(PRESS_SETTLED_SCALE, press_weight)
	return grounded_scale.lerp(AIR_HELD_SCALE, air_weight)


func _build_air_body_polygon(source_polygon: PackedVector2Array) -> PackedVector2Array:
	if source_polygon.is_empty():
		return PackedVector2Array()

	var bounds := _get_body_bounds(source_polygon)
	var center := bounds.position + bounds.size * 0.5
	var max_x := maxf(bounds.size.x * 0.5, 1.0)
	var max_y := maxf(bounds.size.y * 0.5, 1.0)
	var polygon := PackedVector2Array()

	for point in source_polygon:
		var local_point := point - center
		var normalized_x := clampf(local_point.x / max_x, -1.0, 1.0)
		var normalized_y := clampf(local_point.y / max_y, -1.0, 1.0)
		var bottom_weight := clampf((normalized_y - 0.10) / 0.90, 0.0, 1.0)
		var top_weight := clampf((-normalized_y - 0.10) / 0.90, 0.0, 1.0)
		var side_weight := absf(normalized_x)

		local_point.x *= 0.80 - bottom_weight * 0.06 + top_weight * 0.03
		local_point.y *= 1.03
		local_point.y -= bottom_weight * side_weight * side_weight * 14.0
		local_point.y += top_weight * (1.0 - side_weight) * 8.0

		polygon.append(center + local_point)

	return polygon


func _get_body_bounds(points: PackedVector2Array) -> Rect2:
	var min_position := points[0]
	var max_position := points[0]
	for point in points:
		min_position.x = minf(min_position.x, point.x)
		min_position.y = minf(min_position.y, point.y)
		max_position.x = maxf(max_position.x, point.x)
		max_position.y = maxf(max_position.y, point.y)
	return Rect2(min_position, max_position - min_position)


func _clamp_to_play_area(target_position: Vector2) -> Vector2:
	var viewport_size := get_viewport_rect().size
	var horizontal_margin := minf(screen_margin, viewport_size.x * 0.5)
	var top_margin := minf(screen_margin, viewport_size.y * 0.5)
	var body_horizontal_offsets := _get_body_horizontal_offsets()
	var body_bottom_offset := _get_body_bottom_offset()
	var bottom_limit := maxf(top_margin, viewport_size.y - body_bottom_offset * scale.y)
	var left_limit := horizontal_margin - body_horizontal_offsets.x
	var right_limit := viewport_size.x - horizontal_margin - body_horizontal_offsets.y
	if left_limit > right_limit:
		var middle := (left_limit + right_limit) * 0.5
		left_limit = middle
		right_limit = middle
	return Vector2(
		clampf(target_position.x, left_limit, right_limit),
		clampf(target_position.y, top_margin, bottom_limit)
	)


func _place_on_floor_at_start() -> void:
	var viewport_size := get_viewport_rect().size
	global_position.x = viewport_size.x * 0.5
	global_position.y = _get_grounded_global_y()
	global_position = _clamp_to_play_area(global_position)


func _get_grounded_global_y() -> float:
	var viewport_size := get_viewport_rect().size
	var body_bottom_offset := _get_body_bottom_offset_for_polygon(rest_body_polygon) * scale.y
	var target_y := _get_floor_standing_y(viewport_size) - body_bottom_offset + ground_overlap
	return _clamp_to_play_area(Vector2(global_position.x, target_y)).y


func _get_grounded_global_y_range() -> Vector2:
	var viewport_size := get_viewport_rect().size
	var floor_rect := _get_floor_rect(viewport_size)
	var body_bottom_offset := _get_body_bottom_offset_for_polygon(rest_body_polygon) * scale.y
	var min_y := floor_rect.position.y + ground_snap_distance - body_bottom_offset + ground_overlap
	var max_y := floor_rect.end.y - body_bottom_offset + ground_overlap
	var clamped_min_y := _clamp_to_play_area(Vector2(global_position.x, min_y)).y
	var clamped_max_y := _clamp_to_play_area(Vector2(global_position.x, max_y)).y
	if clamped_min_y > clamped_max_y:
		return Vector2(clamped_max_y, clamped_min_y)
	return Vector2(clamped_min_y, clamped_max_y)


func _get_floor_standing_y(viewport_size: Vector2) -> float:
	var floor_rect := _get_floor_rect(viewport_size)
	return floor_rect.position.y + floor_rect.size.y * floor_standing_depth_ratio


func _get_floor_rect(viewport_size: Vector2) -> Rect2:
	var floor_node := get_node_or_null(floor_node_path)
	if floor_node is Control:
		return (floor_node as Control).get_global_rect()
	if floor_node is CanvasItem:
		var fallback_floor_height := viewport_size.y * (1.0 - fallback_floor_top_ratio)
		return Rect2(
			Vector2(0.0, (floor_node as CanvasItem).global_position.y),
			Vector2(viewport_size.x, fallback_floor_height)
		)
	var fallback_floor_top := viewport_size.y * fallback_floor_top_ratio
	return Rect2(
		Vector2(0.0, fallback_floor_top),
		Vector2(viewport_size.x, viewport_size.y - fallback_floor_top)
	)


func _get_body_bottom_offset() -> float:
	return _get_body_bottom_offset_for_polygon(body.polygon)


func _get_body_horizontal_offsets() -> Vector2:
	if body.polygon.is_empty():
		return Vector2.ZERO

	var bounds := _get_body_bounds(body.polygon)
	return Vector2(body.position.x + bounds.position.x * body.scale.x, body.position.x + bounds.end.x * body.scale.x)


func _get_body_bottom_offset_for_polygon(polygon: PackedVector2Array) -> float:
	if polygon.is_empty():
		return 0.0

	var body_bottom := polygon[0].y
	for point in polygon:
		body_bottom = maxf(body_bottom, point.y)
	return body.position.y + body_bottom * body.scale.y


func _get_body_global_bottom_y() -> float:
	return global_position.y + _get_body_bottom_offset() * scale.y


func _should_keep_body_bottom_anchored() -> bool:
	if _get_air_pose_weight() > 0.0:
		return false
	return is_pressed or tap_feedback_timer > 0.0 or landing_feedback_timer > 0.0


func _release() -> void:
	if not is_pressed:
		return
	var should_trigger_tap := not did_drag_since_press
	is_pressed = false
	release_velocity = release_velocity.limit_length(max_release_speed)
	fall_velocity = 0.0
	should_return_to_default_ground = true
	if should_trigger_tap:
		tap_feedback_timer = tap_feedback_duration
	else:
		target_scale = REST_SCALE
	grab_local_position = Vector2.ZERO
	get_viewport().set_input_as_handled()
