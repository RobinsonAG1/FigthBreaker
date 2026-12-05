class_name LocalInputSource
extends InputSource

## Reads the InputMap actions registered by InputConfig. Missing controllers do
## not crash: their actions simply evaluate to false.

func poll(player_index: int) -> Dictionary:
	var prefix: String = "p1_" if player_index == 0 else "p2_"
	var left: bool = Input.is_action_pressed(prefix + "left")
	var right: bool = Input.is_action_pressed(prefix + "right")
	var up: bool = Input.is_action_pressed(prefix + "up")
	var down: bool = Input.is_action_pressed(prefix + "down")

	var direction: Vector2i = InputBuffer.socd_from_buttons(left, right, up, down)
	var buttons: int = 0
	if Input.is_action_pressed(prefix + "light"):
		buttons |= InputFrame.Btn.LIGHT
	if Input.is_action_pressed(prefix + "medium"):
		buttons |= InputFrame.Btn.MEDIUM
	if Input.is_action_pressed(prefix + "heavy"):
		buttons |= InputFrame.Btn.HEAVY
	if Input.is_action_pressed(prefix + "block"):
		buttons |= InputFrame.Btn.BLOCK
	if Input.is_action_pressed(prefix + "start"):
		buttons |= InputFrame.Btn.START

	return {
		"direction": direction,
		"buttons": buttons,
	}
