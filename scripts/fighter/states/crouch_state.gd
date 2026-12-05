class_name CrouchState
extends FighterState

func get_state_id() -> int:
	return FighterStateId.Id.CROUCH

func enter(_payload: Dictionary) -> void:
	if fighter == null:
		return
	fighter.posture = Fighter.Posture.CROUCH
	fighter.guard_low = true
	fighter.velocity.x = 0

func tick(input: InputBuffer) -> void:
	if fighter == null:
		return
	if fighter.process_ground_common(input):
		return
	var relative: Vector2i = fighter.get_relative_direction(input)
	if relative.y <= 0:
		fighter.request_state(FighterStateId.Id.IDLE)
	else:
		fighter.velocity.x = 0

func exit() -> void:
	if fighter == null:
		return
	fighter.guard_low = false
	fighter.posture = Fighter.Posture.STAND

func allows_facing_turn() -> bool:
	return true

func allows_guard() -> bool:
	return true
