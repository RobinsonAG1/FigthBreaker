class_name BlockstunState
extends FighterState

var ticks_left: int = 0

func get_state_id() -> int:
	return FighterStateId.Id.BLOCKSTUN

func enter(payload: Dictionary) -> void:
	if fighter == null:
		return
	ticks_left = int(payload.get("ticks", 10))
	fighter.velocity.x = int(payload.get("pushback", 0))
	fighter.posture = Fighter.Posture.CROUCH if fighter.guard_low else Fighter.Posture.STAND

func tick(input: InputBuffer) -> void:
	if fighter == null:
		return
	ticks_left -= 1
	fighter.velocity.x = move_toward(fighter.velocity.x, 0, GameConstants.GROUND_FRICTION)
	if ticks_left > 0:
		return

	var still_blocking: bool = false
	if input != null:
		var frame: InputFrame = input.latest()
		if frame != null:
			still_blocking = frame.is_pressed(InputFrame.Btn.BLOCK)
	if still_blocking:
		fighter.request_state(FighterStateId.Id.BLOCK, {"low": fighter.guard_low})
	else:
		fighter.request_state(FighterStateId.Id.IDLE)

func exit() -> void:
	if fighter == null:
		return
	fighter.posture = Fighter.Posture.STAND

func allows_facing_turn() -> bool:
	return false

func allows_guard() -> bool:
	return false
