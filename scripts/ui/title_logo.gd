@tool
class_name TitleLogo
extends Control

## Arcade logo: slanted heavy letters with a gold gradient, black outline,
## a stepped red 3D extrusion and twinkling sparkles. Drawn procedurally so it
## scales cleanly and needs no image asset.

const GRADIENT_SHADER: String = """
shader_type canvas_item;
uniform vec4 top_color : source_color = vec4(1.0, 0.95, 0.45, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.72, 0.10, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.95, 0.38, 0.05, 1.0);
uniform float text_top = 0.0;
uniform float text_height = 100.0;
varying vec2 local_pos;
void vertex() {
	local_pos = VERTEX;
}
void fragment() {
	// Only the pure-white fill pass gets the gradient; outline, extrusion and
	// sparkles keep their own colours.
	if (COLOR.r > 0.99 && COLOR.g > 0.99 && COLOR.b > 0.99) {
		float t = clamp((local_pos.y - text_top) / text_height, 0.0, 1.0);
		vec3 c = t < 0.5 ? mix(top_color.rgb, mid_color.rgb, t * 2.0)
				: mix(mid_color.rgb, bottom_color.rgb, (t - 0.5) * 2.0);
		// Thin glossy band across the upper third of the letters.
		c += vec3(0.18) * smoothstep(0.30, 0.34, t) * (1.0 - smoothstep(0.38, 0.42, t));
		COLOR.rgb = c;
	}
}
"""

@export var text: String = "FIGHTBREAKER":
	set(value):
		text = value
		queue_redraw()
@export var font_size: int = 112:
	set(value):
		font_size = value
		queue_redraw()
@export var extrude_depth: int = 12
@export var slant: float = -0.14

var _font: Font
var _time: float = 0.0

func _ready() -> void:
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray(["Impact", "Arial Black", "Haettenschweiler", "Arial"])
	system_font.font_weight = 900
	_font = system_font
	var shader := Shader.new()
	shader.code = GRADIENT_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	material = mat
	set_process(not Engine.is_editor_hint())

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	if _font == null:
		return
	var text_size: Vector2 = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var ascent: float = _font.get_ascent(font_size)
	var origin := Vector2((size.x - text_size.x) * 0.5, (size.y - text_size.y) * 0.5 + ascent - extrude_depth * 0.5)
	var mat := material as ShaderMaterial
	if mat != null:
		# Cap height is roughly 72 % of the ascent for heavy display fonts.
		mat.set_shader_parameter("text_top", origin.y - ascent * 0.74)
		mat.set_shader_parameter("text_height", ascent * 0.74)

	# Slant around the baseline centre.
	var pivot := Vector2(size.x * 0.5, origin.y)
	draw_set_transform_matrix(
		Transform2D(Vector2(1, 0), Vector2(slant, 1), pivot) * Transform2D(0.0, -pivot)
	)

	# Stepped extrusion: dark maroon outline, red-orange body.
	for i: int in range(extrude_depth, 0, -1):
		var offset := origin + Vector2(i * 0.35, i)
		draw_string_outline(_font, offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 10, Color(0.16, 0.02, 0.06))
	for i: int in range(extrude_depth, 0, -1):
		var offset := origin + Vector2(i * 0.35, i)
		var shade: float = float(i) / float(extrude_depth)
		draw_string(_font, offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
			Color(0.78, 0.20, 0.06).lerp(Color(0.45, 0.06, 0.06), shade))
	# Face.
	draw_string_outline(_font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0.18, 0.04, 0.02))
	draw_string(_font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)

	draw_set_transform_matrix(Transform2D.IDENTITY)
	# Sparkles on the first and last letters.
	var left := Vector2(origin.x + 6.0, origin.y - 4.0)
	var right := Vector2(origin.x + text_size.x - 4.0, origin.y - ascent * 0.72)
	_draw_sparkle(left, 16.0 + 4.0 * sin(_time * 3.1))
	_draw_sparkle(right, 22.0 + 6.0 * sin(_time * 2.3 + 1.7))

func _draw_sparkle(center: Vector2, radius: float) -> void:
	var glow := Color(1.0, 0.95, 0.75, 0.35)
	draw_circle(center, radius * 0.35, glow)
	var points := PackedVector2Array()
	for i: int in range(8):
		var angle: float = PI * 0.25 * i
		var r: float = radius if i % 2 == 0 else radius * 0.16
		points.append(center + Vector2(cos(angle), sin(angle)) * r)
	draw_colored_polygon(points, Color(1.0, 0.99, 0.92))
