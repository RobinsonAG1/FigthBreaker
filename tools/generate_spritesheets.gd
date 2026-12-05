extends SceneTree

## Builds real, transparent sprite sheets from the articulated cutout rig.
##
##   godot --headless --path . -s tools/generate_spritesheets.gd
##
## Output per character (res://gfx/characters/<id>/):
##   spritesheet.png    -- one animation per row, frame 0 at the left
##   portrait.png       -- idle frame, 4x nearest-neighbour scale
##   manifest.json      -- row / frame / loop metadata
##   visual_config.tres -- FighterVisualConfig in SPRITE_SHEET mode
##
## The renderer used by --headless cannot read render-target textures, so the
## frame is captured from the main viewport over a magenta chroma key and the
## key is converted to alpha. The sheets are presentation assets only: combat
## still uses the deterministic tables, so frame N is frame N of the simulation.

const CELL: int = 160
const FIGHTER_SCENE: PackedScene = preload("res://fighters/fighter.tscn")
const OUT_ROOT: String = "res://gfx/characters"
const KEY_COLOR: Color = Color(1, 0, 1, 1)

var _fighter: Fighter = null
var _entries: Array[Dictionary] = []
var _cols: int = 0
var _sheet: Image = null
var _character: int = 0
var _row: int = 0
var _frame: int = 0
var _wait: int = 0
var _phase: int = 0 # 0 setup, 1 capture, 2 finish, 3 done

func _initialize() -> void:
	RenderingServer.set_default_clear_color(KEY_COLOR)

func _process(_delta: float) -> bool:
	match _phase:
		0:
			_begin_character(0)
			return false
		1:
			if _wait > 0:
				_wait -= 1
				if _wait == 0:
					_grab_frame()
				return false
			if _row >= _entries.size():
				_phase = 2
				return false
			var entry: Dictionary = _entries[_row]
			var frames: int = int(entry["frames"])
			if _frame >= frames:
				_frame = 0
				_row += 1
				return false
			var clip: AnimationClip = entry["clip"] as AnimationClip
			_fighter.rig.apply_clip(clip, _frame, 1, false)
			_wait = 2
			return false
		2:
			_finish_character()
			if _character == 0:
				_begin_character(1)
			else:
				_phase = 3
			return false
		_:
			return true

func _begin_character(index: int) -> void:
	_cleanup()
	_character = index
	_row = 0
	_frame = 0
	_wait = 0

	var preset: CharacterPresets.Preset = CharacterPresets.get_for_player(index)
	var dir_path: String = OUT_ROOT + "/" + String(preset.id)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))

	_fighter = FIGHTER_SCENE.instantiate() as Fighter
	_fighter.name = "CaptureFighter"
	_fighter.player_index = index
	_fighter.player_color = preset.accent
	root.add_child(_fighter)
	_fighter.initialize_fighter(index, Vector2i(48, 72), GameConstants.STAGE_LEFT, GameConstants.STAGE_RIGHT)
	_fighter.position = Vector2(float(CELL) * 0.5, float(CELL) * 0.88)
	_fighter.facing = 1

	_entries.clear()
	var max_frames: int = 1
	for id: StringName in preset.animation_ids:
		if not FighterAnimations.has_animation(id):
			push_warning("generate_spritesheets: missing animation '%s'" % String(id))
			continue
		var clip: AnimationClip = FighterAnimations.get_clip(id)
		if clip == null or clip.frames.is_empty():
			continue
		var frames: int = clip.frames.size()
		max_frames = maxi(max_frames, frames)
		_entries.append({
			"id": String(id),
			"clip": clip,
			"frames": frames,
			"loop": clip.loop,
		})

	_cols = max_frames
	_sheet = Image.create(_cols * CELL, _entries.size() * CELL, false, Image.FORMAT_RGBA8)
	_sheet.fill(Color(0, 0, 0, 0))
	print("generate_spritesheets: %s %dx%d cells (%dx%d px)" % [
		preset.display_name, _cols, _entries.size(), _sheet.get_width(), _sheet.get_height()
	])
	_phase = 1

