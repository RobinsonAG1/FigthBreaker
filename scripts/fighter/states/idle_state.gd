class_name IdleState
extends FighterState

func get_state_id() -> int:
	return FighterStateId.Id.IDLE

func enter(_payload: Dictionary) -> void:
	if fighter == null:
		return
	fighter.posture = Fighter.Posture.STAND
	fighter.guard_low = false
	fighter.velocity.x = 0
	fighter.jump_variant = 0

func tick(input: InputBuffer) -> void:
	if fighter == null:
		return
	if fighter.process_ground_common(input):
		return
	if fighter.start_walk(input):
		fighter.velocity.x = 0
		return
	fighter.velocity.x = 0

func allows_facing_turn() -> bool:
	return true

func allows_guard() -> bool:
	return true
