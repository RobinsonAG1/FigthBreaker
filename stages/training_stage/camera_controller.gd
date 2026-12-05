class_name CameraController
extends Camera2D

## View-only camera. Uses floats and delta freely because it never feeds back
## into the simulation. Tracks the midpoint, zooms with distance and clamps the
## view inside the stage limits.

var stage_left_px: float = GameConstants.STAGE_LEFT / float(GameConstants.UNITS_PER_PIXEL)
var stage_right_px: float = GameConstants.STAGE_RIGHT / float(GameConstants.UNITS_PER_PIXEL)
var _target_zoom: float = 1.0
var _shake_ticks: int = 0
var _shake_strength: float = 0.0
var _initialized: bool = false

func _ready() -> void:
	enabled = true
	position_smoothing_enabled = false
	anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	zoom = Vector2.ONE

func set_stage_limits(left_units: int, right_units: int, margin_px: float = 60.0) -> void:
	stage_left_px = float(left_units) / float(GameConstants.UNITS_PER_PIXEL) - margin_px
	stage_right_px = float(right_units) / float(GameConstants.UNITS_PER_PIXEL) + margin_px

func snap_to(p1_px: Vector2, p2_px: Vector2) -> void:
	var target: Vector2 = _compute_target(p1_px, p2_px)
	position = target
	zoom = Vector2.ONE * _target_zoom
	_initialized = true

func update_follow(delta: float, p1_px: Vector2, p2_px: Vector2) -> void:
	var target: Vector2 = _compute_target(p1_px, p2_px)
	if not _initialized:
		position = target
		zoom = Vector2.ONE * _target_zoom
		_initialized = true
		return

	var follow_weight: float = 1.0 - exp(-GameConstants.CAMERA_FOLLOW_SPEED * delta)
	var zoom_weight: float = 1.0 - exp(-GameConstants.CAMERA_ZOOM_SPEED * delta)
	position = position.lerp(target, follow_weight)
	zoom = zoom.lerp(Vector2.ONE * _target_zoom, zoom_weight)

	if _shake_ticks > 0:
		_shake_ticks -= 1
		var falloff: float = float(_shake_ticks) / 12.0
		position += Vector2(
			sin(float(_shake_ticks) * 2.7),
			cos(float(_shake_ticks) * 1.9)
		) * _shake_strength * falloff

func add_shake(strength: float = 8.0) -> void:
	_shake_strength = clampf(strength, 0.0, 20.0)
	_shake_ticks = 12

func _compute_target(p1_px: Vector2, p2_px: Vector2) -> Vector2:
	var midpoint: Vector2 = (p1_px + p2_px) * 0.5
	var distance: float = absf(p1_px.x - p2_px.x)
	var viewport_width: float = get_viewport_rect().size.x
	if viewport_width <= 0.0:
		viewport_width = 1280.0

	# More separation -> zoom out (smaller zoom value in Godot 4).
	_target_zoom = clampf(
		1280.0 / (distance + 620.0),
		GameConstants.CAMERA_MIN_ZOOM,
		GameConstants.CAMERA_MAX_ZOOM
	)

	var half_view: float = viewport_width * 0.5 / _target_zoom
	var min_x: float = stage_left_px + half_view
	var max_x: float = stage_right_px - half_view
	var target_x: float = midpoint.x
	if min_x <= max_x:
		target_x = clampf(midpoint.x, min_x, max_x)
	else:
		target_x = (stage_left_px + stage_right_px) * 0.5

	return Vector2(target_x, GameConstants.CAMERA_GROUND_OFFSET)
