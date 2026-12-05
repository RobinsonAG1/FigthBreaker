class_name FighterRig
extends Node2D

## Articulated cutout rig. Every visible body part is a Sprite2D attached to a
## rotating Node2D joint, so shoulders, elbows, hips and knees can be posed
## independently. Poses come from AnimationClip tables (one table per tick).

const BASE_PELVIS_Y: float = -48.0

const JOINT_KEYS: Array[StringName] = [
	&"torso", &"head",
	&"shoulder_l", &"elbow_l", &"wrist_l",
	&"shoulder_r", &"elbow_r", &"wrist_r",
	&"hip_l", &"knee_l", &"ankle_l",
	&"hip_r", &"knee_r", &"ankle_r",
]

const META_KEYS: Array[StringName] = [
	&"pelvis_y", &"root_x", &"root_y",
	&"body_rot", &"scale_x", &"scale_y",
]

const LIMB_KEYS: Array[StringName] = [
	&"fist_l", &"fist_r", &"foot_l", &"foot_r",
]

## Every fighter must ship these pieces regardless of its accessory set.
## validate() reports any hole with push_error so tests fail loudly instead of
## the game drawing an invisible limb.
const REQUIRED_PIECES: Array[StringName] = [
	&"head", &"hair", &"accessory", &"torso", &"pelvis",
	&"upper_arm_l", &"forearm_l", &"fist_l",
	&"upper_arm_r", &"forearm_r", &"fist_r",
	&"thigh_l", &"shin_l", &"foot_l",
	&"thigh_r", &"shin_r", &"foot_r",
]

var player_index: int = 0
var primary_color: Color = Color(0.2, 0.65, 1.0)

var _fighter: Fighter = null
var _joints: Dictionary = {}
var _pieces: Dictionary = {}
var _pelvis: Node2D = null
var _facing: int = 1
var _current_clip: StringName = &""
var _current_frame: int = 0
var _strike_limb: StringName = &"fist_r"
var _smear_points: Array[Vector2] = []
var _flash_material: ShaderMaterial = null

const FLASH_SHADER: String = """
shader_type canvas_item;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// COLOR ya incluye el modulate del nodo: multiplicarlo de nuevo oscurece
	// el arte (especialmente los spritesheets del usuario).
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
"""

