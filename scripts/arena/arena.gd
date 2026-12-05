class_name Arena
extends Node2D

## Round controller and fixed-tick driver.
##
## Tick order inside FIGHT (deterministic):
##   1. poll inputs -> push one InputFrame per fighter
##   2. hitstop check (simulation frozen, inputs still buffered)
##   3. P1.simulate(), then P2.simulate()   (manual integer physics)
##   4. resolve pushboxes (integer AABBs)
##   5. resolve both hitboxes against both hurtboxes (trades allowed)
##   6. combo bookkeeping, timer, KO/time-over checks
##
## The Arena is the only node that calls Fighter.simulate(), so the ordering
## never depends on scene tree process order.

signal round_started(round_number: int)
signal match_finished(winner_index: int)

const FIGHTER_SCENE: PackedScene = preload("res://fighters/fighter.tscn")
const RESULTS_SCREEN_SCENE: PackedScene = preload("res://scenes/ui/results_screen.tscn")

@onready var fighters_root: Node2D = $Fighters
@onready var effects_root: Node2D = $Effects
@onready var camera: CameraController = $Camera
@onready var hud: Hud = $HUDLayer/HUD
@onready var debug_world: DebugWorld = $DebugWorld
@onready var debug_layer: CanvasLayer = $DebugLayer
@onready var debug_overlay: DebugOverlay = $DebugLayer/DebugOverlay

var input_source: InputSource = LocalInputSource.new()

var p1: Fighter = null
var p2: Fighter = null

var match_state: int = MatchStateId.State.INTRO
var state_timer: int = GameConstants.INTRO_TICKS
var round_number: int = 1
var round_time_left: int = GameConstants.ROUND_TIME_TICKS
var wins_p1: int = 0
var wins_p2: int = 0
var arena_tick: int = 0
var hitstop_ticks: int = 0
var banner_text: String = ""
var banner_ticks: int = 0
var combo_p1: int = 0
var combo_p2: int = 0
var combo_timer_p1: int = 0
var combo_timer_p2: int = 0
var debug_visible: bool = false
var results_screen: Control = null

# --- Debug presentation tools (never affect the simulation result) -----------
var debug_pause: bool = false
var slow_motion: bool = false
var _step_queued: bool = false

func _ready() -> void:
	InputConfig.register_all()
	Engine.physics_ticks_per_second = GameConstants.TICKS_PER_SECOND
	Engine.time_scale = 1.0
	assert(
		GameConstants.STAGE_RIGHT - GameConstants.STAGE_LEFT > GameConstants.PUSHBOX_HALF_WIDTH * 4,
		"Arena: stage must be wider than two pushboxes"
	)

	_spawn_fighters()
	if camera != null:
		camera.set_stage_limits(GameConstants.STAGE_LEFT, GameConstants.STAGE_RIGHT)
	if hud != null:
		hud.bind_provider(Callable(self, "build_hud_data"))
	if debug_world != null:
		debug_world.bind_provider(Callable(self, "build_debug_boxes"))
		debug_world.bind_label_provider(Callable(self, "build_debug_labels"))
	if debug_overlay != null:
		debug_overlay.bind_provider(Callable(self, "build_debug_text"))
	set_debug_visible(false)
	_start_match()

func _spawn_fighters() -> void:
	p1 = FIGHTER_SCENE.instantiate() as Fighter
	p1.player_index = 0
	p1.player_color = CharacterPresets.accent_for_player(0)
	p1.visual_config = _load_visual_config(0)
	fighters_root.add_child(p1)
	p1.initialize_fighter(0, GameConstants.SPAWN_P1, GameConstants.STAGE_LEFT, GameConstants.STAGE_RIGHT)

	p2 = FIGHTER_SCENE.instantiate() as Fighter
	p2.player_index = 1
	p2.player_color = CharacterPresets.accent_for_player(1)
	p2.visual_config = _load_visual_config(1)
	fighters_root.add_child(p2)
	p2.initialize_fighter(1, GameConstants.SPAWN_P2, GameConstants.STAGE_LEFT, GameConstants.STAGE_RIGHT)

	p1.opponent = p2
	p2.opponent = p1
	p1.dust_requested.connect(_on_dust_requested)
	p2.dust_requested.connect(_on_dust_requested)

