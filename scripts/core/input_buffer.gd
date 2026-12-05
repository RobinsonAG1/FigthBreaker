class_name InputBuffer
extends RefCounted

## Bounded circular input buffer with tick timestamps.
##
## * Default window: 6 ticks (allowed range 5..8).
## * SOCD: left+right = neutral, up+down = up.
## * Faces are resolved by the caller, so the same buffer works for both sides.
## * No engine time is used: "now" is the tick of the last pushed frame.

const MIN_SIZE: int = 5
const MAX_SIZE: int = 8
const DEFAULT_SIZE: int = 6
const DEFAULT_MOTION_WINDOW: int = 8

const DIR_DOWN: Vector2i = Vector2i(0, 1)
const DIR_DOWN_FORWARD: Vector2i = Vector2i(1, 1)
const DIR_FORWARD: Vector2i = Vector2i(1, 0)

var size: int = DEFAULT_SIZE
var _frames: Array[InputFrame] = []
var _head: int = 0
var _count: int = 0
var _now_tick: int = -1

func _init(buffer_size: int = DEFAULT_SIZE) -> void:
	size = clampi(buffer_size, MIN_SIZE, MAX_SIZE)
	_frames.resize(MAX_SIZE)
	for i: int in range(MAX_SIZE):
		_frames[i] = InputFrame.new()

## Collapses a raw direction using standard fighting-game SOCD rules.
static func apply_socd(raw: Vector2i) -> Vector2i:
	# Up has priority when both vertical directions are somehow present.
	var x: int = clampi(raw.x, -1, 1)
	var y: int = 0
	if raw.y < 0:
		y = -1
	elif raw.y > 0:
		y = 1
	return Vector2i(x, y)

static func socd_from_buttons(left: bool, right: bool, up: bool, down: bool) -> Vector2i:
	var x: int = 0
	if left and right:
		x = 0
	elif left:
		x = -1
	elif right:
		x = 1
	var y: int = 0
	if up:
		y = -1
	elif down:
		y = 1
	return Vector2i(x, y)

func push(tick: int, raw_direction: Vector2i, buttons: int) -> InputFrame:
	var frame: InputFrame = _frames[_head]
	var previous: InputFrame = null
	if _count > 0:
		previous = _frames[(_head - 1 + MAX_SIZE) % MAX_SIZE]

	frame.tick = tick
	frame.previous_direction = Vector2i.ZERO if previous == null else previous.direction
	frame.previous_buttons = 0 if previous == null else previous.buttons
	frame.direction = apply_socd(raw_direction)
	frame.buttons = buttons
	frame.pressed = buttons & ~frame.previous_buttons
	frame.consumed = 0

	_head = (_head + 1) % MAX_SIZE
	_count = mini(_count + 1, MAX_SIZE)
	_now_tick = tick
	return frame

func clear() -> void:
	_head = 0
	_count = 0
	_now_tick = -1
	for i: int in range(MAX_SIZE):
		_frames[i] = InputFrame.new()

func get_now_tick() -> int:
	return _now_tick

func get_count() -> int:
	return _count

func latest() -> InputFrame:
	if _count == 0:
		return null
	return _frames[(_head - 1 + MAX_SIZE) % MAX_SIZE]

func get_frame_at(tick: int) -> InputFrame:
	if _count == 0:
		return null
	var n: int = mini(_count, MAX_SIZE)
	for i: int in range(n):
		var index: int = (_head - 1 - i + MAX_SIZE * 2) % MAX_SIZE
		var frame: InputFrame = _frames[index]
		if frame.tick == tick:
			return frame
		if frame.tick < tick:
			break
	return null

## Chronological list of frames inside the logical window ending at `_now_tick`.
func valid_frames(window_ticks: int = DEFAULT_SIZE) -> Array[InputFrame]:
	var result: Array[InputFrame] = []
	if _count == 0 or window_ticks <= 0:
		return result
	var n: int = mini(_count, size)
	for i: int in range(n):
		var index: int = (_head - n + i + MAX_SIZE) % MAX_SIZE
		var frame: InputFrame = _frames[index]
		if _now_tick - frame.tick < window_ticks:
			result.append(frame)
	return result

## True if `bit` was pressed inside the window (not necessarily consumed).
func has_press(bit: int, window_ticks: int = DEFAULT_SIZE) -> bool:
	var frames: Array[InputFrame] = valid_frames(window_ticks)
	for i: int in range(frames.size() - 1, -1, -1):
		if frames[i].has_unconsumed_press(bit):
			return true
	return false

## Consumes the newest matching press. Returns false when the press expired.
func consume_press(bit: int, window_ticks: int = DEFAULT_SIZE) -> bool:
	var frames: Array[InputFrame] = valid_frames(window_ticks)
	for i: int in range(frames.size() - 1, -1, -1):
		if frames[i].consume(bit):
			return true
	return false

## Quarter-circle forward (down, down-forward, forward) + button.
## Accepts a direct down -> forward transition as tolerance, which makes the
## motion usable on keyboards without diagonals.
func has_quarter_circle_forward(button_bit: int, facing: int, window_ticks: int = DEFAULT_MOTION_WINDOW) -> bool:
	var frames: Array[InputFrame] = valid_frames(window_ticks)
	if frames.is_empty():
		return false

	var press_index: int = -1
	for i: int in range(frames.size() - 1, -1, -1):
		if frames[i].has_unconsumed_press(button_bit):
			press_index = i
			break
	if press_index < 0:
		return false

	var stage: int = 0
	for i: int in range(press_index, -1, -1):
		var relative: Vector2i = frames[i].direction_relative(facing)
		match stage:
			0:
				if relative == DIR_FORWARD:
					stage = 1
			1:
				if relative == DIR_DOWN_FORWARD:
					stage = 2
				elif relative == DIR_DOWN:
					# Keyboard tolerance: a direct down -> forward is valid.
					return true
			2:
				if relative == DIR_DOWN:
					return true
	return false

func direction_relative(facing: int) -> Vector2i:
	var frame: InputFrame = latest()
	if frame == null:
		return Vector2i.ZERO
	return frame.direction_relative(facing)

func to_snapshot() -> Dictionary:
	var frames: Array[InputFrame] = valid_frames(size)
	var serialised: Array = []
	for frame: InputFrame in frames:
		serialised.append(frame.to_snapshot())
	return {
		"size": size,
		"now": _now_tick,
		"frames": serialised,
	}
