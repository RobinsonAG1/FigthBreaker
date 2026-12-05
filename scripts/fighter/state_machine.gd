class_name FighterStateMachine
extends Node

## Deterministic state machine.
##
## Rules enforced here:
##   * Transitions are requested during the tick but applied at the end.
##   * At most one *requested* transition per tick.
##   * Invalid transitions log push_error and are ignored (they never crash).
##   * Forced transitions (hit reactions) bypass the table and are applied by
##     the round controller immediately after hit resolution. They cannot make
##     the game enter an unknown state.

signal state_changed(from_id: int, to_id: int)

var current_id: int = FighterStateId.Id.IDLE
var current: FighterState = null

var _states: Dictionary = {}
var _allowed: Dictionary = {}
var _pending_id: int = -1
var _pending_payload: Dictionary = {}
var _transition_count: int = 0
var _forced_count: int = 0
var fighter: Fighter = null

func setup(owner_fighter: Fighter) -> void:
	fighter = owner_fighter
	_states.clear()
	_build_allowed_table()

	for child: Node in get_children():
		if child is FighterState:
			var state: FighterState = child
			state.setup(fighter)
			var id: int = state.get_state_id()
			if id < 0:
				push_error("FighterStateMachine: child '%s' returned an invalid state id" % child.name)
				continue
			if _states.has(id):
				push_error("FighterStateMachine: duplicated state id %d" % id)
				continue
			_states[id] = state

	if not _states.has(FighterStateId.Id.IDLE):
		push_error("FighterStateMachine: IDLE state is missing from the scene")

	if _states.has(FighterStateId.Id.IDLE):
		current_id = FighterStateId.Id.IDLE
		current = _states[FighterStateId.Id.IDLE]
		current.enter({})

func _build_allowed_table() -> void:
	_allowed.clear()
	_allowed[FighterStateId.Id.IDLE] = [
		FighterStateId.Id.WALK_FORWARD, FighterStateId.Id.WALK_BACKWARD,
		FighterStateId.Id.CROUCH, FighterStateId.Id.JUMP, FighterStateId.Id.ATTACK,
		FighterStateId.Id.BLOCK, FighterStateId.Id.HITSTUN,
		FighterStateId.Id.BLOCKSTUN, FighterStateId.Id.KNOCKDOWN,
	]
	_allowed[FighterStateId.Id.WALK_FORWARD] = [
		FighterStateId.Id.IDLE, FighterStateId.Id.WALK_BACKWARD,
		FighterStateId.Id.CROUCH, FighterStateId.Id.JUMP, FighterStateId.Id.ATTACK,
		FighterStateId.Id.BLOCK, FighterStateId.Id.HITSTUN,
		FighterStateId.Id.BLOCKSTUN, FighterStateId.Id.KNOCKDOWN,
	]
	_allowed[FighterStateId.Id.WALK_BACKWARD] = [
		FighterStateId.Id.IDLE, FighterStateId.Id.WALK_FORWARD,
		FighterStateId.Id.CROUCH, FighterStateId.Id.JUMP, FighterStateId.Id.ATTACK,
		FighterStateId.Id.BLOCK, FighterStateId.Id.HITSTUN,
		FighterStateId.Id.BLOCKSTUN, FighterStateId.Id.KNOCKDOWN,
	]
	_allowed[FighterStateId.Id.CROUCH] = [
		FighterStateId.Id.IDLE, FighterStateId.Id.WALK_FORWARD,
		FighterStateId.Id.WALK_BACKWARD, FighterStateId.Id.JUMP,
		FighterStateId.Id.ATTACK, FighterStateId.Id.BLOCK,
		FighterStateId.Id.HITSTUN, FighterStateId.Id.BLOCKSTUN,
		FighterStateId.Id.KNOCKDOWN,
	]
	_allowed[FighterStateId.Id.JUMP] = [
		FighterStateId.Id.IDLE, FighterStateId.Id.ATTACK,
		FighterStateId.Id.HITSTUN, FighterStateId.Id.KNOCKDOWN,
	]
	_allowed[FighterStateId.Id.ATTACK] = [
		# ATTACK -> ATTACK is only reachable through a `restart` request (cancels).
		FighterStateId.Id.IDLE, FighterStateId.Id.ATTACK, FighterStateId.Id.HITSTUN,
		FighterStateId.Id.BLOCKSTUN, FighterStateId.Id.KNOCKDOWN,
	]
	_allowed[FighterStateId.Id.BLOCK] = [
		FighterStateId.Id.IDLE, FighterStateId.Id.WALK_FORWARD,
		FighterStateId.Id.WALK_BACKWARD, FighterStateId.Id.CROUCH,
		FighterStateId.Id.BLOCKSTUN, FighterStateId.Id.HITSTUN,
		FighterStateId.Id.KNOCKDOWN,
	]
	_allowed[FighterStateId.Id.HITSTUN] = [
		FighterStateId.Id.IDLE, FighterStateId.Id.KNOCKDOWN,
	]
	_allowed[FighterStateId.Id.BLOCKSTUN] = [
		FighterStateId.Id.IDLE, FighterStateId.Id.BLOCK,
		FighterStateId.Id.HITSTUN, FighterStateId.Id.KNOCKDOWN,
	]
	_allowed[FighterStateId.Id.KNOCKDOWN] = [
		FighterStateId.Id.IDLE,
	]

