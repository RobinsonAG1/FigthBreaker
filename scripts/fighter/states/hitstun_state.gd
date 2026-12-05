class_name HitstunState
extends FighterState

var ticks_left: int = 0
var knockdown_on_land: bool = false
var launched: bool = false

func get_state_id() -> int:
	return FighterStateId.Id.HITSTUN

func enter(payload: Dictionary) -> void:
	if fighter == null:
		return
	ticks_left = int(payload.get("ticks", 12))
	knockdown_on_land = bool(payload.get("knockdown", false))
	var knockback: Vector2i = payload.get("velocity", Vector2i.ZERO) as Vector2i
	var launch: int = int(payload.get("launch", 0))

	fighter.velocity = knockback
	launched = launch > 0
	if launch > 0:
		fighter.velocity.y = -launch
	else:
		fighter.velocity.y = 0

	fighter.posture = Fighter.Posture.AIR if launched else Fighter.Posture.STAND
	fighter.guard_low = false

func tick(_input: InputBuffer) -> void:
	if fighter == null:
		return
	ticks_left -= 1
	fighter.velocity.x = move_toward(fighter.velocity.x, 0, GameConstants.GROUND_FRICTION)
	if ticks_left <= 0 and fighter.is_grounded():
		if knockdown_on_land:
			fighter.request_state(FighterStateId.Id.KNOCKDOWN)
		else:
			fighter.request_state(FighterStateId.Id.IDLE)

func on_landed() -> void:
	if fighter == null or fighter.state_machine == null:
		return
	if fighter.state_machine.has_pending():
		return
	if knockdown_on_land:
		fighter.request_state(FighterStateId.Id.KNOCKDOWN)
	elif ticks_left <= 0:
		fighter.request_state(FighterStateId.Id.IDLE)

func exit() -> void:
	if fighter == null:
		return
	launched = false
	fighter.posture = Fighter.Posture.STAND

func allows_facing_turn() -> bool:
	return false

func allows_guard() -> bool:
	return false
