class_name Fighter
extends Node2D

## Deterministic fighter.
##
## IMPORTANT: the authoritative state is `position_units` / `velocity`
## (Vector2i, 1 unit = 1/100 px). The Node2D position and the visual layer
## (articulated rig or sprite sheet) are only a view of that state. Nothing here
## calls move_and_slide(), uses delta or reads the engine physics.
##
## Scene structure (Fighter.tscn):
##   Fighter (Node2D)
##     Visual/Rig (FighterRig, articulated cutout) + Visual/Sheet (Sprite2D)
##     HurtboxRoot/{Head,Torso,Legs}Hurtbox (Area2D, debug/mirror only)
##     HitboxRoot/Hitbox (Area2D, enabled visually only on active frames)
##     Pushbox (marker; collision is resolved with integer AABBs)
##     StateMachine/Idle|WalkForward|... (one FighterState node per state)

signal health_changed(player_index: int, health: int, max_health: int)
signal meter_changed(player_index: int, meter: int, max_meter: int)
signal state_changed(player_index: int, from_id: int, to_id: int)
signal hit_received(player_index: int, blocked: bool, damage: int)
## View-only request. Arena spawns dust/sparks; the simulation never listens.
signal dust_requested(player_index: int, kind: StringName, world_position: Vector2i)

enum Posture {
	STAND,
	CROUCH,
	AIR,
	DOWN,
}

@export var player_index: int = 0
@export var player_color: Color = Color(0.20, 0.65, 1.00, 1.0)
@export var visual_config: FighterVisualConfig = null

@onready var visual: Node2D = $Visual
@onready var rig: FighterRig = $Visual/Rig
@onready var sheet: Sprite2D = $Visual/Sheet
@onready var state_machine: FighterStateMachine = $StateMachine
@onready var head_hurtbox: Area2D = $HurtboxRoot/HeadHurtbox
@onready var torso_hurtbox: Area2D = $HurtboxRoot/TorsoHurtbox
@onready var legs_hurtbox: Area2D = $HurtboxRoot/LegsHurtbox
@onready var hitbox_area: Area2D = $HitboxRoot/Hitbox

var opponent: Fighter = null

# --- Authoritative simulation state (integers only) -------------------------
var position_units: Vector2i = Vector2i.ZERO
var velocity: Vector2i = Vector2i.ZERO
var facing: int = 1
var health: int = GameConstants.MAX_HEALTH
var meter: int = 0
var posture: Posture = Posture.STAND
var guard_low: bool = false
var invulnerable: bool = false
var alive: bool = true
var active: bool = false

# --- Attack state -----------------------------------------------------------
var current_move: MoveData = null
var attack_frame: int = 0
var has_hit: bool = false
## True when the current move's contact was blocked. Selects the on-block
## cancel rule instead of the on-hit one.
var hit_blocked: bool = false

# --- Input / bookkeeping ----------------------------------------------------
var last_input: InputBuffer = null
var tick_index: int = 0
var buffer_window: int = GameConstants.BUFFER_SIZE
var stage_left: int = GameConstants.STAGE_LEFT
var stage_right: int = GameConstants.STAGE_RIGHT

# --- View / presentation state (never read by combat resolution) ------------
var state_tick: int = 0
var preview_tick: int = 0
var landing_ticks: int = 0
var jump_variant: int = 0
var last_hit_low: bool = false
var visual_override: StringName = &""
var flash_ticks: int = 0
var frozen: bool = false

var _current_animation: StringName = &""
var _current_animation_frame: int = 0
var _sheet_configured: bool = false
var _sheet_warning_emitted: bool = false

func _ready() -> void:
	set_physics_process(false)
	_setup_visual_layer()
	_setup_debug_shapes()
	_setup_collision_layers()
	if state_machine != null:
		state_machine.setup(self)
		state_machine.state_changed.connect(_on_state_changed)
	_apply_visuals()
	queue_redraw()

func _setup_visual_layer() -> void:
	if rig != null:
		rig.setup(self, player_index, player_color)
	if sheet != null:
		sheet.visible = false
		sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if rig != null:
			sheet.material = rig.get_flash_material()
		if visual_config != null:
			sheet.hframes = maxi(1, visual_config.hframes)
			sheet.vframes = maxi(1, visual_config.vframes)
			sheet.offset = visual_config.sheet_offset

