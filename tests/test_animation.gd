extends FighterTestBase

## Phase 2.5 animation tests.
##
## These tests never trust the view: every assertion derives its expectation
## from MoveData or from the animation tables, so an animation cannot silently
## drift away from the simulation timing.

const MANDATORY_CLIPS: Array[StringName] = [
	&"idle", &"walk_forward", &"walk_back", &"crouch", &"crouch_loop",
	&"jump_up", &"jump_forward", &"jump_back",
	&"light_punch", &"light_kick", &"medium_punch", &"medium_kick",
	&"heavy_punch", &"heavy_kick",
	&"crouch_light_punch", &"crouch_light_kick",
	&"crouch_medium_punch", &"crouch_medium_kick",
	&"crouch_heavy_punch", &"crouch_heavy_kick",
	&"air_light_punch", &"air_light_kick",
	&"air_medium_punch", &"air_medium_kick",
	&"air_heavy_punch", &"air_heavy_kick",
	&"special_punch", &"special_kick",
	&"block_high", &"block_low", &"hitstun_high", &"hitstun_low",
	&"knockdown", &"win_pose", &"lose_pose", &"intro",
]

const REQUIRED_PIECES: Array[StringName] = [
	&"head", &"hair", &"accessory", &"torso", &"pelvis",
	&"upper_arm_l", &"forearm_l", &"fist_l",
	&"upper_arm_r", &"forearm_r", &"fist_r",
	&"thigh_l", &"shin_l", &"foot_l",
	&"thigh_r", &"shin_r", &"foot_r",
]

