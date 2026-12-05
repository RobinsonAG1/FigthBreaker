class_name DebugWorld
extends Node2D

## World-space debug boxes (pushbox, hurtboxes, hitbox) and animation labels.
## Toggled with F1.

var _provider: Callable = Callable()
var _label_provider: Callable = Callable()
var _active: bool = false

func bind_provider(provider: Callable) -> void:
	_provider = provider

func bind_label_provider(provider: Callable) -> void:
	_label_provider = provider

func set_enabled(value: bool) -> void:
	_active = value
	visible = value
	queue_redraw()

func _process(_delta: float) -> void:
	if _active:
		queue_redraw()

func _draw() -> void:
	if not _active or not _provider.is_valid():
		return
	var boxes: Array = _provider.call()
	for entry: Variant in boxes:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var box: Dictionary = entry
		var rect: Rect2 = box.get("rect", Rect2())
		var color: Color = box.get("color", Color.WHITE)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		draw_rect(rect, Color(color.r, color.g, color.b, 0.12), true)
		draw_rect(rect, color, false, 2.0)

	if _label_provider.is_valid():
		_draw_labels()

func _draw_labels() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var labels: Array = _label_provider.call()
	for entry: Variant in labels:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var label: Dictionary = entry
		var text: String = str(label.get("text", ""))
		if text == "":
			continue
		var pos: Vector2 = label.get("position", Vector2.ZERO)
		var color: Color = label.get("color", Color.WHITE)
		var size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		var panel: Rect2 = Rect2(pos + Vector2(-4.0, -12.0), size + Vector2(8.0, 6.0))
		draw_rect(panel, Color(0.02, 0.03, 0.06, 0.72), true)
		draw_rect(panel, Color(color.r, color.g, color.b, 0.45), false, 1.0)
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
