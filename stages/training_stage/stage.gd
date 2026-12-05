class_name Stage
extends Node2D

## Night temple dojo backdrop, drawn with primitives (no external art required).
## Palette and composition follow the reference board: deep indigo sky, a large
## moon, pink cherry trees, a pagoda with warm windows and a wooden deck.
## World units are pixels here; the simulation uses 1/100 px units, but this
## node is purely visual and never read by the fighters.

const SKY_TOP: Color = Color(0.10, 0.09, 0.24)
const SKY_BOTTOM: Color = Color(0.27, 0.18, 0.42)
const MOON: Color = Color(0.93, 0.90, 0.99)
const MOON_SHADOW: Color = Color(0.76, 0.72, 0.90)
const SAKURA: Color = Color(0.93, 0.62, 0.78)
const SAKURA_DARK: Color = Color(0.70, 0.38, 0.60)
const WOOD: Color = Color(0.36, 0.24, 0.22)
const WOOD_DARK: Color = Color(0.22, 0.14, 0.16)
const WOOD_LIGHT: Color = Color(0.48, 0.33, 0.27)
const LANTERN: Color = Color(1.00, 0.74, 0.36)

func _ready() -> void:
	z_index = -10
	queue_redraw()

func _draw() -> void:
	_draw_sky()
	_draw_moon()
	_draw_distant_hills()
	_draw_pagoda(Vector2(360.0, -180.0), 1.0)
	_draw_sakura_tree(Vector2(-560.0, -40.0), 1.0)
	_draw_sakura_tree(Vector2(-820.0, -10.0), 0.72)
	_draw_dojo_rail()
	_draw_floor()
	_draw_lantern(Vector2(-300.0, -150.0))
	_draw_lantern(Vector2(160.0, -150.0))

func _draw_sky() -> void:
	var bands: Array[Color] = [
		Color(0.08, 0.07, 0.20),
		Color(0.12, 0.10, 0.28),
		Color(0.17, 0.13, 0.34),
		Color(0.23, 0.16, 0.40),
		SKY_BOTTOM,
	]
	var band_h: float = 180.0
	for i: int in range(bands.size()):
		var y: float = -1000.0 + float(i) * band_h
		draw_rect(Rect2(-1600.0, y, 3200.0, band_h), bands[i], true)
	# Pixel stars.
	var stars: Array[Vector2] = [
		Vector2(-980, -860), Vector2(-720, -900), Vector2(-430, -820),
		Vector2(-140, -940), Vector2(120, -800), Vector2(760, -880),
		Vector2(980, -830), Vector2(-620, -740), Vector2(520, -760),
	]
	for star: Vector2 in stars:
		draw_rect(Rect2(star, Vector2(4, 4)), Color(1.0, 0.97, 0.90, 0.9), true)
		draw_rect(Rect2(star + Vector2(-4, 0), Vector2(12, 4)), Color(1.0, 0.97, 0.90, 0.22), true)
		draw_rect(Rect2(star + Vector2(0, -4), Vector2(4, 12)), Color(1.0, 0.97, 0.90, 0.22), true)

func _draw_moon() -> void:
	var center := Vector2(-160.0, -430.0)
	# Soft halo rings.
	for radius: int in [104, 88, 76]:
		_draw_pixel_circle(center, radius, Color(0.72, 0.66, 0.92, 0.10), Color(0.72, 0.66, 0.92, 0.10))
	_draw_pixel_circle(center, 64, MOON, MOON_SHADOW)
	# Craters.
	draw_rect(Rect2(center.x - 26.0, center.y - 28.0, 16, 10), Color(0.84, 0.80, 0.95), true)
	draw_rect(Rect2(center.x + 10.0, center.y - 4.0, 12, 12), Color(0.84, 0.80, 0.95), true)
	draw_rect(Rect2(center.x - 12.0, center.y + 18.0, 8, 8), Color(0.82, 0.78, 0.93), true)

func _draw_distant_hills() -> void:
	for i: int in range(3):
		var color: Color = Color(0.17 + float(i) * 0.04, 0.13 + float(i) * 0.03, 0.30 + float(i) * 0.04)
		var base_y: float = -320.0 + float(i) * 60.0
		for x: int in range(-1600, 1601, 40):
			var h: float = 60.0 + 34.0 * sin(float(x) * 0.006 + float(i) * 2.1)
			draw_rect(Rect2(float(x), base_y - h, 42.0, h + 80.0), color, true)