# -----------------------------------------------------------------------------
# Construction.
# -----------------------------------------------------------------------------
func setup(fighter: Fighter, index: int, color: Color) -> void:
	_fighter = fighter
	player_index = index
	primary_color = color
	for child: Node in get_children():
		remove_child(child)
		child.free()
	_joints.clear()
	_pieces.clear()
	_smear_points.clear()
	_ensure_flash_material()

	var data: Dictionary = FighterRigTextures.build(player_index, color)
	var textures: Dictionary = data["textures"]
	var sizes: Dictionary = data["sizes"]
	var is_p2: bool = player_index == 1

	_pelvis = _make_joint(&"pelvis", null, Vector2(0.0, BASE_PELVIS_Y))
	_add_piece(&"pelvis", _pelvis, textures[&"pelvis"], sizes[&"pelvis"], Vector2(-18.0, -11.0), 2)

	var torso: Node2D = _make_joint(&"torso", _pelvis, Vector2(0.0, -2.0))
	var torso_size: Vector2i = sizes[&"torso"]
	_add_piece(&"torso", torso, textures[&"torso"], torso_size, Vector2(float(-torso_size.x) * 0.5, float(-torso_size.y)), 3)

	if is_p2:
		# Kaze's long violet scarf streams behind the torso (visual only).
		var tail_size: Vector2i = sizes[&"scarf_tail"]
		var tail: Sprite2D = _add_piece(
			&"scarf_tail", torso, textures[&"scarf_tail"], tail_size,
			Vector2(-44.0, float(-torso_size.y) - 6.0), 0
		)
		tail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# Head + hair + player-specific accessory.
	var head_joint: Node2D = _make_joint(&"head", torso, Vector2(0.0, float(-torso_size.y) + 2.0))
	var head_size: Vector2i = sizes[&"head"]
	var hair_size: Vector2i = sizes[&"hair"]
	var accessory_size: Vector2i = sizes[&"accessory"]
	var hair: Sprite2D = _add_piece(
		&"hair", head_joint, textures[&"hair"], hair_size,
		Vector2(float(-hair_size.x) * 0.5, float(-head_size.y) - 4.0), 1
	)
	hair.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var accessory: Sprite2D = _add_piece(
		&"accessory", head_joint, textures[&"accessory"], accessory_size,
		# P1: Ryuro's topknot sits on the crown, above the hair line.
		Vector2(float(-accessory_size.x) * 0.5 - 2.0, -42.0) if not is_p2 else Vector2(-20.0, -18.0),
		4
	)
	accessory.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_add_piece(&"head", head_joint, textures[&"head"], head_size, Vector2(float(-head_size.x) * 0.5, float(-head_size.y)), 3)

	# Arms. The right arm is the default striking arm, the left stays guarding.
	var shoulder_x: float = 18.0 if is_p2 else 15.0
	var shoulder_y: float = 40.0 if is_p2 else 38.0
	var upper_size: Vector2i = sizes[&"upper_arm"]
	var forearm_size: Vector2i = sizes[&"forearm"]
	var fist_size: Vector2i = sizes[&"fist"]
	for side: int in [0, 1]:
		var suffix: String = "l" if side == 0 else "r"
		var sign_x: float = -1.0 if side == 0 else 1.0
		var shoulder: Node2D = _make_joint(
			StringName("shoulder_" + suffix), torso,
			Vector2(sign_x * shoulder_x, -shoulder_y)
		)
		_add_piece(
			StringName("upper_arm_" + suffix), shoulder, textures[&"upper_arm"], upper_size,
			Vector2(float(-upper_size.x) * 0.5, 0.0), 3 if side == 0 else 5
		)
		var elbow: Node2D = _make_joint(
			StringName("elbow_" + suffix), shoulder, Vector2(0.0, float(upper_size.y))
		)
		_add_piece(
			StringName("forearm_" + suffix), elbow, textures[&"forearm"], forearm_size,
			Vector2(float(-forearm_size.x) * 0.5, 0.0), 3 if side == 0 else 5
		)
		var wrist: Node2D = _make_joint(
			StringName("wrist_" + suffix), elbow, Vector2(0.0, float(forearm_size.y))
		)
		_add_piece(
			StringName("fist_" + suffix), wrist, textures[&"fist"], fist_size,
			Vector2(float(-fist_size.x) * 0.5, float(-fist_size.y) * 0.5), 4 if side == 0 else 6
		)
		if is_p2:
			# Metal shoulder pad, part of the brawler silhouette.
			var pad_size: Vector2i = sizes[&"shoulder_pad"]
			var pad: Sprite2D = _add_piece(
				StringName("shoulder_pad_" + suffix), shoulder, textures[&"shoulder_pad"], pad_size,
				Vector2(float(-pad_size.x) * 0.5, -6.0), 2
			)
			pad.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# Legs.
	var hip_x: float = 10.0 if is_p2 else 8.0
	var thigh_size: Vector2i = sizes[&"thigh"]
	var shin_size: Vector2i = sizes[&"shin"]
	var foot_size: Vector2i = sizes[&"foot"]
	for side: int in [0, 1]:
		var suffix: String = "l" if side == 0 else "r"
		var sign_x: float = -1.0 if side == 0 else 1.0
		var hip: Node2D = _make_joint(
			StringName("hip_" + suffix), _pelvis,
			Vector2(sign_x * hip_x, -4.0)
		)
		_add_piece(
			StringName("thigh_" + suffix), hip, textures[&"thigh"], thigh_size,
			Vector2(float(-thigh_size.x) * 0.5, 0.0), 1
		)
		var knee: Node2D = _make_joint(
			StringName("knee_" + suffix), hip, Vector2(0.0, float(thigh_size.y))
		)
		_add_piece(
			StringName("shin_" + suffix), knee, textures[&"shin"], shin_size,
			Vector2(float(-shin_size.x) * 0.5, 0.0), 1
		)
		var ankle: Node2D = _make_joint(
			StringName("ankle_" + suffix), knee, Vector2(0.0, float(shin_size.y))
		)
		_add_piece(
			StringName("foot_" + suffix), ankle, textures[&"foot"], foot_size,
			Vector2(-3.0, float(-foot_size.y)), 2
		)

	if not is_p2:
		# Ryuro's teal obi tail hanging from the belt.
		var sash_size: Vector2i = sizes[&"sash"]
		_add_piece(
			&"sash", _pelvis, textures[&"sash"], sash_size,
			Vector2(9.0, -5.0), 4
		)

	reset_all_joints()
	set_facing(1)
	validate()