## Called by Arena (and tests) after the node is inside the tree.
func initialize_fighter(index: int, spawn_units: Vector2i, left_limit: int, right_limit: int) -> void:
	player_index = index
	stage_left = left_limit
	stage_right = right_limit
	position_units = spawn_units
	velocity = Vector2i.ZERO
	facing = 1 if index == 0 else -1
	health = GameConstants.MAX_HEALTH
	meter = 0
	posture = Posture.STAND
	guard_low = false
	invulnerable = false
	alive = true
	active = false
	current_move = null
	attack_frame = 0
	has_hit = false
	hit_blocked = false
	tick_index = 0
	state_tick = 0
	preview_tick = 0
	landing_ticks = 0
	jump_variant = 0
	last_hit_low = false
	visual_override = &""
	flash_ticks = 0
	last_input = InputBuffer.new(buffer_window)
	if rig != null and rig.player_index != index:
		rig.setup(self, index, player_color)
	if state_machine != null:
		state_machine.reset_to(FighterStateId.Id.IDLE)
	_setup_collision_layers()
	_sync_node_transform()
	_apply_visuals()
	health_changed.emit(player_index, health, GameConstants.MAX_HEALTH)
	meter_changed.emit(player_index, meter, GameConstants.MAX_METER)

func reset_for_round(spawn_units: Vector2i) -> void:
	position_units = spawn_units
	velocity = Vector2i.ZERO
	facing = 1 if player_index == 0 else -1
	health = GameConstants.MAX_HEALTH
	meter = 0
	posture = Posture.STAND
	guard_low = false
	invulnerable = false
	alive = true
	active = false
	current_move = null
	attack_frame = 0
	has_hit = false
	hit_blocked = false
	tick_index = 0
	state_tick = 0
	preview_tick = 0
	landing_ticks = 0
	jump_variant = 0
	last_hit_low = false
	visual_override = &""
	flash_ticks = 0
	if last_input != null:
		last_input.clear()
	if state_machine != null:
		state_machine.reset_to(FighterStateId.Id.IDLE)
	_sync_node_transform()
	_apply_visuals()
	health_changed.emit(player_index, health, GameConstants.MAX_HEALTH)
	meter_changed.emit(player_index, meter, GameConstants.MAX_METER)

## Cosmetic tick used for intro/win/lose poses while the fighter is inactive.
## It never touches position, health or the state machine.
func advance_preview_visual() -> void:
	if active:
		return
	preview_tick += 1
	_apply_visuals()

func set_active(value: bool) -> void:
	active = value

func set_frozen(value: bool) -> void:
	frozen = value
	if not value:
		update_hitstop_visual(0)

# -----------------------------------------------------------------------------
# Simulation entry point. Arena calls this exactly once per simulated tick,
# P1 first then P2, which makes the tick order deterministic.
# -----------------------------------------------------------------------------
func simulate(input: InputBuffer) -> void:
	if not active or not alive:
		if input != null:
			last_input = input
		return
	if input == null:
		return
	last_input = input
	tick_index += 1
	state_tick += 1

	_update_facing()
	if state_machine != null:
		state_machine.tick_state(input)
	_integrate()
	_clamp_to_stage()
	_emit_movement_dust()
	if state_machine != null:
		state_machine.apply_pending()
	if landing_ticks > 0:
		landing_ticks -= 1
	if flash_ticks > 0:
		flash_ticks -= 1
	_apply_visuals()

func _update_facing() -> void:
	if opponent == null or not is_instance_valid(opponent):
		return
	if not is_grounded():
		return
	if state_machine == null or state_machine.current == null:
		return
	if not state_machine.current.allows_facing_turn():
		return
	var dx: int = opponent.position_units.x - position_units.x
	if dx == 0:
		return
	facing = 1 if dx > 0 else -1

func _integrate() -> void:
	var was_airborne: bool = position_units.y < 0
	position_units.x += velocity.x

	if position_units.y < 0 or velocity.y < 0:
		position_units.y += velocity.y
		velocity.y += GameConstants.GRAVITY
		if position_units.y >= 0:
			position_units.y = 0
			velocity.y = 0
			if was_airborne:
				_handle_landing()
	else:
		position_units.y = 0
		velocity.y = 0

	_sync_node_transform()

