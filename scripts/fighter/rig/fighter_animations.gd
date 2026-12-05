class_name FighterAnimations
extends RefCounted

## Keyframe tables for every mandatory animation. Attack clips are generated
## from MoveData so their length is EXACTLY startup + active + recovery.
## The Fighter selects `pose_at(attack_frame)`; nothing here runs on its own.

const MOVE_KEYS: Array[StringName] = [
	MoveDatabase.KEY_STAND_LIGHT,
	MoveDatabase.KEY_STAND_MEDIUM,
	MoveDatabase.KEY_STAND_HEAVY,
	MoveDatabase.KEY_CROUCH_LIGHT,
	MoveDatabase.KEY_CROUCH_MEDIUM,
	MoveDatabase.KEY_CROUCH_HEAVY,
	MoveDatabase.KEY_AIR_LIGHT,
	MoveDatabase.KEY_AIR_MEDIUM,
	MoveDatabase.KEY_AIR_HEAVY,
	MoveDatabase.KEY_SPECIAL,
]

static var _cache: Dictionary = {}

# -----------------------------------------------------------------------------
# Public API.
# -----------------------------------------------------------------------------
static func get_clip(id: StringName) -> AnimationClip:
	if _cache.is_empty():
		_build_all()
	var clip: AnimationClip = _cache.get(id, null) as AnimationClip
	if clip == null:
		push_error("FighterAnimations: unknown animation '%s'" % String(id))
		return null
	return clip

static func get_all() -> Dictionary:
	if _cache.is_empty():
		_build_all()
	return _cache

static func get_attack_clip(move: MoveData) -> AnimationClip:
	if move == null:
		push_error("FighterAnimations: null MoveData requested")
		return null
	return get_clip(move.animation)

static func has_animation(id: StringName) -> bool:
	if _cache.is_empty():
		_build_all()
	return _cache.has(id)

# -----------------------------------------------------------------------------
# Build.
# -----------------------------------------------------------------------------
static func _build_all() -> void:
	if not _cache.is_empty():
		return

	_cache[&"idle"] = _clip(&"idle", _idle_frames(), true)
	_cache[&"walk_forward"] = _clip(&"walk_forward", _walk_frames(1), true)
	_cache[&"walk_back"] = _clip(&"walk_back", _walk_frames(-1), true)
	_cache[&"crouch"] = _clip(&"crouch", _crouch_frames(), false)
	_cache[&"crouch_loop"] = _clip(&"crouch_loop", _crouch_loop_frames(), true)
	_cache[&"jump_up"] = _clip(&"jump_up", _jump_frames(0), false)
	_cache[&"jump_forward"] = _clip(&"jump_forward", _jump_frames(1), false)
	_cache[&"jump_back"] = _clip(&"jump_back", _jump_frames(-1), false)
	_cache[&"jump_land"] = _clip(&"jump_land", _landing_frames(), false)
	_cache[&"block_high"] = _clip(&"block_high", _block_frames(false), true)
	_cache[&"block_low"] = _clip(&"block_low", _block_frames(true), true)
	_cache[&"hitstun_high"] = _clip(&"hitstun_high", _hitstun_frames(false), true)
	_cache[&"hitstun_low"] = _clip(&"hitstun_low", _hitstun_frames(true), true)
	_cache[&"knockdown"] = _clip(&"knockdown", _knockdown_frames(), false)
	_cache[&"win_pose"] = _clip(&"win_pose", _win_frames(), true)
	_cache[&"lose_pose"] = _clip(&"lose_pose", _lose_frames(), true)
	_cache[&"intro"] = _clip(&"intro", _intro_frames(), true)

	for key: StringName in MOVE_KEYS:
		var move: MoveData = MoveDatabase.get_by_id(key)
		if move == null:
			push_error("FighterAnimations: missing move '%s'" % String(key))
			continue
		var canonical: StringName = move.animation
		if canonical == &"":
			canonical = _fallback_name(key)
			push_error("FighterAnimations: move '%s' has no animation name" % String(key))
		var kick: bool = String(canonical).ends_with("_kick")
		_cache[canonical] = _build_attack(move, kick, canonical)
		var alternate: StringName = _swap_limb(canonical)
		if alternate != &"" and not _cache.has(alternate):
			_cache[alternate] = _build_attack(move, not kick, alternate)

