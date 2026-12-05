extends FighterTestBase

func test_arena_spawns_both_fighters_at_spawn_points() -> void:
	var arena: Arena = spawn_arena()
	assert_not_null(arena.p1)
	assert_not_null(arena.p2)
	assert_eq(arena.p1.position_units, GameConstants.SPAWN_P1)
	assert_eq(arena.p2.position_units, GameConstants.SPAWN_P2)
	assert_eq(arena.p1.opponent, arena.p2)
	assert_eq(arena.p2.opponent, arena.p1)
	assert_eq(arena.match_state, MatchStateId.State.INTRO)

func test_intro_transitions_to_fight() -> void:
	var arena: Arena = spawn_arena()
	arena.state_timer = 1
	arena._physics_process(1.0 / 60.0)
	assert_eq(arena.match_state, MatchStateId.State.FIGHT)
	assert_true(arena.p1.active)
	assert_true(arena.p2.active)
	assert_eq(arena.banner_text, "FIGHT!")

func test_ko_awards_round_and_enters_round_end() -> void:
	var arena: Arena = spawn_arena()
	arena._begin_fight()
	arena.p2.health = 0
	var ko: bool = arena._check_ko()
	assert_true(ko)
	assert_eq(arena.match_state, MatchStateId.State.ROUND_END)
	assert_eq(arena.wins_p1, 1)
	assert_eq(arena.banner_text, "K.O.")

func test_double_ko_gives_no_round_win() -> void:
	var arena: Arena = spawn_arena()
	arena._begin_fight()
	arena.p1.health = 0
	arena.p2.health = 0
	arena._check_ko()
	assert_eq(arena.wins_p1, 0)
	assert_eq(arena.wins_p2, 0)
	assert_eq(arena.banner_text, "DOUBLE K.O.")

func test_timeout_compares_remaining_health() -> void:
	var arena: Arena = spawn_arena()
	arena._begin_fight()
	arena.p1.health = 600
	arena.p2.health = 500
	arena._on_timeout()
	assert_eq(arena.wins_p1, 1)
	assert_eq(arena.match_state, MatchStateId.State.ROUND_END)
	assert_eq(arena.banner_text, "TIME OVER")

func test_timeout_with_equal_health_is_a_draw() -> void:
	var arena: Arena = spawn_arena()
	arena._begin_fight()
	arena.p1.health = 500
	arena.p2.health = 500
	arena._on_timeout()
	assert_eq(arena.wins_p1, 0)
	assert_eq(arena.wins_p2, 0)
	assert_eq(arena.banner_text, "DRAW")

func test_advance_round_resets_both_fighters() -> void:
	var arena: Arena = spawn_arena()
	arena._begin_fight()
	arena.p1.health = 100
	arena.p2.position_units.x = 0
	arena.wins_p1 = 1
	arena.round_number = 1
	arena._advance_round()

	assert_eq(arena.round_number, 2)
	assert_eq(arena.match_state, MatchStateId.State.INTRO)
	assert_eq(arena.p1.health, GameConstants.MAX_HEALTH)
	assert_eq(arena.p2.health, GameConstants.MAX_HEALTH)
	assert_eq(arena.p1.position_units, GameConstants.SPAWN_P1)
	assert_eq(arena.p2.position_units, GameConstants.SPAWN_P2)

func test_first_to_two_wins_ends_the_match() -> void:
	var arena: Arena = spawn_arena()
	arena.wins_p1 = 2
	arena.round_number = 2
	arena._advance_round()
	assert_eq(arena.match_state, MatchStateId.State.MATCH_END)
	assert_eq(arena.banner_text, "PLAYER 1 WINS")

func test_round_cap_ends_the_match_after_three_rounds() -> void:
	var arena: Arena = spawn_arena()
	arena.wins_p1 = 1
	arena.wins_p2 = 1
	arena.round_number = 3
	arena._advance_round()
	assert_eq(arena.match_state, MatchStateId.State.MATCH_END)
	assert_eq(arena.banner_text, "DRAW")

func test_hud_data_contains_expected_fields() -> void:
	var arena: Arena = spawn_arena()
	var data: Dictionary = arena.build_hud_data()
	assert_true(data.has("p1_health"))
	assert_true(data.has("p2_health"))
	assert_true(data.has("max_health"))
	assert_true(data.has("p1_meter"))
	assert_true(data.has("p2_meter"))
	assert_true(data.has("p1_wins"))
	assert_true(data.has("p2_wins"))
	assert_true(data.has("p1_combo"))
	assert_true(data.has("p2_combo"))
	assert_true(data.has("timer_seconds"))
	assert_true(data.has("round_number"))
	assert_true(data.has("banner"))
	assert_true(data.has("match_state"))
	assert_eq(data["max_health"], GameConstants.MAX_HEALTH)
	assert_eq(data["round_number"], 1)

func test_debug_boxes_include_pushbox_and_hurtboxes() -> void:
	var arena: Arena = spawn_arena()
	arena.set_debug_visible(true)
	var boxes: Array = arena.build_debug_boxes()
	assert_gte(boxes.size(), 8, "2 pushboxes + at least 6 hurtboxes")

func test_debug_text_reports_states() -> void:
	var arena: Arena = spawn_arena()
	var text: String = arena.build_debug_text()
	assert_true(text.contains("IDLE"))
	assert_true(text.contains("P1"))
	assert_true(text.contains("P2"))

func test_full_arena_tick_with_scripted_input_keeps_invariants() -> void:
	var arena: Arena = spawn_arena()
	var source := SequenceInputSource.new()
	for i: int in range(180):
		source.pattern.append({
			"dir0": Vector2i(1, 0),
			"btn0": InputFrame.Btn.LIGHT if i % 12 == 0 else 0,
			"dir1": Vector2i(-1, 0),
			"btn1": InputFrame.Btn.BLOCK if i % 20 < 10 else 0,
		})
	arena.input_source = source
	arena._begin_fight()

	for i: int in range(180):
		source.cursor = i
		arena._physics_process(1.0 / 60.0)
		assert_true(arena.p1.position_units.x >= GameConstants.STAGE_LEFT + GameConstants.PUSHBOX_HALF_WIDTH)
		assert_true(arena.p1.position_units.x <= GameConstants.STAGE_RIGHT - GameConstants.PUSHBOX_HALF_WIDTH)
		assert_true(arena.p2.position_units.x >= GameConstants.STAGE_LEFT + GameConstants.PUSHBOX_HALF_WIDTH)
		assert_true(arena.p2.position_units.x <= GameConstants.STAGE_RIGHT - GameConstants.PUSHBOX_HALF_WIDTH)
		assert_true(arena.p1.health >= 0)
		assert_true(arena.p2.health >= 0)