## Sprite sheet config for a player, or null to use the procedural cutout rig
## (characters without a sheet leave visual_config_path empty).
func _load_visual_config(player_index: int) -> FighterVisualConfig:
	var path: String = CharacterPresets.get_for_player(player_index).visual_config_path
	if path.is_empty():
		return null
	return load(path) as FighterVisualConfig

func _start_match() -> void:
	wins_p1 = 0
	wins_p2 = 0
	round_number = 1
	_start_round()

func _start_round() -> void:
	if p1 == null or p2 == null:
		push_error("Arena: cannot start a round without both fighters")
		return
	p1.reset_for_round(GameConstants.SPAWN_P1)
	p2.reset_for_round(GameConstants.SPAWN_P2)
	p1.opponent = p2
	p2.opponent = p1

	match_state = MatchStateId.State.INTRO
	state_timer = GameConstants.INTRO_TICKS
	round_time_left = GameConstants.ROUND_TIME_TICKS
	hitstop_ticks = 0
	banner_text = "ROUND %d" % round_number
	banner_ticks = GameConstants.INTRO_TICKS
	combo_p1 = 0
	combo_p2 = 0
	combo_timer_p1 = 0
	combo_timer_p2 = 0
	p1.set_active(false)
	p2.set_active(false)
	p1.set_frozen(false)
	p2.set_frozen(false)
	p1.set_visual_override(&"intro")
	p2.set_visual_override(&"intro")

	if camera != null:
		camera.snap_to(p1.position, p2.position)
	round_started.emit(round_number)

func _physics_process(_delta: float) -> void:
	if debug_pause:
		if not _step_queued:
			return
		_step_queued = false

	arena_tick += 1
	match match_state:
		MatchStateId.State.INTRO:
			_tick_intro()
		MatchStateId.State.FIGHT:
			_tick_fight()
		MatchStateId.State.ROUND_END:
			_tick_round_end()
		MatchStateId.State.MATCH_END:
			_tick_preview_presentation()

	if banner_ticks > 0:
		banner_ticks -= 1

func _process(delta: float) -> void:
	if Input.is_action_just_pressed(&"debug_toggle"):
		set_debug_visible(not debug_visible)
	if Input.is_action_just_pressed(&"debug_pause"):
		debug_pause = not debug_pause
		_step_queued = false
	if Input.is_action_just_pressed(&"debug_step"):
		debug_pause = true
		_step_queued = true
	if Input.is_action_just_pressed(&"debug_slow"):
		slow_motion = not slow_motion
		Engine.time_scale = 0.35 if slow_motion else 1.0
	if camera != null and p1 != null and p2 != null:
		if is_instance_valid(p1) and is_instance_valid(p2):
			camera.update_follow(delta, p1.position, p2.position)

func _tick_intro() -> void:
	state_timer -= 1
	_tick_preview_presentation()
	if state_timer <= 0:
		_begin_fight()

## Cosmetic only: intro and victory poses keep breathing while the fighters are
## not simulating. It never advances position, health or state transitions.
func _tick_preview_presentation() -> void:
	if p1 != null and is_instance_valid(p1):
		p1.advance_preview_visual()
	if p2 != null and is_instance_valid(p2):
		p2.advance_preview_visual()

func _begin_fight() -> void:
	match_state = MatchStateId.State.FIGHT
	if p1 != null and p1.last_input != null:
		p1.last_input.clear()
	if p2 != null and p2.last_input != null:
		p2.last_input.clear()
	if p1 != null:
		p1.set_active(true)
		p1.clear_visual_override()
	if p2 != null:
		p2.set_active(true)
		p2.clear_visual_override()
	banner_text = "FIGHT!"
	banner_ticks = 50

func _tick_fight() -> void:
	_poll_and_push_inputs()

	if hitstop_ticks > 0:
		hitstop_ticks -= 1
		if p1 != null:
			p1.set_frozen(true)
			p1.update_hitstop_visual(arena_tick)
		if p2 != null:
			p2.set_frozen(true)
			p2.update_hitstop_visual(arena_tick)
		if hitstop_ticks <= 0:
			if p1 != null:
				p1.set_frozen(false)
			if p2 != null:
				p2.set_frozen(false)
		round_time_left = maxi(0, round_time_left - 1)
		if round_time_left <= 0:
			_on_timeout()
		return

	if p1 != null:
		p1.set_frozen(false)
	if p2 != null:
		p2.set_frozen(false)

	if p1 == null or p2 == null:
		return
	p1.simulate(p1.last_input)
	p2.simulate(p2.last_input)
	_resolve_pushboxes()
	_resolve_combat()
	_update_combos()

	round_time_left = maxi(0, round_time_left - 1)
	if _check_ko():
		return
	if round_time_left <= 0:
		_on_timeout()