static func _fallback_name(move_key: StringName) -> StringName:
	match move_key:
		MoveDatabase.KEY_STAND_LIGHT:
			return &"light_punch"
		MoveDatabase.KEY_STAND_MEDIUM:
			return &"medium_punch"
		MoveDatabase.KEY_STAND_HEAVY:
			return &"heavy_punch"
		MoveDatabase.KEY_CROUCH_LIGHT:
			return &"crouch_light_punch"
		MoveDatabase.KEY_CROUCH_MEDIUM:
			return &"crouch_medium_kick"
		MoveDatabase.KEY_CROUCH_HEAVY:
			return &"crouch_heavy_kick"
		MoveDatabase.KEY_AIR_LIGHT:
			return &"air_light_punch"
		MoveDatabase.KEY_AIR_MEDIUM:
			return &"air_medium_kick"
		MoveDatabase.KEY_AIR_HEAVY:
			return &"air_heavy_kick"
		MoveDatabase.KEY_SPECIAL:
			return &"special_punch"
	return &"light_punch"

static func _swap_limb(id: StringName) -> StringName:
	var text: String = String(id)
	if text.ends_with("_punch"):
		return StringName(text.trim_suffix("_punch") + "_kick")
	if text.ends_with("_kick"):
		return StringName(text.trim_suffix("_kick") + "_punch")
	return &""

# -----------------------------------------------------------------------------
# Idle / locomotion / reactions.
# -----------------------------------------------------------------------------
static func _idle_frames() -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for i: int in range(10):
		var t: float = sin(TAU * float(i) / 10.0)
		frames.append(_pose({
			&"pelvis_y": -48.0 + t * 0.8,
			&"torso": -3.0 + t * 1.4,
			&"head": 3.0 - t * 1.2,
			&"shoulder_l": -38.0 + t * 2.0,
			&"elbow_l": -118.0 - t * 3.0,
			&"shoulder_r": -30.0 + t * 2.0,
			&"elbow_r": -112.0 - t * 3.0,
			&"hip_l": -6.0,
			&"knee_l": 8.0,
			&"hip_r": 8.0,
			&"knee_r": -4.0,
		}))
	return frames

static func _walk_frames(direction: int) -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for i: int in range(8):
		var phase: float = TAU * float(i) / 8.0
		var swing: float = sin(phase) * 26.0 * float(direction)
		var knee_l: float = 10.0 + maxf(0.0, cos(phase)) * 34.0
		var knee_r: float = 10.0 + maxf(0.0, -cos(phase)) * 34.0
		var bob: float = absf(sin(phase * 2.0)) * 1.4
		frames.append(_pose({
			&"pelvis_y": -48.0 - bob,
			&"torso": -4.0 + sin(phase) * 2.0 * float(direction),
			&"head": 3.0 - sin(phase) * 1.5,
			&"hip_l": -swing,
			&"knee_l": knee_l,
			&"hip_r": swing,
			&"knee_r": knee_r,
			&"ankle_l": -6.0 if i % 4 == 0 else 0.0,
			&"ankle_r": -6.0 if i % 4 == 2 else 0.0,
			&"shoulder_l": 16.0 + swing * 0.45,
			&"elbow_l": -78.0,
			&"shoulder_r": 10.0 - swing * 0.45,
			&"elbow_r": -72.0,
		}))
	return frames

static func _crouch_frames() -> Array[Dictionary]:
	var start: Dictionary = _stand_guard()
	var end: Dictionary = _crouch_guard()
	var frames: Array[Dictionary] = []
	for i: int in range(3):
		frames.append(_lerp_pose(start, end, float(i + 1) / 3.0))
	return frames