func _handle_landing() -> void:
	landing_ticks = 4
	dust_requested.emit(player_index, &"land", position_units)
	if state_machine == null or state_machine.current == null:
		return
	state_machine.current.on_landed()

func _emit_movement_dust() -> void:
	var state_id: int = get_state_id()
	if state_id == FighterStateId.Id.WALK_FORWARD or state_id == FighterStateId.Id.WALK_BACKWARD:
		if state_tick % 10 == 0:
			var side: int = -1 if state_id == FighterStateId.Id.WALK_FORWARD else 1
			dust_requested.emit(player_index, &"walk", position_units + Vector2i(side * 1200, 0))
	elif state_id == FighterStateId.Id.HITSTUN or state_id == FighterStateId.Id.BLOCKSTUN:
		if velocity.x != 0 and state_tick % 6 == 0:
			dust_requested.emit(player_index, &"slide", position_units)

func _clamp_to_stage() -> void:
	var min_x: int = stage_left + GameConstants.PUSHBOX_HALF_WIDTH
	var max_x: int = stage_right - GameConstants.PUSHBOX_HALF_WIDTH
	position_units.x = clampi(position_units.x, min_x, max_x)
	_sync_node_transform()

## External displacement used by the pushbox solver. Clamps and syncs the view.
func nudge(delta_units: Vector2i) -> void:
	position_units += delta_units
	_clamp_to_stage()

func _sync_node_transform() -> void:
	position = GameConstants.to_pixels(position_units)

func is_grounded() -> bool:
	return position_units.y >= 0

func get_state_id() -> int:
	if state_machine == null:
		return FighterStateId.Id.IDLE
	return state_machine.current_id

func request_state(state_id: int, payload: Dictionary = {}) -> bool:
	if state_machine == null:
		return false
	return state_machine.request(state_id, payload)

# -----------------------------------------------------------------------------
# Ground actions shared by Idle / Walk / Crouch.
# Returns true when a transition was requested (the state tick must stop).
# -----------------------------------------------------------------------------
func process_ground_common(input: InputBuffer) -> bool:
	if input == null:
		return false
	var frame: InputFrame = input.latest()
	if frame == null:
		return false
	var relative: Vector2i = frame.direction_relative(facing)

	if frame.is_pressed(InputFrame.Btn.BLOCK):
		request_state(FighterStateId.Id.BLOCK, {"low": relative.y > 0})
		return true

	if try_special(input):
		return true

	var stance: MoveData.Stance = MoveData.Stance.CROUCHING if relative.y > 0 else MoveData.Stance.STANDING
	if try_attack(input, stance):
		return true

	# Up is an edge-triggered action (holding up does not bunny-hop).
	if relative.y < 0 and frame.previous_direction.y >= 0:
		var horizontal: int = 0
		if relative.x > 0:
			horizontal = 1
		elif relative.x < 0:
			horizontal = -1
		request_state(FighterStateId.Id.JUMP, {"horizontal": horizontal})
		return true

	if relative.y > 0:
		request_state(FighterStateId.Id.CROUCH)
		return true

	return false

## Called from IDLE when no action took priority. Requests the first walk state
## but leaves velocity at zero for the transition tick.
func start_walk(input: InputBuffer) -> bool:
	var relative: Vector2i = get_relative_direction(input)
	if relative.x > 0:
		request_state(FighterStateId.Id.WALK_FORWARD)
		return true
	if relative.x < 0:
		request_state(FighterStateId.Id.WALK_BACKWARD)
		return true
	return false

func try_attack(input: InputBuffer, stance: MoveData.Stance) -> bool:
	if input == null:
		return false
	if input.consume_press(InputFrame.Btn.LIGHT, buffer_window):
		_begin_attack(InputFrame.Btn.LIGHT, stance)
		return true
	if input.consume_press(InputFrame.Btn.MEDIUM, buffer_window):
		_begin_attack(InputFrame.Btn.MEDIUM, stance)
		return true
	if input.consume_press(InputFrame.Btn.HEAVY, buffer_window):
		_begin_attack(InputFrame.Btn.HEAVY, stance)
		return true
	return false

