extends Control

## Main menu. Navigable with keyboard, gamepad and mouse.
## "Quit" is hidden on web builds.

const ARENA_SCENE_PATH: String = "res://fight_scene.tscn"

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
	_style_pixel_button(versus_button)
	_style_pixel_button(controls_button)
	_style_pixel_button(quit_button)
	_style_pixel_button(close_controls_button)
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
	# 90s pixel-art menu background
	var w: float = size.x
	var h: float = size.y
	# Gradient bands
	var cols: Array[Color] = [
		Color(0.06, 0.03, 0.14), Color(0.10, 0.04, 0.20), Color(0.16, 0.05, 0.26),
		Color(0.22, 0.06, 0.28), Color(0.18, 0.05, 0.22), Color(0.10, 0.04, 0.16),
	]
	var bh: float = h / float(cols.size())
	for i: int in range(cols.size()):
		draw_rect(Rect2(0, float(i) * bh, w, bh + 1), cols[i], true)
	# Pixel grid
	for x: int in range(0, int(w) + 32, 32):
		draw_rect(Rect2(float(x), 0, 2, h), Color(1, 1, 1, 0.03), true)
	for y: int in range(0, int(h) + 32, 32):
		draw_rect(Rect2(0, float(y), w, 2), Color(1, 1, 1, 0.03), true)
	# Decorative corner blocks
	var accent := Color(1.0, 0.30, 0.45, 0.9)
	var accent2 := Color(0.30, 0.85, 1.0, 0.9)
	for i: int in range(8):
		draw_rect(Rect2(24 + i * 20, 24, 12, 12), accent if i % 2 == 0 else accent2, true)
		draw_rect(Rect2(w - 36 - i * 20, 24, 12, 12), accent2 if i % 2 == 0 else accent, true)
		draw_rect(Rect2(24 + i * 20, h - 36, 12, 12), accent2 if i % 2 == 0 else accent, true)
		draw_rect(Rect2(w - 36 - i * 20, h - 36, 12, 12), accent if i % 2 == 0 else accent2, true)
	# Scanlines (subtle)
	for y: int in range(0, int(h), 4):
		draw_rect(Rect2(0, float(y), w, 1), Color(0, 0, 0, 0.08), true)

func _style_pixel_button(btn: Button) -> void:
	if btn == null:
		return
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.12, 0.10, 0.22, 0.95)
	normal.border_color = Color(0.95, 0.80, 0.25, 1.0)
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(0)
	normal.set_content_margin_all(10)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.22, 0.16, 0.36, 1.0)
	hover.border_color = Color(0.30, 0.95, 1.0, 1.0)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.30, 0.20, 0.10, 1.0)
	pressed.border_color = Color(1.0, 0.45, 0.25, 1.0)
	var focus := normal.duplicate() as StyleBoxFlat
	focus.bg_color = Color(0.20, 0.14, 0.34, 1.0)
	focus.border_color = Color(0.40, 1.0, 0.55, 1.0)
	focus.set_border_width_all(4)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	btn.add_theme_color_override("font_hover_color", Color(0.40, 1.0, 1.0))
	btn.add_theme_color_override("font_focus_color", Color(0.55, 1.0, 0.65))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.70, 0.40))
	btn.add_theme_font_size_override("font_size", 22)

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
	var lines: Array[String] = []
	lines.append("[b]Jugador 1[/b]")
	lines.append(_action_line("Mover", [&"p1_left", &"p1_right", &"p1_up", &"p1_down"]))
	lines.append(_action_line("Ataques", [&"p1_light", &"p1_medium", &"p1_heavy"]))
	lines.append(_action_line("Bloqueo", [&"p1_block"]))
	lines.append("")
	lines.append("[b]Jugador 2[/b]")
	lines.append(_action_line("Mover", [&"p2_left", &"p2_right", &"p2_up", &"p2_down"]))
	lines.append(_action_line("Ataques", [&"p2_light", &"p2_medium", &"p2_heavy"]))
	lines.append(_action_line("Bloqueo", [&"p2_block"]))
	lines.append("")
	lines.append("[b]Debug[/b]")
	lines.append(_action_line("Cajas/labels", [&"debug_toggle"]))
	lines.append(_action_line("Pausa", [&"debug_pause"]))
	lines.append(_action_line("Paso frame", [&"debug_step"]))
	lines.append(_action_line("Camara lenta", [&"debug_slow"]))
	return "\n".join(lines)

func _action_line(label: String, actions: Array[StringName]) -> String:
	var parts: Array[String] = []
	for action: StringName in actions:
		var events: Array[String] = []
		if not InputMap.has_action(action):
			continue
		for ev: InputEvent in InputMap.action_get_events(action):
			var text: String = ev.as_text().replace("(Physical)", "").strip_edges()
			if text != "" and not events.has(text):
				events.append(text)
		if events.is_empty():
			parts.append("%s: -" % String(action))
		else:
			parts.append("%s: %s" % [String(action).replace("p1_", "P1 ").replace("p2_", "P2 ").replace("debug_", ""), ", ".join(events)])
	return "[b]%s[/b]\n  %s" % [label, "\n  ".join(parts)]