func _tick_round_end() -> void:
	_push_neutral_inputs()
	if p1 == null or p2 == null:
		return

	if hitstop_ticks > 0:
		hitstop_ticks -= 1
		p1.set_frozen(true)
		p2.set_frozen(true)
		if hitstop_ticks <= 0:
			p1.set_frozen(false)
			p2.set_frozen(false)
		return

	p1.simulate(p1.last_input)
	p2.simulate(p2.last_input)
	_resolve_pushboxes()
	_update_combos()
	state_timer -= 1
	if state_timer <= 0:
		_advance_round()

func _poll_and_push_inputs() -> void:
	if input_source == null:
		input_source = LocalInputSource.new()
	if p1 == null or p2 == null:
		return
	if p1.last_input == null:
		p1.last_input = InputBuffer.new(p1.buffer_window)
	if p2.last_input == null:
		p2.last_input = InputBuffer.new(p2.buffer_window)

	var d1: Dictionary = input_source.poll(0)
	var d2: Dictionary = input_source.poll(1)
	var dir1: Vector2i = d1.get("direction", Vector2i.ZERO) as Vector2i
	var dir2: Vector2i = d2.get("direction", Vector2i.ZERO) as Vector2i
	var buttons1: int = int(d1.get("buttons", 0))
	var buttons2: int = int(d2.get("buttons", 0))
	p1.last_input.push(arena_tick, dir1, buttons1)
	p2.last_input.push(arena_tick, dir2, buttons2)

func _push_neutral_inputs() -> void:
	if p1 == null or p2 == null:
		return
	if p1.last_input == null:
		p1.last_input = InputBuffer.new(p1.buffer_window)
	if p2.last_input == null:
		p2.last_input = InputBuffer.new(p2.buffer_window)
	p1.last_input.push(arena_tick, Vector2i.ZERO, 0)
	p2.last_input.push(arena_tick, Vector2i.ZERO, 0)

# -----------------------------------------------------------------------------
# Pushbox resolution (manual, integer).
# -----------------------------------------------------------------------------
func _resolve_pushboxes() -> void:
	if p1 == null or p2 == null:
		return
	for _attempt: int in range(2):
		var a: Rect2i = p1.get_pushbox()
		var b: Rect2i = p2.get_pushbox()
		var overlap: int = _overlap_x(a, b)
		if overlap <= 0:
			return
		if not _overlap_y(a, b):
			return

		var direction: int = signi(p2.position_units.x - p1.position_units.x)
		if direction == 0:
			direction = p1.facing if p1.facing != 0 else 1

		var room_p1: int
		var room_p2: int
		if direction > 0:
			# P1 is on the left and must move left; P2 moves right.
			room_p1 = (p1.position_units.x - GameConstants.PUSHBOX_HALF_WIDTH) - GameConstants.STAGE_LEFT
			room_p2 = GameConstants.STAGE_RIGHT - (p2.position_units.x + GameConstants.PUSHBOX_HALF_WIDTH)
		else:
			room_p1 = GameConstants.STAGE_RIGHT - (p1.position_units.x + GameConstants.PUSHBOX_HALF_WIDTH)
			room_p2 = (p2.position_units.x - GameConstants.PUSHBOX_HALF_WIDTH) - GameConstants.STAGE_LEFT

		room_p1 = maxi(room_p1, 0)
		room_p2 = maxi(room_p2, 0)

		var want_p1: int = overlap / 2
		var want_p2: int = overlap - want_p1
		var move_p1: int = clampi(want_p1, 0, room_p1)
		var move_p2: int = clampi(want_p2, 0, room_p2)
		var remaining: int = overlap - move_p1 - move_p2

		if remaining > 0:
			var extra_p1: int = clampi(remaining, 0, room_p1 - move_p1)
			move_p1 += extra_p1
			remaining -= extra_p1
		if remaining > 0:
			var extra_p2: int = clampi(remaining, 0, room_p2 - move_p2)
			move_p2 += extra_p2
			remaining -= extra_p2

		p1.nudge(Vector2i(-direction * move_p1, 0))
		p2.nudge(Vector2i(direction * move_p2, 0))

		if remaining > 0:
			push_warning("Arena: pushbox overlap could not be fully resolved (%d units)" % remaining)
			return