func _grab_frame() -> void:
	var texture: Texture2D = root.get_texture()
	if texture == null:
		push_error("generate_spritesheets: main viewport has no texture")
		return
	var img: Image = texture.get_image()
	if img == null or img.get_width() < CELL or img.get_height() < CELL:
		push_error("generate_spritesheets: main viewport capture failed")
		return
	var cell: Image = img.get_region(Rect2i(0, 0, CELL, CELL))
	_remove_chroma_key(cell)
	_sheet.blend_rect(cell, Rect2i(0, 0, CELL, CELL), Vector2i(_frame * CELL, _row * CELL))
	_frame += 1

func _remove_chroma_key(img: Image) -> void:
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			# Magenta background and its blended shadow both keep r≈b and g≈0.
			if c.r > 0.45 and c.b > 0.45 and c.g < 0.22 and absf(c.r - c.b) < 0.30:
				img.set_pixel(x, y, Color(0, 0, 0, 0))

func _finish_character() -> void:
	var preset: CharacterPresets.Preset = CharacterPresets.get_for_player(_character)
	var dir_path: String = OUT_ROOT + "/" + String(preset.id)
	var sheet_path: String = dir_path + "/spritesheet.png"
	var err: int = _sheet.save_png(ProjectSettings.globalize_path(sheet_path))
	if err != OK:
		push_error("generate_spritesheets: could not save %s (%d)" % [sheet_path, err])

	# Portrait: first idle frame, nearest-neighbour 4x.
	var portrait: Image = _sheet.get_region(Rect2i(0, 0, CELL, CELL))
	portrait.resize(CELL * 4, CELL * 4, Image.INTERPOLATE_NEAREST)
	portrait.save_png(ProjectSettings.globalize_path(dir_path + "/portrait.png"))

	# Manifest for AnimatedSprite2D / SpriteFrames importers.
	var animations: Array[Dictionary] = []
	for i: int in range(_entries.size()):
		var entry: Dictionary = _entries[i]
		animations.append({
			"id": entry["id"],
			"row": i,
			"first_frame": i * _cols,
			"frame_count": int(entry["frames"]),
			"loop": bool(entry["loop"]),
		})
	var manifest: Dictionary = {
		"character": String(preset.id),
		"display_name": preset.display_name,
		"cell_width": CELL,
		"cell_height": CELL,
		"columns": _cols,
		"rows": _entries.size(),
		"frame_count": _cols * _entries.size(),
		"palette": _colors_to_html(preset.palette),
		"animations": animations,
	}
	var file: FileAccess = FileAccess.open(
		ProjectSettings.globalize_path(dir_path + "/manifest.json"), FileAccess.WRITE
	)
	if file != null:
		file.store_string(JSON.stringify(manifest, "\t"))
		file.close()

	# Ready-to-use visual config resource.
	var config := FighterVisualConfig.new()
	config.mode = FighterVisualConfig.Mode.SPRITE_SHEET
	# Reference the PNG on disk instead of embedding 60 MB of raw pixels.
	var sheet_texture: Texture2D = load(sheet_path) as Texture2D
	if sheet_texture != null:
		config.sprite_sheet = sheet_texture
	else:
		push_warning("generate_spritesheets: PNG not imported yet; open the editor once and re-run")
	config.hframes = _cols
	config.vframes = _entries.size()
	config.sheet_offset = Vector2(0, -64)
	for i: int in range(animations.size()):
		var entry: Dictionary = animations[i]
		var id: String = String(entry["id"])
		config.animation_frames[id] = int(entry["first_frame"])
		config.frame_lengths[id] = int(entry["frame_count"])
	ResourceSaver.save(config, dir_path + "/visual_config.tres")

	print("generate_spritesheets: wrote %s (%d animations)" % [sheet_path, animations.size()])
	_cleanup()

func _colors_to_html(colors: Array[Color]) -> Array[String]:
	var result: Array[String] = []
	for color: Color in colors:
		result.append("#" + color.to_html(false))
	return result

func _cleanup() -> void:
	if _fighter != null and is_instance_valid(_fighter):
		if _fighter.get_parent() != null:
			_fighter.get_parent().remove_child(_fighter)
		_fighter.free()
	_fighter = null
