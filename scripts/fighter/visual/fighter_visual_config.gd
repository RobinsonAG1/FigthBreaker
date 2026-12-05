class_name FighterVisualConfig
extends Resource

## Swapping the cutout rig for a sprite sheet only changes this resource.
## Combat code always requests (animation name, tick frame); the visual layer
## decides how to display it.

enum Mode {
	RIGGED,
	SPRITE_SHEET,
}

@export var mode: Mode = Mode.RIGGED
@export var sprite_sheet: Texture2D = null
@export var hframes: int = 1
@export var vframes: int = 1
## animation name -> first frame index in the sheet.
@export var animation_frames: Dictionary = {}
## animation name -> how many sheet frames to loop (0 = one-to-one).
@export var frame_lengths: Dictionary = {}
## Optional, takes priority over animation_frames/frame_lengths:
## animation name -> PackedInt32Array with one sheet frame index per tick.
## Looping clips are indexed by an unbounded tick (wrapped by the array size),
## so a loop can last longer than the rig clip; the others are clamped.
@export var frame_map: Dictionary = {}
@export var sheet_offset: Vector2 = Vector2(0, -60)