func _overlap_x(a: Rect2i, b: Rect2i) -> int:
	var left: int = maxi(a.position.x, b.position.x)
	var right: int = mini(a.position.x + a.size.x, b.position.x + b.size.x)
	return right - left

func _overlap_y(a: Rect2i, b: Rect2i) -> bool:
	var top: int = maxi(a.position.y, b.position.y)
	var bottom: int = mini(a.position.y + a.size.y, b.position.y + b.size.y)
	return bottom > top

# -----------------------------------------------------------------------------
# Hit resolution.
# -----------------------------------------------------------------------------
func _resolve_combat() -> void:
	if p1 == null or p2 == null:
		return
	# Compute both attacks before applying either, so simultaneous hits trade.
	var hit_p1: Dictionary = _compute_hit(p1, p2)
	var hit_p2: Dictionary = _compute_hit(p2, p1)
	var stop: int = 0
	if not hit_p1.is_empty():
		stop = maxi(stop, _apply_hit(hit_p1))
	if not hit_p2.is_empty():
		stop = maxi(stop, _apply_hit(hit_p2))
	if stop > 0:
		hitstop_ticks = stop
		p1.set_frozen(true)
		p2.set_frozen(true)

func _compute_hit(attacker: Fighter, defender: Fighter) -> Dictionary:
	if attacker == null or defender == null:
		return {}
	if not attacker.alive or not defender.alive:
		return {}
	if attacker.get_state_id() != FighterStateId.Id.ATTACK:
		return {}
	if attacker.current_move == null or not attacker.attack_is_active():
		return {}
	if attacker.has_hit:
		return {}
	if defender.invulnerable:
		return {}

	var hitbox: Rect2i = attacker.get_hitbox_rect()
	if hitbox.size.x <= 0 or hitbox.size.y <= 0:
		return {}

	var hurtboxes: Array[Rect2i] = defender.get_hurtboxes()
	var connected: bool = false
	var contact: Rect2i = Rect2i()
	for hurtbox: Rect2i in hurtboxes:
		if _rects_overlap(hitbox, hurtbox):
			connected = true
			contact = _intersection(hitbox, hurtbox)
			break
	if not connected:
		return {}

	var direction: int = signi(defender.position_units.x - attacker.position_units.x)
	if direction == 0:
		direction = attacker.facing if attacker.facing != 0 else 1
	var blocked: bool = defender.can_guard_against(attacker, attacker.current_move.guard_type)

	return {
		"attacker": attacker,
		"defender": defender,
		"move": attacker.current_move,
		"direction": direction,
		"blocked": blocked,
		"contact": contact,
	}

func _intersection(a: Rect2i, b: Rect2i) -> Rect2i:
	var left: int = maxi(a.position.x, b.position.x)
	var top: int = maxi(a.position.y, b.position.y)
	var right: int = mini(a.position.x + a.size.x, b.position.x + b.size.x)
	var bottom: int = mini(a.position.y + a.size.y, b.position.y + b.size.y)
	if right <= left or bottom <= top:
		return a
	return Rect2i(left, top, right - left, bottom - top)

func _rects_overlap(a: Rect2i, b: Rect2i) -> bool:
	return (
		a.position.x < b.position.x + b.size.x
		and a.position.x + a.size.x > b.position.x
		and a.position.y < b.position.y + b.size.y
		and a.position.y + a.size.y > b.position.y
	)

