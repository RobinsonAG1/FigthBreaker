extends FighterTestBase

func test_both_players_pressing_everything_does_not_crash() -> void:
	var pair: Array[Fighter] = spawn_pair(12000)
	var all_buttons: int = (
		InputFrame.Btn.LIGHT | InputFrame.Btn.MEDIUM | InputFrame.Btn.HEAVY
		| InputFrame.Btn.BLOCK | InputFrame.Btn.START
	)
	for _i: int in range(120):
		step_pair(
			pair[0], pair[1],
			Vector2i(1, 1), all_buttons,
			Vector2i(-1, -1), all_buttons
		)
		var state1: int = pair[0].get_state_id()
		var state2: int = pair[1].get_state_id()
		assert_true(state1 >= 0 and state1 <= FighterStateId.Id.KNOCKDOWN)
		assert_true(state2 >= 0 and state2 <= FighterStateId.Id.KNOCKDOWN)
		assert_true(pair[0].health >= 0)
		assert_true(pair[1].health >= 0)

func test_inactive_fighter_ignores_input_and_physics() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	fighter.set_active(false)
	var start: Vector2i = fighter.position_units
	for _i: int in range(20):
		step(fighter, Vector2i(1, 0), InputFrame.Btn.HEAVY)
	assert_eq(fighter.position_units, start)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.IDLE)

func test_null_opponent_does_not_crash_facing() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	fighter.opponent = null
	var initial_facing: int = fighter.facing
	for _i: int in range(10):
		step(fighter, Vector2i.ZERO, 0)
	assert_eq(fighter.facing, initial_facing)

func test_null_input_buffer_is_safe() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	fighter.simulate(null)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.IDLE)
	assert_eq(fighter.position_units, Vector2i.ZERO)

func test_local_input_source_is_neutral_without_devices() -> void:
	InputConfig.register_all()
	var source := LocalInputSource.new()
	var data: Dictionary = source.poll(0)
	assert_eq(data["direction"], Vector2i.ZERO)
	assert_eq(int(data["buttons"]), 0)

func test_sequence_input_source_returns_neutral_when_exhausted() -> void:
	var source := SequenceInputSource.new()
	source.pattern.append({"dir0": Vector2i(1, 0), "btn0": InputFrame.Btn.LIGHT})
	source.cursor = 5
	var data: Dictionary = source.poll(0)
	assert_eq(data["direction"], Vector2i.ZERO)
	assert_eq(int(data["buttons"]), 0)

func test_input_config_registers_device_specific_actions() -> void:
	InputConfig.register_all()
	assert_true(InputMap.has_action(&"p1_light"))
	assert_true(InputMap.has_action(&"p2_light"))
	assert_true(InputMap.has_action(&"debug_toggle"))

	var p1_has_device_zero: bool = false
	for event: InputEvent in InputMap.action_get_events(&"p1_light"):
		if event is InputEventJoypadButton and event.device == 0:
			p1_has_device_zero = true
	assert_true(p1_has_device_zero, "P1 gamepad events must target device 0")

	var p2_has_device_one: bool = false
	for event: InputEvent in InputMap.action_get_events(&"p2_light"):
		if event is InputEventJoypadButton and event.device == 1:
			p2_has_device_one = true
	assert_true(p2_has_device_one, "P2 gamepad events must target device 1")

func test_pushbox_dimensions_are_stable() -> void:
	var fighter: Fighter = spawn_fighter(0, 1000)
	var box: Rect2i = fighter.get_pushbox()
	assert_eq(box.size, Vector2i(GameConstants.PUSHBOX_HALF_WIDTH * 2, GameConstants.PUSHBOX_HEIGHT))
	assert_eq(box.position.x, 1000 - GameConstants.PUSHBOX_HALF_WIDTH)
	assert_eq(box.position.y, -GameConstants.PUSHBOX_HEIGHT)

func test_same_x_pushboxes_are_separated() -> void:
	var arena: Arena = spawn_arena()
	arena.p1.position_units = Vector2i(0, 0)
	arena.p2.position_units = Vector2i(0, 0)
	arena.p1.nudge(Vector2i.ZERO)
	arena.p2.nudge(Vector2i.ZERO)
	arena._resolve_pushboxes()

	var box1: Rect2i = arena.p1.get_pushbox()
	var box2: Rect2i = arena.p2.get_pushbox()
	assert_false(rects_overlap(box1, box2), "pushboxes must not remain overlapped")
	assert_ne(arena.p1.position_units.x, arena.p2.position_units.x)

func test_cornered_fighter_keeps_its_position() -> void:
	var arena: Arena = spawn_arena()
	var wall_x: int = GameConstants.STAGE_RIGHT - GameConstants.PUSHBOX_HALF_WIDTH
	arena.p1.position_units = Vector2i(wall_x, 0)
	arena.p2.position_units = Vector2i(wall_x - 1500, 0)
	arena.p1.nudge(Vector2i.ZERO)
	arena.p2.nudge(Vector2i.ZERO)
	arena._resolve_pushboxes()

	assert_eq(arena.p1.position_units.x, wall_x, "the fighter at the wall cannot be pushed through it")
	assert_true(arena.p2.position_units.x <= wall_x - GameConstants.PUSHBOX_HALF_WIDTH * 2)
	assert_false(rects_overlap(arena.p1.get_pushbox(), arena.p2.get_pushbox()))

func test_spawns_with_identical_x_are_resolved_deterministically() -> void:
	var arena_a: Arena = spawn_arena()
	var arena_b: Arena = spawn_arena()
	for arena: Arena in [arena_a, arena_b]:
		arena.p1.position_units = Vector2i(5000, 0)
		arena.p2.position_units = Vector2i(5000, 0)
		arena.p1.nudge(Vector2i.ZERO)
		arena.p2.nudge(Vector2i.ZERO)
		arena._resolve_pushboxes()
	assert_eq(arena_a.p1.position_units, arena_b.p1.position_units)
	assert_eq(arena_a.p2.position_units, arena_b.p2.position_units)

func test_knockback_cannot_push_fighter_past_stage_bounds() -> void:
	var fighter: Fighter = spawn_fighter(0, GameConstants.STAGE_RIGHT - GameConstants.PUSHBOX_HALF_WIDTH)
	var move: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_HEAVY)
	fighter.take_hit(move, 1)
	for _i: int in range(30):
		step(fighter, Vector2i.ZERO, 0)
	assert_lte(fighter.position_units.x, GameConstants.STAGE_RIGHT - GameConstants.PUSHBOX_HALF_WIDTH)
	assert_gte(fighter.position_units.x, GameConstants.STAGE_LEFT + GameConstants.PUSHBOX_HALF_WIDTH)
