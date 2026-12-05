class_name DustPuff
extends Node2D

## Cosmetic dust for steps, jumps, landings and knockback slides. The Arena
## chooses the kind; the simulation is never aware of it.

var kind: StringName = &"land"
var direction: int = 1
var lifetime: float = 0.38
var age: float = 0.0
var _puffs: Array[Dictionary] = []

func setup(dust_kind: StringName, world_position: Vector2, facing: int = 1) -> void:
	kind = dust_kind
	position = world_position
	direction = -1 if facing < 0 else 1
	z_index = -1
	_puffs.clear()
	match kind:
		&"jump":
			lifetime = 0.30
			_add_puff(Vector2(-6, -2), 10.0, 0.9)
			_add_puff(Vector2(7, -1), 8.0, 0.75)
		&"land":
			lifetime = 0.42
			_add_puff(Vector2(-13, -2), 15.0, 1.0)
			_add_puff(Vector2(0, -3), 13.0, 0.9)
			_add_puff(Vector2(14, -2), 15.0, 1.0)
		&"slide":
			lifetime = 0.32
			_add_puff(Vector2(-8, -3), 9.0, 0.8)
			_add_puff(Vector2(4, -2), 7.0, 0.7)
		_:
			lifetime = 0.28
			_add_puff(Vector2(0, -2), 7.0, 0.7)
			_add_puff(Vector2(-8, -1), 5.0, 0.55)
	queue_redraw()

func _add_puff(offset: Vector2, size: float, strength: float) -> void:
	_puffs.append({
		"offset": offset,
		"size": size,
		"strength": strength,
		"drift": Vector2(float(direction) * 7.0 * strength, -6.0 * strength),
	})

func _process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var t: float = clampf(age / lifetime, 0.0, 1.0)
	var fade: float = 1.0 - t
	for puff: Dictionary in _puffs:
		var offset: Vector2 = puff["offset"] as Vector2
		var drift: Vector2 = puff["drift"] as Vector2
		var strength: float = float(puff["strength"])
		var center: Vector2 = offset + drift * t
		var psize: float = float(puff["size"]) * (0.55 + 1.15 * t)
		var px: int = 4
		var grid_size: float = ceilf(psize * 2.0 / float(px)) * float(px)
		var top_left := Vector2(center.x - grid_size * 0.5, center.y - grid_size * 0.25)
		# Pixel dust cloud - chunky squares
		var c1 := Color(0.85, 0.82, 0.72, 0.45 * fade * strength)
		var c2 := Color(0.95, 0.92, 0.82, 0.35 * fade * strength)
		var blocks: int = maxi(2, int(grid_size / float(px)))
		for by: int in range(maxi(1, blocks / 2)):
			for bx: int in range(blocks):
				var dx: float = float(bx) - float(blocks) * 0.5
				var dy: float = float(by) - float(blocks) * 0.25
				if dx * dx + dy * dy * 4.0 > float(blocks * blocks) * 0.3:
					continue
				var c: Color = c1 if (bx + by) % 2 == 0 else c2
				var r := Rect2(top_left.x + float(bx) * float(px), top_left.y + float(by) * float(px), float(px), float(px))
				draw_rect(r, c, true)
