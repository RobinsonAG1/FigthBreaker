class_name CharacterPresets
extends RefCounted

## Canonical character data for the two designs shipped with FightBreaker.
## This is presentation metadata only: it never feeds the deterministic
## simulation. The rig reads the fixed costume palettes from
## FighterRigTextures; these presets provide names, HUD accents, palette
## swatches (the ones shown on the reference boards) and asset paths.

class Preset extends RefCounted:
	var id: StringName = &""
	var display_name: String = ""
	var title: String = ""
	var aliases: Array[String] = []
	var accent: Color = Color.WHITE
	var accent_dark: Color = Color.BLACK
	var palette: Array[Color] = []
	var portrait_path: String = ""
	var sprite_sheet_path: String = ""
	var visual_config_path: String = ""
	var animation_ids: Array[StringName] = []

	func _init(
		p_id: StringName,
		p_name: String,
		p_title: String,
		p_aliases: Array[String],
		p_accent: Color,
		p_accent_dark: Color,
		p_palette: Array[Color],
		p_portrait_path: String,
		p_sprite_sheet_path: String,
		p_visual_config_path: String,
		p_animation_ids: Array[StringName]
	) -> void:
		id = p_id
		display_name = p_name
		title = p_title
		aliases = p_aliases
		accent = p_accent
		accent_dark = p_accent_dark
		palette = p_palette
		portrait_path = p_portrait_path
		sprite_sheet_path = p_sprite_sheet_path
		visual_config_path = p_visual_config_path
		animation_ids = p_animation_ids

static var _cache: Array = []

## Ordered like the reference animation boards: locomotion, reactions, attacks.
static func _animation_ids() -> Array[StringName]:
	return [
		&"idle", &"walk_forward", &"walk_back", &"crouch", &"crouch_loop",
		&"jump_up", &"jump_forward", &"jump_back", &"jump_land",
		&"block_high", &"block_low", &"hitstun_high", &"hitstun_low",
		&"knockdown", &"win_pose", &"lose_pose", &"intro",
		&"light_punch", &"medium_punch", &"heavy_punch",
		&"light_kick", &"medium_kick", &"heavy_kick",
		&"crouch_light_punch", &"crouch_medium_kick", &"crouch_heavy_kick",
		&"air_light_punch", &"air_medium_kick", &"air_heavy_kick",
		&"special_punch",
	]

static func _ensure_cache() -> void:
	if not _cache.is_empty():
		return

	# DYON - street brawler from the hand-made sheet: white hooded jacket,
	# black tank top and track pants, red waist sash, blue lightning aura and
	# fire strikes. Ryuro's procedural rig stays as the fallback visual.
	_cache.append(Preset.new(
		&"dyon",
		"DYON",
		"Street Brawler / Luchador callejero",
		[],
		Color(0.86, 0.18, 0.20),
		Color(0.55, 0.08, 0.10),
		[
			Color(0.95, 0.95, 0.95),
			Color(0.10, 0.10, 0.12),
			Color(0.80, 0.15, 0.17),
			Color(0.87, 0.64, 0.50),
			Color(0.25, 0.55, 1.00),
			Color(1.00, 0.62, 0.15),
		],
		"res://gfx/characters/dyon/portrait.png",
		"res://gfx/characters/dyon/spritesheet.png",
		"res://gfx/characters/dyon/visual_config.tres",
		_animation_ids()
	))

	# KAZE - white, violet and indigo ramp from the reference sheet.
	_cache.append(Preset.new(
		&"kaze",
		"KAZE",
		"Ninja / Ninja",
		["Kurogane"],
		Color(0.56, 0.32, 0.86),
		Color(0.32, 0.16, 0.55),
		[
			Color(0.96, 0.96, 0.99),
			Color(0.55, 0.32, 0.85),
			Color(0.43, 0.25, 0.72),
			Color(0.17, 0.16, 0.28),
			Color(0.10, 0.10, 0.17),
			Color(0.06, 0.06, 0.11),
		],
		"res://gfx/characters/kaze/portrait.png",
		"res://gfx/characters/kaze/spritesheet.png",
		"res://gfx/characters/kaze/visual_config.tres",
		_animation_ids()
	))

static func all() -> Array:
	_ensure_cache()
	return _cache

static func get_for_player(player_index: int) -> Preset:
	_ensure_cache()
	return _cache[clampi(player_index, 0, 1)] as Preset

static func get_by_id(id: StringName) -> Preset:
	_ensure_cache()
	for preset: Preset in _cache:
		if preset.id == id:
			return preset
	return null

static func accent_for_player(player_index: int) -> Color:
	return get_for_player(player_index).accent
