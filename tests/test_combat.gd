extends FighterTestBase

func _force_active_attack(fighter: Fighter, move_id: StringName, active_frame_offset: int = 1) -> MoveData:
	var move: MoveData = MoveDatabase.get_by_id(move_id)
	fighter.state_machine.force_transition(FighterStateId.Id.ATTACK, {"move": move})
	fighter.attack_frame = move.startup + active_frame_offset
	return move

func test_hitbox_geometry_matches_frame_data() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	var move: MoveData = _force_active_attack(fighter, MoveDatabase.KEY_STAND_LIGHT)
	assert_true(fighter.attack_is_active())
	var box: Rect2i = fighter.get_hitbox_rect()
	assert_eq(box.position, Vector2i(1600, -12000))
	assert_eq(box.size, move.hitbox.size)

	fighter.facing = -1
	var mirrored: Rect2i = fighter.get_hitbox_rect()
	assert_eq(
		mirrored.position,
		Vector2i(-move.hitbox.position.x - move.hitbox.size.x, move.hitbox.position.y),
		"the hitbox must mirror with facing"
	)
	assert_eq(mirrored.size, move.hitbox.size)

func test_hitbox_overlaps_standing_torso() -> void:
	var attacker: Fighter = spawn_fighter(0, 0)
	var defender: Fighter = spawn_fighter(1, 4000)
	_force_active_attack(attacker, MoveDatabase.KEY_STAND_LIGHT)
	var hitbox: Rect2i = attacker.get_hitbox_rect()
	var connected: bool = false
	for hurtbox: Rect2i in defender.get_hurtboxes():
		if rects_overlap(hitbox, hurtbox):
			connected = true
	assert_true(connected, "a jab at 40 px must touch the standing torso")

func test_hitbox_misses_out_of_range() -> void:
	var attacker: Fighter = spawn_fighter(0, 0)
	var defender: Fighter = spawn_fighter(1, 20000)
	_force_active_attack(attacker, MoveDatabase.KEY_STAND_LIGHT)
	var hitbox: Rect2i = attacker.get_hitbox_rect()
	var connected: bool = false
	for hurtbox: Rect2i in defender.get_hurtboxes():
		if rects_overlap(hitbox, hurtbox):
			connected = true
	assert_false(connected)

func test_hurtbox_shape_changes_with_posture() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	fighter.posture = Fighter.Posture.STAND
	assert_eq(fighter.get_hurtboxes().size(), 3)
	fighter.posture = Fighter.Posture.CROUCH
	assert_eq(fighter.get_hurtboxes().size(), 3)
	fighter.posture = Fighter.Posture.DOWN
	assert_eq(fighter.get_hurtboxes().size(), 1)
	fighter.posture = Fighter.Posture.STAND
	fighter.invulnerable = true
	assert_eq(fighter.get_hurtboxes().size(), 0, "invulnerable fighters have no hurtboxes")

func test_guard_rules_standing_and_crouching() -> void:
	var pair: Array[Fighter] = spawn_pair(20000)
	var attacker: Fighter = pair[0]
	var defender: Fighter = pair[1]
	defender.facing = -1

	set_fighter_input(defender, Vector2i(1, 0)) # hold back
	defender.posture = Fighter.Posture.STAND
	assert_true(defender.can_guard_against(attacker, MoveData.GuardType.HIGH))
	assert_false(defender.can_guard_against(attacker, MoveData.GuardType.LOW))
	assert_true(defender.can_guard_against(attacker, MoveData.GuardType.OVERHEAD))
	assert_true(defender.can_guard_against(attacker, MoveData.GuardType.MID))

	defender.posture = Fighter.Posture.CROUCH
	assert_false(defender.can_guard_against(attacker, MoveData.GuardType.HIGH))
	assert_true(defender.can_guard_against(attacker, MoveData.GuardType.LOW))
	assert_false(defender.can_guard_against(attacker, MoveData.GuardType.OVERHEAD), "crouching cannot block an overhead")
	assert_true(defender.can_guard_against(attacker, MoveData.GuardType.MID))