static func _crouch_loop_frames() -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for i: int in range(6):
		var t: float = sin(TAU * float(i) / 6.0)
		var crouch: Dictionary = _crouch_guard()
		frames.append(_lerp_pose(crouch, _pose({
			&"pelvis_y": -33.0 + t * 0.8,
			&"torso": 7.0 + t * 1.0,
			&"head": -4.0 - t * 0.8,
		}), 0.45))
	return frames

static func _jump_frames(horizontal: int) -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for i: int in range(41):
		var pose: Dictionary
		if i <= 2:
			var t: float = float(i) / 2.0
			pose = _lerp_pose(_stand_guard(), _pose({
				&"pelvis_y": -38.0,
				&"scale_x": 1.08,
				&"scale_y": 0.90,
				&"torso": 9.0,
				&"hip_l": -42.0, &"knee_l": 76.0,
				&"hip_r": -42.0, &"knee_r": 76.0,
				&"shoulder_l": 35.0, &"elbow_l": -90.0,
				&"shoulder_r": 30.0, &"elbow_r": -88.0,
			}), t)
		elif i <= 20:
			var t2: float = float(i - 3) / 17.0
			pose = _lerp_pose(_pose({
				&"pelvis_y": -48.0, &"scale_x": 0.96, &"scale_y": 1.06,
				&"torso": -6.0, &"head": -4.0,
				&"hip_l": -48.0, &"knee_l": 88.0,
				&"hip_r": -30.0, &"knee_r": 62.0,
				&"shoulder_l": -130.0, &"elbow_l": -20.0,
				&"shoulder_r": -120.0, &"elbow_r": -26.0,
			}), _pose({
				&"pelvis_y": -48.0, &"scale_x": 0.96, &"scale_y": 1.06,
				&"torso": -4.0, &"head": -2.0,
				&"hip_l": -58.0, &"knee_l": 102.0,
				&"hip_r": -38.0, &"knee_r": 74.0,
				&"shoulder_l": -142.0, &"elbow_l": -12.0,
				&"shoulder_r": -134.0, &"elbow_r": -18.0,
			}), t2)
		elif i <= 24:
			pose = _pose({
				&"pelvis_y": -48.0, &"scale_x": 0.98, &"scale_y": 1.03,
				&"torso": 2.0, &"head": 0.0,
				&"hip_l": -62.0, &"knee_l": 104.0,
				&"hip_r": -48.0, &"knee_r": 84.0,
				&"shoulder_l": -118.0, &"elbow_l": -30.0,
				&"shoulder_r": -112.0, &"elbow_r": -34.0,
			})
		elif i <= 39:
			var t3: float = float(i - 25) / 14.0
			pose = _lerp_pose(_pose({
				&"pelvis_y": -48.0, &"scale_x": 1.0, &"scale_y": 1.0,
				&"torso": 4.0, &"head": 4.0,
				&"hip_l": -35.0, &"knee_l": 46.0,
				&"hip_r": -55.0, &"knee_r": 70.0,
				&"shoulder_l": 35.0, &"elbow_l": -72.0,
				&"shoulder_r": 10.0, &"elbow_r": -68.0,
			}), _pose({
				&"pelvis_y": -48.0, &"scale_x": 1.0, &"scale_y": 1.0,
				&"torso": 9.0, &"head": 7.0,
				&"hip_l": -12.0, &"knee_l": 20.0,
				&"hip_r": 18.0, &"knee_r": 8.0,
				&"shoulder_l": 32.0, &"elbow_l": -82.0,
				&"shoulder_r": 14.0, &"elbow_r": -76.0,
			}), t3)
		else:
			pose = _pose({
				&"pelvis_y": -34.0, &"scale_x": 1.10, &"scale_y": 0.88,
				&"torso": 13.0, &"head": 8.0,
				&"hip_l": -44.0, &"knee_l": 82.0,
				&"hip_r": 24.0, &"knee_r": 18.0,
				&"shoulder_l": 40.0, &"elbow_l": -92.0,
				&"shoulder_r": 22.0, &"elbow_r": -86.0,
			})
		if horizontal != 0:
			pose[&"root_x"] = float(horizontal) * 2.0
			pose[&"torso"] = float(pose[&"torso"]) + float(horizontal) * 3.0
		frames.append(pose)
	return frames