func _draw_pagoda(origin: Vector2, scale: float) -> void:
	# Three tiered roofs, warm glowing windows and dark timber framing.
	var tiers: Array[Dictionary] = [
		{"y": -300.0, "w": 420.0, "h": 96.0},
		{"y": -170.0, "w": 320.0, "h": 84.0},
		{"y": -50.0, "w": 240.0, "h": 76.0},
	]
	for tier: Dictionary in tiers:
		var w: float = float(tier["w"]) * scale
		var h: float = float(tier["h"]) * scale
		var y: float = origin.y + float(tier["y"]) * scale
		# Body.
		draw_rect(Rect2(origin.x - w * 0.40, y, w * 0.80, h), Color(0.16, 0.11, 0.20), true)
		# Windows.
		var cols: int = int(w / 70.0)
		for col: int in range(cols):
			var wx: float = origin.x - w * 0.36 + float(col) * 68.0 * scale
			var wy: float = y + 18.0
			draw_rect(Rect2(wx, wy, 22.0 * scale, 26.0 * scale), Color(0.10, 0.07, 0.14), true)
			if (col + int(y)) % 3 != 0:
				draw_rect(Rect2(wx + 2.0, wy + 2.0, 18.0 * scale, 22.0 * scale), LANTERN, true)
				draw_rect(Rect2(wx + 3.0, wy + 3.0, 16.0 * scale, 4.0 * scale), Color(1.0, 0.90, 0.60), true)
		# Curved roof: dark body, bright ridge and upturned eaves.
		draw_rect(Rect2(origin.x - w * 0.56, y - 18.0 * scale, w * 1.12, 18.0 * scale), Color(0.10, 0.08, 0.16), true)
		draw_rect(Rect2(origin.x - w * 0.60, y - 22.0 * scale, w * 1.20, 6.0 * scale), Color(0.29, 0.22, 0.38), true)
		draw_rect(Rect2(origin.x - w * 0.60, y - 22.0 * scale, 18.0 * scale, 14.0 * scale), Color(0.29, 0.22, 0.38), true)
		draw_rect(Rect2(origin.x + w * 0.60 - 18.0 * scale, y - 22.0 * scale, 18.0 * scale, 14.0 * scale), Color(0.29, 0.22, 0.38), true)
	# Central pillar and steps.
	draw_rect(Rect2(origin.x - 12.0, origin.y - 50.0, 24.0, 50.0), Color(0.12, 0.08, 0.14), true)
	draw_rect(Rect2(origin.x - 120.0, origin.y - 8.0, 240.0, 10.0), Color(0.26, 0.19, 0.22), true)

func _draw_sakura_tree(origin: Vector2, scale: float) -> void:
	# Trunk and branches.
	var trunk: Color = Color(0.24, 0.15, 0.20)
	draw_rect(Rect2(origin.x - 12.0 * scale, origin.y - 190.0 * scale, 24.0 * scale, 190.0 * scale), trunk, true)
	_line_draw(origin.x, origin.y - 150.0 * scale, origin.x - 110.0 * scale, origin.y - 250.0 * scale, trunk, int(10.0 * scale))
	_line_draw(origin.x, origin.y - 170.0 * scale, origin.x + 120.0 * scale, origin.y - 270.0 * scale, trunk, int(10.0 * scale))
	_line_draw(origin.x, origin.y - 205.0 * scale, origin.x + 30.0 * scale, origin.y - 320.0 * scale, trunk, int(8.0 * scale))
	# Chunky blossom clusters.
	var clusters: Array[Vector2] = [
		Vector2(-150, -250), Vector2(-90, -300), Vector2(-20, -340),
		Vector2(60, -320), Vector2(130, -270), Vector2(10, -250),
		Vector2(-100, -210), Vector2(90, -210),
	]
	for i: int in range(clusters.size()):
		var c: Vector2 = clusters[i] * scale + origin
		var radius: int = int(38.0 * scale)
		_draw_pixel_circle(c, radius, SAKURA, SAKURA_DARK)
		if i % 2 == 0:
			_draw_pixel_circle(c + Vector2(8.0, -6.0) * scale, int(16.0 * scale), Color(1.0, 0.80, 0.88), Color(1.0, 0.80, 0.88))
	# Falling petals.
	for i: int in range(14):
		var px: float = origin.x + float((i * 37) % 220 - 110) * scale
		var py: float = origin.y - float((i * 53) % 260) * scale
		draw_rect(Rect2(px, py, 4.0, 4.0), SAKURA if i % 3 != 0 else Color(1.0, 0.85, 0.92), true)

