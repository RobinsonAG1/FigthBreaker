class_name Hud
extends Control

## HUD drawn with primitives. Reads a snapshot provided by Arena every frame;
## never mutates the simulation.

var _provider: Callable = Callable()
var _font: Font = null

func bind_provider(provider: Callable) -> void:
	_provider = provider
	queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	if not _provider.is_valid():
		return
	var data: Dictionary = _provider.call()
	if data.is_empty():
		return
	var viewport_size: Vector2 = size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		viewport_size = get_viewport_rect().size
	var width: float = viewport_size.x
	var height: float = viewport_size.y

	var bar_width: float = width * 0.36
	var bar_height: float = 28.0
	var margin: float = 40.0
	var top: float = 28.0

	var p1_health: int = int(data.get("p1_health", 0))
	var p2_health: int = int(data.get("p2_health", 0))
	var max_health: int = maxi(1, int(data.get("max_health", 1)))
	var p1_ratio: float = clampf(float(p1_health) / float(max_health), 0.0, 1.0)
	var p2_ratio: float = clampf(float(p2_health) / float(max_health), 0.0, 1.0)

	_draw_health_bar(Rect2(margin, top, bar_width, bar_height), p1_ratio, false)
	_draw_health_bar(Rect2(width - margin - bar_width, top, bar_width, bar_height), p2_ratio, true)

	var font: Font = _font
	if font != null:
		var name_p1: String = str(data.get("p1_name", "P1"))
		var name_p2: String = str(data.get("p2_name", "P2"))
		var accent_p1: Color = Color(data.get("p1_accent", Color(0.85, 0.14, 0.17)))
		var accent_p2: Color = Color(data.get("p2_accent", Color(0.56, 0.32, 0.86)))
		_draw_pixel_text(font, Vector2(margin, top - 18.0), name_p1, 18, accent_p1)
		var p2_text_width: float = font.get_string_size(name_p2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_draw_pixel_text(font, Vector2(width - margin - p2_text_width, top - 18.0), name_p2, 18, accent_p2)

	# Super meters.
	var meter_width: float = bar_width * 0.55
	var meter_height: float = 12.0
	var meter_y: float = top + bar_height + 8.0
	_draw_meter(Rect2(margin, meter_y, meter_width, meter_height), float(int(data.get("p1_meter", 0))) / 100.0, false)
	_draw_meter(Rect2(width - margin - meter_width, meter_y, meter_width, meter_height), float(int(data.get("p2_meter", 0))) / 100.0, true)

	# Round pips.
	var wins_p1: int = int(data.get("p1_wins", 0))
	var wins_p2: int = int(data.get("p2_wins", 0))
	for i: int in range(2):
		_draw_pip(Vector2(margin + 8.0 + float(i) * 22.0, meter_y + 28.0), i < wins_p1)
		_draw_pip(Vector2(width - margin - 8.0 - float(i) * 22.0, meter_y + 28.0), i < wins_p2)

	# Timer.
	if font != null:
		var seconds: int = int(data.get("timer_seconds", 99))
		var timer_text: String = str(seconds)
		# Pixel timer box
		var timer_box := Rect2(width * 0.5 - 44.0, top - 4.0, 88.0, 56.0)
		draw_rect(timer_box.grow(4), Color(0.0, 0.0, 0.0, 1.0), true)
		draw_rect(timer_box, Color(0.12, 0.10, 0.20, 1.0), true)
		draw_rect(timer_box, Color(1.0, 0.85, 0.30, 1.0), false, 3.0)
		var timer_color := Color(1.0, 0.95, 0.70)
		if seconds <= 10:
			timer_color = Color(1.0, 0.30, 0.25)
		draw_string(font, Vector2(width * 0.5 - 100.0, top + 40.0), timer_text, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 44, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(width * 0.5 - 100.0, top + 38.0), timer_text, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 44, timer_color)
		var round_text: String = "ROUND %d" % int(data.get("round_number", 1))
		draw_string(font, Vector2(width * 0.5 - 120.0, top + 72.0), round_text, HORIZONTAL_ALIGNMENT_CENTER, 240.0, 14, Color(0.85, 0.90, 1.0))

	# Combo counters.
	if font != null:
		var combo_p1: int = int(data.get("p1_combo", 0))
		var combo_p2: int = int(data.get("p2_combo", 0))
		if combo_p1 > 1:
			_draw_pixel_combo(font, Vector2(margin, meter_y + 58.0), combo_p1, false)
		if combo_p2 > 1:
			_draw_pixel_combo(font, Vector2(width - margin - 160.0, meter_y + 58.0), combo_p2, true)

	var banner: String = str(data.get("banner", ""))
	if banner != "" and font != null:
		var bw: float = minf(width * 0.7, 720.0)
		var bh: float = 80.0
		var brect := Rect2(width * 0.5 - bw * 0.5, height * 0.28 - bh * 0.5, bw, bh)
		draw_rect(brect.grow(6), Color(0, 0, 0, 0.85), true)
		draw_rect(brect, Color(0.10, 0.08, 0.18, 0.95), true)
		draw_rect(brect, Color(1.0, 0.85, 0.30, 1.0), false, 4.0)
		draw_string(font, Vector2(0.0, height * 0.30 + 4.0), banner, HORIZONTAL_ALIGNMENT_CENTER, width, 56, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(0.0, height * 0.30), banner, HORIZONTAL_ALIGNMENT_CENTER, width, 56, Color(1.0, 0.95, 0.70))

	if font != null:
		var help: String = "P1: WASD+J/K/L+I  |  P2: ARROWS+KP1/2/3+KP0  |  F1:DEBUG  QCF+HEAVY:SPECIAL"
		draw_rect(Rect2(0, height - 28, width, 28), Color(0.0, 0.0, 0.0, 0.55), true)
		draw_string(font, Vector2(0.0, height - 9.0), help, HORIZONTAL_ALIGNMENT_CENTER, width, 12, Color(0.75, 0.82, 0.95, 0.9))

func _draw_health_bar(rect: Rect2, ratio: float, mirrored: bool) -> void:
	# Pixel-style thick border
	draw_rect(rect.grow(4), Color(0.0, 0.0, 0.0, 1.0), true)
	draw_rect(rect.grow(2), Color(0.25, 0.22, 0.30, 1.0), true)
	draw_rect(rect, Color(0.08, 0.05, 0.10, 1.0), true)
	var fill_color := Color(0.20, 0.90, 0.35)
	if ratio < 0.5:
		fill_color = Color(1.0, 0.78, 0.18)
	if ratio < 0.25:
		fill_color = Color(1.0, 0.25, 0.20)
	var filled_width: float = floorf(rect.size.x * ratio)
	if filled_width < 1.0 and ratio > 0.0:
		filled_width = 1.0
	var fill_rect: Rect2
	if mirrored:
		fill_rect = Rect2(rect.position.x + rect.size.x - filled_width, rect.position.y, filled_width, rect.size.y)
	else:
		fill_rect = Rect2(rect.position.x, rect.position.y, filled_width, rect.size.y)
	if filled_width > 0.0:
		draw_rect(fill_rect, fill_color, true)
		# Pixel highlight strip
		draw_rect(Rect2(fill_rect.position.x, fill_rect.position.y, fill_rect.size.x, 4.0), Color(1, 1, 1, 0.35), true)
	# Inner border
	draw_rect(rect, Color(0.0, 0.0, 0.0, 0.8), false, 2.0)

func _draw_meter(rect: Rect2, ratio: float, mirrored: bool) -> void:
	draw_rect(rect.grow(2), Color(0.0, 0.0, 0.0, 1.0), true)
	draw_rect(rect, Color(0.05, 0.04, 0.12, 1.0), true)
	var clamped: float = clampf(ratio, 0.0, 1.0)
	var filled_width: float = floorf(rect.size.x * clamped)
	var fill_rect: Rect2
	if mirrored:
		fill_rect = Rect2(rect.position.x + rect.size.x - filled_width, rect.position.y, filled_width, rect.size.y)
	else:
		fill_rect = Rect2(rect.position.x, rect.position.y, filled_width, rect.size.y)
	var color := Color(0.20, 0.55, 1.0)
	if clamped >= 0.5:
		color = Color(1.0, 0.82, 0.20)
	if filled_width > 0.0:
		draw_rect(fill_rect, color, true)
	draw_rect(rect, Color(0.60, 0.65, 0.90, 0.9), false, 2.0)

func _draw_pip(center: Vector2, filled: bool) -> void:
	var color := Color(1.0, 0.85, 0.25) if filled else Color(0.20, 0.20, 0.28)
	draw_rect(Rect2(center.x - 6, center.y - 6, 12, 12), Color(0, 0, 0, 1.0), true)
	draw_rect(Rect2(center.x - 4, center.y - 4, 8, 8), color, true)
	if filled:
		draw_rect(Rect2(center.x - 2, center.y - 2, 4, 2), Color(1, 1, 1, 0.6), true)

func _draw_pixel_text(font: Font, pos: Vector2, text: String, size: int, color: Color) -> void:
	draw_string(font, pos + Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.9))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw_pixel_combo(font: Font, pos: Vector2, count: int, right_align: bool) -> void:
	var txt: String = "%d HITS!" % count
	var c := Color(1.0, 0.9, 0.2)
	draw_rect(Rect2(pos.x - 4, pos.y - 22, 170, 32), Color(0, 0, 0, 0.75), true)
	draw_rect(Rect2(pos.x - 4, pos.y - 22, 170, 32), Color(1.0, 0.5, 0.1, 0.9), false, 3.0)
	draw_string(font, pos + Vector2(2, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, 160, 26, Color(0, 0, 0, 0.9))
	draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, 160, 26, c)
