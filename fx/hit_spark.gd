class_name HitSpark
extends Node2D

## Purely cosmetic impact effect. Spawned by Arena on contact only; it never
## feeds back into combat. Ray angles are fixed rather than random so repeated
## hits look consistent and reproducible.

var kind: StringName = &"hit"
var direction: int = 1
var lifetime: float = 0.24
var age: float = 0.0
var core_color: Color = Color(1.0, 0.95, 0.72)
var edge_color: Color = Color(1.0, 0.55, 0.15)
var ray_count: int = 8
var max_radius: float = 26.0

func setup(impact_kind: StringName, world_position: Vector2, facing: int, heavy: bool = false) -> void:
	kind = impact_kind
	position = world_position
	direction = -1 if facing < 0 else 1
	z_index = 20
	match kind:
		&"block":
			core_color = Color(0.78, 0.94, 1.0)
			edge_color = Color(0.30, 0.68, 1.0)
			ray_count = 6
			max_radius = 20.0
			lifetime = 0.18
		&"heavy":
			core_color = Color(1.0, 1.0, 0.86)
			edge_color = Color(1.0, 0.36, 0.10)
			ray_count = 12
			max_radius = 34.0
			lifetime = 0.30
		_:
			core_color = Color(1.0, 0.96, 0.74)
			edge_color = Color(1.0, 0.62, 0.16)
			ray_count = 8
			max_radius = 24.0
			lifetime = 0.22
	if heavy:
		max_radius += 8.0
		lifetime = maxf(lifetime, 0.28)
	queue_redraw()

func _process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var t: float = clampf(age / lifetime, 0.0, 1.0)
	var fade: float = 1.0 - t
	var radius: float = max_radius * (0.35 + 0.65 * t)
	var px: int = 4  # pixel block size

	# Pixel core flash
	var core_size: float = maxf(4.0, 12.0 * (1.0 - t))
	_draw_px_rect(Vector2(-core_size, -core_size), Vector2(core_size * 2.0, core_size * 2.0), Color(core_color.r, core_color.g, core_color.b, 0.95 * fade), px)
	# Pixel ring approximation
	var ring_r: int = int(radius)
	for i: int in range(16):
		var angle: float = TAU * float(i) / 16.0
		var p := Vector2(cos(angle), sin(angle)) * float(ring_r)
		var sz: float = 4.0 * fade + 2.0
		_draw_px_rect(p - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz), Color(edge_color.r, edge_color.g, edge_color.b, 0.85 * fade), px)
	# Radial pixel rays
	for i: int in range(ray_count):
		var angle: float = TAU * float(i) / float(ray_count) + 0.20
		var dir: Vector2 = Vector2(cos(angle), sin(angle))
		var stretch: float = 1.0 + maxf(0.0, dir.x * float(direction)) * 0.85
		var inner: float = radius * 0.32
		var outer: float = radius * (0.75 + 0.45 * stretch) * (0.6 + 0.4 * (1.0 - t))
		var steps: int = maxi(2, int((outer - inner) / 4.0))
		for s: int in range(steps + 1):
			var st: float = float(s) / float(steps)
			var pos: Vector2 = dir * lerpf(inner, outer, st)
			var sz: float = maxf(2.0, 4.0 * fade * (1.0 - st * 0.5))
			_draw_px_rect(pos - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz), Color(core_color.r, core_color.g, core_color.b, 0.9 * fade * (1.0 - st * 0.3)), px)

func _draw_px_rect(pos: Vector2, size: Vector2, color: Color, grid: int) -> void:
	if color.a <= 0.01:
		return
	var sx: float = floorf(pos.x / float(grid)) * float(grid)
	var sy: float = floorf(pos.y / float(grid)) * float(grid)
	var sw: float = maxf(float(grid), ceilf(size.x / float(grid)) * float(grid))
	var sh: float = maxf(float(grid), ceilf(size.y / float(grid)) * float(grid))
	draw_rect(Rect2(sx, sy, sw, sh), color, true)