const MOVE_IDS: Array[StringName] = [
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

func _force_active_attack(fighter: Fighter, move: MoveData, frame: int = -1) -> void:
	fighter.state_machine.force_transition(FighterStateId.Id.ATTACK, {"move": move})
	fighter.attack_frame = move.startup + 1 if frame < 0 else frame
	fighter.refresh_visuals()

func _pose_distance(a: Dictionary, b: Dictionary) -> float:
	var total: float = 0.0
	for key: StringName in FighterRig.JOINT_KEYS:
		total += absf(float(a.get(key, 0.0)) - float(b.get(key, 0.0)))
	total += absf(float(a.get(&"pelvis_y", 0.0)) - float(b.get(&"pelvis_y", 0.0)))
	total += absf(float(a.get(&"root_x", 0.0)) - float(b.get(&"root_x", 0.0)))
	return total

func _point_inside(point: Vector2i, rect: Rect2i) -> bool:
	return (
		point.x >= rect.position.x and point.x <= rect.position.x + rect.size.x
		and point.y >= rect.position.y and point.y <= rect.position.y + rect.size.y
	)

# -----------------------------------------------------------------------------
# Tables.
# -----------------------------------------------------------------------------
func test_every_mandatory_animation_exists_with_frames() -> void:
	for id: StringName in MANDATORY_CLIPS:
		assert_true(FighterAnimations.has_animation(id), "missing animation %s" % String(id))
		var clip: AnimationClip = FighterAnimations.get_clip(id)
		assert_not_null(clip, "null clip %s" % String(id))
		if clip == null:
			continue
		assert_gt(clip.frame_count(), 0, "animation %s has no frames" % String(id))
		for frame_index: int in range(clip.frame_count()):
			assert_false(
				clip.pose_at(frame_index).is_empty(),
				"animation %s frame %d has an empty pose" % [String(id), frame_index]
			)

func test_idle_walk_and_crouch_use_expected_frame_counts() -> void:
	var idle: AnimationClip = FighterAnimations.get_clip(&"idle")
	assert_between(idle.frame_count(), 8, 12, "idle must have 8-12 frames")
	assert_eq(FighterAnimations.get_clip(&"walk_forward").frame_count(), 8)
	assert_eq(FighterAnimations.get_clip(&"walk_back").frame_count(), 8)
	assert_eq(FighterAnimations.get_clip(&"crouch").frame_count(), 3, "crouch transition is 3 frames")
	assert_gt(FighterAnimations.get_clip(&"crouch_loop").frame_count(), 0)
	assert_true(FighterAnimations.get_clip(&"crouch_loop").loop)

func test_jump_animations_cover_the_full_integer_arc() -> void:
	for id: StringName in [&"jump_up", &"jump_forward", &"jump_back"]:
		var clip: AnimationClip = FighterAnimations.get_clip(id)
		assert_eq(clip.frame_count(), 41, "jump airtime is 41 ticks")

func test_unknown_animation_reports_an_error_and_returns_null() -> void:
	var clip: AnimationClip = FighterAnimations.get_clip(&"animation_that_does_not_exist")
	assert_null(clip)
	assert_push_error("unknown animation")

# -----------------------------------------------------------------------------
# Attack timing: the table is generated from MoveData and must match exactly.
# -----------------------------------------------------------------------------
func test_attack_clip_length_matches_move_data_exactly() -> void:
	for move_id: StringName in MOVE_IDS:
		var move: MoveData = MoveDatabase.get_by_id(move_id)
		var clip: AnimationClip = FighterAnimations.get_attack_clip(move)
		assert_not_null(clip, "move %s has no clip" % String(move_id))
		if clip == null:
			continue
		assert_eq(
			clip.frame_count(), move.total_ticks(),
			"clip length must equal startup+active+recovery for %s" % String(move_id)
		)
		assert_eq(clip.id, move.animation, "clip id must match MoveData.animation")
		assert_eq(clip.move_id, move.id)

func test_active_pose_differs_from_startup_and_idle() -> void:
	var idle_pose: Dictionary = FighterAnimations.get_clip(&"idle").pose_at(0)
	for move_id: StringName in MOVE_IDS:
		var move: MoveData = MoveDatabase.get_by_id(move_id)
		var clip: AnimationClip = FighterAnimations.get_attack_clip(move)
		if clip == null:
			continue
		var first_active: int = move.startup + 1
		var before_active: Dictionary = clip.pose_at(first_active - 1)
		var active: Dictionary = clip.pose_at(first_active)
		assert_gt(
			_pose_distance(active, before_active), 8.0,
			"%s must visibly snap into its active pose" % String(move_id)
		)
		assert_gt(
			_pose_distance(active, idle_pose), 8.0,
			"%s active pose must differ from idle" % String(move_id)
		)

func test_recovery_is_slower_than_startup_for_heavy_moves() -> void:
	var heavy: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_HEAVY)
	var light: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_LIGHT)
	assert_gt(heavy.startup, light.startup, "heavy attacks need more anticipation")
	assert_gt(heavy.recovery, light.recovery, "heavy attacks need slower recovery")
	assert_gt(heavy.hitbox.size.x, light.hitbox.size.x, "heavy attacks need more reach")

func test_heavy_clips_are_flagged_for_smear_and_shake() -> void:
	assert_true(FighterAnimations.get_clip(&"heavy_punch").heavy)
	assert_true(FighterAnimations.get_clip(&"special_punch").heavy)
	assert_false(FighterAnimations.get_clip(&"light_punch").heavy)

# -----------------------------------------------------------------------------
# Strike alignment: limb tip must be inside the active hitbox, both facings.
# -----------------------------------------------------------------------------
func test_strike_tip_is_inside_hitbox_on_first_active_frame() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	for move_id: StringName in MOVE_IDS:
		var move: MoveData = MoveDatabase.get_by_id(move_id)
		for facing_sign: int in [1, -1]:
			fighter.facing = facing_sign
			_force_active_attack(fighter, move)
			var hitbox: Rect2i = fighter.get_hitbox_rect()
			var tip: Vector2i = fighter.get_strike_tip_units()
			assert_gt(hitbox.size.x, 0, "%s must expose a hitbox" % String(move_id))
			assert_true(
				_point_inside(tip, hitbox),
				"%s facing %d: tip %s must be inside hitbox %s" % [
					String(move_id), facing_sign, str(tip), str(hitbox)
				]
			)