static func _landing_frames() -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for i: int in range(4):
		var t: float = float(i) / 3.0
		frames.append(_lerp_pose(_pose({
			&"pelvis_y": -36.0, &"scale_x": 1.12, &"scale_y": 0.86,
			&"torso": 14.0, &"head": 9.0,
			&"hip_l": -48.0, &"knee_l": 86.0,
			&"hip_r": 26.0, &"knee_r": 20.0,
			&"shoulder_l": 42.0, &"elbow_l": -92.0,
			&"shoulder_r": 24.0, &"elbow_r": -86.0,
		}), _stand_guard(), t))
	return frames

static func _block_frames(low: bool) -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	var base: Dictionary = _crouch_guard() if low else _stand_guard()
	for i: int in range(4):
		var t: float = sin(TAU * float(i) / 4.0) * 0.5
		var pose: Dictionary = base.duplicate(true)
		pose[&"torso"] = float(base[&"torso"]) + 4.0
		pose[&"head"] = float(base[&"head"]) - 3.0
		pose[&"shoulder_l"] = -58.0 + t
		pose[&"elbow_l"] = -88.0
		pose[&"shoulder_r"] = -52.0 - t
		pose[&"elbow_r"] = -94.0
		pose[&"wrist_l"] = -8.0
		pose[&"wrist_r"] = -8.0
		frames.append(pose)
	return frames

static func _hitstun_frames(low: bool) -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for i: int in range(6):
		var t: float = sin(TAU * float(i) / 6.0) * 0.5
		if low:
			frames.append(_pose({
				&"pelvis_y": -42.0,
				&"torso": 18.0 + t * 4.0,
				&"head": 18.0 + t * 5.0,
				&"shoulder_l": 38.0, &"elbow_l": -46.0,
				&"shoulder_r": 30.0, &"elbow_r": -38.0,
				&"hip_l": -24.0, &"knee_l": 42.0,
				&"hip_r": 18.0, &"knee_r": 18.0,
			}))
		else:
			frames.append(_pose({
				&"pelvis_y": -49.0,
				&"torso": -22.0 - t * 5.0,
				&"head": -26.0 - t * 6.0,
				&"body_rot": -5.0,
				&"shoulder_l": 72.0, &"elbow_l": -22.0,
				&"shoulder_r": 64.0, &"elbow_r": -28.0,
				&"hip_l": -18.0, &"knee_l": 26.0,
				&"hip_r": 24.0, &"knee_r": 12.0,
			}))
	return frames

static func _knockdown_frames() -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	var standing: Dictionary = _stand_guard()
	var falling: Dictionary = _pose({
		&"pelvis_y": -48.0, &"body_rot": 58.0, &"root_x": -14.0,
		&"torso": 8.0, &"head": 12.0,
		&"shoulder_l": 74.0, &"elbow_l": -20.0,
		&"shoulder_r": 62.0, &"elbow_r": -28.0,
		&"hip_l": -34.0, &"knee_l": 54.0,
		&"hip_r": 12.0, &"knee_r": 20.0,
	})
	var lying: Dictionary = _pose({
		&"pelvis_y": -48.0, &"body_rot": 84.0, &"root_x": -20.0,
		&"torso": 3.0, &"head": 14.0,
		&"shoulder_l": 90.0, &"elbow_l": -12.0,
		&"shoulder_r": 82.0, &"elbow_r": -16.0,
		&"hip_l": -18.0, &"knee_l": 28.0,
		&"hip_r": 8.0, &"knee_r": 14.0,
	})
	var bounce: Dictionary = _pose({
		&"pelvis_y": -48.0, &"body_rot": 76.0, &"root_x": -24.0,
		&"torso": 10.0, &"head": 6.0,
		&"shoulder_l": 80.0, &"elbow_l": -26.0,
		&"shoulder_r": 70.0, &"elbow_r": -30.0,
		&"hip_l": -30.0, &"knee_l": 46.0,
		&"hip_r": 2.0, &"knee_r": 18.0,
	})
	for i: int in range(GameConstants.KNOCKDOWN_TICKS):
		var pose: Dictionary
		if i <= 8:
			pose = _lerp_pose(standing, falling, float(i) / 8.0)
		elif i <= 13:
			pose = _lerp_pose(falling, lying, float(i - 8) / 5.0)
		elif i <= 18:
			pose = _lerp_pose(lying, bounce, float(i - 13) / 5.0)
		elif i <= 24:
			pose = _lerp_pose(bounce, lying, float(i - 18) / 6.0)
		elif i <= 38:
			pose = lying
		else:
			var t: float = float(i - 38) / float(GameConstants.KNOCKDOWN_TICKS - 38)
			pose = _lerp_pose(lying, _crouch_guard(), t)
		frames.append(pose)
	return frames

