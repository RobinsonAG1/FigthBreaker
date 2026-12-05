class_name FighterRigTextures
extends RefCounted

## Reproducible cutout art generation. Every body part is rasterised into an
## Image and turned into an ImageTexture, so the project needs no external
## assets. The designs follow the reference boards included with the project:
##
##   P1 - RYU (Fighter / martial artist)
##        white gi, black belt, red headband with trailing ribbons, red gloves,
##        spiky black hair and red tabi boots.
##   P2 - KAZE (Ninja)
##        spiky white hair, purple face scarf with a long flowing tail, dark
##        indigo shinobi suit, purple forearm wraps and dark tabi boots.
##
## The `primary` colour is kept only for trails/effects: the costumes are fixed
## per character so the designs stay identical regardless of caller tint.
## Nothing in this file touches the simulation. It is called once per fighter
## during _ready().

static var CACHE: Dictionary = {}

static func build(player_index: int, primary: Color) -> Dictionary:
	var key: String = "%d_%s" % [player_index, primary.to_html()]
	if CACHE.has(key):
		return CACHE[key]

	var style: Dictionary = _make_style(player_index, primary)
	var is_kaze: bool = player_index == 1
	var textures: Dictionary = {}
	var sizes: Dictionary = {}

	textures[&"head"] = _make_head(style)
	sizes[&"head"] = Vector2i(30, 28)

	textures[&"hair"] = _make_hair(style)
	sizes[&"hair"] = Vector2i(36, 22) if is_kaze else Vector2i(34, 18)

	textures[&"accessory"] = _make_accessory(style)
	sizes[&"accessory"] = Vector2i(34, 18) if is_kaze else Vector2i(34, 12)

	textures[&"torso"] = _make_torso(style)
	sizes[&"torso"] = Vector2i(46, 44) if is_kaze else Vector2i(44, 44)

	textures[&"pelvis"] = _make_pelvis(style)
	sizes[&"pelvis"] = Vector2i(36, 22)

	textures[&"upper_arm"] = _make_upper_arm(style)
	sizes[&"upper_arm"] = Vector2i(15, 26)

	textures[&"forearm"] = _make_forearm(style)
	sizes[&"forearm"] = Vector2i(14, 24)

	textures[&"fist"] = _make_fist(style)
	sizes[&"fist"] = Vector2i(16, 16)

	textures[&"thigh"] = _make_thigh(style)
	sizes[&"thigh"] = Vector2i(20, 30)

	textures[&"shin"] = _make_shin(style)
	sizes[&"shin"] = Vector2i(18, 24)

	textures[&"foot"] = _make_foot(style)
	sizes[&"foot"] = Vector2i(28, 11)

	textures[&"shoulder_pad"] = _make_shoulder_pad(style)
	sizes[&"shoulder_pad"] = Vector2i(22, 12)

	textures[&"sash"] = _make_sash(style)
	sizes[&"sash"] = Vector2i(12, 30)

	textures[&"scarf_tail"] = _make_scarf_tail(style)
	sizes[&"scarf_tail"] = Vector2i(38, 44)

	var data: Dictionary = {
		"textures": textures,
		"sizes": sizes,
		"style": style,
	}
	CACHE[key] = data
	return data

