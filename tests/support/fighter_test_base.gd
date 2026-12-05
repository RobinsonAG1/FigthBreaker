class_name FighterTestBase
extends GutTest

const FIGHTER_SCENE: PackedScene = preload("res://fighters/fighter.tscn")
const ARENA_SCENE: PackedScene = preload("res://fight_scene.tscn")

var _clock: int = 0

func spawn_fighter(player_index: int = 0, x_units: int = -15000) -> Fighter:
	var fighter: Fighter = FIGHTER_SCENE.instantiate() as Fighter
	fighter.player_index = player_index
	fighter.player_color = Color(0.2, 0.65, 1.0) if player_index == 0 else Color(1.0, 0.35, 0.25)
	add_child_autofree(fighter)
	fighter.initialize_fighter(
		player_index,
		Vector2i(x_units, 0),
		GameConstants.STAGE_LEFT,
		GameConstants.STAGE_RIGHT
	)
	fighter.set_active(true)
	return fighter

func spawn_pair(gap_units: int = 40000) -> Array[Fighter]:
	var half: int = gap_units / 2
	var p1: Fighter = spawn_fighter(0, -half)
	var p2: Fighter = spawn_fighter(1, half)
	p1.opponent = p2
	p2.opponent = p1
	var pair: Array[Fighter] = [p1, p2]
	return pair

func spawn_arena() -> Arena:
	var arena: Arena = ARENA_SCENE.instantiate() as Arena
	add_child_autofree(arena)
	# Tests drive the arena manually, never through the scene tree clock.
	arena.set_physics_process(false)
	return arena

func step(fighter: Fighter, direction: Vector2i = Vector2i.ZERO, buttons: int = 0) -> void:
	_clock += 1
	if fighter.last_input == null:
		fighter.last_input = InputBuffer.new(fighter.buffer_window)
	fighter.last_input.push(_clock, direction, buttons)
	fighter.simulate(fighter.last_input)

func step_pair(
	p1: Fighter,
	p2: Fighter,
	d1: Vector2i = Vector2i.ZERO,
	b1: int = 0,
	d2: Vector2i = Vector2i.ZERO,
	b2: int = 0
) -> void:
	_clock += 1
	if p1.last_input == null:
		p1.last_input = InputBuffer.new(p1.buffer_window)
	if p2.last_input == null:
		p2.last_input = InputBuffer.new(p2.buffer_window)
	p1.last_input.push(_clock, d1, b1)
	p2.last_input.push(_clock, d2, b2)
	p1.simulate(p1.last_input)
	p2.simulate(p2.last_input)

func set_fighter_input(fighter: Fighter, direction: Vector2i, buttons: int = 0) -> void:
	if fighter.last_input == null:
		fighter.last_input = InputBuffer.new(fighter.buffer_window)
	fighter.last_input.clear()
	fighter.last_input.push(0, direction, buttons)

func rects_overlap(a: Rect2i, b: Rect2i) -> bool:
	return (
		a.position.x < b.position.x + b.size.x
		and a.position.x + a.size.x > b.position.x
		and a.position.y < b.position.y + b.size.y
		and a.position.y + a.size.y > b.position.y
	)
