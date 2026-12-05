extends SceneTree

## Temporary pose-sheet capture tool (not part of the game).
## Renders clips at specific frames in a grid so the rig can be reviewed.
##   godot --path . -s tools/capture_poses.gd

const FIGHTER_SCENE: PackedScene = preload("res://fighters/fighter.tscn")
const OUT_DIR: String = "C:/Users/robin/AppData/Local/Temp/opencode"

var _batch: int = 0
var _wait: int = 0
var _built: bool = false
var _entries: Array[Dictionary] = []

func _initialize() -> void:
	RenderingServer.set_default_clear_color(Color(0.10, 0.11, 0.14))

func _process(_delta: float) -> bool:
	if not _built:
		_built = true
		_entries = _build_entries()
		_spawn_batch()
		_wait = 3
		return false
	_wait -= 1
	if _wait > 0:
		return false
	if _batch == 0:
		_capture("fb_poses_attacks.png")
		_batch = 1
		_entries = _build_entries_b()
		_spawn_batch()
		_wait = 3
		return false
	if _batch == 1:
		_capture("fb_poses_states.png")
		_batch = 2
		return true
	return true

func _build_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var heavy: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_HEAVY)
	var special: MoveData = MoveDatabase.get_by_id(MoveDatabase.KEY_SPECIAL)
	var m := func(move: MoveData, label: String) -> Dictionary:
		return {
			"label": label,
			"clip": FighterAnimations.get_attack_clip(move),
			"frame": move.startup + 1,
			"player": 0,
		}
	entries.append(m.call(MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_LIGHT), "jab active"))
	entries.append(m.call(MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_MEDIUM), "straight active"))
	entries.append({
		"label": "hook windup",
		"clip": FighterAnimations.get_attack_clip(heavy),
		"frame": maxi(0, heavy.startup - 2),
		"player": 1,
	})
	entries.append(m.call(heavy, "hook active"))
	entries.append(m.call(special, "special active"))
	entries.append({
		"label": "kick active",
		"clip": FighterAnimations.get_clip(&"medium_kick"),
		"frame": 8,
		"player": 1,
	})
	entries.append({
		"label": "air heavy",
		"clip": FighterAnimations.get_clip(&"air_heavy_kick"),
		"frame": 9,
		"player": 0,
		"air": true,
	})
	entries.append({
		"label": "crouch heavy",
		"clip": FighterAnimations.get_clip(&"crouch_heavy_kick"),
		"frame": 12,
		"player": 1,
	})
	return entries

func _build_entries_b() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var add := func(id: StringName, frame: int, label: String, player: int = 0) -> Dictionary:
		return {"label": label, "clip": FighterAnimations.get_clip(id), "frame": frame, "player": player}
	entries.append(add.call(&"idle", 0, "idle"))
	entries.append(add.call(&"walk_forward", 2, "walk", 1))
	entries.append(add.call(&"crouch", 2, "crouch", 1))
	entries.append(add.call(&"block_high", 0, "block high"))
	entries.append(add.call(&"block_low", 0, "block low", 1))
	entries.append(add.call(&"hitstun_high", 0, "hitstun", 1))
	entries.append(add.call(&"knockdown", 22, "knockdown"))
	entries.append(add.call(&"win_pose", 3, "win pose", 1))
	return entries

func _spawn_batch() -> void:
	for child: Node in root.get_children():
		if child is Fighter:
			child.queue_free()
	for i: int in range(_entries.size()):
		var entry: Dictionary = _entries[i]
		var col: int = i % 4
		var row: int = i / 4
		var fighter: Fighter = FIGHTER_SCENE.instantiate() as Fighter
		fighter.player_index = int(entry["player"])
		fighter.player_color = Color(0.20, 0.65, 1.00) if int(entry["player"]) == 0 else Color(1.00, 0.35, 0.25)
		root.add_child(fighter)
		fighter.initialize_fighter(
			int(entry["player"]), Vector2i.ZERO,
			GameConstants.STAGE_LEFT, GameConstants.STAGE_RIGHT
		)
		fighter.position = Vector2(160.0 + 320.0 * col, 330.0 + 340.0 * row)
		fighter.facing = 1
		if bool(entry.get("air", false)):
			fighter.position.y -= 70.0
		var clip: AnimationClip = entry["clip"] as AnimationClip
		fighter.rig.apply_clip(clip, int(entry["frame"]), 1, false)
		var label: Label = Label.new()
		label.text = "%s  [%s #%d]" % [entry["label"], String(clip.id), int(entry["frame"])]
		label.position = fighter.position + Vector2(-36.0, -150.0)
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color(0.92, 0.94, 1.0))
		root.add_child(label)

func _capture(file_name: String) -> void:
	var image: Image = root.get_texture().get_image()
	if image == null:
		print("capture failed")
		return
	var path: String = OUT_DIR + "/" + file_name
	var err: int = image.save_png(path)
	print("capture %s -> %s (%s)" % [file_name, path, str(err == OK)])
