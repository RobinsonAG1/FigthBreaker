extends Node

## Autoload in charge of scene navigation.
##
## change_scene() is intentionally synchronous in its decision (returns bool)
## and asynchronous only while the fade tween runs. The double-click guard is
## the `_changing` flag: once a transition starts, every further request is
## rejected until the fade-in of the new scene finishes.
##
## The fade overlay lives in the SceneTree root (not in the current scene), so
## it survives the scene swap.

signal scene_change_requested(path: String)

const FADE_TIME: float = 0.18
const FADE_LAYER: int = 128

## Tests disable real transitions so they can assert the decision without
## destroying the GUT runner scene.
var transitions_enabled: bool = true
var transition_count: int = 0
var last_requested_path: String = ""

var _changing: bool = false
var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null

## Returns true when the transition was accepted. A missing path is reported
## with push_error and leaves the current scene untouched.
func change_scene(path: String) -> bool:
	if _changing:
		return false
	if not ResourceLoader.exists(path, "PackedScene"):
		push_error("GameManager: scene not found: %s" % path)
		return false

	_changing = true
	transition_count += 1
	last_requested_path = path
	scene_change_requested.emit(path)

	if not transitions_enabled:
		_changing = false
		return true

	_run_transition(path)
	return true

## Test helper: forget guards and counters between test cases.
func reset_state() -> void:
	_changing = false
	transition_count = 0
	last_requested_path = ""
	_cleanup_fade()

func _run_transition(path: String) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		_changing = false
		return

	_ensure_fade(tree)
	if _fade_rect == null:
		_changing = false
		return

	var fade_out: Tween = create_tween()
	fade_out.tween_property(_fade_rect, "color:a", 1.0, FADE_TIME)
	await fade_out.finished

	var error: int = tree.change_scene_to_file(path)
	if error != OK:
		push_error("GameManager: failed to change scene to %s (error %d)" % [path, error])
		_changing = false
		_cleanup_fade()
		return

	# Let the new scene enter the tree before fading it back in.
	await tree.process_frame
	await tree.process_frame

	if _fade_rect == null or not is_instance_valid(_fade_rect):
		_changing = false
		return
	var fade_in: Tween = create_tween()
	fade_in.tween_property(_fade_rect, "color:a", 0.0, FADE_TIME)
	await fade_in.finished

	_cleanup_fade()
	_changing = false

func _ensure_fade(tree: SceneTree) -> void:
	if _fade_layer != null and is_instance_valid(_fade_layer):
		return
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "GameManagerFade"
	_fade_layer.layer = FADE_LAYER

	var holder: Control = Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade_layer.add_child(holder)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	holder.add_child(_fade_rect)

	tree.root.add_child(_fade_layer)

func _cleanup_fade() -> void:
	if _fade_layer != null and is_instance_valid(_fade_layer):
		_fade_layer.queue_free()
	_fade_layer = null
	_fade_rect = null
