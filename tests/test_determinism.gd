extends FighterTestBase

const SEQUENCE_LENGTH: int = 600

func _build_fighter_sequence(length: int) -> Array[Dictionary]:
	var sequence: Array[Dictionary] = []
	for i: int in range(length):
		var entry: Dictionary = {}
		var phase: int = i % 150
		var dir: Vector2i = Vector2i.ZERO
		var buttons: int = 0
		if phase < 25:
			dir = Vector2i(1, 0)
		elif phase < 33:
			dir = Vector2i(0, -1)
		elif phase < 42:
			dir = Vector2i(1, -1)
		elif phase < 58:
			dir = Vector2i(1, 0)
			if phase == 52:
				buttons = InputFrame.Btn.LIGHT
		elif phase < 72:
			dir = Vector2i(0, 1)
			if phase == 66:
				buttons = InputFrame.Btn.MEDIUM
		elif phase < 90:
			dir = Vector2i(-1, 0)
			if phase == 84:
				buttons = InputFrame.Btn.HEAVY
		elif phase < 104:
			dir = Vector2i(0, -1)
			if phase == 98:
				buttons = InputFrame.Btn.BLOCK
		elif phase < 120:
			dir = Vector2i(1, 0)
		else:
			dir = Vector2i.ZERO
			if phase == 130:
				buttons = InputFrame.Btn.LIGHT
		entry["dir0"] = dir
		entry["btn0"] = buttons

		var phase2: int = (i + 37) % 160
		var dir2: Vector2i = Vector2i.ZERO
		var buttons2: int = 0
		if phase2 < 40:
			dir2 = Vector2i(-1, 0)
		elif phase2 < 48:
			dir2 = Vector2i(0, -1)
		elif phase2 < 70:
			dir2 = Vector2i(1, 0)
			if phase2 == 62:
				buttons2 = InputFrame.Btn.LIGHT
		elif phase2 < 90:
			dir2 = Vector2i(0, 1)
		else:
			dir2 = Vector2i(-1, 0)
			if phase2 == 100:
				buttons2 = InputFrame.Btn.HEAVY
		entry["dir1"] = dir2
		entry["btn1"] = buttons2
		sequence.append(entry)
	return sequence

func _run_pair(pair: Array[Fighter], sequence: Array[Dictionary]) -> Array[Dictionary]:
	var snapshots: Array[Dictionary] = []
	var tick: int = 0
	for entry: Dictionary in sequence:
		tick += 1
		pair[0].last_input.push(tick, entry["dir0"], int(entry["btn0"]))
		pair[1].last_input.push(tick, entry["dir1"], int(entry["btn1"]))
		pair[0].simulate(pair[0].last_input)
		pair[1].simulate(pair[1].last_input)
		if tick % 30 == 0:
			snapshots.append(pair[0].snapshot())
			snapshots.append(pair[1].snapshot())
	snapshots.append(pair[0].snapshot())
	snapshots.append(pair[1].snapshot())
	return snapshots

func test_same_input_sequence_produces_identical_fighter_state() -> void:
	var pair_a: Array[Fighter] = spawn_pair(40000)
	var pair_b: Array[Fighter] = spawn_pair(40000)
	var sequence: Array[Dictionary] = _build_fighter_sequence(SEQUENCE_LENGTH)

	var run_a: Array[Dictionary] = _run_pair(pair_a, sequence)
	var run_b: Array[Dictionary] = _run_pair(pair_b, sequence)

	assert_eq(run_a.size(), run_b.size())
	for i: int in range(run_a.size()):
		assert_eq(run_a[i], run_b[i], "snapshot %d diverged" % i)

func _build_arena_pattern(length: int) -> Array[Dictionary]:
	var pattern: Array[Dictionary] = []
	for i: int in range(length):
		var entry: Dictionary = {}
		if i < 80:
			entry["dir0"] = Vector2i(1, 0)
			entry["dir1"] = Vector2i(-1, 0)
		else:
			entry["dir0"] = Vector2i(1, 0)
			if i % 16 == 0:
				entry["btn0"] = InputFrame.Btn.LIGHT
			elif i % 16 == 6:
				entry["btn0"] = InputFrame.Btn.HEAVY
			if (i / 40) % 2 == 0:
				entry["dir1"] = Vector2i(1, 0)
			else:
				entry["dir1"] = Vector2i.ZERO
				if i % 24 == 3:
					entry["btn1"] = InputFrame.Btn.MEDIUM
		pattern.append(entry)
	return pattern

func _run_arena(arena: Arena, pattern: Array[Dictionary]) -> Array[Dictionary]:
	var source := SequenceInputSource.new()
	source.pattern = pattern
	arena.input_source = source
	arena._begin_fight()

	var snapshots: Array[Dictionary] = []
	for i: int in range(pattern.size()):
		source.cursor = i
		arena._physics_process(1.0 / 60.0)
		if i % 30 == 0:
			snapshots.append(arena.p1.snapshot())
			snapshots.append(arena.p2.snapshot())
	snapshots.append(arena.p1.snapshot())
	snapshots.append(arena.p2.snapshot())
	return snapshots

func test_arena_two_runs_are_identical_including_hitstop_and_pushboxes() -> void:
	var arena_a: Arena = spawn_arena()
	var arena_b: Arena = spawn_arena()
	var pattern: Array[Dictionary] = _build_arena_pattern(240)

	var run_a: Array[Dictionary] = _run_arena(arena_a, pattern)
	var run_b: Array[Dictionary] = _run_arena(arena_b, pattern)
	assert_eq(run_a.size(), run_b.size())
	for i: int in range(run_a.size()):
		assert_eq(run_a[i], run_b[i], "arena snapshot %d diverged" % i)

func test_buffer_state_snapshot_is_part_of_determinism() -> void:
	var pair_a: Array[Fighter] = spawn_pair(30000)
	var pair_b: Array[Fighter] = spawn_pair(30000)
	var sequence: Array[Dictionary] = _build_fighter_sequence(120)
	var run_a: Array[Dictionary] = _run_pair(pair_a, sequence)
	var run_b: Array[Dictionary] = _run_pair(pair_b, sequence)
	assert_eq(run_a[run_a.size() - 1]["buffer"], run_b[run_b.size() - 1]["buffer"])
	assert_eq(run_a[run_a.size() - 2]["buffer"], run_b[run_b.size() - 2]["buffer"])