static func _win_frames() -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for i: int in range(12):
		var t: float = sin(TAU * float(i) / 12.0)
		frames.append(_pose({
			&"pelvis_y": -48.0 - absf(t) * 2.0,
			&"torso": -5.0 + t * 2.0,
			&"head": -4.0 - t * 2.0,
			&"shoulder_l": -148.0 + t * 6.0, &"elbow_l": -18.0,
			&"shoulder_r": -140.0 - t * 6.0, &"elbow_r": -24.0,
			&"hip_l": -8.0, &"knee_l": 12.0,
			&"hip_r": 10.0, &"knee_r": 8.0,
		}))
	return frames

static func _lose_frames() -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for i: int in range(12):
		var t: float = sin(TAU * float(i) / 12.0) * 1.5
		frames.append(_pose({
			&"pelvis_y": -27.0,
			&"torso": 25.0 + t,
			&"head": 30.0 + t * 2.0,
			&"shoulder_l": 68.0, &"elbow_l": -38.0,
			&"shoulder_r": 60.0, &"elbow_r": -42.0,
			&"hip_l": -72.0, &"knee_l": 118.0,
			&"hip_r": -58.0, &"knee_r": 102.0,
			&"ankle_l": -12.0, &"ankle_r": -10.0,
		}))
	return frames

static func _intro_frames() -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for i: int in range(12):
		var t: float = sin(TAU * float(i) / 12.0)
		frames.append(_pose({
			&"pelvis_y": -48.0 + t * 0.6,
			&"torso": -3.0 + t * 1.2,
			&"head": 5.0 - t * 2.0,
			&"shoulder_l": 20.0, &"elbow_l": -90.0,
			&"shoulder_r": 14.0, &"elbow_r": -86.0,
			&"hip_l": -8.0, &"knee_l": 10.0,
			&"hip_r": 10.0, &"knee_r": 8.0,
		}))
	return frames

# -----------------------------------------------------------------------------
# Attacks.
# -----------------------------------------------------------------------------
static func _build_attack(move: MoveData, kick: bool, id: StringName) -> AnimationClip:
	var guard: Dictionary = _stance_guard(move.stance)
	var windup: Dictionary = _windup_pose(move, guard, kick)
	var strike: Dictionary = _strike_pose(move, guard, kick)
	var frames: Array[Dictionary] = []
	var total: int = move.total_ticks()
	var startup: int = maxi(move.startup, 1)
	var active_end: int = move.startup + move.active
	for i: int in range(total):
		var pose: Dictionary
		if i <= move.startup:
			var t: float = float(i) / float(startup)
			pose = _lerp_pose(guard, windup, _ease_out(t))
		elif i <= active_end:
			pose = strike.duplicate(true)
		else:
			var t2: float = float(i - active_end + 1) / float(maxi(move.recovery, 1))
			pose = _lerp_pose(strike, guard, _ease_in(t2))
		frames.append(pose)
	var heavy: bool = move.damage >= 90 or move.causes_knockdown or String(id).contains("heavy") or String(id) == "special_punch"
	return _clip(id, frames, false, &"foot_r" if kick else &"fist_r", move.id, heavy)

