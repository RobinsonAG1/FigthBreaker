extends SceneTree

## Temporary visual capture tool (not part of the game).
## Run without --headless:
##   godot --path . -s tools/capture_visuals.gd

const ARENA_SCENE: PackedScene = preload("res://fight_scene.tscn")
const OUT_DIR: String = "C:/Users/robin/AppData/Local/Temp/opencode"

var _arena: Arena = null
var _frame: int = 0
var _captures: int = 0
var _pending: Array[Dictionary] = []

func _initialize() -> void:
	_arena = ARENA_SCENE.instantiate() as Arena
	root.add_child(_arena)

func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 4:
		_capture("fb_intro.png")
	if _frame == 10:
		_arena._begin_fight()
		_arena.p1.position_units = Vector2i(-7000, 0)
		_arena.p2.position_units = Vector2i(5500, 0)
		_arena.p1.nudge(Vector2i.ZERO)
		_arena.p2.nudge(Vector2i.ZERO)
		_arena.p1.facing = 1
		_arena.p2.facing = -1
		_arena.p1.state_machine.force_transition(
			FighterStateId.Id.ATTACK,
			{"move": MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_HEAVY)}
		)
		_arena.p1.attack_frame = 12
		_arena.p1.refresh_visuals()
		_arena.p2.state_machine.force_transition(FighterStateId.Id.HITSTUN, {
			"ticks": 12,
			"velocity": Vector2i.ZERO,
			"launch": 0,
			"knockdown": false,
		})
		_arena.p2.last_hit_low = false
		_arena.p2.refresh_visuals()
		_arena.camera.snap_to(_arena.p1.position, _arena.p2.position)
	if _frame == 12:
		_capture("fb_heavy.png")
	if _frame == 18:
		_arena.p2.state_machine.force_transition(FighterStateId.Id.KNOCKDOWN)
		_arena.p2.refresh_visuals()
		_arena.p2.state_tick = 20
		_arena.p2.refresh_visuals()
		_arena.p1.set_visual_override(&"win_pose")
	if _frame == 20:
		_capture("fb_knockdown.png")
	if _frame == 24:
		_arena.set_debug_visible(true)
		_arena.p1.set_visual_override(&"")
		_arena.p1.state_machine.force_transition(
			FighterStateId.Id.ATTACK,
			{"move": MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_MEDIUM)}
		)
		_arena.p1.attack_frame = 8
		_arena.p1.refresh_visuals()
	if _frame == 26:
		_capture("fb_debug.png")
	if _frame >= 30:
		return true
	return false

func _capture(file_name: String) -> void:
	var image: Image = root.get_texture().get_image()
	if image == null:
		print("capture failed: no image")
		return
	var path: String = OUT_DIR + "/" + file_name
	var err: int = image.save_png(path)
	print("capture %s -> %s (%s)" % [file_name, path, str(err == OK)])
	_captures += 1
