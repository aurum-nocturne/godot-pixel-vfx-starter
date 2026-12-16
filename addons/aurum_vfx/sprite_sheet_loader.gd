## PixelSheetLoader — Runtime horizontal-strip & grid spritesheet slicer for Godot 4.
##
## Builds a SpriteFrames resource in memory from any strip or grid Texture2D without
## needing pre-generated `.tres` files. Pairs directly with `PixelVfxPlayer.spawn()`.
##
## Usage:
##   var sheet := preload("res://my_slash_sheet.png")
##   var frames := PixelSheetLoader.build_sprite_frames(sheet, Vector2i(64, 64), 10, 16.0, false)
##   var fx := PixelVfxPlayer.spawn(self, frames, pos, my_sfx, 3, 2.0)
class_name PixelSheetLoader
extends RefCounted


## Slice `sheet` into `frame_count` AtlasTexture frames of `frame_size`.
## If `columns <= 0`, columns are inferred from `int(sheet.get_width()) / frame_size.x`.
static func build_sprite_frames(
	sheet: Texture2D,
	frame_size: Vector2i,
	frame_count: int,
	fps: float = 12.0,
	loop: bool = false,
	columns: int = 0,
	anim_name: StringName = &"default"
) -> SpriteFrames:
	assert(sheet != null, "PixelSheetLoader.build_sprite_frames: sheet must not be null")
	assert(frame_size.x > 0 and frame_size.y > 0, "PixelSheetLoader: frame_size must be positive")
	assert(frame_count > 0, "PixelSheetLoader: frame_count must be positive")

	var cols: int = columns
	if cols <= 0:
		cols = maxi(1, int(floor(float(sheet.get_width()) / float(frame_size.x))))

	var sf := SpriteFrames.new()
	if anim_name != &"default" and sf.has_animation(&"default"):
		sf.remove_animation(&"default")
	if not sf.has_animation(anim_name):
		sf.add_animation(anim_name)
	sf.set_animation_loop(anim_name, loop)
	sf.set_animation_speed(anim_name, fps)

	for i in frame_count:
		var col := i % cols
		var row := int(floor(float(i) / float(cols)))
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(col * frame_size.x, row * frame_size.y, frame_size.x, frame_size.y)
		sf.add_frame(anim_name, atlas)

	return sf