static func _windup_pose(move: MoveData, guard: Dictionary, kick: bool) -> Dictionary:
	var pose: Dictionary = guard.duplicate(true)
	pose[&"root_x"] = -1.5
	pose[&"torso"] = float(guard[&"torso"]) + 9.0
	pose[&"head"] = float(guard[&"head"]) - 3.0
	if kick:
		pose[&"hip_r"] = 34.0
		pose[&"knee_r"] = 62.0
		pose[&"ankle_r"] = -8.0
		pose[&"hip_l"] = -12.0
		pose[&"knee_l"] = 20.0
		pose[&"shoulder_l"] = 32.0
		pose[&"elbow_l"] = -66.0
		pose[&"shoulder_r"] = 24.0
	else:
		pose[&"shoulder_r"] = 52.0
		pose[&"elbow_r"] = -118.0
		pose[&"wrist_r"] = 12.0
		pose[&"shoulder_l"] = 26.0
		pose[&"elbow_l"] = -94.0
		pose[&"hip_l"] = -16.0
		pose[&"knee_l"] = 22.0
		pose[&"hip_r"] = 20.0
		pose[&"knee_r"] = -4.0
	if move.damage >= 90 or move.causes_knockdown:
		pose[&"torso"] = float(pose[&"torso"]) + 5.0
		pose[&"root_x"] = -3.0
	return pose

static func _strike_pose(move: MoveData, guard: Dictionary, kick: bool) -> Dictionary:
	var pose: Dictionary = guard.duplicate(true)
	var crouch: bool = move.stance == MoveData.Stance.CROUCHING
	var air: bool = move.stance == MoveData.Stance.AIR
	var heavy: bool = move.damage >= 90 or move.causes_knockdown
	pose[&"root_x"] = 3.0 if not heavy else 5.0
	pose[&"torso"] = -7.0 + (10.0 if kick else -4.0)
	pose[&"head"] = 5.0
	pose[&"scale_x"] = 1.02 if heavy else 1.0
	if kick:
		pose[&"hip_r"] = -86.0
		if crouch:
			pose[&"hip_r"] = -80.0
		if air:
			pose[&"hip_r"] = -88.0
		pose[&"knee_r"] = 0.0
		pose[&"ankle_r"] = 0.0
		pose[&"hip_l"] = 18.0
		pose[&"knee_l"] = 16.0
		pose[&"shoulder_l"] = 42.0
		pose[&"elbow_l"] = -58.0
		pose[&"shoulder_r"] = 54.0
		pose[&"elbow_r"] = -42.0
		if crouch:
			pose[&"hip_r"] = -70.0
			pose[&"hip_l"] = -44.0
			pose[&"knee_l"] = 82.0
		if air:
			pose[&"hip_r"] = -90.0
			pose[&"hip_l"] = -58.0
			pose[&"knee_l"] = 96.0
		if move.causes_knockdown:
			pose[&"hip_r"] = -82.0
	else:
		pose[&"shoulder_r"] = -92.0
		pose[&"elbow_r"] = 0.0
		pose[&"wrist_r"] = 0.0
		pose[&"shoulder_l"] = 34.0
		pose[&"elbow_l"] = -92.0
		pose[&"hip_l"] = -18.0
		pose[&"knee_l"] = 20.0
		pose[&"hip_r"] = 22.0
		pose[&"knee_r"] = -2.0
		if crouch:
			pose[&"shoulder_r"] = -38.0
			pose[&"elbow_r"] = 0.0
			pose[&"shoulder_l"] = 28.0
			pose[&"elbow_l"] = -84.0
			pose[&"hip_l"] = -46.0
			pose[&"knee_l"] = 84.0
			pose[&"hip_r"] = -40.0
			pose[&"knee_r"] = 76.0
		if air:
			pose[&"shoulder_r"] = -94.0
			pose[&"hip_l"] = -48.0
			pose[&"knee_l"] = 86.0
			pose[&"hip_r"] = -34.0
			pose[&"knee_r"] = 64.0
	if heavy:
		pose[&"torso"] = float(pose[&"torso"]) - 5.0
		pose[&"head"] = 8.0
		pose[&"root_x"] = 6.0
	if String(move.id) == "special_qcf_heavy":
		pose[&"torso"] = -18.0
		pose[&"shoulder_r"] = -98.0
		pose[&"root_x"] = 7.0
		pose[&"scale_x"] = 1.04
	return pose