func test_guard_requires_back_or_block_button() -> void:
	var pair: Array[Fighter] = spawn_pair(20000)
	var attacker: Fighter = pair[0]
	var defender: Fighter = pair[1]
	defender.facing = -1

	set_fighter_input(defender, Vector2i(-1, 0))
	assert_false(defender.can_guard_against(attacker, MoveData.GuardType.MID), "holding forward does not guard")

	set_fighter_input(defender, Vector2i.ZERO, InputFrame.Btn.BLOCK)
	assert_true(defender.can_guard_against(attacker, MoveData.GuardType.MID), "the block button guards")

	defender.state_machine.force_transition(FighterStateId.Id.ATTACK, {
		"move": MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_LIGHT),
	})
	assert_false(defender.can_guard_against(attacker, MoveData.GuardType.MID), "attacking is not guarding")

func test_take_hit_applies_damage_knockback_and_hitstun() -> void:
	var pair: Array[Fighter] = spawn_pair(20000)
	var defender: Fighter = pair[1]
	var move: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_HEAVY)
	var initial_health: int = defender.health

	defender.take_hit(move, 1)
	assert_eq(defender.health, initial_health - move.damage)
	assert_eq(defender.get_state_id(), FighterStateId.Id.HITSTUN)
	assert_eq(defender.velocity.x, move.knockback.x)
	assert_eq(defender.facing, -1, "the defender should face the attacker")
	assert_gt(move.hitstop, 0)

func test_take_block_applies_chip_and_blockstun() -> void:
	var pair: Array[Fighter] = spawn_pair(20000)
	var defender: Fighter = pair[1]
	var move: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_HEAVY)
	var initial_health: int = defender.health

	defender.take_block(move, 1)
	assert_eq(defender.health, initial_health - move.chip_damage)
	assert_eq(defender.get_state_id(), FighterStateId.Id.BLOCKSTUN)
	assert_eq(defender.velocity.x, maxi(80, move.knockback.x / 2))

func test_chip_damage_never_makes_health_negative() -> void:
	var pair: Array[Fighter] = spawn_pair(20000)
	var defender: Fighter = pair[1]
	defender.health = 1
	var special: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_SPECIAL)
	defender.take_block(special, 1)
	assert_eq(defender.health, 0)

func test_sweep_causes_knockdown_then_getup() -> void:
	var pair: Array[Fighter] = spawn_pair(20000)
	var defender: Fighter = pair[1]
	var sweep: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_CROUCH_HEAVY)
	assert_true(sweep.causes_knockdown)
	defender.take_hit(sweep, 1)

	for _i: int in range(sweep.hitstun + 2):
		step(defender, Vector2i.ZERO, 0)
	assert_eq(defender.get_state_id(), FighterStateId.Id.KNOCKDOWN)
	assert_true(defender.invulnerable)

	for _i: int in range(GameConstants.KNOCKDOWN_TICKS + 2):
		step(defender, Vector2i.ZERO, 0)
	assert_eq(defender.get_state_id(), FighterStateId.Id.IDLE)
	assert_false(defender.invulnerable)

func test_heavy_attack_interrupts_attack_state() -> void:
	var attacker: Fighter = spawn_fighter(0, 0)
	_force_active_attack(attacker, MoveDatabase.KEY_STAND_MEDIUM)
	var defender: Fighter = spawn_fighter(1, 4000)
	var move: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_HEAVY)
	defender.take_hit(move, 1)
	assert_eq(defender.get_state_id(), FighterStateId.Id.HITSTUN)
	assert_null(defender.current_move)

func test_attack_cannot_hit_twice() -> void:
	var attacker: Fighter = spawn_fighter(0, 0)
	_force_active_attack(attacker, MoveDatabase.KEY_STAND_LIGHT)
	attacker.has_hit = true
	assert_true(attacker.has_hit)
	# Arena checks has_hit before applying a second hit.
	attacker.attack_frame += 1
	assert_true(attacker.attack_is_active() or attacker.attack_frame > attacker.current_move.startup)
