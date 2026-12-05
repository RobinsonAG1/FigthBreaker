class_name JumpState
extends FighterState

## Manual jump physics. The state only sets the initial velocity; gravity and
## landing are integrated by Fighter. Facing is locked until landing.

func get_state_id() -> int:
	return FighterStateId.Id.JUMP

func enter(payload: Dictionary) -> void:
	if fighter == null:
		return
	var horizontal: int = int(payload.get("horizontal", 0))
	fighter.posture = Fighter.Posture.AIR
	fighter.guard_low = false
	fighter.jump_variant = horizontal
	fighter.velocity.y = GameConstants.JUMP_VELOCITY
	if horizontal > 0:
		fighter.velocity.x = GameConstants.JUMP_FORWARD_SPEED * fighter.facing
	elif horizontal < 0:
		fighter.velocity.x = -GameConstants.JUMP_BACKWARD_SPEED * fighter.facing
	else:
		fighter.velocity.x = 0
	fighter.dust_requested.emit(fighter.player_index, &"jump", fighter.position_units)

func tick(input: InputBuffer) -> void:
	if fighter == null or input == null:
		return
	if fighter.try_air_attack(input):
		return

func on_landed() -> void:
	if fighter == null or fighter.state_machine == null:
		return
	if fighter.state_machine.has_pending():
		return
	fighter.request_state(FighterStateId.Id.IDLE)

func exit() -> void:
	if fighter == null:
		return
	fighter.posture = Fighter.Posture.STAND

func allows_facing_turn() -> bool:
	return false

func allows_guard() -> bool:
	return false