# -----------------------------------------------------------------------------
# Palettes. Limited, saturated 90s arcade ramps with hard two-step shading.
# -----------------------------------------------------------------------------
static func _make_style(player_index: int, primary: Color) -> Dictionary:
	var is_kaze: bool = player_index == 1
	var style: Dictionary = {
		"player": player_index,
		"character": "kaze" if is_kaze else "ryu",
		"primary": primary,
		"outline": Color(0.04, 0.03, 0.07),
		"eye_white": Color(1.00, 0.99, 0.94),
		"mouth": Color(0.46, 0.18, 0.17),
		"metal": Color(0.62, 0.64, 0.74),
		"metal_dark": Color(0.30, 0.30, 0.40),
	}
	if not is_kaze:
		# --- RYU: off-white gi, black belt, crimson accents ---
		style["primary"] = Color(0.95, 0.94, 0.88)
		style["primary_dark"] = Color(0.76, 0.74, 0.67)
		style["primary_light"] = Color(1.00, 1.00, 0.97)
		style["pants"] = Color(0.93, 0.91, 0.85)
		style["pants_dark"] = Color(0.72, 0.70, 0.64)
		style["belt"] = Color(0.13, 0.12, 0.16)
		style["accent"] = Color(0.85, 0.14, 0.17)
		style["accent_dark"] = Color(0.55, 0.06, 0.09)
		style["skin"] = Color(0.95, 0.72, 0.53)
		style["skin_shadow"] = Color(0.78, 0.52, 0.36)
		style["skin_light"] = Color(1.00, 0.86, 0.70)
		style["hair"] = Color(0.11, 0.10, 0.13)
		style["hair_light"] = Color(0.27, 0.25, 0.31)
		style["glove"] = Color(0.82, 0.13, 0.16)
		style["glove_light"] = Color(0.97, 0.31, 0.30)
		style["wrap"] = Color(0.96, 0.95, 0.89)
		style["boot"] = Color(0.76, 0.12, 0.15)
		style["eye"] = Color(0.07, 0.06, 0.09)
	else:
		# --- KAZE: white hair, violet scarf, indigo shinobi suit ---
		style["primary"] = Color(0.17, 0.16, 0.28)
		style["primary_dark"] = Color(0.09, 0.09, 0.17)
		style["primary_light"] = Color(0.28, 0.26, 0.42)
		style["pants"] = Color(0.13, 0.12, 0.22)
		style["pants_dark"] = Color(0.07, 0.07, 0.14)
		style["belt"] = Color(0.40, 0.22, 0.64)
		style["accent"] = Color(0.56, 0.32, 0.86)
		style["accent_dark"] = Color(0.32, 0.16, 0.55)
		style["skin"] = Color(0.93, 0.70, 0.53)
		style["skin_shadow"] = Color(0.74, 0.48, 0.36)
		style["skin_light"] = Color(1.00, 0.85, 0.70)
		style["hair"] = Color(0.95, 0.95, 1.00)
		style["hair_light"] = Color(0.76, 0.79, 0.94)
		style["glove"] = Color(0.26, 0.21, 0.41)
		style["glove_light"] = Color(0.48, 0.37, 0.68)
		style["wrap"] = Color(0.53, 0.31, 0.81)
		style["boot"] = Color(0.10, 0.10, 0.17)
		style["eye"] = Color(0.38, 0.18, 0.62)
	return style

# -----------------------------------------------------------------------------
# Head, hair and signature accessories.
# -----------------------------------------------------------------------------
static func _make_head(style: Dictionary) -> ImageTexture:
	var img: Image = _img(30, 28)
	# Face outline and jaw.
	_ellipse(img, 15.0, 13.0, 13.0, 12.0, style["outline"])
	_ellipse(img, 15.0, 13.0, 11.4, 10.6, style["skin"])
	_rect(img, 8, 18, 13, 8, style["outline"])
	_rect(img, 9, 18, 12, 7, style["skin"])
	_rect(img, 11, 24, 8, 1, style["skin_shadow"])
	# Ear.
	_ellipse(img, 26.5, 15.0, 3.2, 4.2, style["outline"])
	_ellipse(img, 26.2, 15.0, 2.1, 3.1, style["skin_shadow"])
	_rect(img, 26, 14, 1, 2, style["outline"])
	# Cheek plane.
	_rect(img, 22, 17, 3, 4, style["skin_shadow"])
	_rect(img, 11, 19, 3, 2, style["skin_light"])
	# Eye + pupil.
	_rect(img, 17, 10, 8, 5, style["outline"])
	_rect(img, 18, 10, 7, 4, style["eye_white"])
	_rect(img, 21, 11, 3, 3, style["eye"])
	_rect(img, 21, 11, 1, 1, style["eye_white"])
	# Angry brow.
	_line(img, 16, 8, 25, 9, style["hair"], 2)
	_line(img, 16, 8, 19, 8, style["hair"], 1)
	# Nose and mouth.
	_rect(img, 26, 14, 2, 4, style["skin_shadow"])
	_rect(img, 25, 18, 2, 1, style["skin_shadow"])
	_line(img, 18, 21, 23, 21, style["mouth"], 1)
	_rect(img, 22, 21, 2, 1, style["mouth"])
	return _tex(img)

