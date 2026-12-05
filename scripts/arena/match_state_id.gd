class_name MatchStateId
extends RefCounted

enum State {
	INTRO,
	FIGHT,
	ROUND_END,
	MATCH_END,
}

const NAMES: Dictionary = {
	State.INTRO: "INTRO",
	State.FIGHT: "FIGHT",
	State.ROUND_END: "ROUND_END",
	State.MATCH_END: "MATCH_END",
}

static func get_name_for(state: int) -> String:
	return str(NAMES.get(state, "UNKNOWN"))