# -----------------------------------------------------------------------------
# Pose helpers.
# -----------------------------------------------------------------------------
static func _pose(overrides: Dictionary = {}) -> Dictionary:
	var pose: Dictionary = {
		&"pelvis_y": -48.0,
		&"root_x": 0.0, &"root_y": 0.0, &"body_rot": 0.0,
		&"scale_x": 1.0, &"scale_y": 1.0,
	}
	for key: StringName in FighterRig.JOINT_KEYS:
		pose[key] = 0.0
	for key: StringName in overrides:
		pose[key] = overrides[key]
	return pose

static func _stand_guard() -> Dictionary:
	return _pose({
		&"torso": -3.0, &"head": 3.0,
		&"shoulder_l": 16.0, &"elbow_l": -78.0, &"wrist_l": 4.0,
		&"shoulder_r": 10.0, &"elbow_r": -72.0, &"wrist_r": 2.0,
		&"hip_l": -6.0, &"knee_l": 8.0,
		&"hip_r": 8.0, &"knee_r": -4.0,
	})

static func _crouch_guard() -> Dictionary:
	return _pose({
		&"pelvis_y": -34.0,
		&"torso": 7.0, &"head": -4.0,
		&"shoulder_l": 22.0, &"elbow_l": -86.0, &"wrist_l": 4.0,
		&"shoulder_r": 16.0, &"elbow_r": -80.0, &"wrist_r": 2.0,
		&"hip_l": -48.0, &"knee_l": 86.0,
		&"hip_r": -42.0, &"knee_r": 78.0,
		&"ankle_l": -8.0, &"ankle_r": -6.0,
	})

static func _air_guard() -> Dictionary:
	return _pose({
		&"pelvis_y": -48.0,
		&"torso": -4.0, &"head": 2.0,
		&"shoulder_l": 30.0, &"elbow_l": -78.0,
		&"shoulder_r": 22.0, &"elbow_r": -72.0,
		&"hip_l": -52.0, &"knee_l": 92.0,
		&"hip_r": -38.0, &"knee_r": 70.0,
	})

static func _stance_guard(stance: MoveData.Stance) -> Dictionary:
	match stance:
		MoveData.Stance.CROUCHING:
			return _crouch_guard()
		MoveData.Stance.AIR:
			return _air_guard()
		_:
			return _stand_guard()

static func _lerp_pose(from_pose: Dictionary, to_pose: Dictionary, t: float) -> Dictionary:
	var clamped: float = clampf(t, 0.0, 1.0)
	var result: Dictionary = {}
	for key: StringName in FighterRig.JOINT_KEYS:
		result[key] = lerpf(float(from_pose.get(key, 0.0)), float(to_pose.get(key, 0.0)), clamped)
	for key: StringName in FighterRig.META_KEYS:
		result[key] = lerpf(float(from_pose.get(key, 0.0)), float(to_pose.get(key, 0.0)), clamped)
	# Preserve pelvis defaults when a pose omits the key.
	if not from_pose.has(&"pelvis_y") and not to_pose.has(&"pelvis_y"):
		result[&"pelvis_y"] = FighterRig.BASE_PELVIS_Y
	return result

static func _clip(
	id: StringName,
	frames: Array[Dictionary],
	loop: bool,
	strike_limb: StringName = &"",
	move_id: StringName = &"",
	heavy: bool = false
) -> AnimationClip:
	var clip: AnimationClip = AnimationClip.new()
	clip.id = id
	clip.frames = frames
	clip.loop = loop
	clip.strike_limb = strike_limb
	clip.move_id = move_id
	clip.heavy = heavy
	return clip

static func _ease_out(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)

static func _ease_in(t: float) -> float:
	return t * t