static func _make_hair(style: Dictionary) -> ImageTexture:
	var is_kaze: bool = int(style["player"]) == 1
	if is_kaze:
		# Kaze: larger, wilder white spikes with a side-swept fringe.
		var img: Image = _img(36, 22)
		var outer := PackedVector2Array([
			Vector2(0, 21), Vector2(3, 8), Vector2(8, 12), Vector2(11, 0),
			Vector2(17, 9), Vector2(21, 2), Vector2(24, 10), Vector2(30, 3),
			Vector2(31, 12), Vector2(35, 8), Vector2(36, 21),
		])
		_poly(img, outer, style["outline"])
		var inner := PackedVector2Array([
			Vector2(3, 20), Vector2(6, 11), Vector2(10, 14), Vector2(13, 5),
			Vector2(18, 13), Vector2(22, 6), Vector2(25, 14), Vector2(29, 8),
			Vector2(30, 15), Vector2(33, 13), Vector2(33, 20),
		])
		_poly(img, inner, style["hair"])
		_line(img, 8, 16, 12, 7, style["hair_light"], 2)
		_line(img, 19, 15, 23, 8, style["hair_light"], 2)
		_line(img, 28, 14, 30, 10, style["hair_light"], 1)
		_rect(img, 5, 17, 28, 4, style["hair"])
		_rect(img, 7, 18, 23, 1, style["hair_light"])
		return _tex(img)

	# Ryu: compact black spiky cap under the red headband.
	var img2: Image = _img(34, 18)
	var points := PackedVector2Array([
		Vector2(1, 17), Vector2(3, 7), Vector2(7, 10), Vector2(9, 1),
		Vector2(14, 8), Vector2(17, 2), Vector2(20, 9), Vector2(25, 3),
		Vector2(26, 10), Vector2(32, 6), Vector2(33, 17),
	])
	_poly(img2, points, style["outline"])
	var inner2 := PackedVector2Array([
		Vector2(4, 16), Vector2(6, 9), Vector2(9, 12), Vector2(11, 4),
		Vector2(15, 11), Vector2(18, 5), Vector2(21, 12), Vector2(26, 7),
		Vector2(27, 13), Vector2(30, 10), Vector2(30, 16),
	])
	_poly(img2, inner2, style["hair"])
	_line(img2, 8, 13, 11, 6, style["hair_light"], 1)
	_line(img2, 18, 12, 21, 7, style["hair_light"], 1)
	_rect(img2, 5, 14, 25, 3, style["hair"])
	return _tex(img2)

static func _make_accessory(style: Dictionary) -> ImageTexture:
	if int(style["player"]) == 1:
		# Kaze: purple scarf covering the lower face, one tail streaming back.
		var img: Image = _img(34, 18)
		_poly(img, PackedVector2Array([
			Vector2(0, 5), Vector2(10, 1), Vector2(24, 2), Vector2(33, 7),
			Vector2(32, 17), Vector2(22, 18), Vector2(9, 17), Vector2(0, 13),
		]), style["outline"])
		_poly(img, PackedVector2Array([
			Vector2(2, 7), Vector2(11, 3), Vector2(23, 4), Vector2(31, 8),
			Vector2(30, 15), Vector2(21, 16), Vector2(10, 15), Vector2(2, 12),
		]), style["accent"])
		_rect(img, 3, 6, 26, 2, style["accent"].lightened(0.16))
		_rect(img, 10, 12, 18, 2, style["accent_dark"])
		# Fold highlights.
		_line(img, 4, 10, 9, 7, style["accent"].lightened(0.22), 1)
		_line(img, 13, 14, 20, 14, style["accent_dark"], 1)
		return _tex(img)

	# Ryu: crimson headband with two trailing ribbons.
	var img2: Image = _img(34, 12)
	_rect(img2, 0, 2, 34, 5, style["outline"])
	_rect(img2, 1, 3, 32, 3, style["accent"])
	_rect(img2, 2, 3, 29, 1, style["accent"].lightened(0.20))
	_poly(img2, PackedVector2Array([
		Vector2(2, 7), Vector2(10, 7), Vector2(7, 12), Vector2(0, 11),
	]), style["outline"])
	_poly(img2, PackedVector2Array([
		Vector2(3, 7), Vector2(8, 7), Vector2(6, 10), Vector2(1, 10),
	]), style["accent_dark"])
	_poly(img2, PackedVector2Array([
		Vector2(10, 7), Vector2(16, 7), Vector2(14, 11), Vector2(8, 10),
	]), style["accent_dark"])
	_line(img2, 1, 9, 6, 10, style["accent"], 1)
	return _tex(img2)

