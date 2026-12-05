class_name MenuFighter
extends Control

## A fighter standing on the main menu: plays the idle timeline of its sprite
## sheet (FighterVisualConfig.frame_map) on top of an oval floor shadow, with
## the character name in front. The control's bottom-centre is the floor spot.

const FEET_PAD: int = 6  # px under the feet inside every sheet cell (importers)
const TICKS_PER_SECOND: float = 60.0

@export_file("*.tres") var visual_config_path: String = ""
@export var display_name: String = ""
@export var name_color: Color = Color.WHITE
@export var face_left: bool = false
@export var sprite_scale: float = 2.0
@export var tick_offset: int = 0

var _config: FighterVisualConfig
var _cell: Vector2 = Vector2.ZERO
var _timeline: PackedInt32Array = PackedInt32Array()
var _time: float = 0.0
var _font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not visual_config_path.is_empty():
		_config = load(visual_config_path) as FighterVisualConfig
	if _config != null and _config.sprite_sheet != null:
		var sheet_size: Vector2 = _config.sprite_sheet.get_size()
		_cell = Vector2(sheet_size.x / maxi(1, _config.hframes), sheet_size.y / maxi(1, _config.vframes))
		var idle: Variant = _config.frame_map.get("idle", null)
		if idle != null:
			_timeline = idle
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray(["Impact", "Arial Black", "Arial"])
	system_font.font_weight = 800
	_font = system_font

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var floor_point := Vector2(size.x * 0.5, size.y - 40.0)
	# Oval shadow / platform.
	_draw_ellipse(floor_point + Vector2(0, 6), Vector2(150, 26), Color(0.02, 0.0, 0.05, 0.55))
	_draw_ellipse(floor_point + Vector2(0, 4), Vector2(118, 18), Color(0.0, 0.0, 0.0, 0.35))

	if _config != null and not _timeline.is_empty() and _cell != Vector2.ZERO:
		var tick: int = int(_time * TICKS_PER_SECOND) + tick_offset
		var frame: int = _timeline[posmod(tick, _timeline.size())]
		var column: int = frame % maxi(1, _config.hframes)
		var row: int = frame / maxi(1, _config.hframes)
		var region := Rect2(Vector2(column, row) * _cell, _cell)
		var draw_size: Vector2 = _cell * sprite_scale
		var top_left := floor_point - Vector2(draw_size.x * 0.5, draw_size.y - FEET_PAD * sprite_scale)
		if face_left:
			draw_set_transform(Vector2(floor_point.x * 2.0, 0), 0.0, Vector2(-1, 1))
		draw_texture_rect_region(_config.sprite_sheet, Rect2(top_left, draw_size), region)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _font != null and not display_name.is_empty():
		var font_size: int = 30
		var text_size: Vector2 = _font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var pos := Vector2(floor_point.x - text_size.x * 0.5, floor_point.y + 36.0)
		draw_string_outline(_font, pos, display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0.05, 0.02, 0.08))
		draw_string(_font, pos, display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, name_color)

func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in range(40):
		var angle: float = TAU * float(i) / 40.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)
