class_name BlockState
extends FighterState

## Explicit stationary block, entered by holding the dedicated block button.
## Walking backwards also auto-guards without entering this state.

var low_block: bool = false

func get_state_id() -> int:
	return FighterStateId.Id.BLOCK

func enter(payload: Dictionary) -> void:
	if fighter == null:
		return
	low_block = bool(payload.get("low", false))
	fighter.posture = Fighter.Posture.CROUCH if low_block else Fighter.Posture.STAND
	fighter.guard_low = low_block
	fighter.velocity.x = 0

func tick(input: InputBuffer) -> void:
	if fighter == null or input == null:
		return
	var frame: InputFrame = input.latest()
	if frame == null:
		return
	if not frame.is_pressed(InputFrame.Btn.BLOCK):
		fighter.request_state(FighterStateId.Id.IDLE)
		return
	var relative: Vector2i = frame.direction_relative(fighter.facing)
	low_block = relative.y > 0
	fighter.posture = Fighter.Posture.CROUCH if low_block else Fighter.Posture.STAND
	fighter.guard_low = low_block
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
