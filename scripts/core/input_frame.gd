class_name InputFrame
extends RefCounted

## One tick of already-normalised input. Button values are bit flags so a full
## input history can be stored as integers and snapshotted deterministically.

enum Btn {
	LIGHT = 1,
	MEDIUM = 2,
	HEAVY = 4,
	BLOCK = 8,
	START = 16,
}

var tick: int = 0
var direction: Vector2i = Vector2i.ZERO
var previous_direction: Vector2i = Vector2i.ZERO
var buttons: int = 0
var previous_buttons: int = 0
## Rising edges for this tick (buttons & ~previous_buttons).
var pressed: int = 0
## Buttons already consumed from the buffer (prevents double triggers).
var consumed: int = 0

func direction_relative(facing: int) -> Vector2i:
	return Vector2i(direction.x * facing, direction.y)

func previous_direction_relative(facing: int) -> Vector2i:
	return Vector2i(previous_direction.x * facing, previous_direction.y)

func is_pressed(bit: int) -> bool:
	return (buttons & bit) != 0

func has_unconsumed_press(bit: int) -> bool:
	return ((pressed & ~consumed) & bit) != 0

func consume(bit: int) -> bool:
	if not has_unconsumed_press(bit):
		return false
	consumed |= bit
	return true

func duplicate_frame() -> InputFrame:
	var copy := InputFrame.new()
	copy.tick = tick
	copy.direction = direction
	copy.previous_direction = previous_direction
	copy.buttons = buttons
	copy.previous_buttons = previous_buttons
	copy.pressed = pressed
	copy.consumed = consumed
	return copy

func to_snapshot() -> Dictionary:
	return {
		"tick": tick,
		"dir": direction,
		"buttons": buttons,
		"pressed": pressed,
		"consumed": consumed,
	}