func test_striking_limb_extends_beyond_the_pushbox() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	for move_id: StringName in MOVE_IDS:
		var move: MoveData = MoveDatabase.get_by_id(move_id)
		fighter.facing = 1
		_force_active_attack(fighter, move)
		var tip: Vector2i = fighter.get_strike_tip_units()
		assert_gt(
			absi(tip.x - fighter.position_units.x),
			GameConstants.PUSHBOX_HALF_WIDTH,
			"%s must visibly exceed the pushbox" % String(move_id)
		)

# -----------------------------------------------------------------------------
# Rig integrity and clean pose resets.
# -----------------------------------------------------------------------------
func test_rig_exposes_every_required_piece() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	assert_not_null(fighter.rig)
	assert_true(fighter.rig.validate(), "the rig must validate without missing joints or pieces")
	for piece: StringName in FighterRig.REQUIRED_PIECES:
		assert_true(fighter.rig.has_piece(piece), "rig is missing piece %s" % String(piece))

func test_p1_and_p2_have_distinct_silhouettes_and_pieces() -> void:
	var p1: Fighter = spawn_fighter(0, 0)
	var p2: Fighter = spawn_fighter(1, 0)
	assert_true(p1.rig.has_piece(&"sash"), "P1 keeps the red sash")
	assert_false(p1.rig.has_piece(&"shoulder_pad_l"), "P1 is not the armoured brawler")
	assert_true(p2.rig.has_piece(&"shoulder_pad_l"), "P2 carries metal shoulder pads")
	assert_true(p2.rig.has_piece(&"shoulder_pad_r"))
	assert_false(p2.rig.has_piece(&"sash"), "P2 does not wear the sash")

func test_pose_resets_cleanly_between_animations() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	var idle: AnimationClip = FighterAnimations.get_clip(&"idle")
	fighter.rig.apply_clip(idle, 0, 1, false)
	var baseline: Dictionary = fighter.rig.get_pose_snapshot()

	var heavy: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_HEAVY)
	var attack: AnimationClip = FighterAnimations.get_attack_clip(heavy)
	fighter.rig.apply_clip(attack, heavy.startup + 1, 1, true)
	var attack_snapshot: Dictionary = fighter.rig.get_pose_snapshot()
	assert_gt(_pose_distance(attack_snapshot, baseline), 8.0, "attack must actually move the rig")

	fighter.rig.apply_clip(idle, 0, 1, false)
	var restored: Dictionary = fighter.rig.get_pose_snapshot()
	for key: StringName in FighterRig.JOINT_KEYS:
		assert_almost_eq(
			float(restored[key]), float(baseline[key]), 0.001,
			"joint %s must return to its idle value" % String(key)
		)
	assert_almost_eq(float(restored[&"pelvis_y"]), float(baseline[&"pelvis_y"]), 0.001)
	assert_almost_eq(float(restored[&"root_x"]), float(baseline[&"root_x"]), 0.001)
	assert_almost_eq(float(restored[&"scale_x"]), float(baseline[&"scale_x"]), 0.001)

# -----------------------------------------------------------------------------
# Fighter drives the frame; the rig never decides timing.
# -----------------------------------------------------------------------------
func test_simulation_frame_maps_directly_to_animation_frame() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	var move: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_MEDIUM)
	fighter.state_machine.force_transition(FighterStateId.Id.ATTACK, {"move": move})
	assert_eq(fighter.get_animation_name(), &"medium_punch")
	assert_eq(fighter.get_animation_frame(), 0)
	for _i: int in range(move.total_ticks() - 1):
		step(fighter, Vector2i.ZERO, 0)
		assert_eq(fighter.attack_frame, fighter.get_animation_frame())
		if fighter.get_state_id() != FighterStateId.Id.ATTACK:
			break

