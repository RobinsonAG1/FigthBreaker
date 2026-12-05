extends FighterTestBase

func test_initial_state_is_idle() -> void:
	var fighter: Fighter = spawn_fighter()
	assert_eq(fighter.get_state_id(), FighterStateId.Id.IDLE)
	assert_eq(fighter.health, GameConstants.MAX_HEALTH)
	assert_false(fighter.state_machine.has_pending())

func test_transition_is_deferred_to_end_of_tick() -> void:
	var fighter: Fighter = spawn_fighter()
	var accepted: bool = fighter.request_state(FighterStateId.Id.WALK_FORWARD)
	assert_true(accepted)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.IDLE, "state must not change during the tick")
	assert_true(fighter.state_machine.has_pending())
	fighter.state_machine.apply_pending()
	assert_eq(fighter.get_state_id(), FighterStateId.Id.WALK_FORWARD)

func test_invalid_transition_is_rejected_without_crashing() -> void:
	var fighter: Fighter = spawn_fighter()
	fighter.state_machine.force_transition(FighterStateId.Id.ATTACK, {
		"move": MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_LIGHT),
	})
	assert_eq(fighter.get_state_id(), FighterStateId.Id.ATTACK)

	var accepted: bool = fighter.request_state(FighterStateId.Id.WALK_FORWARD)
	assert_false(accepted)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.ATTACK)
	assert_push_error("invalid transition")

func test_two_transitions_in_one_tick_are_rejected() -> void:
	var fighter: Fighter = spawn_fighter()
	assert_true(fighter.request_state(FighterStateId.Id.WALK_FORWARD))
	assert_false(fighter.request_state(FighterStateId.Id.CROUCH))
	assert_eq(fighter.state_machine.get_pending_id(), FighterStateId.Id.WALK_FORWARD)
	fighter.state_machine.apply_pending()
	assert_eq(fighter.get_state_id(), FighterStateId.Id.WALK_FORWARD)
	assert_push_error("two transitions in one tick")

func test_same_state_request_is_a_noop() -> void:
	var fighter: Fighter = spawn_fighter()
	assert_false(fighter.request_state(FighterStateId.Id.IDLE))
	assert_false(fighter.state_machine.has_pending())

func test_only_one_transition_applied_per_tick() -> void:
	var fighter: Fighter = spawn_fighter()
	fighter.state_machine.reset_to(FighterStateId.Id.IDLE)
	step(fighter, Vector2i(1, 0), 0)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.WALK_FORWARD)
	assert_eq(fighter.state_machine.get_transition_count(), 1)

	step(fighter, Vector2i(1, 0), 0)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.WALK_FORWARD)
	assert_eq(fighter.state_machine.get_transition_count(), 1, "walking must not re-enter the same state every tick")

func test_forced_hitstun_applies_immediately_and_recovers() -> void:
	var fighter: Fighter = spawn_fighter()
	fighter.state_machine.force_transition(FighterStateId.Id.HITSTUN, {
		"ticks": 5,
		"velocity": Vector2i(200, 0),
		"launch": 0,
		"knockdown": false,
	})
	assert_eq(fighter.get_state_id(), FighterStateId.Id.HITSTUN)
	assert_eq(fighter.velocity.x, 200)

	for _i: int in range(6):
		step(fighter, Vector2i.ZERO, 0)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.IDLE)

func test_knockdown_is_invulnerable_until_getup() -> void:
	var fighter: Fighter = spawn_fighter()
	fighter.state_machine.force_transition(FighterStateId.Id.KNOCKDOWN)
	assert_true(fighter.invulnerable)
	assert_eq(fighter.get_hurtboxes().size(), 0)

	for _i: int in range(GameConstants.KNOCKDOWN_TICKS + 2):
		step(fighter, Vector2i.ZERO, 0)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.IDLE)
	assert_false(fighter.invulnerable)

func test_state_machine_signal_emits_target_state() -> void:
	var fighter: Fighter = spawn_fighter()
	var observed: Array[int] = []
	fighter.state_machine.state_changed.connect(
		func(_from_id: int, to_id: int) -> void: observed.append(to_id)
	)
	fighter.state_machine.force_transition(FighterStateId.Id.KNOCKDOWN)
	assert_eq(observed.size(), 1)
	assert_eq(observed[0], FighterStateId.Id.KNOCKDOWN)

func test_attack_frame_data_advances_one_tick_at_a_time() -> void:
	var fighter: Fighter = spawn_fighter()
	var move: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_LIGHT)
	fighter.state_machine.force_transition(FighterStateId.Id.ATTACK, {"move": move})
	assert_eq(fighter.attack_frame, 0)
	step(fighter, Vector2i.ZERO, 0)
	assert_eq(fighter.attack_frame, 1)
	step(fighter, Vector2i.ZERO, 0)
	assert_eq(fighter.attack_frame, 2)

func test_attack_returns_to_idle_after_exact_total_ticks() -> void:
	var fighter: Fighter = spawn_fighter()
	var move: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_LIGHT)
	fighter.state_machine.force_transition(FighterStateId.Id.ATTACK, {"move": move})
	for _i: int in range(move.total_ticks()):
		step(fighter, Vector2i.ZERO, 0)
	assert_eq(fighter.get_state_id(), FighterStateId.Id.IDLE, "attack must end after startup+active+recovery ticks")