func tick_state(input: InputBuffer) -> void:
	if current == null:
		push_error("FighterStateMachine: tick without a current state")
		return
	current.tick(input)

## A request for the current state is a no-op, unless the payload carries
## `restart: true` and the table allows the self-transition (ATTACK -> ATTACK
## for cancels). A restart exits and re-enters the state.
func request(state_id: int, payload: Dictionary = {}) -> bool:
	if state_id == current_id and not bool(payload.get("restart", false)):
		return false
	if not _states.has(state_id):
		push_error("FighterStateMachine: requested unknown state %d" % state_id)
		return false
	if _pending_id != -1:
		push_error(
			"FighterStateMachine: two transitions in one tick requested (%s -> %s while %s was pending)" %
			[FighterStateId.get_name_for(current_id), FighterStateId.get_name_for(state_id), FighterStateId.get_name_for(_pending_id)]
		)
		return false
	if not is_transition_allowed(current_id, state_id):
		push_error(
			"FighterStateMachine: invalid transition %s -> %s" %
			[FighterStateId.get_name_for(current_id), FighterStateId.get_name_for(state_id)]
		)
		return false
	_pending_id = state_id
	_pending_payload = payload
	return true

func apply_pending() -> void:
	if _pending_id == -1:
		return
	var next_id: int = _pending_id
	var payload: Dictionary = _pending_payload
	_pending_id = -1
	_pending_payload = {}
	_apply_transition(next_id, payload)

## Hit reactions. Bypasses the transition table but still validates the target.
func force_transition(state_id: int, payload: Dictionary = {}) -> void:
	if not _states.has(state_id):
		push_error("FighterStateMachine: forced unknown state %d" % state_id)
		return
	if _pending_id != -1:
		push_warning(
			"FighterStateMachine: pending %s discarded by forced %s" %
			[FighterStateId.get_name_for(_pending_id), FighterStateId.get_name_for(state_id)]
		)
		_pending_id = -1
		_pending_payload = {}
	var previous: int = current_id
	if current != null:
		current.exit()
	current_id = state_id
	current = _states[state_id]
	_forced_count += 1
	current.enter(payload)
	state_changed.emit(previous, state_id)

func reset_to(state_id: int) -> void:
	if not _states.has(state_id):
		push_error("FighterStateMachine: cannot reset to unknown state %d" % state_id)
		return
	if current != null:
		current.exit()
	_pending_id = -1
	_pending_payload = {}
	current_id = state_id
	current = _states[state_id]
	current.enter({})
	_transition_count = 0
	_forced_count = 0
	state_changed.emit(-1, state_id)

func has_pending() -> bool:
	return _pending_id != -1

func get_pending_id() -> int:
	return _pending_id

func get_transition_count() -> int:
	return _transition_count

func get_forced_count() -> int:
	return _forced_count

func is_transition_allowed(from_id: int, to_id: int) -> bool:
	if not _allowed.has(from_id):
		return false
	var list: Array = _allowed[from_id]
	return list.has(to_id)

func _apply_transition(next_id: int, payload: Dictionary) -> void:
	if current != null:
		current.exit()
	var previous: int = current_id
	current_id = next_id
	current = _states[next_id]
	_transition_count += 1
	current.enter(payload)
	state_changed.emit(previous, next_id)
