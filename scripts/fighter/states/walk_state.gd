class_name WalkState
extends FighterState

## Shared behaviour for the two walk directions. Concrete nodes override the
## state id and Fighter.update_walk() picks the speed from the current id.

func enter(_payload: Dictionary) -> void:
	if fighter == null:
		return
	fighter.posture = Fighter.Posture.STAND
	fighter.guard_low = false

func tick(input: InputBuffer) -> void:
	if fighter == null:
		return
	if fighter.process_ground_common(input):
		return
	fighter.update_walk(input)

func allows_facing_turn() -> bool:
	return true

func allows_guard() -> bool:
	return true