func _apply_hit(hit: Dictionary) -> int:
	var attacker: Fighter = hit["attacker"]
	var defender: Fighter = hit["defender"]
	var move: MoveData = hit["move"]
	var direction: int = int(hit["direction"])
	var blocked: bool = bool(hit["blocked"])
	if attacker == null or defender == null or move == null:
		return 0

	var contact: Rect2i = hit.get("contact", Rect2i()) as Rect2i
	var contact_px: Vector2 = GameConstants.to_pixels(contact.position + contact.size / 2)

	attacker.has_hit = true
	attacker.hit_blocked = blocked
	if blocked:
		defender.take_block(move, direction)
		attacker.add_meter(move.meter_gain_block)
		defender.add_meter(maxi(1, move.meter_gain_block / 2))
		_reset_combo(attacker.player_index)
		_spawn_spark(&"block", contact_px, direction, false)
		if camera != null:
			camera.add_shake(4.0)
	else:
		defender.take_hit(move, direction)
		attacker.add_meter(move.meter_gain_hit)
		defender.add_meter(maxi(1, move.meter_gain_hit / 2))
		_register_combo(attacker.player_index)
		var heavy: bool = move.causes_knockdown or move.damage >= 90
		_spawn_spark(&"heavy" if heavy else &"hit", contact_px, direction, heavy)
		if camera != null:
			var shake: float = 16.0 if move.causes_knockdown else (12.0 if heavy else 8.0)
			if String(move.id) == "special_qcf_heavy":
				shake = 18.0
			camera.add_shake(shake)
	return move.hitstop

func _spawn_spark(kind: StringName, world_position: Vector2, direction: int, heavy: bool) -> void:
	if effects_root == null:
		return
	var spark: HitSpark = HitSpark.new()
	effects_root.add_child(spark)
	spark.setup(kind, world_position, direction, heavy)

func _on_dust_requested(_player_index: int, kind: StringName, world_position: Vector2i) -> void:
	if effects_root == null:
		return
	var puff: DustPuff = DustPuff.new()
	effects_root.add_child(puff)
	puff.setup(kind, GameConstants.to_pixels(world_position), 1)

func _register_combo(attacker_index: int) -> void:
	if attacker_index == 0:
		combo_p1 += 1
		combo_timer_p1 = 90
		combo_p2 = 0
		combo_timer_p2 = 0
	else:
		combo_p2 += 1
		combo_timer_p2 = 90
		combo_p1 = 0
		combo_timer_p1 = 0

func _reset_combo(attacker_index: int) -> void:
	if attacker_index == 0:
		combo_p1 = 0
		combo_timer_p1 = 0
	else:
		combo_p2 = 0
		combo_timer_p2 = 0

func _update_combos() -> void:
	if combo_timer_p1 > 0:
		combo_timer_p1 -= 1
		if combo_timer_p1 <= 0:
			combo_p1 = 0
	if combo_timer_p2 > 0:
		combo_timer_p2 -= 1
		if combo_timer_p2 <= 0:
			combo_p2 = 0

# -----------------------------------------------------------------------------
# Round flow.
# -----------------------------------------------------------------------------
func _check_ko() -> bool:
	if p1 == null or p2 == null:
		return false
	if p1.health > 0 and p2.health > 0:
		return false
	_on_ko()
	return true

func _on_ko() -> void:
	if match_state != MatchStateId.State.FIGHT:
		return
	var p1_dead: bool = p1.health <= 0
	var p2_dead: bool = p2.health <= 0
	if p1_dead and p2_dead:
		banner_text = "DOUBLE K.O."
		_set_round_result_poses(-1)
	elif p2_dead:
		wins_p1 += 1
		banner_text = "K.O."
		_set_round_result_poses(0)
	elif p1_dead:
		wins_p2 += 1
		banner_text = "K.O."
		_set_round_result_poses(1)
	match_state = MatchStateId.State.ROUND_END
	state_timer = GameConstants.ROUND_END_TICKS
	banner_ticks = GameConstants.ROUND_END_TICKS
	combo_p1 = 0
	combo_p2 = 0
	combo_timer_p1 = 0
	combo_timer_p2 = 0

func _on_timeout() -> void:
	if match_state != MatchStateId.State.FIGHT:
		return
	if p1.health > p2.health:
		wins_p1 += 1
		banner_text = "TIME OVER"
		_set_round_result_poses(0)
	elif p2.health > p1.health:
		wins_p2 += 1
		banner_text = "TIME OVER"
		_set_round_result_poses(1)
	else:
		banner_text = "DRAW"
		_set_round_result_poses(-1)
	match_state = MatchStateId.State.ROUND_END
	state_timer = GameConstants.ROUND_END_TICKS
	banner_ticks = GameConstants.ROUND_END_TICKS
	combo_p1 = 0
	combo_p2 = 0
	combo_timer_p1 = 0
	combo_timer_p2 = 0