## Cancel window: after contact, allow a higher-tier attack/special. Uses the
## on-hit rule when the move connected and the on-block rule when it was
## blocked. The press is consumed only if the transition was accepted.
func try_cancel_from_attack(input: InputBuffer) -> bool:
	if input == null or current_move == null or not has_hit:
		return false
	var min_tier: int = (
		current_move.cancel_on_block_min_tier if hit_blocked
		else current_move.cancel_on_hit_min_tier
	)
	# Special cancel has highest priority (special tier = 4).
	if min_tier <= 4:
		if try_special(input, true):
			return true
	# Check normal buttons from heavy to light so higher tier wins.
	var stance: MoveData.Stance = current_move.stance
	if stance == MoveData.Stance.AIR:
		return false
	for button: int in [InputFrame.Btn.HEAVY, InputFrame.Btn.MEDIUM, InputFrame.Btn.LIGHT]:
		var candidate: MoveData = MoveDatabase.get_move(button, stance)
		if candidate == null:
			continue
		if candidate.cancel_tier < min_tier:
			continue
		if not input.has_press(button, buffer_window):
			continue
		if not request_state(FighterStateId.Id.ATTACK, {"move": candidate, "restart": true}):
			return false
		# Consume only the qualifying press.
		input.consume_press(button, buffer_window)
		return true
	return false

func try_air_attack(input: InputBuffer) -> bool:
	if input == null:
		return false
	var button: int = 0
	if input.consume_press(InputFrame.Btn.LIGHT, buffer_window):
		button = InputFrame.Btn.LIGHT
	elif input.consume_press(InputFrame.Btn.MEDIUM, buffer_window):
		button = InputFrame.Btn.MEDIUM
	elif input.consume_press(InputFrame.Btn.HEAVY, buffer_window):
		button = InputFrame.Btn.HEAVY
	if button == 0:
		return false
	request_state(FighterStateId.Id.ATTACK, {
		"move": MoveDatabase.get_move(button, MoveData.Stance.AIR),
	})
	return true

## `restart` is true when cancelling out of an ATTACK into the special.
## Meter and the button press are only spent if the transition was accepted.
func try_special(input: InputBuffer, restart: bool = false) -> bool:
	if input == null or meter < GameConstants.SPECIAL_METER_COST:
		return false
	if not input.has_quarter_circle_forward(InputFrame.Btn.HEAVY, facing, InputBuffer.DEFAULT_MOTION_WINDOW):
		return false
	if not input.has_press(InputFrame.Btn.HEAVY, InputBuffer.DEFAULT_MOTION_WINDOW):
		return false
	var accepted: bool = request_state(FighterStateId.Id.ATTACK, {
		"move": MoveDatabase.get_move(InputFrame.Btn.HEAVY, MoveData.Stance.STANDING, true),
		"special": true,
		"restart": restart,
	})
	if not accepted:
		return false
	input.consume_press(InputFrame.Btn.HEAVY, InputBuffer.DEFAULT_MOTION_WINDOW)
	meter = maxi(0, meter - GameConstants.SPECIAL_METER_COST)
	meter_changed.emit(player_index, meter, GameConstants.MAX_METER)
	return true

func _begin_attack(button: int, stance: MoveData.Stance) -> void:
	request_state(FighterStateId.Id.ATTACK, {
		"move": MoveDatabase.get_move(button, stance),
	})

func update_walk(input: InputBuffer) -> void:
	if input == null:
		velocity.x = 0
		return
	var relative: Vector2i = get_relative_direction(input)
	if state_machine == null:
		return
	match state_machine.current_id:
		FighterStateId.Id.WALK_FORWARD:
			if relative.x > 0:
				velocity.x = GameConstants.WALK_FORWARD_SPEED * facing
			elif relative.x < 0:
				velocity.x = 0
				request_state(FighterStateId.Id.WALK_BACKWARD)
			else:
				velocity.x = 0
				request_state(FighterStateId.Id.IDLE)
		FighterStateId.Id.WALK_BACKWARD:
			if relative.x < 0:
				velocity.x = -GameConstants.WALK_BACKWARD_SPEED * facing
			elif relative.x > 0:
				velocity.x = 0
				request_state(FighterStateId.Id.WALK_FORWARD)
			else:
				velocity.x = 0
				request_state(FighterStateId.Id.IDLE)
		_:
			velocity.x = 0

