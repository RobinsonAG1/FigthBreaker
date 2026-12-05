class_name KnockdownState
extends FighterState

var ticks_left: int = 0

func get_state_id() -> int:
	return FighterStateId.Id.KNOCKDOWN

func enter(_payload: Dictionary) -> void:
	if fighter == null:
		return
	ticks_left = GameConstants.KNOCKDOWN_TICKS
	fighter.posture = Fighter.Posture.DOWN
	fighter.guard_low = false
	fighter.invulnerable = true
	fighter.velocity = Vector2i.ZERO

func tick(_input: InputBuffer) -> void:
	if fighter == null:
		return
	ticks_left -= 1
	if ticks_left <= 0:
		fighter.invulnerable = false
		fighter.request_state(FighterStateId.Id.IDLE)

func exit() -> void:
	if fighter == null:
		return
	fighter.invulnerable = false
	fighter.posture = Fighter.Posture.STAND

func allows_facing_turn() -> bool:
	return false

func allows_guard() -> bool:
	return false
