extends SceneTree

## Temporary calibration probe: prints the striking limb tip vs. hitbox for
## every move at its first active frame. Run with:
##   godot --headless --path . -s tools/probe_animation.gd

const FIGHTER_SCENE: PackedScene = preload("res://fighters/fighter.tscn")

var _tasks: Array[Dictionary] = []
var _current: Fighter = null
var _header_printed: String = ""

func _initialize() -> void:
	var ids: Array[StringName] = [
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
	for player_index: int in [0, 1]:
		for facing_sign: int in [1, -1]:
			for move_id: StringName in ids:
				_tasks.append({"player": player_index, "facing": facing_sign, "move": move_id})

func _process(_delta: float) -> bool:
	if _current == null:
		if _tasks.is_empty():
			return true
		var task: Dictionary = _tasks.pop_front()
		var header: String = "=== player %d facing %d ===" % [task["player"], task["facing"]]
		if header != _header_printed:
			_header_printed = header
			print(header)
		_current = FIGHTER_SCENE.instantiate() as Fighter
		_current.player_index = int(task["player"])
		_current.player_color = Color(0.2, 0.65, 1.0) if int(task["player"]) == 0 else Color(1.0, 0.35, 0.25)
		root.add_child(_current)
		_current.initialize_fighter(
			int(task["player"]), Vector2i.ZERO,
			GameConstants.STAGE_LEFT, GameConstants.STAGE_RIGHT
		)
		_current.set_active(true)
		_current.facing = int(task["facing"])
		_probe(task["move"] as StringName)
		_current.queue_free()
		_current = null
		return false
	_current.queue_free()
	_current = null
	return false

func _probe(move_id: StringName) -> void:
	var fighter: Fighter = _current
	var move: MoveData = MoveDatabase.get_by_id(move_id)
	fighter.state_machine.force_transition(FighterStateId.Id.ATTACK, {"move": move})
	fighter.attack_frame = move.startup + 1
	fighter.refresh_visuals()

	var hitbox: Rect2i = fighter.get_hitbox_rect()
	var tip: Vector2i = fighter.get_strike_tip_units()
	var pose: Dictionary = fighter.rig.get_pose_snapshot()
	var inside: bool = (
		tip.x >= hitbox.position.x and tip.x <= hitbox.position.x + hitbox.size.x
		and tip.y >= hitbox.position.y and tip.y <= hitbox.position.y + hitbox.size.y
	)
	var clip: AnimationClip = FighterAnimations.get_attack_clip(move)
	print(
		"%-20s clip=%s len=%d/%d tip=(%d,%d) hit=(%d,%d,%d,%d) inside=%s pelvis=%.1f" %
		[
			String(move_id), String(clip.id), clip.frame_count(), move.total_ticks(),
			tip.x, tip.y, hitbox.position.x, hitbox.position.y, hitbox.size.x, hitbox.size.y,
			str(inside), float(pose.get(&"pelvis_y", 0.0))
		]
	)