func get_relative_direction(input: InputBuffer) -> Vector2i:
	if input == null:
		return Vector2i.ZERO
	var frame: InputFrame = input.latest()
	if frame == null:
		return Vector2i.ZERO
	return frame.direction_relative(facing)

# -----------------------------------------------------------------------------
# Boxes. All rectangles are absolute integer world units.
# -----------------------------------------------------------------------------
func get_pushbox() -> Rect2i:
	return Rect2i(
		position_units.x - GameConstants.PUSHBOX_HALF_WIDTH,
		position_units.y - GameConstants.PUSHBOX_HEIGHT,
		GameConstants.PUSHBOX_HALF_WIDTH * 2,
		GameConstants.PUSHBOX_HEIGHT
	)

func get_hurtboxes() -> Array[Rect2i]:
	var boxes: Array[Rect2i] = []
	if not alive or invulnerable:
		return boxes
	var p: Vector2i = position_units
	match posture:
		Posture.DOWN:
			boxes.append(Rect2i(p.x - 3500, p.y - 3000, 7000, 3000))
		Posture.CROUCH:
			boxes.append(Rect2i(p.x - 1800, p.y - 10000, 3600, 3800))
			boxes.append(Rect2i(p.x - 2600, p.y - 6200, 5200, 4200))
			boxes.append(Rect2i(p.x - 2600, p.y - 2200, 5200, 2200))
		_:
			boxes.append(Rect2i(p.x - 1800, p.y - 15400, 3600, 4000))
			boxes.append(Rect2i(p.x - 2600, p.y - 11600, 5200, 6600))
			boxes.append(Rect2i(p.x - 2200, p.y - 5200, 4400, 5200))
	return boxes

func attack_is_active() -> bool:
	if current_move == null or state_machine == null:
		return false
	if state_machine.current_id != FighterStateId.Id.ATTACK:
		return false
	return current_move.is_active_frame(attack_frame)

func get_hitbox_rect() -> Rect2i:
	if not attack_is_active() or current_move == null:
		return Rect2i()
	var local: Rect2i = current_move.hitbox
	var x: int = position_units.x + local.position.x
	if facing < 0:
		x = position_units.x - local.position.x - local.size.x
	return Rect2i(x, position_units.y + local.position.y, local.size.x, local.size.y)

func can_guard_against(_attacker: Fighter, guard_type: MoveData.GuardType) -> bool:
	if not alive or not is_grounded():
		return false
	if state_machine == null or state_machine.current == null:
		return false
	if not state_machine.current.allows_guard():
		return false
	if last_input == null:
		return false
	var frame: InputFrame = last_input.latest()
	if frame == null:
		return false
	var relative: Vector2i = frame.direction_relative(facing)
	var holding_back: bool = relative.x < 0
	var holding_block: bool = frame.is_pressed(InputFrame.Btn.BLOCK)
	if not holding_back and not holding_block:
		return false

	var low_guard: bool = posture == Posture.CROUCH
	match guard_type:
		MoveData.GuardType.HIGH:
			return not low_guard
		MoveData.GuardType.LOW:
			return low_guard
		MoveData.GuardType.OVERHEAD:
			return not low_guard
		_:
			return true

## Called by Arena after hit resolution. `direction` is the world X sign from
## attacker to defender (+1 = defender is to the right of the attacker).
func take_hit(move: MoveData, direction: int) -> void:
	if move == null or not alive:
		return
	health = maxi(0, health - move.damage)
	if direction != 0:
		facing = -direction
	last_hit_low = move.guard_type == MoveData.GuardType.LOW
	flash_ticks = 2
	var knockback := Vector2i(move.knockback.x * direction, 0)
	state_machine.force_transition(FighterStateId.Id.HITSTUN, {
		"ticks": move.hitstun,
		"velocity": knockback,
		"launch": move.launch,
		"knockdown": move.causes_knockdown or move.launch > 0,
	})
	health_changed.emit(player_index, health, GameConstants.MAX_HEALTH)
	hit_received.emit(player_index, false, move.damage)

