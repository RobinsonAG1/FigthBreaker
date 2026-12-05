extends Control

## Results screen shown after match ends.
## process_mode = ALWAYS so UI works even if tree paused (we don't pause, but safe).

signal revancha_requested
signal menu_requested

@onready var winner_label: Label = $Panel/Margin/VBoxContainer/WinnerLabel
@onready var p1_rounds_label: Label = $Panel/Margin/VBoxContainer/P1RoundsLabel
@onready var p2_rounds_label: Label = $Panel/Margin/VBoxContainer/P2RoundsLabel
@onready var p1_health_label: Label = $Panel/Margin/VBoxContainer/P1HealthLabel
@onready var p2_health_label: Label = $Panel/Margin/VBoxContainer/P2HealthLabel
@onready var revancha_button: Button = %RevanchaButton
@onready var menu_button: Button = %MenuButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	revancha_button.pressed.connect(_on_revancha_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	_style_pixel_button(revancha_button)
	_style_pixel_button(menu_button)
	var panel: PanelContainer = get_node_or_null("Panel") as PanelContainer
	if panel != null:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.06, 0.16, 0.96)
		sb.border_color = Color(1.0, 0.85, 0.30, 1.0)
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(0)
		panel.add_theme_stylebox_override("panel", sb)
	winner_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
	for lbl: Label in [p1_rounds_label, p2_rounds_label, p1_health_label, p2_health_label]:
		lbl.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))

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
	var focus := normal.duplicate() as StyleBoxFlat
	focus.bg_color = Color(0.20, 0.14, 0.34, 1.0)
	focus.border_color = Color(0.40, 1.0, 0.55, 1.0)
	focus.set_border_width_all(4)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.30, 0.20, 0.10, 1.0)
	pressed.border_color = Color(1.0, 0.45, 0.25, 1.0)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	btn.add_theme_color_override("font_hover_color", Color(0.40, 1.0, 1.0))
	btn.add_theme_color_override("font_focus_color", Color(0.55, 1.0, 0.65))
	btn.add_theme_font_size_override("font_size", 20)

func set_results(winner_index: int, wins_p1: int, wins_p2: int, health_p1: int, health_p2: int) -> void:
	var winner_name: String = "DRAW"
	if winner_index == 0:
		winner_name = "PLAYER 1 WINS"
	elif winner_index == 1:
		winner_name = "PLAYER 2 WINS"
	winner_label.text = winner_name
	p1_rounds_label.text = "P1 Rondas: %d" % wins_p1
	p2_rounds_label.text = "P2 Rondas: %d" % wins_p2
	p1_health_label.text = "P1 Vida: %d/%d" % [maxi(0, health_p1), GameConstants.MAX_HEALTH]
	p2_health_label.text = "P2 Vida: %d/%d" % [maxi(0, health_p2), GameConstants.MAX_HEALTH]
	visible = true
	revancha_button.grab_focus()

func _on_revancha_pressed() -> void:
	revancha_requested.emit()

func _on_menu_pressed() -> void:
	menu_requested.emit()