func test_state_animation_names_cover_every_state() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	fighter.state_machine.force_transition(FighterStateId.Id.HITSTUN, {
		"ticks": 4, "velocity": Vector2i.ZERO, "launch": 0, "knockdown": false,
	})
	fighter.refresh_visuals()
	assert_eq(fighter.get_animation_name(), &"hitstun_high")

	fighter.last_hit_low = true
	fighter.refresh_visuals()
	assert_eq(fighter.get_animation_name(), &"hitstun_low")

	fighter.state_machine.force_transition(FighterStateId.Id.KNOCKDOWN)
	fighter.refresh_visuals()
	assert_eq(fighter.get_animation_name(), &"knockdown")

	fighter.set_visual_override(&"win_pose")
	assert_eq(fighter.get_animation_name(), &"win_pose")
	fighter.set_visual_override(&"intro")
	assert_eq(fighter.get_animation_name(), &"intro")
	fighter.clear_visual_override()
	assert_ne(fighter.get_animation_name(), &"intro")

# -----------------------------------------------------------------------------
# The rig must be replaceable by a sprite sheet without touching combat logic.
# -----------------------------------------------------------------------------
func test_sprite_sheet_mode_swaps_the_visual_layer_only() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	var image: Image = Image.create(64, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.9, 0.8, 0.2, 1.0))
	var config: FighterVisualConfig = FighterVisualConfig.new()
	config.mode = FighterVisualConfig.Mode.SPRITE_SHEET
	config.sprite_sheet = ImageTexture.create_from_image(image)
	config.hframes = 8
	config.vframes = 1
	config.animation_frames = {"idle": 0}
	config.frame_lengths = {"idle": 8}
	fighter.visual_config = config
	fighter.refresh_visuals()
	assert_true(fighter.sheet.visible, "sheet mode shows the sprite sheet")
	assert_false(fighter.rig.visible, "sheet mode hides the cutout rig")

	var move: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_LIGHT)
	_force_active_attack(fighter, move)
	assert_true(fighter.attack_is_active(), "combat timing is unaffected by the visual mode")
	assert_gt(fighter.get_hitbox_rect().size.x, 0)

	config.mode = FighterVisualConfig.Mode.RIGGED
	fighter.refresh_visuals()
	assert_true(fighter.rig.visible, "rig mode restores the cutout rig")
	assert_false(fighter.sheet.visible)

func test_sprite_sheet_frame_map_drives_frames_per_tick() -> void:
	var fighter: Fighter = spawn_fighter(0, 0)
	var image: Image = Image.create(160, 8, false, Image.FORMAT_RGBA8)
	var config: FighterVisualConfig = FighterVisualConfig.new()
	config.mode = FighterVisualConfig.Mode.SPRITE_SHEET
	config.sprite_sheet = ImageTexture.create_from_image(image)
	config.hframes = 20
	config.vframes = 1
	# The idle rig clip has 10 frames; this timeline is longer and must not be cut.
	var idle_timeline := PackedInt32Array()
	for i: int in range(18):
		idle_timeline.append(i)
	config.frame_map = {
		"idle": idle_timeline,
		"light_punch": PackedInt32Array([2, 3, 4]),
	}
	fighter.visual_config = config

	fighter.tick_index = 13 - fighter.player_index * 2
	fighter.refresh_visuals()
	assert_eq(fighter.get_animation_name(), &"idle")
	assert_eq(fighter.sheet.frame, 13, "looping timelines use the unwrapped tick")
	fighter.tick_index = 20 - fighter.player_index * 2
	fighter.refresh_visuals()
	assert_eq(fighter.sheet.frame, 2, "looping timelines wrap at their own length")

	var move: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_LIGHT)
	_force_active_attack(fighter, move)
	fighter.refresh_visuals()
	assert_eq(fighter.sheet.frame, 4, "one-shot timelines hold their last frame")
