class_name ArcadeButton
extends Button

## Arcade menu button: double frame (gold outer border, thin inner line) and,
## when focused or hovered, a neon green frame with corner brackets and a
## blinking arrow on the left.

const GOLD := Color(0.95, 0.72, 0.22)
const NEON := Color(0.30, 1.0, 0.55)
const INNER_DARK := Color(0.10, 0.09, 0.17, 0.96)

var _time: float = 0.0

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	add_theme_stylebox_override("normal", _box(GOLD, INNER_DARK, 3, Color(0, 0, 0, 0), 0))
	add_theme_stylebox_override("hover", _box(NEON, Color(0.10, 0.16, 0.20, 0.98), 3, Color(0.3, 1.0, 0.55, 0.35), 10))
	add_theme_stylebox_override("focus", _box(NEON, Color(0.10, 0.16, 0.20, 0.98), 4, Color(0.3, 1.0, 0.55, 0.45), 14))
	add_theme_stylebox_override("pressed", _box(Color(1.0, 0.55, 0.25), Color(0.22, 0.12, 0.08, 1.0), 4, Color(1.0, 0.5, 0.2, 0.4), 10))
	# Focus is drawn by the "focus" box over "normal"; keep hover look when focused.
	add_theme_color_override("font_color", Color(1.0, 0.94, 0.82))
	add_theme_color_override("font_hover_color", Color(0.62, 1.0, 0.72))
	add_theme_color_override("font_focus_color", Color(0.62, 1.0, 0.72))
	add_theme_color_override("font_hover_pressed_color", Color(1.0, 0.75, 0.45))
	add_theme_color_override("font_pressed_color", Color(1.0, 0.75, 0.45))
	add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.08))
	add_theme_constant_override("outline_size", 4)
	add_theme_font_size_override("font_size", 24)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(grab_focus)

func _box(border: Color, fill: Color, width: int, glow: Color, glow_size: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(2)
	box.set_content_margin_all(10)
	box.shadow_color = glow
	box.shadow_size = glow_size
	return box

func _process(delta: float) -> void:
	if has_focus():
		_time += delta
		queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var active: bool = has_focus()
	# Inner line of the double frame.
	var inner := rect.grow(-7.0)
	var inner_color := Color(NEON, 0.35) if active else Color(GOLD, 0.30)
	draw_rect(inner, inner_color, false, 1.0)
	if not active:
		return
	# Corner brackets just outside the frame.
	var outer := rect.grow(7.0)
	var arm: float = 12.0
	var w: float = 3.0
	for corner: Vector2 in [outer.position, Vector2(outer.end.x, outer.position.y), outer.end, Vector2(outer.position.x, outer.end.y)]:
		var sx: float = 1.0 if corner.x < rect.get_center().x else -1.0
		var sy: float = 1.0 if corner.y < rect.get_center().y else -1.0
		draw_line(corner, corner + Vector2(arm * sx, 0), NEON, w)
		draw_line(corner, corner + Vector2(0, arm * sy), NEON, w)
	# Blinking arrow on the left.
	var pulse: float = 0.6 + 0.4 * sin(_time * 6.0)
	var tip := Vector2(-14.0 - 3.0 * pulse, size.y * 0.5)
	var arrow := PackedVector2Array([tip, tip + Vector2(-16, -11), tip + Vector2(-16, 11)])
	draw_colored_polygon(arrow, Color(NEON, 0.55 + 0.45 * pulse))