func _draw_dojo_rail() -> void:
	draw_rect(Rect2(-1600.0, -90.0, 3200.0, 14.0), WOOD_DARK, true)
	draw_rect(Rect2(-1600.0, -86.0, 3200.0, 5.0), WOOD_LIGHT, true)
	for x: int in range(-1600, 1600, 64):
		draw_rect(Rect2(float(x), -90.0, 8.0, 90.0), WOOD, true)

func _draw_floor() -> void:
	draw_rect(Rect2(-1600.0, 0.0, 3200.0, 600.0), WOOD_DARK, true)
	draw_rect(Rect2(-1600.0, 0.0, 3200.0, 8.0), WOOD_LIGHT, true)
	# Planks: alternating warm boards with dark seams.
	for ty: int in range(8, 600, 40):
		var offset: float = 0.0 if (ty / 40) % 2 == 0 else 90.0
		for tx: int in range(-1600, 1600, 180):
			var x: float = float(tx) + offset
			draw_rect(Rect2(x + 2.0, float(ty) + 2.0, 176.0, 36.0), WOOD, true)
			draw_rect(Rect2(x + 2.0, float(ty) + 2.0, 176.0, 3.0), WOOD_LIGHT, true)
			draw_rect(Rect2(x + 2.0, float(ty) + 34.0, 176.0, 4.0), WOOD_DARK, true)
	# Subtle warm light pool under the fighters.
	for i: int in range(6):
		var alpha: float = 0.05 - float(i) * 0.006
		draw_rect(Rect2(-560.0 - float(i) * 40.0, float(i) * 12.0, 1120.0 + float(i) * 80.0, 300.0), Color(1.0, 0.72, 0.40, alpha), true)

func _draw_lantern(pos: Vector2) -> void:
	draw_rect(Rect2(pos.x - 4.0, pos.y - 120.0, 8.0, 120.0), WOOD_DARK, true)
	draw_rect(Rect2(pos.x - 14.0, pos.y, 28.0, 34.0), Color(0.12, 0.08, 0.14), true)
	draw_rect(Rect2(pos.x - 10.0, pos.y + 4.0, 20.0, 26.0), LANTERN, true)
	draw_rect(Rect2(pos.x - 10.0, pos.y + 4.0, 20.0, 5.0), Color(1.0, 0.92, 0.66), true)
	draw_rect(Rect2(pos.x - 16.0, pos.y - 4.0, 32.0, 6.0), WOOD_DARK, true)
	draw_rect(Rect2(pos.x - 16.0, pos.y + 34.0, 32.0, 6.0), WOOD_DARK, true)

func _draw_pixel_circle(center: Vector2, radius: int, color: Color, shadow: Color) -> void:
	var r2: int = radius * radius
	for y: int in range(-radius, radius + 1, 4):
		for x: int in range(-radius, radius + 1, 4):
			var dx: int = x + 2
			var dy: int = y + 2
			if dx * dx + dy * dy <= r2:
				var c: Color = shadow if dx > radius / 3 else color
				draw_rect(Rect2(center.x + float(x), center.y + float(y), 4, 4), c, true)

func _line_draw(x0: float, y0: float, x1: float, y1: float, color: Color, thickness: int) -> void:
	var steps: int = maxi(absi(int(x1 - x0)), absi(int(y1 - y0)))
	if steps == 0:
		draw_rect(Rect2(x0, y0, thickness, thickness), color, true)
		return
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var px: float = lerpf(x0, x1, t)
		var py: float = lerpf(y0, y1, t)
		draw_rect(Rect2(px, py, thickness, thickness), color, true)
