class_name AnimationClip
extends RefCounted

## Data-driven animation clip. `frames` is a table of poses, one per
## simulation tick. The combat code decides which frame to display; this
## class never decides timing on its own.

var id: StringName = &""
var frames: Array[Dictionary] = []
var loop: bool = true
var strike_limb: StringName = &""
var move_id: StringName = &""
var heavy: bool = false

func frame_count() -> int:
	return frames.size()

func has_frames() -> bool:
	return not frames.is_empty()

## Clamped for non-looping clips, wrapped for looping ones.
func pose_at(index: int) -> Dictionary:
	if frames.is_empty():
		return {}
	var resolved: int = index
	if loop:
		resolved = posmod(index, frames.size())
	else:
		resolved = clampi(index, 0, frames.size() - 1)
	return frames[resolved]

func to_snapshot() -> Dictionary:
	return {
		"id": String(id),
		"frames": frames.size(),
		"loop": loop,
		"strike_limb": String(strike_limb),
		"move": String(move_id),
	}
