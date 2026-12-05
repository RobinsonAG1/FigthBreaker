class_name GameConstants
extends RefCounted

## World convention:
##   * 1 simulation unit = 1/100 px.
##   * X grows to the right, Y grows downwards, the floor is Y = 0.
##   * All simulation math is integer. Floats only exist in the view layer.
##
## Units per tick: a speed of 320 means 3.2 px/tick (192 px/s at 60 Hz).

const UNITS_PER_PIXEL: int = 100
const TICKS_PER_SECOND: int = 60

# --- Stage -------------------------------------------------------------------
const STAGE_LEFT: int = -70000
const STAGE_RIGHT: int = 70000
const GROUND_Y: int = 0
const SPAWN_P1: Vector2i = Vector2i(-20000, 0)
const SPAWN_P2: Vector2i = Vector2i(20000, 0)

# --- Fighter body ------------------------------------------------------------
const PUSHBOX_HALF_WIDTH: int = 2500
const PUSHBOX_HEIGHT: int = 10000
const MAX_HEALTH: int = 1000
const MAX_METER: int = 100
const SPECIAL_METER_COST: int = 50
const BUFFER_SIZE: int = 6

# --- Ground movement ---------------------------------------------------------
const WALK_FORWARD_SPEED: int = 320
const WALK_BACKWARD_SPEED: int = 240

# --- Jump physics (manual, integer) -----------------------------------------
## v0 = -1200, g = 60:
##   airtime  = 41 ticks
##   max rise = 12600 units (126 px)
const JUMP_VELOCITY: int = -1200
const JUMP_FORWARD_SPEED: int = 660
const JUMP_BACKWARD_SPEED: int = 540
const GRAVITY: int = 60
const GROUND_FRICTION: int = 40

# --- Round flow --------------------------------------------------------------
const ROUND_TIME_TICKS: int = 99 * TICKS_PER_SECOND
const INTRO_TICKS: int = 90
const ROUND_END_TICKS: int = 150
const KNOCKDOWN_TICKS: int = 55
const ROUNDS_TO_WIN: int = 2
const MAX_ROUNDS: int = 3

# --- Collision layers (editor/debug only; the sim uses integer AABBs) --------
const LAYER_P1_HURTBOX: int = 1 << 1
const LAYER_P2_HURTBOX: int = 1 << 2
const LAYER_P1_HITBOX: int = 1 << 3
const LAYER_P2_HITBOX: int = 1 << 4
const LAYER_PUSHBOX: int = 1 << 5

# --- Camera (view only, may use floats) -------------------------------------
const CAMERA_MIN_ZOOM: float = 0.70
const CAMERA_MAX_ZOOM: float = 1.05
const CAMERA_FOLLOW_SPEED: float = 7.0
const CAMERA_ZOOM_SPEED: float = 5.0
const CAMERA_GROUND_OFFSET: float = -90.0

static func to_pixels(units: Vector2i) -> Vector2:
	return Vector2(float(units.x), float(units.y)) / float(UNITS_PER_PIXEL)

static func to_units(pixels: Vector2) -> Vector2i:
	return Vector2i(roundi(pixels.x * float(UNITS_PER_PIXEL)), roundi(pixels.y * float(UNITS_PER_PIXEL)))