static func _make_scarf_tail(style: Dictionary) -> ImageTexture:
	var img: Image = _img(38, 44)
	# Two long ribbons flowing behind Kaze's torso.
	_poly(img, PackedVector2Array([
		Vector2(37, 0), Vector2(38, 10), Vector2(29, 18), Vector2(22, 30),
		Vector2(8, 44), Vector2(0, 40), Vector2(11, 25), Vector2(16, 12),
	]), style["outline"])
	_poly(img, PackedVector2Array([
		Vector2(35, 2), Vector2(36, 9), Vector2(27, 17), Vector2(19, 30),
		Vector2(7, 40), Vector2(3, 38), Vector2(13, 25), Vector2(18, 13),
	]), style["accent"])
	_poly(img, PackedVector2Array([
		Vector2(33, 4), Vector2(34, 8), Vector2(24, 18), Vector2(12, 35),
		Vector2(7, 35), Vector2(17, 19), Vector2(25, 10),
	]), style["accent_dark"])
	_line(img, 30, 10, 12, 34, style["accent"].lightened(0.18), 1)
	# Second shorter tail.
	_poly(img, PackedVector2Array([
		Vector2(37, 6), Vector2(38, 14), Vector2(31, 24), Vector2(21, 36),
		Vector2(14, 33), Vector2(23, 22), Vector2(29, 13),
	]), style["accent_dark"])
	return _tex(img)

# -----------------------------------------------------------------------------
# Torso / pelvis.
# -----------------------------------------------------------------------------
static func _make_torso(style: Dictionary) -> ImageTexture:
	var is_kaze: bool = int(style["player"]) == 1
	var w: int = 46 if is_kaze else 44
	var img: Image = _img(w, 44)
	var outline_points := PackedVector2Array([
		Vector2(5, 44), Vector2(1, 22), Vector2(6, 5), Vector2(17, 0),
		Vector2(27, 0), Vector2(38, 5), Vector2(43, 22), Vector2(39, 44),
	])
	_poly(img, outline_points, style["outline"])
	var body := PackedVector2Array([
		Vector2(7, 43), Vector2(3, 22), Vector2(8, 7), Vector2(18, 2),
		Vector2(26, 2), Vector2(36, 7), Vector2(41, 22), Vector2(37, 43),
	])
	_poly(img, body, style["primary"])
	# Side shading and a bright top edge.
	_rect(img, 4, 20, 4, 23, style["primary_dark"])
	_rect(img, w - 8, 20, 4, 23, style["primary_dark"])
	_rect(img, 7, 9, 2, 26, style["primary_light"])
	_rect(img, w - 11, 10, 2, 24, style["primary_light"])

	if not is_kaze:
		# Ryu: open gi collar over the chest, black belt at the waist.
		_poly(img, PackedVector2Array([
			Vector2(17, 2), Vector2(27, 2), Vector2(25, 16), Vector2(19, 16),
		]), style["skin"])
		_poly(img, PackedVector2Array([
			Vector2(18, 2), Vector2(22, 2), Vector2(21, 13), Vector2(19, 13),
		]), style["skin_shadow"])
		_poly(img, PackedVector2Array([
			Vector2(16, 2), Vector2(22, 2), Vector2(27, 17), Vector2(22, 18),
		]), style["primary_dark"])
		_poly(img, PackedVector2Array([
			Vector2(25, 2), Vector2(30, 2), Vector2(26, 17), Vector2(22, 16),
		]), style["primary_light"])
		_rect(img, 4, 38, w - 8, 6, style["belt"])
		_rect(img, 5, 38, w - 10, 2, style["belt"].lightened(0.14))
	else:
		# Kaze: high-collared dark suit with a violet crossing strap.
		_poly(img, PackedVector2Array([
			Vector2(16, 1), Vector2(28, 1), Vector2(25, 13), Vector2(19, 13),
		]), style["primary_dark"])
		_poly(img, PackedVector2Array([
			Vector2(18, 2), Vector2(26, 2), Vector2(24, 9), Vector2(20, 9),
		]), style["skin_shadow"])
		_line(img, 15, 4, 32, 24, style["accent"], 3)
		_line(img, 15, 4, 32, 24, style["accent_dark"], 1)
		_rect(img, 4, 38, w - 8, 6, style["accent_dark"])
		_rect(img, 5, 39, w - 10, 2, style["accent"])

	# Fabric folds (kept subtle and identical in construction).
	_line(img, 10, 25, 12, 37, style["primary_dark"], 1)
	_line(img, w - 11, 26, w - 13, 37, style["primary_dark"], 1)
	return _tex(img)

