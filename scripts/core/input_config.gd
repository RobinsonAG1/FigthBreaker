class_name InputConfig
extends RefCounted

## Registers every action at runtime, so the project is reproducible without
## hand-editing project.godot. Call InputConfig.register_all() once on startup.
##
## Player 1: WASD + J/K/L (attacks) + I (block) + Enter (start) + gamepad 0.
## Player 2: arrows + Numpad 1/2/3 + Numpad 0 (block) + KP Enter + gamepad 1.
##
## The pad events are registered with an explicit device index, which keeps
## p1_* and p2_* independent even when two identical controllers are connected.

const P1_PREFIX: StringName = &"p1_"
const P2_PREFIX: StringName = &"p2_"

const ACTION_SUFFIXES: Array[StringName] = [
	&"left", &"right", &"up", &"down",
	&"light", &"medium", &"heavy", &"block", &"start",
]

static func register_all() -> void:
	_register_debug_actions()
	_register_player(1, P1_PREFIX, 0)
	_register_player(2, P2_PREFIX, 1)

static func _register_debug_actions() -> void:
	_ensure_action(&"debug_toggle")
	_add_key(&"debug_toggle", KEY_F1)
	_ensure_action(&"debug_pause")
	_add_key(&"debug_pause", KEY_F2)
	_ensure_action(&"debug_step")
	_add_key(&"debug_step", KEY_F3)
	_ensure_action(&"debug_slow")
	_add_key(&"debug_slow", KEY_F4)

static func _register_player(player_number: int, prefix: StringName, device: int) -> void:
	for suffix: StringName in ACTION_SUFFIXES:
		_ensure_action(StringName(str(prefix) + str(suffix)))

	# Directions.
	if player_number == 1:
		_add_key(prefix + &"left", KEY_A)
		_add_key(prefix + &"right", KEY_D)
		_add_key(prefix + &"up", KEY_W)
		_add_key(prefix + &"down", KEY_S)
		_add_key(prefix + &"light", KEY_J)
		_add_key(prefix + &"medium", KEY_K)
		_add_key(prefix + &"heavy", KEY_L)
		_add_key(prefix + &"block", KEY_I)
		_add_key(prefix + &"start", KEY_ENTER)
	else:
		_add_key(prefix + &"left", KEY_LEFT)
		_add_key(prefix + &"right", KEY_RIGHT)
		_add_key(prefix + &"up", KEY_UP)
		_add_key(prefix + &"down", KEY_DOWN)
		_add_key(prefix + &"light", KEY_KP_1)
		_add_key(prefix + &"medium", KEY_KP_2)
		_add_key(prefix + &"heavy", KEY_KP_3)
		_add_key(prefix + &"block", KEY_KP_0)
		_add_key(prefix + &"start", KEY_KP_ENTER)

	# D-pad.
	_add_joy_button(prefix + &"left", JOY_BUTTON_DPAD_LEFT, device)
	_add_joy_button(prefix + &"right", JOY_BUTTON_DPAD_RIGHT, device)
	_add_joy_button(prefix + &"up", JOY_BUTTON_DPAD_UP, device)
	_add_joy_button(prefix + &"down", JOY_BUTTON_DPAD_DOWN, device)
	# Left stick.
	_add_joy_axis(prefix + &"left", JOY_AXIS_LEFT_X, -1.0, device)
	_add_joy_axis(prefix + &"right", JOY_AXIS_LEFT_X, 1.0, device)
	_add_joy_axis(prefix + &"up", JOY_AXIS_LEFT_Y, -1.0, device)
	_add_joy_axis(prefix + &"down", JOY_AXIS_LEFT_Y, 1.0, device)
	# Face buttons: X light, Y medium, B heavy, A block, Start.
	_add_joy_button(prefix + &"light", JOY_BUTTON_X, device)
	_add_joy_button(prefix + &"medium", JOY_BUTTON_Y, device)
	_add_joy_button(prefix + &"heavy", JOY_BUTTON_B, device)
	_add_joy_button(prefix + &"block", JOY_BUTTON_A, device)
	_add_joy_button(prefix + &"start", JOY_BUTTON_START, device)

static func _ensure_action(action: StringName) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action, 0.35)

static func _add_key(action: StringName, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.device = 0
	InputMap.action_add_event(action, event)

static func _add_joy_button(action: StringName, button: JoyButton, device: int) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.device = device
	InputMap.action_add_event(action, event)

static func _add_joy_axis(action: StringName, axis: JoyAxis, value: float, device: int) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	event.device = device
	InputMap.action_add_event(action, event)