func take_block(move: MoveData, direction: int) -> void:
	if move == null or not alive:
		return
	last_hit_low = move.guard_type == MoveData.GuardType.LOW
	flash_ticks = 2
	if move.chip_damage > 0:
		health = maxi(0, health - move.chip_damage)
		health_changed.emit(player_index, health, GameConstants.MAX_HEALTH)
	var pushback: int = maxi(80, move.knockback.x / 2) * direction
	state_machine.force_transition(FighterStateId.Id.BLOCKSTUN, {
		"ticks": move.blockstun,
		"pushback": pushback,
	})
	hit_received.emit(player_index, true, move.chip_damage)

func add_meter(amount: int) -> void:
	meter = clampi(meter + amount, 0, GameConstants.MAX_METER)
	meter_changed.emit(player_index, meter, GameConstants.MAX_METER)

func snapshot() -> Dictionary:
	var buffer_snapshot: Dictionary = {}
	if last_input != null:
		buffer_snapshot = last_input.to_snapshot()
	return {
		"player": player_index,
		"pos": position_units,
		"vel": velocity,
		"facing": facing,
		"health": health,
		"meter": meter,
		"state": get_state_id(),
		"posture": int(posture),
		"guard_low": guard_low,
		"invulnerable": invulnerable,
		"active": active,
		"move": String(current_move.id) if current_move != null else "",
		"attack_frame": attack_frame,
		"has_hit": has_hit,
		"hit_blocked": hit_blocked,
		"buffer": buffer_snapshot,
	}

# -----------------------------------------------------------------------------
# View layer.
# -----------------------------------------------------------------------------
## Optional helper for external code. The authoritative visual frame is
## recomputed from the simulation state; this never decides timing.
func play_animation(_animation_name: String) -> void:
	_apply_visuals()

func _on_state_changed(_from_id: int, _to_id: int) -> void:
	state_tick = 0
	state_changed.emit(player_index, _from_id, _to_id)
	_apply_visuals()

## Public so tests/tools can force a redraw after changing a config.
func refresh_visuals() -> void:
	_apply_visuals()

func _apply_visuals() -> void:
	if visual == null:
		return
	var animation_name: StringName = _resolve_animation_name()
	var clip: AnimationClip = FighterAnimations.get_clip(animation_name)
	if clip == null:
		# A missing table must never leave a broken rig on screen.
		clip = FighterAnimations.get_clip(&"idle")
		animation_name = &"idle"
	if clip == null:
		return
	var frame: int = _resolve_animation_frame(clip)
	_current_animation = animation_name
	_current_animation_frame = frame

	if _should_use_sheet():
		var sheet_tick: int = _resolve_animation_frame(clip, false) if clip.loop else frame
		_apply_sheet_visual(animation_name, frame, sheet_tick, clip.loop)
	else:
		_apply_rig_visual(clip, frame)

	if rig != null:
		rig.set_flash(1.0 if flash_ticks > 0 else 0.0)
	visual.modulate = Color.WHITE
	_update_debug_areas()
	queue_redraw()

func _resolve_animation_name() -> StringName:
	if visual_override != &"":
		return visual_override
	var state_id: int = get_state_id()
	match state_id:
		FighterStateId.Id.WALK_FORWARD:
			return &"walk_forward"
		FighterStateId.Id.WALK_BACKWARD:
			return &"walk_back"
		FighterStateId.Id.CROUCH:
			return &"crouch" if state_tick < 3 else &"crouch_loop"
		FighterStateId.Id.JUMP:
			if jump_variant > 0:
				return &"jump_forward"
			if jump_variant < 0:
				return &"jump_back"
			return &"jump_up"
		FighterStateId.Id.ATTACK:
			if current_move != null and current_move.animation != &"":
				return current_move.animation
			return &"light_punch"
		FighterStateId.Id.BLOCK:
			return &"block_low" if (guard_low or posture == Posture.CROUCH) else &"block_high"
		FighterStateId.Id.HITSTUN:
			return &"hitstun_low" if last_hit_low else &"hitstun_high"
		FighterStateId.Id.BLOCKSTUN:
			return &"block_low" if guard_low else &"block_high"
		FighterStateId.Id.KNOCKDOWN:
			return &"knockdown"
		_:
			if landing_ticks > 0:
				return &"jump_land"
			return &"idle"

