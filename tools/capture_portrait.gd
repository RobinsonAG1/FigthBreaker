extends SceneTree

## Renders cutout-rig captures (not part of the game). Needs a real renderer,
## so run it WITHOUT --headless:
##   godot --path . -s tools/capture_portrait.gd -- <portrait.png> <poses.png>
##
## * <portrait.png>: P1 idle pose on a transparent 256x256 canvas.
## * <poses.png>:    two rows (P1, P2) of key poses for review.

const FIGHTER_SCENE: PackedScene = preload("res://fighters/fighter.tscn")
const CELL: Vector2i = Vector2i(256, 256)
const FEET: Vector2 = Vector2(128.0, 236.0)

## [label, kind, value]. kind: "pose" = visual override, "move" = active frame.
const POSES: Array = [
	["idle", "pose", &"idle"],
	["crouch", "pose", &"crouch_loop"],
	["block", "pose", &"block_high"],
	["jab", "move", MoveDatabase.KEY_STAND_LIGHT],
	["heavy", "move", MoveDatabase.KEY_STAND_HEAVY],
	["sweep", "move", MoveDatabase.KEY_CROUCH_HEAVY],
	["special", "move", MoveDatabase.KEY_SPECIAL],
	["win", "pose", &"win_pose"],
]

var _portrait_path: String = ""
var _poses_path: String = ""
var _viewports: Array[SubViewport] = []
var _frame: int = 0

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- <portrait.png> <poses.png>")
		quit(1)
		return
	_portrait_path = args[0]
	_poses_path = args[1]

func _make_cell(player: int, pose: Array) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = CELL
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(viewport)

	var fighter: Fighter = FIGHTER_SCENE.instantiate() as Fighter
	fighter.player_index = player
	fighter.player_color = CharacterPresets.accent_for_player(player)
	viewport.add_child(fighter)
	fighter.initialize_fighter(player, Vector2i.ZERO, GameConstants.STAGE_LEFT, GameConstants.STAGE_RIGHT)
	fighter.facing = 1
	fighter.position = FEET
	if String(pose[1]) == "move":
		var move: MoveData = MoveDatabase.get_by_id(pose[2])
		fighter.state_machine.force_transition(FighterStateId.Id.ATTACK, {"move": move})
		fighter.attack_frame = move.startup + 1
	else:
		fighter.set_visual_override(pose[2])
	fighter.refresh_visuals()
	fighter.position = FEET
	return viewport

func _process(_delta: float) -> bool:
	_frame += 1
	# Nodes added during _initialize are only ready once the loop runs.
	if _frame == 1:
		for player: int in [0, 1]:
			for pose: Array in POSES:
				_viewports.append(_make_cell(player, pose))
		return false
	if _frame < 6:
		return false
	var sheet := Image.create(CELL.x * POSES.size(), CELL.y * 2, false, Image.FORMAT_RGBA8)
	for i: int in range(_viewports.size()):
		var image: Image = _viewports[i].get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		var column: int = i % POSES.size()
		var row: int = i / POSES.size()
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, CELL), Vector2i(column * CELL.x, row * CELL.y))
		if i == 0:
			image.save_png(_portrait_path)
	sheet.save_png(_poses_path)
	print("saved %s and %s" % [_portrait_path, _poses_path])
	return true
