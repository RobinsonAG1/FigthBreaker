class_name DebugOverlay
extends Control

## Screen-space debug text (F1).

var _provider: Callable = Callable()

func bind_provider(provider: Callable) -> void:
	_provider = provider

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	if not _provider.is_valid():
		return
	var text: String = str(_provider.call())
	if text == "":
		return
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var lines: int = text.split("\n").size()
	var panel := Rect2(12.0, 12.0, 640.0, float(lines) * 20.0 + 24.0)
	draw_rect(panel, Color(0.01, 0.02, 0.04, 0.78), true)
	draw_rect(panel, Color(0.35, 0.75, 1.0, 0.35), false, 1.0)
	draw_multiline_string(
		font, Vector2(26.0, 38.0), text,
		HORIZONTAL_ALIGNMENT_LEFT, 610.0, 15, -1,
		Color(0.82, 1.0, 0.86)
	)
