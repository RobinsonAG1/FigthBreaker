class_name MoveDatabase
extends RefCounted

## Procedural MoveData resources. They are real Resource objects (exportable,
## serialisable, shareable) but built in code so the prototype ships without
## binary .tres files. Frame counts are ticks at 60 Hz.
##
## Frame convention: attack_frame starts at 0 on enter, becomes 1 on the first
## simulated tick. Startup = frames [1..startup], active = (startup..startup+active],
## recovery = the rest. total_ticks() is the exact number of simulated ticks.

const KEY_STAND_LIGHT: StringName = &"stand_light"
const KEY_STAND_MEDIUM: StringName = &"stand_medium"
const KEY_STAND_HEAVY: StringName = &"stand_heavy"
const KEY_CROUCH_LIGHT: StringName = &"crouch_light"
const KEY_CROUCH_MEDIUM: StringName = &"crouch_medium"
const KEY_CROUCH_HEAVY: StringName = &"crouch_heavy"
const KEY_AIR_LIGHT: StringName = &"air_light"
const KEY_AIR_MEDIUM: StringName = &"air_medium"
const KEY_AIR_HEAVY: StringName = &"air_heavy"
const KEY_SPECIAL: StringName = &"special_qcf_heavy"

static var _cache: Dictionary = {}

static func get_move(button: int, stance: int, special: bool = false) -> MoveData:
	if special:
		return _fetch(KEY_SPECIAL)
	if stance == MoveData.Stance.AIR:
		match button:
			InputFrame.Btn.LIGHT:
				return _fetch(KEY_AIR_LIGHT)
			InputFrame.Btn.MEDIUM:
				return _fetch(KEY_AIR_MEDIUM)
			InputFrame.Btn.HEAVY:
				return _fetch(KEY_AIR_HEAVY)
	if stance == MoveData.Stance.CROUCHING:
		match button:
			InputFrame.Btn.LIGHT:
				return _fetch(KEY_CROUCH_LIGHT)
			InputFrame.Btn.MEDIUM:
				return _fetch(KEY_CROUCH_MEDIUM)
			InputFrame.Btn.HEAVY:
				return _fetch(KEY_CROUCH_HEAVY)
	match button:
		InputFrame.Btn.LIGHT:
			return _fetch(KEY_STAND_LIGHT)
		InputFrame.Btn.MEDIUM:
			return _fetch(KEY_STAND_MEDIUM)
		InputFrame.Btn.HEAVY:
			return _fetch(KEY_STAND_HEAVY)
	push_error("MoveDatabase: unsupported button %d, falling back to stand light" % button)
	return _fetch(KEY_STAND_LIGHT)

static func get_by_id(id: StringName) -> MoveData:
	return _fetch(id)

static func _fetch(id: StringName) -> MoveData:
	if _cache.is_empty():
		_build()
	if not _cache.has(id):
		push_error("MoveDatabase: unknown move '%s'" % String(id))
		return _cache[KEY_STAND_LIGHT]
	return _cache[id]

