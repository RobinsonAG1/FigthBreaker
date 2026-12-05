class_name SequenceInputSource
extends InputSource

## Test input source: each entry in `pattern` contains dir0/btn0 and dir1/btn1
## for one arena tick. The test advances `cursor` explicitly.

var pattern: Array = []
var cursor: int = 0

func poll(player_index: int) -> Dictionary:
	if cursor < 0 or cursor >= pattern.size():
		return {"direction": Vector2i.ZERO, "buttons": 0}
	var entry: Dictionary = pattern[cursor] as Dictionary
	var direction: Vector2i = entry.get("dir%d" % player_index, Vector2i.ZERO) as Vector2i
	var buttons: int = int(entry.get("btn%d" % player_index, 0))
	return {"direction": direction, "buttons": buttons}