func _advance_round() -> void:
	if (
		wins_p1 >= GameConstants.ROUNDS_TO_WIN
		or wins_p2 >= GameConstants.ROUNDS_TO_WIN
		or round_number >= GameConstants.MAX_ROUNDS
	):
		_end_match()
		return
	round_number += 1
	_start_round()

func _end_match() -> void:
	match_state = MatchStateId.State.MATCH_END
	if p1 != null:
		p1.set_active(false)
	if p2 != null:
		p2.set_active(false)
	var winner: int = -1
	if wins_p1 > wins_p2:
		winner = 0
		banner_text = "PLAYER 1 WINS"
	elif wins_p2 > wins_p1:
		winner = 1
		banner_text = "PLAYER 2 WINS"
	else:
		banner_text = "DRAW"
	_set_round_result_poses(winner)
	banner_ticks = 0
	match_finished.emit(winner)
	_show_results_screen(winner)

## Winner celebrates, loser collapses. Draws set both to the lose pose.
func _set_round_result_poses(winner_index: int) -> void:
	if p1 != null:
		p1.set_visual_override(&"win_pose" if winner_index == 0 else &"lose_pose")
	if p2 != null:
		p2.set_visual_override(&"win_pose" if winner_index == 1 else &"lose_pose")

func _show_results_screen(winner_index: int) -> void:
	if results_screen == null:
		var layer := CanvasLayer.new()
		layer.name = "ResultsLayer"
		layer.layer = 20
		add_child(layer)
		var rs := RESULTS_SCREEN_SCENE.instantiate()
		layer.add_child(rs)
		results_screen = rs as Control
		if results_screen != null:
			if results_screen.has_signal("revancha_requested"):
				results_screen.revancha_requested.connect(_on_revancha_requested)
			if results_screen.has_signal("menu_requested"):
				results_screen.menu_requested.connect(_on_menu_requested)
	if results_screen != null and results_screen.has_method("set_results"):
		var p1_hp: int = p1.health if p1 != null else 0
		var p2_hp: int = p2.health if p2 != null else 0
		results_screen.call("set_results", winner_index, wins_p1, wins_p2, p1_hp, p2_hp)

func _on_revancha_requested() -> void:
	_hide_results_screen()
	_clear_blocking_state()
	_start_match()