## wrap = false returns the unbounded tick of looping clips (sprite sheets
## with their own per-tick timeline wrap it themselves).
func _resolve_animation_frame(clip: AnimationClip, wrap: bool = true) -> int:
	if clip == null or not clip.has_frames():
		return 0
	var count: int = clip.frame_count() if wrap else 1 << 30
	match get_state_id():
		FighterStateId.Id.ATTACK:
			return clampi(attack_frame, 0, count - 1)
		FighterStateId.Id.JUMP:
			return clampi(state_tick, 0, count - 1)
		FighterStateId.Id.KNOCKDOWN:
			return clampi(state_tick, 0, count - 1)
		FighterStateId.Id.CROUCH:
			if clip.id == &"crouch":
				return clampi(state_tick, 0, count - 1)
			return posmod(state_tick, count)
		FighterStateId.Id.IDLE:
			if landing_ticks > 0 and clip.id == &"jump_land":
				return clampi(count - 1 - landing_ticks, 0, count - 1)
			if not active:
				# Intro / win / lose poses breathe on a cosmetic tick.
				return posmod(preview_tick + player_index * 2, count) if clip.loop else 0
			return posmod(tick_index + player_index * 2, count) if clip.loop else 0
		_:
			return posmod(state_tick, count) if clip.loop else clampi(state_tick, 0, count - 1)

func _apply_rig_visual(clip: AnimationClip, frame: int) -> void:
	if rig == null:
		return
	rig.visible = true
	if sheet != null:
		sheet.visible = false
	var smear: bool = (
		clip.heavy
		and get_state_id() == FighterStateId.Id.ATTACK
		and attack_is_active()
	)
	rig.apply_clip(clip, frame, facing, smear)

func _should_use_sheet() -> bool:
	if visual_config == null:
		return false
	if visual_config.mode != FighterVisualConfig.Mode.SPRITE_SHEET:
		return false
	if visual_config.sprite_sheet == null:
		if not _sheet_warning_emitted:
			_sheet_warning_emitted = true
			push_warning("Fighter: SPRITE_SHEET mode without a texture; using the cutout rig")
		return false
	return true

func _apply_sheet_visual(animation_name: StringName, frame: int, sheet_tick: int = -1, loop: bool = false) -> void:
	if sheet == null:
		_apply_rig_visual(FighterAnimations.get_clip(animation_name), frame)
		return
	if not _sheet_configured:
		sheet.texture = visual_config.sprite_sheet
		sheet.hframes = maxi(1, visual_config.hframes)
		sheet.vframes = maxi(1, visual_config.vframes)
		sheet.offset = visual_config.sheet_offset
		_sheet_configured = true
	if rig != null:
		rig.visible = false
	sheet.visible = true
	sheet.flip_h = facing < 0
	var timeline: Variant = visual_config.frame_map.get(String(animation_name), null)
	if timeline == null:
		timeline = visual_config.frame_map.get(animation_name, null)
	if timeline != null and timeline.size() > 0:
		var tick: int = sheet_tick if sheet_tick >= 0 else frame
		var index: int = posmod(tick, timeline.size()) if loop else clampi(tick, 0, timeline.size() - 1)
		sheet.frame = clampi(int(timeline[index]), 0, sheet.hframes * sheet.vframes - 1)
		return
	var start: int = int(visual_config.animation_frames.get(String(animation_name), 0))
	var length: int = int(visual_config.frame_lengths.get(String(animation_name), 0))
	var local_frame: int = posmod(frame, length) if length > 0 else frame
	sheet.frame = start + local_frame

## World-unit position of the striking fist/foot tip. Used by animation tests
## and the debug overlay; it is derived from the rig transforms.
func get_strike_tip_units() -> Vector2i:
	if rig == null:
		return position_units
	var local_px: Vector2 = rig.get_strike_tip_local_px()
	return position_units + Vector2i(roundi(local_px.x * 100.0), roundi(local_px.y * 100.0))

func get_animation_name() -> StringName:
	return _current_animation

func get_animation_frame() -> int:
	return _current_animation_frame

func set_visual_override(animation_name: StringName) -> void:
	visual_override = animation_name
	_apply_visuals()

func clear_visual_override() -> void:
	if visual_override == &"":
		return
	visual_override = &""
	_apply_visuals()

