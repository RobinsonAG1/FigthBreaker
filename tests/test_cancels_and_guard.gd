extends FighterTestBase

## Regression tests for:
##   * air normals that finish before landing (no mid-air IDLE / double jump)
##   * hit-confirm cancels (ATTACK -> ATTACK restart) and the on-block rule
##   * guarding while in blockstun

class ScriptedSource extends InputSource:
	var directions: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
	var buttons: Array[int] = [0, 0]

	func poll(player_index: int) -> Dictionary:
		return {"direction": directions[player_index], "buttons": buttons[player_index]}

var _source: ScriptedSource = null

func _close_fight() -> Arena:
	var arena: Arena = spawn_arena()
	_source = ScriptedSource.new()
	arena.input_source = _source
	arena.p1.reset_for_round(Vector2i(-3000, 0))
	arena.p2.reset_for_round(Vector2i(3000, 0))
	arena._begin_fight()
	return arena

func _tick(arena: Arena, d0: Vector2i = Vector2i.ZERO, b0: int = 0, d1: Vector2i = Vector2i.ZERO, b1: int = 0) -> void:
	_source.directions[0] = d0
	_source.buttons[0] = b0
	_source.directions[1] = d1
	_source.buttons[1] = b1
	arena._physics_process(1.0 / 60.0)

## P1 jabs; ticks until the jab made contact and hitstop is over.
func _jab_until_contact(arena: Arena, p2_buttons: int = 0) -> void:
	_tick(arena, Vector2i.ZERO, InputFrame.Btn.LIGHT, Vector2i.ZERO, p2_buttons)
	var safety: int = 0
	while (not arena.p1.has_hit or arena.hitstop_ticks > 0) and safety < 40:
		_tick(arena, Vector2i.ZERO, 0, Vector2i.ZERO, p2_buttons)
		safety += 1
	assert_true(arena.p1.has_hit, "the jab must make contact")
	assert_eq(arena.hitstop_ticks, 0)
	assert_eq(arena.p1.current_move.id, MoveDatabase.KEY_STAND_LIGHT)

# -----------------------------------------------------------------------------
# Air attacks
# -----------------------------------------------------------------------------
func test_air_attack_finished_mid_air_holds_until_landing() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	step(fighter, Vector2i(0, -1), 0)
	step(fighter, Vector2i.ZERO, 0)
	step(fighter, Vector2i.ZERO, InputFrame.Btn.LIGHT)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.ATTACK)
	var total: int = fighter.current_move.total_ticks()
	for _i: int in range(total + 2):
		step(fighter, Vector2i.ZERO, 0)
	assert_false(fighter.is_grounded(), "the air jab must end before landing")
	assert_eq(fighter.get_state_id(), FighterStateId.Id.ATTACK)
	assert_eq(fighter.attack_frame, total)
	assert_false(fighter.attack_is_active())

	var safety: int = 0
	while not fighter.is_grounded() and safety < 60:
		step(fighter, Vector2i.ZERO, 0)
		safety += 1
	assert_true(fighter.is_grounded())
	assert_eq(fighter.get_state_id(), FighterStateId.Id.IDLE)

func test_no_double_jump_after_air_attack() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	step(fighter, Vector2i(0, -1), 0)
	step(fighter, Vector2i.ZERO, 0)
	step(fighter, Vector2i.ZERO, InputFrame.Btn.LIGHT)
	var total: int = fighter.current_move.total_ticks()
	for _i: int in range(total + 2):
		step(fighter, Vector2i.ZERO, 0)
	assert_false(fighter.is_grounded())

	var y_before: int = fighter.position_units.y
	step(fighter, Vector2i(0, -1), 0)
	assert_ne(fighter.get_state_id(), FighterStateId.Id.JUMP)
	assert_true(fighter.velocity.y > GameConstants.JUMP_VELOCITY, "no new jump impulse mid-air")
	assert_true(fighter.position_units.y >= y_before - 1200, "still on the original arc")

	var safety: int = 0
	while not fighter.is_grounded() and safety < 60:
		step(fighter, Vector2i(0, -1), 0)
		safety += 1
	assert_true(safety < 60, "the fighter must land")

# -----------------------------------------------------------------------------
# Cancels
# -----------------------------------------------------------------------------
func test_attack_restart_requires_flag() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	step(fighter, Vector2i.ZERO, InputFrame.Btn.LIGHT)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.ATTACK)
	var medium: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_MEDIUM)
	assert_false(fighter.request_state(FighterStateId.Id.ATTACK, {"move": medium}))
	assert_true(fighter.request_state(FighterStateId.Id.ATTACK, {"move": medium, "restart": true}))
	fighter.state_machine.apply_pending()
	assert_eq(fighter.current_move, medium)
	assert_eq(fighter.attack_frame, 0)
	assert_false(fighter.has_hit)

