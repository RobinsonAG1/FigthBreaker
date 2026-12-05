class_name FighterStateId
extends RefCounted

## Standalone enum shared by states, the state machine and tests. Keeping it
## outside FighterStateMachine avoids cyclic inner-enum references.

enum Id {
	IDLE,
	WALK_FORWARD,
	WALK_BACKWARD,
	CROUCH,
	JUMP,
	ATTACK,
	BLOCK,
	HITSTUN,
	BLOCKSTUN,
	KNOCKDOWN,
}

const NAMES: Dictionary = {
	Id.IDLE: "IDLE",
	Id.WALK_FORWARD: "WALK_FORWARD",
	Id.WALK_BACKWARD: "WALK_BACKWARD",
	Id.CROUCH: "CROUCH",
	Id.JUMP: "JUMP",
	Id.ATTACK: "ATTACK",
	Id.BLOCK: "BLOCK",
	Id.HITSTUN: "HITSTUN",
	Id.BLOCKSTUN: "BLOCKSTUN",
	Id.KNOCKDOWN: "KNOCKDOWN",
}

static func get_name_for(id: int) -> String:
	return str(NAMES.get(id, "UNKNOWN"))