static func _make_pelvis(style: Dictionary) -> ImageTexture:
	var img: Image = _img(36, 22)
	_poly(img, PackedVector2Array([
		Vector2(3, 0), Vector2(33, 0), Vector2(35, 14), Vector2(29, 22),
		Vector2(7, 22), Vector2(1, 14),
	]), style["outline"])
	_poly(img, PackedVector2Array([
		Vector2(5, 1), Vector2(31, 1), Vector2(33, 13), Vector2(28, 20),
		Vector2(8, 20), Vector2(3, 13),
	]), style["pants"])
	_rect(img, 4, 2, 4, 18, style["pants_dark"])
	_rect(img, 28, 2, 4, 18, style["pants_dark"])
	# Belt.
	_rect(img, 2, 7, 32, 6, style["outline"])
	_rect(img, 3, 8, 30, 4, style["belt"])
	_rect(img, 4, 8, 28, 1, style["belt"].lightened(0.22))
	_rect(img, 15, 8, 6, 4, style["metal_dark"])
	_rect(img, 16, 9, 4, 2, style["metal"])
	if int(style["player"]) == 1:
		_rect(img, 9, 12, 4, 8, style["accent_dark"])
		_rect(img, 23, 12, 4, 8, style["accent_dark"])
	else:
		_rect(img, 27, 12, 3, 8, style["accent"])
	return _tex(img)

# -----------------------------------------------------------------------------
# Limbs.
# -----------------------------------------------------------------------------
static func _make_upper_arm(style: Dictionary) -> ImageTexture:
	var is_kaze: bool = int(style["player"]) == 1
	var img: Image = _img(15, 26)
	_rect(img, 1, 0, 13, 26, style["outline"])
	# Short sleeve over the shoulder.
	_rect(img, 2, 0, 11, 10 if is_kaze else 12, style["primary"])
	_rect(img, 2, 0, 2, 10 if is_kaze else 12, style["primary_light"])
	_rect(img, 2, 10 if is_kaze else 12, 11, 2, style["primary_dark"])
	_rect(img, 3, 12 if is_kaze else 14, 9, 14 if is_kaze else 12, style["skin"])
	_rect(img, 4, 12 if is_kaze else 14, 2, 12 if is_kaze else 10, style["skin_light"])
	_line(img, 4, 6, 4, 20, style["skin_shadow"], 1)
	if is_kaze:
		# Purple wrap just below the sleeve.
		_rect(img, 3, 12, 9, 3, style["wrap"])
		_rect(img, 4, 12, 7, 1, style["wrap"].lightened(0.22))
	else:
		_rect(img, 3, 23, 9, 3, style["wrap"])
	return _tex(img)

static func _make_forearm(style: Dictionary) -> ImageTexture:
	var is_kaze: bool = int(style["player"]) == 1
	var img: Image = _img(14, 24)
	_rect(img, 1, 0, 12, 24, style["outline"])
	_rect(img, 2, 0, 10, 24, style["skin"])
	_rect(img, 3, 1, 3, 20, style["skin_light"])
	_rect(img, 4, 4, 7, 2, style["skin_shadow"])
	if is_kaze:
		# Ninja forearm wraps: three diagonal violet bands.
		for y: int in [6, 12, 18]:
			_rect(img, 2, y, 10, 4, style["wrap"])
			_rect(img, 3, y, 8, 1, style["wrap"].lightened(0.24))
			_line(img, 3, y + 3, 10, y + 3, style["accent_dark"], 1)
	else:
		# Ryu's white wrist wrap below the red glove.
		_rect(img, 2, 18, 10, 5, style["wrap"])
		_rect(img, 3, 19, 8, 1, style["primary_light"])
		_line(img, 4, 21, 10, 21, style["wrap"].darkened(0.22), 1)
	return _tex(img)

