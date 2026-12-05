extends Control

## Main menu. Navigable with keyboard, gamepad and mouse.
## "Quit" is hidden on web builds.

const ARENA_SCENE_PATH: String = "res://fight_scene.tscn"
const KEY_NAMES: Dictionary = {"Left": "Flecha ←", "Right": "Flecha →", "Up": "Flecha ↑", "Down": "Flecha ↓"}

@onready var versus_button: Button = %VersusButton
@onready var controls_button: Button = %ControlsButton
@onready var quit_button: Button = %QuitButton
@onready var controls_panel: PanelContainer = %ControlsPanel
@onready var controls_label: RichTextLabel = %ControlsLabel
@onready var close_controls_button: Button = %CloseControlsButton

func _ready() -> void:
	InputConfig.register_all()
	versus_button.pressed.connect(_on_versus_pressed)
	controls_button.pressed.connect(_on_controls_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	close_controls_button.pressed.connect(_on_close_controls_pressed)
	controls_panel.visible = false
	if OS.has_feature("web"):
		quit_button.visible = false
	_style_pixel_panel(controls_panel)
	controls_label.add_theme_color_override("default_color", Color(0.92, 0.95, 1.0))
	versus_button.grab_focus()
	queue_redraw()

func _style_pixel_panel(panel: PanelContainer) -> void:
	if panel == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.16, 0.96)
	sb.border_color = Color(1.0, 0.85, 0.30, 1.0)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(0)
	sb.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", sb)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _draw() -> void:
	# 90s arcade backdrop: purple gradient, central glow, pixel grid, a lit
	# floor band for the fighters, corner blocks, scanlines and a vignette.
	var w: float = size.x
	var h: float = size.y
	var top := Color(0.05, 0.03, 0.12)
	var middle := Color(0.20, 0.06, 0.28)
	var bottom := Color(0.07, 0.03, 0.12)
	var steps: int = 48
	for i: int in range(steps):
		var t: float = float(i) / float(steps - 1)
		var c: Color = top.lerp(middle, t * 2.0) if t < 0.5 else middle.lerp(bottom, (t - 0.5) * 2.0)
		draw_rect(Rect2(0, h * float(i) / steps, w, h / steps + 1.0), c, true)
	# Soft glow behind the logo and the menu.
	for i: int in range(10, 0, -1):
		var r: float = float(i) / 10.0
		_draw_ellipse(Vector2(w * 0.5, h * 0.42), Vector2(w * 0.42, h * 0.36) * r, Color(0.55, 0.15, 0.65, 0.025))
	# Pixel grid.
	for x: int in range(0, int(w) + 40, 40):
		draw_rect(Rect2(float(x), 0, 1, h), Color(0.75, 0.55, 1.0, 0.07), true)
	for y: int in range(0, int(h) + 40, 40):
		draw_rect(Rect2(0, float(y), w, 1), Color(0.75, 0.55, 1.0, 0.07), true)
	# Floor band where the fighters stand.
	var floor_top: float = h * 0.66
	var floor_bottom: float = h * 0.86
	draw_rect(Rect2(0, floor_top, w, floor_bottom - floor_top), Color(0.30, 0.08, 0.36, 0.35), true)
	draw_rect(Rect2(0, floor_top, w, 2), Color(0.85, 0.35, 0.95, 0.25), true)
	draw_rect(Rect2(0, floor_bottom, w, 2), Color(0.0, 0.0, 0.0, 0.35), true)
	draw_rect(Rect2(0, floor_bottom + 2, w, h - floor_bottom), Color(0.02, 0.01, 0.05, 0.45), true)
	# Decorative corner blocks.
	var accent := Color(0.95, 0.28, 0.42, 0.9)
	var accent2 := Color(0.28, 0.82, 0.95, 0.9)
	for i: int in range(8):
		var a: Color = accent if i % 2 == 0 else accent2
		var b: Color = accent2 if i % 2 == 0 else accent
		draw_rect(Rect2(24 + i * 20, 24, 12, 12), a, true)
		draw_rect(Rect2(w - 36 - i * 20, 24, 12, 12), b, true)
		draw_rect(Rect2(24 + i * 20, h - 36, 12, 12), b, true)
		draw_rect(Rect2(w - 36 - i * 20, h - 36, 12, 12), a, true)
	# Scanlines.
	for y: int in range(0, int(h), 3):
		draw_rect(Rect2(0, float(y), w, 1), Color(0, 0, 0, 0.07), true)
	# Vignette.
	for i: int in range(12):
		var inset: float = float(i) * 6.0
		draw_rect(Rect2(inset, inset, w - inset * 2.0, h - inset * 2.0), Color(0, 0, 0, 0.05), false, 6.0)

func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in range(48):
		var angle: float = TAU * float(i) / 48.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)

func _unhandled_input(event: InputEvent) -> void:
	if controls_panel.visible and event.is_action_pressed("ui_cancel"):
		_on_close_controls_pressed()
		get_viewport().set_input_as_handled()

func _on_versus_pressed() -> void:
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("change_scene"):
		gm.call("change_scene", ARENA_SCENE_PATH)
	else:
		get_tree().change_scene_to_file(ARENA_SCENE_PATH)

func _on_controls_pressed() -> void:
	controls_label.text = _build_controls_text()
	controls_panel.visible = true
	close_controls_button.grab_focus()

func _on_close_controls_pressed() -> void:
	controls_panel.visible = false
	controls_button.grab_focus()

func _on_quit_pressed() -> void:
	get_tree().quit()

func _build_controls_text() -> String:
	var rows: Array = [
		["Izquierda", &"left"], ["Derecha", &"right"], ["Saltar", &"up"], ["Agacharse", &"down"],
		["Golpe ligero", &"light"], ["Golpe medio", &"medium"], ["Golpe fuerte", &"heavy"],
		["Bloqueo", &"block"],
	]
	var text: String = "[center][b][color=#ffd34d]CONTROLES[/color][/b][/center]
"
	text += "[table=3]"
	text += _cell("[b]Acción[/b]") + _cell("[b][color=#ff5a5f]Jugador 1[/color][/b]") + _cell("[b][color=#b07cff]Jugador 2[/color][/b]")
	for row: Array in rows:
		text += _cell(row[0])
		text += _cell(_keys_for(StringName("p1_" + String(row[1]))))
		text += _cell(_keys_for(StringName("p2_" + String(row[1]))))
	text += "[/table]
"
	text += "[color=#9fe8ff]Especial:[/color] abajo, adelante-abajo, adelante + golpe fuerte
"
	text += "[color=#9fe8ff]Mando:[/color] cruceta o stick para moverse; botones de cara para golpear y bloquear
"
	text += "[color=#9fe8ff]Debug:[/color] %s cajas  ·  %s pausa  ·  %s paso  ·  %s cámara lenta" % [
		_keys_for(&"debug_toggle"), _keys_for(&"debug_pause"), _keys_for(&"debug_step"), _keys_for(&"debug_slow"),
	]
	return text

func _cell(content: String) -> String:
	return "[cell padding=10,3,10,3]%s[/cell]" % content

## Keyboard keys bound to an action, e.g. "A" or "Kp 1".
func _keys_for(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "-"
	var keys: Array[String] = []
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var key_text: String = ev.as_text().replace("(Physical)", "").replace("- Physical", "").strip_edges()
			key_text = KEY_NAMES.get(key_text, key_text.replace("Kp ", "Num "))
			if key_text != "" and not keys.has(key_text):
				keys.append(key_text)
	return ", ".join(keys) if not keys.is_empty() else "-"