## Called by Arena during hitstop. Purely visual, 1-2 px vibration.
func update_hitstop_visual(tick: int) -> void:
	if visual == null:
		return
	if frozen and flash_ticks > 0:
		visual.position.x = 1.5 if (tick & 1) == 0 else -1.5
	else:
		visual.position.x = 0.0

func _update_debug_areas() -> void:
	var boxes: Array[Rect2i] = get_hurtboxes()
	var areas: Array[Area2D] = [head_hurtbox, torso_hurtbox, legs_hurtbox]
	for i: int in range(areas.size()):
		var area: Area2D = areas[i]
		if area == null:
			continue
		if i < boxes.size():
			_place_area(area, boxes[i])
		else:
			_set_area_size(area, Vector2.ZERO)

	var hitbox: Rect2i = get_hitbox_rect()
	if hitbox.size.x > 0 and hitbox.size.y > 0:
		_place_area(hitbox_area, hitbox)
	else:
		_set_area_size(hitbox_area, Vector2.ZERO)

func _place_area(area: Area2D, world_rect: Rect2i) -> void:
	if area == null:
		return
	var relative_center: Vector2 = (
		Vector2(world_rect.position - position_units)
		+ Vector2(world_rect.size) * 0.5
	)
	area.position = relative_center / float(GameConstants.UNITS_PER_PIXEL)
	_set_area_size(area, Vector2(world_rect.size) / float(GameConstants.UNITS_PER_PIXEL))

func _set_area_size(area: Area2D, size_px: Vector2) -> void:
	if area == null:
		return
	var shape_node: CollisionShape2D = area.get_node_or_null("Shape") as CollisionShape2D
	if shape_node == null:
		return
	var rectangle: RectangleShape2D = shape_node.shape as RectangleShape2D
	if rectangle == null:
		rectangle = RectangleShape2D.new()
		shape_node.shape = rectangle
	rectangle.size = size_px

func _setup_debug_shapes() -> void:
	var areas: Array[Area2D] = [head_hurtbox, torso_hurtbox, legs_hurtbox, hitbox_area]
	for area: Area2D in areas:
		if area == null:
			continue
		var shape_node: CollisionShape2D = area.get_node_or_null("Shape") as CollisionShape2D
		if shape_node != null and shape_node.shape == null:
			var rectangle := RectangleShape2D.new()
			rectangle.size = Vector2(30, 40)
			shape_node.shape = rectangle

func _setup_collision_layers() -> void:
	var hurt_layer: int = GameConstants.LAYER_P1_HURTBOX if player_index == 0 else GameConstants.LAYER_P2_HURTBOX
	var hit_layer: int = GameConstants.LAYER_P1_HITBOX if player_index == 0 else GameConstants.LAYER_P2_HITBOX
	var enemy_hurt_layer: int = GameConstants.LAYER_P2_HURTBOX if player_index == 0 else GameConstants.LAYER_P1_HURTBOX

	var hurtboxes: Array[Area2D] = [head_hurtbox, torso_hurtbox, legs_hurtbox]
	for area: Area2D in hurtboxes:
		if area == null:
			continue
		area.collision_layer = hurt_layer
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = false
	if hitbox_area != null:
		hitbox_area.collision_layer = hit_layer
		hitbox_area.collision_mask = enemy_hurt_layer
		# Engine monitoring stays off: hit detection is an integer AABB test in
		# Arena so ordering and precision are identical on every machine.
		hitbox_area.monitoring = false
		hitbox_area.monitorable = false

func _draw() -> void:
	# Pixel-art contact shadow. Shrinks and fades with jump height.
	var height_px: float = maxf(0.0, float(-position_units.y) / float(GameConstants.UNITS_PER_PIXEL))
	var radius: float = clampf(28.0 - height_px * 0.10, 12.0, 28.0)
	var alpha: float = clampf(0.35 - height_px * 0.0018, 0.10, 0.35)
	var c := Color(0.0, 0.0, 0.0, alpha)
	var px: int = 4
	var r: int = int(radius)
	for y: int in range(-2, 3):
		var row_w: float = radius * (1.0 - absf(float(y)) * 0.28)
		var sx: float = floorf(-row_w / float(px)) * float(px)
		var sw: float = ceilf(row_w * 2.0 / float(px)) * float(px)
		draw_rect(Rect2(sx, float(y * px) - 2.0, sw, float(px)), c, true)
