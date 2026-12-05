extends GutTest

func test_buffer_size_is_clamped_to_api_range() -> void:
	assert_eq(InputBuffer.new(1).size, InputBuffer.MIN_SIZE)
	assert_eq(InputBuffer.new(6).size, 6)
	assert_eq(InputBuffer.new(99).size, InputBuffer.MAX_SIZE)

func test_press_is_consumed_inside_window() -> void:
	var buffer := InputBuffer.new(6)
	buffer.push(0, Vector2i.ZERO, InputFrame.Btn.LIGHT)
	for tick: int in range(1, 6):
		buffer.push(tick, Vector2i.ZERO, 0)
	assert_true(buffer.consume_press(InputFrame.Btn.LIGHT, 6), "press at tick 0 must still be visible at tick 5")
	assert_false(buffer.consume_press(InputFrame.Btn.LIGHT, 6), "a press can only be consumed once")

func test_press_expires_just_outside_window() -> void:
	var buffer := InputBuffer.new(8)
	buffer.push(0, Vector2i.ZERO, InputFrame.Btn.LIGHT)
	for tick: int in range(1, 7):
		buffer.push(tick, Vector2i.ZERO, 0)
	assert_false(buffer.consume_press(InputFrame.Btn.LIGHT, 6), "at now=6 a tick-0 press is 6 ticks old")
	assert_eq(buffer.latest().tick, 6)

func test_press_visible_one_tick_earlier() -> void:
	var buffer := InputBuffer.new(8)
	buffer.push(0, Vector2i.ZERO, InputFrame.Btn.LIGHT)
	for tick: int in range(1, 6):
		buffer.push(tick, Vector2i.ZERO, 0)
	assert_true(buffer.consume_press(InputFrame.Btn.LIGHT, 6), "at now=5 the press is 5 ticks old")

func test_buffer_never_grows_past_capacity() -> void:
	var buffer := InputBuffer.new(8)
	for tick: int in range(100):
		buffer.push(tick, Vector2i.ZERO, 0)
	assert_eq(buffer.get_count(), InputBuffer.MAX_SIZE)
	assert_eq(buffer.valid_frames(8).size(), 8)
	assert_null(buffer.get_frame_at(0), "old frames must be overwritten")
	assert_not_null(buffer.get_frame_at(99))

func test_socd_left_right_is_neutral() -> void:
	assert_eq(InputBuffer.socd_from_buttons(true, true, false, false), Vector2i.ZERO)
	assert_eq(InputBuffer.socd_from_buttons(true, false, false, false), Vector2i(-1, 0))
	assert_eq(InputBuffer.socd_from_buttons(false, true, false, false), Vector2i(1, 0))

func test_socd_up_down_up_priority() -> void:
	assert_eq(InputBuffer.socd_from_buttons(false, false, true, true), Vector2i(0, -1))
	assert_eq(InputBuffer.socd_from_buttons(false, false, false, true), Vector2i(0, 1))
	assert_eq(InputBuffer.socd_from_buttons(true, true, true, true), Vector2i(0, -1))

func test_apply_socd_normalises_axes() -> void:
	assert_eq(InputBuffer.apply_socd(Vector2i(3, -4)), Vector2i(1, -1))
	assert_eq(InputBuffer.apply_socd(Vector2i(-7, 9)), Vector2i(-1, 1))

func test_qcf_motion_recognised_facing_right() -> void:
	var buffer := InputBuffer.new(6)
	buffer.push(0, Vector2i(0, 1), 0)
	buffer.push(1, Vector2i(1, 1), 0)
	buffer.push(2, Vector2i(1, 0), 0)
	buffer.push(3, Vector2i(1, 0), InputFrame.Btn.HEAVY)
	assert_true(buffer.has_quarter_circle_forward(InputFrame.Btn.HEAVY, 1, 8))
	assert_true(buffer.consume_press(InputFrame.Btn.HEAVY, 8))
	assert_false(buffer.has_quarter_circle_forward(InputFrame.Btn.HEAVY, 1, 8))

func test_qcf_motion_recognised_facing_left() -> void:
	var buffer := InputBuffer.new(6)
	buffer.push(0, Vector2i(0, 1), 0)
	buffer.push(1, Vector2i(-1, 1), 0)
	buffer.push(2, Vector2i(-1, 0), 0)
	buffer.push(3, Vector2i(-1, 0), InputFrame.Btn.HEAVY)
	assert_true(buffer.has_quarter_circle_forward(InputFrame.Btn.HEAVY, -1, 8))

func test_qcf_without_diagonal_has_keyboard_tolerance() -> void:
	var buffer := InputBuffer.new(6)
	buffer.push(0, Vector2i(0, 1), 0)
	buffer.push(1, Vector2i(1, 0), 0)
	buffer.push(2, Vector2i(1, 0), InputFrame.Btn.HEAVY)
	assert_true(buffer.has_quarter_circle_forward(InputFrame.Btn.HEAVY, 1, 8))

func test_qcf_expires_outside_motion_window() -> void:
	var buffer := InputBuffer.new(8)
	buffer.push(0, Vector2i(0, 1), 0)
	buffer.push(1, Vector2i(1, 1), 0)
	buffer.push(2, Vector2i(1, 0), 0)
	for tick: int in range(3, 10):
		buffer.push(tick, Vector2i(1, 0), InputFrame.Btn.HEAVY if tick == 9 else 0)
	assert_false(buffer.has_quarter_circle_forward(InputFrame.Btn.HEAVY, 1, 8))

func test_motion_relative_direction_flips_with_facing() -> void:
	var buffer := InputBuffer.new(6)
	buffer.push(0, Vector2i(-1, 0), 0)
	assert_eq(buffer.direction_relative(1), Vector2i(-1, 0))
	assert_eq(buffer.direction_relative(-1), Vector2i(1, 0))

func test_snapshot_is_serialisable() -> void:
	var buffer := InputBuffer.new(6)
	buffer.push(10, Vector2i(1, 0), InputFrame.Btn.LIGHT)
	var snapshot: Dictionary = buffer.to_snapshot()
	assert_eq(snapshot["size"], 6)
	assert_eq(snapshot["now"], 10)
	assert_eq((snapshot["frames"] as Array).size(), 1)
