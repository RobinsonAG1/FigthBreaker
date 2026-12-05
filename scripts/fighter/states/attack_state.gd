class_name AttackState
extends FighterState

## Frame data is the only source of truth. `attack_frame` advances exactly once
## per simulated tick; the animation layer merely follows that frame.

func get_state_id() -> int:
	return FighterStateId.Id.ATTACK

func enter(payload: Dictionary) -> void:
	if fighter == null:
		return
	var move: MoveData = payload.get("move", null) as MoveData
	if move == null:
		push_error("AttackState: entered without a MoveData payload")
		fighter.request_state(FighterStateId.Id.IDLE)
		return

	fighter.current_move = move
	fighter.attack_frame = 0
	fighter.has_hit = false
	fighter.hit_blocked = false
	fighter.guard_low = false

	match move.stance:
		MoveData.Stance.CROUCHING:
			fighter.posture = Fighter.Posture.CROUCH
		MoveData.Stance.AIR:
			fighter.posture = Fighter.Posture.AIR
		_:
			fighter.posture = Fighter.Posture.STAND

	if fighter.is_grounded():
		fighter.velocity.x = 0

func tick(input: InputBuffer) -> void:
	if fighter == null:
		return
	var move: MoveData = fighter.current_move
	if move == null:
		fighter.request_state(FighterStateId.Id.IDLE)
		return
	fighter.attack_frame += 1
	# Hit-confirm cancel window (inspired by reference repo's cancel flags),
	# adapted to deterministic tick/frame data.
	if fighter.has_hit and fighter.attack_frame > move.startup and fighter.attack_frame < move.total_ticks():
		if fighter.try_cancel_from_attack(input):
			return
	if fighter.attack_frame >= move.total_ticks():
		if not fighter.is_grounded():
			# An air normal that finishes before landing holds its last recovery
			# frame until the feet touch the floor (on_landed then returns to
			# IDLE). Going to IDLE mid-air would allow ground actions in the air,
			# including a second jump.
			fighter.attack_frame = move.total_ticks()
			return
		fighter.request_state(FighterStateId.Id.IDLE)

func on_landed() -> void:
	if fighter == null or fighter.state_machine == null:
		return
	if fighter.current_move == null:
		return
	if fighter.current_move.stance != MoveData.Stance.AIR:
		return
	if fighter.state_machine.has_pending():
		return
	# Air normals land-cancel their remaining recovery.
	fighter.request_state(FighterStateId.Id.IDLE)

func exit() -> void:
	if fighter == null:
		return
	fighter.current_move = null
	fighter.attack_frame = 0
	fighter.has_hit = false
	fighter.hit_blocked = false
	fighter.posture = Fighter.Posture.STAND

func allows_facing_turn() -> bool:
	return false

func allows_guard() -> bool:
	return false