static func _make_fist(style: Dictionary) -> ImageTexture:
	var img: Image = _img(16, 16)
	_ellipse(img, 8.0, 8.0, 7.2, 7.0, style["outline"])
	_ellipse(img, 8.0, 8.0, 6.0, 5.8, style["glove"])
	_ellipse(img, 7.0, 6.4, 4.4, 3.4, style["glove_light"])
	_rect(img, 8, 3, 2, 4, style["glove_light"])
	_rect(img, 11, 5, 2, 3, style["glove_light"])
	_ellipse(img, 12.0, 11.0, 2.6, 2.0, style["glove"])
	_rect(img, 12, 10, 2, 1, style["glove_light"])
	_rect(img, 1, 10, 5, 5, style["accent_dark"])
	_rect(img, 1, 11, 4, 1, style["accent"])
	return _tex(img)

static func _make_thigh(style: Dictionary) -> ImageTexture:
	var img: Image = _img(20, 30)
	_rect(img, 2, 0, 16, 30, style["outline"])
	_rect(img, 3, 0, 14, 30, style["pants"])
	_rect(img, 4, 1, 4, 27, style["pants_dark"])
	_rect(img, 12, 2, 2, 26, style["primary_dark"])
	if int(style["player"]) == 1:
		_rect(img, 5, 12, 10, 4, style["accent_dark"])
		_rect(img, 6, 12, 8, 1, style["accent"])
	else:
		_line(img, 8, 4, 8, 26, style["pants_dark"], 1)
	return _tex(img)

static func _make_shin(style: Dictionary) -> ImageTexture:
	var is_kaze: bool = int(style["player"]) == 1
	var img: Image = _img(18, 24)
	_rect(img, 1, 0, 16, 24, style["outline"])
	_rect(img, 2, 0, 14, 24, style["pants"])
	_rect(img, 3, 1, 4, 21, style["pants_dark"])
	if is_kaze:
		# Tabi-boot cuff and knee strap.
		_rect(img, 2, 7, 14, 3, style["accent_dark"])
		_rect(img, 3, 8, 12, 1, style["accent"])
		_rect(img, 2, 15, 14, 8, style["boot"])
		_rect(img, 3, 16, 3, 6, style["primary_light"])
	else:
		# White leg wraps above the red tabi.
		_rect(img, 2, 15, 14, 8, style["wrap"])
		_rect(img, 3, 16, 12, 1, style["primary_light"])
		_rect(img, 3, 19, 12, 1, style["wrap"].darkened(0.20))
	return _tex(img)

static func _make_foot(style: Dictionary) -> ImageTexture:
	var img: Image = _img(28, 11)
	# Boot pointing +X. Pivot sits near the ankle on the left side.
	_poly(img, PackedVector2Array([
		Vector2(1, 0), Vector2(15, 0), Vector2(22, 3), Vector2(27, 6),
		Vector2(26, 10), Vector2(2, 10), Vector2(0, 7),
	]), style["outline"])
	_poly(img, PackedVector2Array([
		Vector2(2, 1), Vector2(14, 1), Vector2(21, 4), Vector2(25, 6),
		Vector2(24, 8), Vector2(3, 8), Vector2(2, 6),
	]), style["boot"])
	_rect(img, 2, 8, 22, 2, style["boot"].darkened(0.35))
	# Split-toe seam for the tabi silhouette.
	_line(img, 22, 4, 22, 8, style["outline"], 1)
	_rect(img, 18, 4, 4, 2, style["boot"].lightened(0.22))
	_line(img, 6, 2, 8, 7, style["boot"].lightened(0.18), 1)
	_line(img, 11, 2, 13, 7, style["boot"].lightened(0.18), 1)
	if int(style["player"]) == 1:
		_rect(img, 4, 2, 10, 2, style["accent_dark"])
	return _tex(img)