func _on_menu_requested() -> void:
	_hide_results_screen()
	_clear_blocking_state()
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("change_scene"):
		gm.call("change_scene", "res://scenes/ui/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _hide_results_screen() -> void:
	if results_screen != null and is_instance_valid(results_screen):
		results_screen.visible = false

func _clear_blocking_state() -> void:
	debug_pause = false
	_step_queued = false
	slow_motion = false
	Engine.time_scale = 1.0
	if p1 != null and is_instance_valid(p1):
		p1.set_frozen(false)
	if p2 != null and is_instance_valid(p2):
		p2.set_frozen(false)

# -----------------------------------------------------------------------------
# Debug and HUD providers.
# -----------------------------------------------------------------------------
func set_debug_visible(value: bool) -> void:
	debug_visible = value
	if debug_world != null:
		debug_world.set_enabled(value)
	if debug_layer != null:
		debug_layer.visible = value

func build_hud_data() -> Dictionary:
	var banner: String = ""
	if banner_ticks > 0 or match_state == MatchStateId.State.MATCH_END:
		banner = banner_text
	return {
		"p1_name": CharacterPresets.get_for_player(0).display_name,
		"p2_name": CharacterPresets.get_for_player(1).display_name,
		"p1_accent": CharacterPresets.get_for_player(0).accent,
		"p2_accent": CharacterPresets.get_for_player(1).accent,
		"p1_health": p1.health if p1 != null else 0,
		"p2_health": p2.health if p2 != null else 0,
		"max_health": GameConstants.MAX_HEALTH,
		"p1_meter": p1.meter if p1 != null else 0,
		"p2_meter": p2.meter if p2 != null else 0,
		"p1_wins": wins_p1,
		"p2_wins": wins_p2,
		"p1_combo": combo_p1,
		"p2_combo": combo_p2,
		"timer_seconds": int(ceil(float(round_time_left) / 60.0)),
		"round_number": round_number,
		"banner": banner,
		"match_state": match_state,
	}

func build_debug_text() -> String:
	var lines: Array[String] = []
	lines.append(
		"tick=%d  arena=%d  state=%s  hitstop=%d  round=%d  timer=%d  pause=%s  slow=%s" %
		[
			arena_tick, arena_tick, MatchStateId.get_name_for(match_state),
			hitstop_ticks, round_number, round_time_left,
			str(debug_pause), str(slow_motion)
		]
	)
	lines.append("")
	_append_fighter_debug(lines, "P1", p1)
	_append_fighter_debug(lines, "P2", p2)
	lines.append("")
	lines.append("F1 boxes/labels | F2 pause | F3 frame step | F4 slow motion (0.35x)")
	lines.append("integer units (1 = 1/100 px) | manual physics, no engine forces")
	return "\n".join(lines)

func _append_fighter_debug(lines: Array[String], label: String, fighter: Fighter) -> void:
	if fighter == null or not is_instance_valid(fighter):
		lines.append("%s: <null>" % label)
		return
	var move_id: String = String(fighter.current_move.id) if fighter.current_move != null else "-"
	var state_name: String = FighterStateId.get_name_for(fighter.get_state_id())
	lines.append(
		"%s %s  pos=(%d,%d)  vel=(%d,%d)  face=%d  hp=%d  meter=%d  move=%s  frame=%d  canhit=%s" %
		[
			label, state_name, fighter.position_units.x, fighter.position_units.y,
			fighter.velocity.x, fighter.velocity.y, fighter.facing,
			fighter.health, fighter.meter, move_id, fighter.attack_frame,
			str(not fighter.has_hit)
		]
	)
	lines.append(
		"   anim=%s  anim_frame=%d  tip=(%d,%d)" %
		[
			String(fighter.get_animation_name()), fighter.get_animation_frame(),
			fighter.get_strike_tip_units().x, fighter.get_strike_tip_units().y
		]
	)
	if fighter.last_input != null:
		var frame: InputFrame = fighter.last_input.latest()
		if frame != null:
			lines.append(
				"   input dir=(%d,%d) buttons=%d consumed=%d active_hitbox=%s" %
				[
					frame.direction.x, frame.direction.y, frame.buttons,
					frame.consumed, str(fighter.attack_is_active())
				]
			)

func build_debug_boxes() -> Array:
	var boxes: Array = []
	_append_boxes_for(boxes, p1)
	_append_boxes_for(boxes, p2)
	return boxes

func _append_boxes_for(boxes: Array, fighter: Fighter) -> void:
	if fighter == null or not is_instance_valid(fighter):
		return
	boxes.append({
		"rect": _rect_to_pixels(fighter.get_pushbox()),
		"color": Color(0.30, 0.62, 1.0, 0.85),
	})
	for hurtbox: Rect2i in fighter.get_hurtboxes():
		boxes.append({
			"rect": _rect_to_pixels(hurtbox),
			"color": Color(0.35, 1.0, 0.45, 0.9),
		})
	var hitbox: Rect2i = fighter.get_hitbox_rect()
	if hitbox.size.x > 0 and hitbox.size.y > 0:
		boxes.append({
			"rect": _rect_to_pixels(hitbox),
			"color": Color(1.0, 0.25, 0.25, 1.0),
		})

## Text anchors drawn in world space by DebugWorld (animation name + frame).
func build_debug_labels() -> Array:
	var labels: Array = []
	_append_label_for(labels, "P1", p1)
	_append_label_for(labels, "P2", p2)
	return labels

func _append_label_for(labels: Array, tag: String, fighter: Fighter) -> void:
	if fighter == null or not is_instance_valid(fighter):
		return
	labels.append({
		"text": "%s %s f%d" % [tag, String(fighter.get_animation_name()), fighter.get_animation_frame()],
		"position": fighter.position + Vector2(-34.0, -172.0),
		"color": fighter.player_color.lightened(0.35),
	})

func _rect_to_pixels(rect: Rect2i) -> Rect2:
	return Rect2(
		GameConstants.to_pixels(rect.position),
		Vector2(rect.size) / float(GameConstants.UNITS_PER_PIXEL)
	)
