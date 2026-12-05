extends FighterTestBase

func test_walk_forward_speed_in_exact_units() -> void:
	var pair: Array[Fighter] = spawn_pair(40000)
	var fighter: Fighter = pair[0]
	var start_x: int = fighter.position_units.x

	step(fighter, Vector2i(1, 0), 0)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.WALK_FORWARD)
	assert_eq(fighter.position_units.x, start_x, "the transition tick does not move")

	for _i: int in range(10):
		step(fighter, Vector2i(1, 0), 0)
	assert_eq(fighter.position_units.x, start_x + GameConstants.WALK_FORWARD_SPEED * 10)

func test_walk_backward_speed_in_exact_units() -> void:
	var pair: Array[Fighter] = spawn_pair(40000)
	var fighter: Fighter = pair[0]
	var start_x: int = fighter.position_units.x

	step(fighter, Vector2i(-1, 0), 0)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.WALK_BACKWARD)

	for _i: int in range(10):
		step(fighter, Vector2i(-1, 0), 0)
	assert_eq(fighter.position_units.x, start_x - GameConstants.WALK_BACKWARD_SPEED * 10)

func test_crouch_does_not_move() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	var start_x: int = fighter.position_units.x
	step(fighter, Vector2i(0, 1), 0)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.CROUCH)
	for _i: int in range(10):
		step(fighter, Vector2i(0, 1), 0)
	assert_eq(fighter.position_units.x, start_x)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.CROUCH)

func test_jump_arc_height_and_duration_are_exact() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	step(fighter, Vector2i(0, -1), 0)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.JUMP)
	assert_eq(fighter.position_units.y, 0, "jump starts moving on the next tick")
	assert_eq(fighter.velocity.y, GameConstants.JUMP_VELOCITY)

	var min_y: int = 0
	var airborne_ticks: int = 0
	var landed: bool = false
	for _i: int in range(120):
		step(fighter, Vector2i.ZERO, 0)
		airborne_ticks += 1
		min_y = mini(min_y, fighter.position_units.y)
		if fighter.is_grounded() and fighter.get_state_id() == FighterStateId.Id.IDLE:
			landed = true
			break

	assert_true(landed, "the fighter must land and return to IDLE")
	assert_eq(airborne_ticks, 41, "jump airtime must be exactly 41 ticks")
	assert_eq(min_y, -12600, "jump apex must be exactly 126 px")
	assert_eq(fighter.position_units.y, 0, "landing must not sink below the floor")
	assert_eq(fighter.velocity.y, 0)

func test_jump_forward_reaches_expected_horizontal_distance() -> void:
	var fighter: Fighter = spawn_fighter(0, -30000)
	var start_x: int = fighter.position_units.x
	step(fighter, Vector2i(1, -1), 0)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.JUMP)

	var ticks: int = 0
	for _i: int in range(120):
		step(fighter, Vector2i(1, 0), 0)
		ticks += 1
		if fighter.is_grounded():
			break
	assert_eq(ticks, 41)
	assert_eq(fighter.position_units.x, start_x + GameConstants.JUMP_FORWARD_SPEED * 41)

func test_air_attack_lands_and_cancels_recovery() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	step(fighter, Vector2i(0, -1), 0)
	for _i: int in range(6):
		step(fighter, Vector2i.ZERO, 0)
	assert_false(fighter.is_grounded())

	step(fighter, Vector2i.ZERO, InputFrame.Btn.LIGHT)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.ATTACK)
	assert_not_null(fighter.current_move)
	assert_eq(fighter.current_move.stance, MoveData.Stance.AIR)

	var safety: int = 0
	while not fighter.is_grounded() and safety < 120:
		step(fighter, Vector2i.ZERO, 0)
		safety += 1
	assert_true(fighter.is_grounded())
	assert_eq(fighter.position_units.y, 0)

func test_stage_right_clamp() -> void:
	var fighter: Fighter = spawn_fighter(0, 60000)
	for _i: int in range(100):
		step(fighter, Vector2i(1, 0), 0)
	assert_eq(
		fighter.position_units.x,
		GameConstants.STAGE_RIGHT - GameConstants.PUSHBOX_HALF_WIDTH
	)

func test_stage_left_clamp() -> void:
	var fighter: Fighter = spawn_fighter(0, -60000)
	for _i: int in range(100):
		step(fighter, Vector2i(-1, 0), 0)
	assert_eq(
		fighter.position_units.x,
		GameConstants.STAGE_LEFT + GameConstants.PUSHBOX_HALF_WIDTH
	)

func test_walk_keeps_y_on_the_floor() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	for _i: int in range(30):
		step(fighter, Vector2i(1, 0), 0)
		assert_eq(fighter.position_units.y, 0)
		assert_eq(fighter.velocity.y, 0)