## Returns true when every required joint and piece exists. Missing entries are
## reported through push_error so a broken silhouette never ships silently.
func validate() -> bool:
	var ok: bool = true
	if _pelvis == null:
		push_error("FighterRig: missing pelvis joint")
		ok = false
	for key: StringName in JOINT_KEYS:
		if not _joints.has(key):
			push_error("FighterRig: missing joint '%s'" % String(key))
			ok = false
	for piece: StringName in REQUIRED_PIECES:
		var sprite: Sprite2D = _pieces.get(piece, null) as Sprite2D
		if sprite == null:
			push_error("FighterRig: missing piece '%s'" % String(piece))
			ok = false
		elif sprite.texture == null:
			push_error("FighterRig: piece '%s' has no texture" % String(piece))
			ok = false
		elif sprite.texture.get_width() <= 0 or sprite.texture.get_height() <= 0:
			push_error("FighterRig: piece '%s' has an empty texture" % String(piece))
			ok = false
	return ok

func _make_joint(key: StringName, parent: Node2D, local_position: Vector2) -> Node2D:
	var joint: Node2D = Node2D.new()
	joint.name = String(key).to_pascal_case()
	joint.position = local_position
	if parent == null:
		add_child(joint)
	else:
		parent.add_child(joint)
	_joints[key] = joint
	return joint

func _ensure_flash_material() -> void:
	if _flash_material != null:
		return
	var shader: Shader = Shader.new()
	shader.code = FLASH_SHADER
	_flash_material = ShaderMaterial.new()
	_flash_material.shader = shader
	_flash_material.set_shader_parameter("flash", 0.0)

func get_flash_material() -> ShaderMaterial:
	_ensure_flash_material()
	return _flash_material

## 0 = normal colours, 1 = solid white silhouette (hit flash).
func set_flash(amount: float) -> void:
	if _flash_material == null:
		return
	_flash_material.set_shader_parameter("flash", clampf(amount, 0.0, 1.0))

func _add_piece(
	key: StringName,
	parent: Node2D,
	texture: Texture2D,
	_size: Vector2i,
	offset: Vector2,
	z: int
) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = String(key).to_pascal_case()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = offset
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = z
	sprite.material = _flash_material
	parent.add_child(sprite)
	_pieces[key] = sprite
	return sprite

func set_facing(facing_sign: int) -> void:
	_facing = -1 if facing_sign < 0 else 1
	scale = Vector2(float(_facing) * absf(scale.x), scale.y)

func reset_all_joints() -> void:
	for key: StringName in JOINT_KEYS:
		if _joints.has(key):
			(_joints[key] as Node2D).rotation = 0.0
	if _pelvis != null:
		_pelvis.position = Vector2(0.0, BASE_PELVIS_Y)

# -----------------------------------------------------------------------------
# Playback (Fighter decides the frame).
# -----------------------------------------------------------------------------
func apply_clip(clip: AnimationClip, frame: int, facing_sign: int, smear_active: bool = false) -> void:
	if clip == null or not clip.has_frames():
		push_error("FighterRig: tried to play an animation without frames")
		return
	apply_pose(clip.pose_at(frame), facing_sign, clip.id, frame, clip.strike_limb, smear_active)

