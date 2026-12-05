class_name InputSource
extends RefCounted

## Abstraction over device polling. Tests replace this with scripted input, so
## the simulation never depends on the real keyboard or a connected gamepad.

## Returns {"direction": Vector2i, "buttons": int}. A missing device must yield
## neutral input instead of an error.
func poll(_player_index: int) -> Dictionary:
	return {
		"direction": Vector2i.ZERO,
		"buttons": 0,
	}
