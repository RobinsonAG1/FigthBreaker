extends SceneTree

## Temporary effect capture tool (not part of the game).
##   godot --path . -s tools/capture_effects.gd

const ARENA_SCENE: PackedScene = preload("res://fight_scene.tscn")
const OUT_DIR: String = "C:/Users/robin/AppData/Local/Temp/opencode"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena: Arena = ARENA_SCENE.instantiate() as Arena
	root.add_child(arena)
	await process_frame
	await process_frame

	arena._begin_fight()
	arena.set_physics_process(false)
	arena.p1.position_units = Vector2i(-3500, 0)
	arena.p2.position_units = Vector2i(2600, 0)
	arena.p1.facing = 1
	arena.p2.facing = -1
	arena.p1.refresh_visuals()
	arena.p2.refresh_visuals()
	arena.camera.snap_to(arena.p1.position, arena.p2.position)
	arena.p1.state_machine.force_transition(
		FighterStateId.Id.ATTACK,
		{"move": MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_HEAVY)}
	)
	arena.p1.attack_frame = MoveDatabase.get_by_id(MoveDatabase.KEY_STAND_HEAVY).startup

	for i: int in range(4):
		arena._physics_process(1.0 / 60.0)
	await process_frame
	await process_frame
	_capture("fb_effect_hit.png")

	# Let the spark age a little, then catch the dust on a jump.
	for i: int in range(4):
		arena._physics_process(1.0 / 60.0)
	await process_frame
	_capture("fb_effect_age.png")

	arena.p1.state_machine.force_transition(FighterStateId.Id.JUMP, {"horizontal": 0})
	for i: int in range(1):
		arena._physics_process(1.0 / 60.0)
	await process_frame
	await process_frame
	_capture("fb_effect_dust.png")
	quit()

func _capture(file_name: String) -> void:
	var image: Image = root.get_texture().get_image()
	if image == null:
		print("capture failed")
		return
	var path: String = OUT_DIR + "/" + file_name
	var err: int = image.save_png(path)
	print("capture %s -> %s (%s)" % [file_name, path, str(err == OK)])
