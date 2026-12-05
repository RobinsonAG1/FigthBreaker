extends FighterTestBase

func _move_fighter(fighter: Fighter, x_units: int) -> void:
	fighter.position_units.x = x_units
	fighter.nudge(Vector2i.ZERO)

func test_faces_the_opponent_on_spawn() -> void:
	var pair: Array[Fighter] = spawn_pair(40000)
	assert_eq(pair[0].facing, 1)
	assert_eq(pair[1].facing, -1)

func test_turns_when_opponent_crosses_up_while_grounded() -> void:
	var pair: Array[Fighter] = spawn_pair(40000)
	var p1: Fighter = pair[0]
	var p2: Fighter = pair[1]

	_move_fighter(p1, 20000)
	_move_fighter(p2, -20000)
	step(p1, Vector2i.ZERO, 0)
	step(p2, Vector2i.ZERO, 0)
	assert_eq(p1.facing, -1)
	assert_eq(p2.facing, 1)

func test_does_not_turn_during_attack() -> void:
	var pair: Array[Fighter] = spawn_pair(10000)
	var p1: Fighter = pair[0]
	var p2: Fighter = pair[1]
	assert_eq(p1.facing, 1)

	step(p1, Vector2i.ZERO, InputFrame.Btn.HEAVY)
	assert_eq(p1.get_state_id(), FighterStateId.Id.ATTACK)
	assert_eq(p1.facing, 1)

	_move_fighter(p2, -6000)
	for _i: int in range(4):
		step(p1, Vector2i.ZERO, 0)
	assert_eq(p1.get_state_id(), FighterStateId.Id.ATTACK)
	assert_eq(p1.facing, 1, "facing is locked during an attack")

func test_does_not_turn_in_the_air() -> void:
	var pair: Array[Fighter] = spawn_pair(40000)
	var p1: Fighter = pair[0]
	var p2: Fighter = pair[1]
	step(p1, Vector2i(0, -1), 0)
	assert_eq(p1.get_state_id(), FighterStateId.Id.JUMP)
	step(p1, Vector2i.ZERO, 0)
	assert_false(p1.is_grounded())

	_move_fighter(p2, -40000)
	for _i: int in range(5):
		step(p1, Vector2i.ZERO, 0)
	assert_eq(p1.facing, 1, "facing is locked in the air")

func test_turns_after_landing() -> void:
	var pair: Array[Fighter] = spawn_pair(40000)
	var p1: Fighter = pair[0]
	var p2: Fighter = pair[1]
	step(p1, Vector2i(0, -1), 0)
	_move_fighter(p2, -40000)
	step(p1, Vector2i.ZERO, 0)
	assert_false(p1.is_grounded())

	var safety: int = 0
	while not p1.is_grounded() and safety < 120:
		step(p1, Vector2i.ZERO, 0)
		safety += 1
	assert_true(p1.is_grounded())
	assert_eq(p1.get_state_id(), FighterStateId.Id.IDLE)

	step(p1, Vector2i.ZERO, 0)
	assert_eq(p1.facing, -1, "idle allows the fighter to turn after landing")

func test_keeps_facing_when_both_fighters_share_x() -> void:
	var pair: Array[Fighter] = spawn_pair(0)
	var p1: Fighter = pair[0]
	var p2: Fighter = pair[1]
	assert_eq(p1.position_units.x, p2.position_units.x)
	var p1_facing: int = p1.facing
	var p2_facing: int = p2.facing
	step(p1, Vector2i.ZERO, 0)
	step(p2, Vector2i.ZERO, 0)
	assert_eq(p1.facing, p1_facing)
	assert_eq(p2.facing, p2_facing)

func test_does_not_turn_during_hitstun() -> void:
	var pair: Array[Fighter] = spawn_pair(20000)
	var p1: Fighter = pair[0]
	var p2: Fighter = pair[1]
	p1.state_machine.force_transition(FighterStateId.Id.HITSTUN, {
		"ticks": 10,
		"velocity": Vector2i(120, 0),
		"launch": 0,
		"knockdown": false,
	})
	_move_fighter(p2, -20000)
	step(p1, Vector2i.ZERO, 0)
	assert_eq(p1.facing, 1)
	assert_eq(p1.get_state_id(), FighterStateId.Id.HITSTUN)

func test_facing_drives_relative_input() -> void:
	var pair: Array[Fighter] = spawn_pair(40000)
	var p2: Fighter = pair[1]
	p2.facing = -1
	var start_x: int = p2.position_units.x
	# Raw left = forward for a left-facing fighter.
	step(p2, Vector2i(-1, 0), 0)
	for _i: int in range(5):
		step(p2, Vector2i(-1, 0), 0)
	assert_eq(p2.position_units.x, start_x - GameConstants.WALK_FORWARD_SPEED * 5)