static func _make_shoulder_pad(style: Dictionary) -> ImageTexture:
	# Kept as a small fabric shoulder guard so both silhouettes stay distinct,
	# but restyled as a dark ninja pad with violet edging for Kaze.
	var img: Image = _img(22, 12)
	_poly(img, PackedVector2Array([
		Vector2(0, 5), Vector2(5, 0), Vector2(17, 0), Vector2(22, 5),
		Vector2(18, 11), Vector2(4, 11),
	]), style["outline"])
	_poly(img, PackedVector2Array([
		Vector2(2, 5), Vector2(6, 2), Vector2(16, 2), Vector2(20, 5),
		Vector2(16, 9), Vector2(6, 9),
	]), style["primary_dark"])
	_poly(img, PackedVector2Array([
		Vector2(4, 4), Vector2(7, 3), Vector2(15, 3), Vector2(18, 5),
		Vector2(15, 7), Vector2(6, 7),
	]), style["primary_light"])
	_line(img, 5, 5, 17, 5, style["accent"], 1)
	return _tex(img)

static func _make_sash(style: Dictionary) -> ImageTexture:
	var img: Image = _img(12, 30)
	_poly(img, PackedVector2Array([
		Vector2(2, 0), Vector2(10, 0), Vector2(9, 22), Vector2(7, 29),
		Vector2(3, 25), Vector2(1, 18),
	]), style["outline"])
	_poly(img, PackedVector2Array([
		Vector2(3, 1), Vector2(9, 1), Vector2(8, 21), Vector2(7, 26),
		Vector2(4, 23), Vector2(2, 17),
	]), style["belt"])
	_line(img, 5, 3, 4, 21, style["belt"].lightened(0.20), 1)
	if int(style["player"]) == 0:
		_rect(img, 3, 22, 6, 4, style["accent"])
	return _tex(img)

# -----------------------------------------------------------------------------
# Raster helpers (texture generation only; never used by the simulation).
# -----------------------------------------------------------------------------
static func _img(width: int, height: int) -> Image:
	var img: Image = Image.create(width, height, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	return img

static func _tex(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)

static func _put(img: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, color)

static func _rect(img: Image, x: int, y: int, width: int, height: int, color: Color) -> void:
	for py: int in range(y, y + height):
		for px: int in range(x, x + width):
			_put(img, px, py, color)

static func _ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, color: Color) -> void:
	var min_x: int = floori(cx - rx)
	var max_x: int = ceili(cx + rx)
	var min_y: int = floori(cy - ry)
	var max_y: int = ceili(cy + ry)
	var safe_rx: float = maxf(rx, 0.001)
	var safe_ry: float = maxf(ry, 0.001)
	for py: int in range(min_y, max_y + 1):
		for px: int in range(min_x, max_x + 1):
			var dx: float = (float(px) - cx) / safe_rx
			var dy: float = (float(py) - cy) / safe_ry
			if dx * dx + dy * dy <= 1.0:
				_put(img, px, py, color)

static func _line(img: Image, x0: int, y0: int, x1: int, y1: int, color: Color, thickness: int = 1) -> void:
	var steps: int = maxi(absi(x1 - x0), absi(y1 - y0))
	if steps == 0:
		_rect(img, x0, y0, thickness, thickness, color)
		return
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var px: int = roundi(lerpf(float(x0), float(x1), t))
		var py: int = roundi(lerpf(float(y0), float(y1), t))
		_rect(img, px, py, thickness, thickness, color)

static func _poly(img: Image, points: PackedVector2Array, color: Color) -> void:
	if points.size() < 3:
		return
	var min_y: float = points[0].y
	var max_y: float = points[0].y
	for point: Vector2 in points:
		min_y = minf(min_y, point.y)
		max_y = maxf(max_y, point.y)
	var start_y: int = maxi(0, floori(min_y))
	var end_y: int = mini(img.get_height() - 1, ceili(max_y))
	for py: int in range(start_y, end_y + 1):
		var intersections: Array[float] = []
		for i: int in range(points.size()):
			var a: Vector2 = points[i]
			var b: Vector2 = points[(i + 1) % points.size()]
			if (a.y <= float(py) and b.y > float(py)) or (b.y <= float(py) and a.y > float(py)):
				var t: float = (float(py) - a.y) / (b.y - a.y)
				intersections.append(a.x + t * (b.x - a.x))
		intersections.sort()
		var i2: int = 0
		while i2 + 1 < intersections.size():
			var from_x: int = maxi(0, ceili(intersections[i2]))
			var to_x: int = mini(img.get_width() - 1, floori(intersections[i2 + 1]))
			for px: int in range(from_x, to_x + 1):
				_put(img, px, py, color)
			i2 += 2