static func _build() -> void:
	_cache[KEY_STAND_LIGHT] = _make(
		KEY_STAND_LIGHT, "Jab", MoveData.Stance.STANDING, MoveData.GuardType.MID,
		4, 2, 7, 40, 0, 14, 10, 6, Vector2i(260, 0), 0, false,
		Rect2i(1600, -12000, 5600, 4000), 5, 3,
		1, 2, 99
	)
	_cache[KEY_STAND_MEDIUM] = _make(
		KEY_STAND_MEDIUM, "Straight", MoveData.Stance.STANDING, MoveData.GuardType.MID,
		7, 3, 12, 70, 0, 18, 12, 8, Vector2i(340, 0), 0, false,
		Rect2i(1700, -11200, 6000, 4000), 7, 4,
		2, 3, 99
	)
	_cache[KEY_STAND_HEAVY] = _make(
		KEY_STAND_HEAVY, "Hook", MoveData.Stance.STANDING, MoveData.GuardType.MID,
		10, 4, 18, 110, 2, 22, 16, 10, Vector2i(480, 0), 0, false,
		Rect2i(1800, -12800, 7200, 5000), 9, 4,
		3, 4, 99
	)
	_cache[KEY_CROUCH_LIGHT] = _make(
		KEY_CROUCH_LIGHT, "Low jab", MoveData.Stance.CROUCHING, MoveData.GuardType.LOW,
		4, 2, 8, 30, 0, 12, 9, 5, Vector2i(220, 0), 0, false,
		Rect2i(1400, -4600, 5000, 3200), 4, 2,
		1, 2, 99
	)
	_cache[KEY_CROUCH_MEDIUM] = _make(
		KEY_CROUCH_MEDIUM, "Low kick", MoveData.Stance.CROUCHING, MoveData.GuardType.LOW,
		6, 3, 13, 60, 0, 16, 11, 7, Vector2i(300, 0), 0, false,
		Rect2i(1500, -5000, 5800, 3200), 6, 3,
		2, 3, 99
	)
	_cache[KEY_CROUCH_HEAVY] = _make(
		KEY_CROUCH_HEAVY, "Sweep", MoveData.Stance.CROUCHING, MoveData.GuardType.LOW,
		9, 3, 22, 90, 0, 20, 15, 9, Vector2i(420, 0), 0, true,
		Rect2i(1600, -3600, 7600, 3000), 8, 4,
		3, 4, 99
	)
	_cache[KEY_AIR_LIGHT] = _make(
		KEY_AIR_LIGHT, "Air jab", MoveData.Stance.AIR, MoveData.GuardType.OVERHEAD,
		4, 3, 8, 40, 0, 14, 10, 6, Vector2i(250, 0), 0, false,
		Rect2i(1200, -10800, 5200, 4400), 5, 3,
		1, 99, 99
	)
	_cache[KEY_AIR_MEDIUM] = _make(
		KEY_AIR_MEDIUM, "Air kick", MoveData.Stance.AIR, MoveData.GuardType.OVERHEAD,
		6, 3, 12, 70, 0, 18, 12, 8, Vector2i(320, 0), 0, false,
		Rect2i(1400, -8600, 6000, 4200), 7, 4,
		2, 99, 99
	)
	_cache[KEY_AIR_HEAVY] = _make(
		KEY_AIR_HEAVY, "Air smash", MoveData.Stance.AIR, MoveData.GuardType.OVERHEAD,
		9, 4, 16, 100, 0, 22, 16, 10, Vector2i(420, 0), 0, false,
		Rect2i(1500, -8000, 6400, 4800), 9, 4,
		3, 99, 99
	)
	_cache[KEY_SPECIAL] = _make(
		KEY_SPECIAL, "Breaker Fist", MoveData.Stance.STANDING, MoveData.GuardType.MID,
		8, 4, 20, 130, 4, 24, 18, 12, Vector2i(620, 0), 500, true,
		Rect2i(1600, -13000, 8200, 5600), 0, 0,
		4, 99, 99
	)

static func _make(
	id: StringName,
	display_name: String,
	stance: MoveData.Stance,
	guard_type: MoveData.GuardType,
	startup: int,
	active: int,
	recovery: int,
	damage: int,
	chip_damage: int,
	hitstun: int,
	blockstun: int,
	hitstop: int,
	knockback: Vector2i,
	launch: int,
	causes_knockdown: bool,
	hitbox: Rect2i,
	meter_gain_hit: int,
	meter_gain_block: int,
	cancel_tier: int = 0,
	cancel_on_hit_min_tier: int = 99,
	cancel_on_block_min_tier: int = 99
) -> MoveData:
	var move := MoveData.new()
	move.id = id
	move.display_name = display_name
	move.stance = stance
	move.guard_type = guard_type
	move.startup = startup
	move.active = active
	move.recovery = recovery
	move.damage = damage
	move.chip_damage = chip_damage
	move.hitstun = hitstun
	move.blockstun = blockstun
	move.hitstop = hitstop
	move.knockback = knockback
	move.launch = launch
	move.causes_knockdown = causes_knockdown
	move.hitbox = hitbox
	move.meter_gain_hit = meter_gain_hit
	move.meter_gain_block = meter_gain_block
	move.cancel_tier = cancel_tier
	move.cancel_on_hit_min_tier = cancel_on_hit_min_tier
	move.cancel_on_block_min_tier = cancel_on_block_min_tier
	move.animation = _animation_for(id)
	return move

static func _animation_for(id: StringName) -> StringName:
	match id:
		KEY_STAND_LIGHT:
			return &"light_punch"
		KEY_STAND_MEDIUM:
			return &"medium_punch"
		KEY_STAND_HEAVY:
			return &"heavy_punch"
		KEY_CROUCH_LIGHT:
			return &"crouch_light_punch"
		KEY_CROUCH_MEDIUM:
			return &"crouch_medium_kick"
		KEY_CROUCH_HEAVY:
			return &"crouch_heavy_kick"
		KEY_AIR_LIGHT:
			return &"air_light_punch"
		KEY_AIR_MEDIUM:
			return &"air_medium_kick"
		KEY_AIR_HEAVY:
			return &"air_heavy_kick"
		KEY_SPECIAL:
			return &"special_punch"
	return &"light_punch"