func apply_pose(
	pose: Dictionary,
	facing_sign: int,
	clip_id: StringName = &"",
	frame: int = 0,
	strike_limb: StringName = &"fist_r",
	smear_active: bool = false
) -> void:
	if _pelvis == null:
		return
	reset_all_joints()
	_facing = -1 if facing_sign < 0 else 1

	var pelvis_y: float = float(pose.get(&"pelvis_y", BASE_PELVIS_Y))
	_pelvis.position = Vector2(0.0, pelvis_y)

	for key: StringName in JOINT_KEYS:
		var joint: Node2D = _joints.get(key, null) as Node2D
		if joint == null:
			continue
		joint.rotation = deg_to_rad(float(pose.get(key, 0.0)))

	var scale_x: float = float(pose.get(&"scale_x", 1.0))
	var scale_y: float = float(pose.get(&"scale_y", 1.0))
	scale = Vector2(float(_facing) * scale_x, scale_y)
	position = Vector2(float(pose.get(&"root_x", 0.0)), float(pose.get(&"root_y", 0.0)))
	rotation = deg_to_rad(float(pose.get(&"body_rot", 0.0)))

	_current_clip = clip_id
	_current_frame = frame
	if LIMB_KEYS.has(strike_limb):
		_strike_limb = strike_limb

	if smear_active:
		var tip: Vector2 = get_limb_tip_rig_local_px(_strike_limb)
		_smear_points.append(tip)
		if _smear_points.size() > 5:
			_smear_points.remove_at(0)
	else:
		_smear_points.clear()
	queue_redraw()

## Fighter-local pixel position of the striking limb tip (already mirrored by
## facing). Convert with Fighter.get_strike_tip_units() for hitbox tests.
func get_strike_tip_local_px() -> Vector2:
	return _tip_local_px(_strike_limb)

func get_limb_tip_local_px(limb: StringName) -> Vector2:
	if not LIMB_KEYS.has(limb):
		return Vector2.ZERO
	return _tip_local_px(limb)

func _tip_local_px(limb: StringName) -> Vector2:
	if _fighter == null:
		return Vector2.ZERO
	var piece: Sprite2D = _pieces.get(limb, null) as Sprite2D
	if piece == null:
		return Vector2.ZERO
	var world: Vector2 = piece.global_position
	return _fighter.to_local(world)

## Same point in Rig-local coordinates, used by the smear drawing.
func get_limb_tip_rig_local_px(limb: StringName) -> Vector2:
	var piece: Sprite2D = _pieces.get(limb, null) as Sprite2D
	if piece == null:
		return Vector2.ZERO
	return to_local(piece.global_position)

func has_piece(piece_name: StringName) -> bool:
	return _pieces.has(piece_name)

func get_current_animation() -> StringName:
	return _current_clip

func get_current_frame() -> int:
	return _current_frame

func get_pose_snapshot() -> Dictionary:
	var snapshot: Dictionary = {}
	for key: StringName in JOINT_KEYS:
		var joint: Node2D = _joints.get(key, null) as Node2D
		snapshot[key] = rad_to_deg(joint.rotation) if joint != null else 0.0
	snapshot[&"pelvis_y"] = _pelvis.position.y if _pelvis != null else BASE_PELVIS_Y
	snapshot[&"root_x"] = position.x
	snapshot[&"root_y"] = position.y
	snapshot[&"body_rot"] = rad_to_deg(rotation)
	snapshot[&"scale_x"] = absf(scale.x)
	snapshot[&"scale_y"] = scale.y
	return snapshot

func _draw() -> void:
	if _smear_points.size() < 2:
		return
	var color := Color(primary_color.lightened(0.35), 0.85)
	for i: int in range(1, _smear_points.size()):
		var t: float = float(i) / float(_smear_points.size())
		var sz: float = maxf(2.0, 6.0 * t)
		var p: Vector2 = _smear_points[i]
		var snapped := Vector2(floorf(p.x / 2.0) * 2.0, floorf(p.y / 2.0) * 2.0)
		draw_rect(Rect2(snapped.x - sz * 0.5, snapped.y - sz * 0.5, sz, sz), Color(color.r, color.g, color.b, 0.18 * t), true)
