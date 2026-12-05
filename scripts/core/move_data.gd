class_name MoveData
extends Resource

## Immutable frame data. The state machine reads these values; the animation
## layer is never allowed to decide when a move is active.

enum GuardType {
	MID,
	HIGH,
	LOW,
	OVERHEAD,
}

enum Stance {
	STANDING,
	CROUCHING,
	AIR,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var animation: StringName = &""
@export var stance: Stance = Stance.STANDING
@export var guard_type: GuardType = GuardType.MID

@export_group("Frame data (ticks)")
@export var startup: int = 4
@export var active: int = 2
@export var recovery: int = 8

@export_group("Damage / stun")
@export var damage: int = 40
@export var chip_damage: int = 0
@export var hitstun: int = 14
@export var blockstun: int = 10
@export var hitstop: int = 6
@export var meter_gain_hit: int = 6
@export var meter_gain_block: int = 3
@export var meter_gain_whiff: int = 2

@export_group("Movement")
## X knockback is applied forwards from the attacker's point of view.
@export var knockback: Vector2i = Vector2i(280, 0)
## Upward launch speed; > 0 knocks the defender down on landing.
@export var launch: int = 0
@export var causes_knockdown: bool = false

@export_group("Cancels")
## Strength tier for cancel routing (light=1, medium=2, heavy=3, special=4).
@export var cancel_tier: int = 0
## Minimum tier allowed to cancel this move on hit. 99 = no cancel.
@export var cancel_on_hit_min_tier: int = 99
## Minimum tier allowed to cancel this move on block. 99 = no cancel.
@export var cancel_on_block_min_tier: int = 99

@export_group("Hitbox (relative to feet, forward = +X)")
@export var hitbox: Rect2i = Rect2i(1600, -12000, 5000, 3000)

func total_ticks() -> int:
	return startup + active + recovery

func is_startup_frame(frame: int) -> bool:
	return frame >= 1 and frame <= startup

func is_active_frame(frame: int) -> bool:
	return frame > startup and frame <= startup + active

func is_recovery_frame(frame: int) -> bool:
	return frame > startup + active and frame <= total_ticks()

func to_snapshot() -> Dictionary:
	return {
		"id": String(id),
		"startup": startup,
		"active": active,
		"recovery": recovery,
		"damage": damage,
		"guard": int(guard_type),
		"cancel_tier": cancel_tier,
		"cancel_on_hit_min_tier": cancel_on_hit_min_tier,
	}