func test_jab_cancels_into_medium_on_hit() -> void:
	var arena: Arena = _close_fight()
	_jab_until_contact(arena)
	assert_eq(arena.p2.get_state_id(), FighterStateId.Id.HITSTUN)

	_tick(arena, Vector2i.ZERO, InputFrame.Btn.MEDIUM)
	assert_eq(arena.p1.get_state_id(), FighterStateId.Id.ATTACK)
	assert_eq(arena.p1.current_move.id, MoveDatabase.KEY_STAND_MEDIUM)

	var expected_health: int = (
		GameConstants.MAX_HEALTH
		- MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_LIGHT).damage
		- MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_MEDIUM).damage
	)
	var safety: int = 0
	while arena.p2.health > expected_health and safety < 30:
		_tick(arena)
		safety += 1
	assert_eq(arena.p2.health, expected_health, "the cancelled medium must connect")
	assert_eq(arena.combo_p1, 2)

func test_jab_cannot_cancel_on_block() -> void:
	var arena: Arena = _close_fight()
	_jab_until_contact(arena, InputFrame.Btn.BLOCK)
	assert_eq(arena.p2.get_state_id(), FighterStateId.Id.BLOCKSTUN)
	assert_true(arena.p1.hit_blocked)

	_tick(arena, Vector2i.ZERO, InputFrame.Btn.MEDIUM, Vector2i.ZERO, InputFrame.Btn.BLOCK)
	assert_eq(arena.p1.current_move.id, MoveDatabase.KEY_STAND_LIGHT)

func test_jab_cancels_into_special_and_spends_meter() -> void:
	var arena: Arena = _close_fight()
	arena.p1.meter = GameConstants.MAX_METER
	_jab_until_contact(arena)

	_tick(arena, Vector2i(0, 1))
	_tick(arena, Vector2i(1, 1))
	_tick(arena, Vector2i(1, 0), InputFrame.Btn.HEAVY)
	assert_eq(arena.p1.current_move.id, MoveDatabase.KEY_SPECIAL)
	assert_eq(arena.p1.meter, GameConstants.MAX_METER - GameConstants.SPECIAL_METER_COST)

func test_failed_special_request_keeps_meter() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	fighter.meter = GameConstants.MAX_METER
	step(fighter, Vector2i(0, 1))
	step(fighter, Vector2i(1, 1))
	# Simulate a tick where another transition is already pending.
	fighter.request_state(FighterStateId.Id.JUMP, {"horizontal": 0})
	_clock += 1
	fighter.last_input.push(_clock, Vector2i(1, 0), InputFrame.Btn.HEAVY)
	assert_true(fighter.last_input.has_quarter_circle_forward(InputFrame.Btn.HEAVY, fighter.facing))
	assert_false(fighter.try_special(fighter.last_input))
	assert_eq(fighter.meter, GameConstants.MAX_METER)
	assert_true(fighter.last_input.has_press(InputFrame.Btn.HEAVY), "the press is not consumed")
	assert_push_error("two transitions in one tick")

# -----------------------------------------------------------------------------
# Guard during blockstun
# -----------------------------------------------------------------------------
func test_can_guard_while_in_blockstun() -> void:
	var pair: Array[Fighter] = spawn_pair(20000)
	var attacker: Fighter = pair[0]
	var defender: Fighter = pair[1]
	var jab: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_LIGHT)
	set_fighter_input(defender, Vector2i(1, 0), 0)
	defender.take_block(jab, 1)
	assert_eq(defender.get_state_id(), FighterStateId.Id.BLOCKSTUN)

	# P2 faces left, so holding right is "back".
	step(defender, Vector2i(1, 0), 0)
	assert_eq(defender.get_state_id(), FighterStateId.Id.BLOCKSTUN)
	assert_true(defender.can_guard_against(attacker, MoveData.GuardType.MID))
	assert_true(defender.can_guard_against(attacker, MoveData.GuardType.HIGH))
	assert_false(defender.can_guard_against(attacker, MoveData.GuardType.LOW))

	# Switching to down-back during blockstun changes to low guard.
	step(defender, Vector2i(1, 1), 0)
	assert_eq(defender.get_state_id(), FighterStateId.Id.BLOCKSTUN)
	assert_eq(defender.posture, Fighter.Posture.CROUCH)
	assert_true(defender.can_guard_against(attacker, MoveData.GuardType.LOW))
	assert_false(defender.can_guard_against(attacker, MoveData.GuardType.HIGH))

	# Releasing back and block during blockstun leaves the defender open.
	step(defender, Vector2i.ZERO, 0)
	assert_false(defender.can_guard_against(attacker, MoveData.GuardType.MID))
