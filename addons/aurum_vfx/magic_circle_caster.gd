## MagicCircleCaster — Spawn 2D or 3D additive magic circles (cast -> loop -> fade out -> free).
##
## Features:
##   - 3D: duplicates the ShaderMaterial per instance so runtime `tint` and `clock` changes
##     never bleed across concurrent circles
##   - 2D: plays optional `"cast"` one-shot animation, transitions to `"loop"`, fades out, frees
##
## Usage (3D):
##   const CIRCLE_3D := preload("res://samples/magic_circle/fire-pentagram_3d.tscn")
##   MagicCircleCaster.spawn_3d(CIRCLE_3D, self, 2.0, Color(0.35, 0.85, 1.0))
##
## Usage (2D):
##   const CIRCLE_2D := preload("res://samples/magic_circle/fire-pentagram_2d.tscn")
##   MagicCircleCaster.spawn_2d(CIRCLE_2D, self, global_position)
class_name MagicCircleCaster
extends RefCounted


## 3D: spawns `scene` under `parent`, gives it a unique ShaderMaterial copy,
## runs cast (if `cast_sheet` is present and `play_cast` is true) -> loop -> fade out -> free.
static func spawn_3d(
	scene: PackedScene,
	parent: Node3D,
	hold: float = 1.5,
	tint: Color = Color.WHITE,
	peak: float = 1.5,
	fade_in: float = 0.25,
	fade_out: float = 0.4,
	play_cast: bool = true
) -> MeshInstance3D:
	assert(scene != null, "MagicCircleCaster.spawn_3d: scene must not be null")
	assert(parent != null, "MagicCircleCaster.spawn_3d: parent must not be null")
	var circle := scene.instantiate() as MeshInstance3D
	assert(circle != null, "MagicCircleCaster.spawn_3d: scene root must be MeshInstance3D")
	parent.add_child(circle)
	circle.position.y += 0.02

	var base_mat := circle.get_surface_override_material(0) as ShaderMaterial
	assert(base_mat != null, "MagicCircleCaster.spawn_3d: surface_material_override/0 must be ShaderMaterial")
	var mat := base_mat.duplicate() as ShaderMaterial
	circle.set_surface_override_material(0, mat)
	mat.set_shader_parameter("tint", tint)

	var set_intensity := func(v: float) -> void: mat.set_shader_parameter("intensity", v)
	var tw := circle.create_tween()
	if play_cast and mat.get_shader_parameter("cast_sheet") != null:
		var fps := maxf(0.001, float(mat.get_shader_parameter("fps")))
		var cast_len := float(mat.get_shader_parameter("cast_frame_count")) / fps
		var total := cast_len + hold + fade_out
		var set_clock := func(v: float) -> void: mat.set_shader_parameter("clock", v)
		set_clock.call(0.0)
		set_intensity.call(peak)
		tw.set_parallel(true)
		tw.tween_method(set_clock, 0.0, total, total)
		tw.tween_method(set_intensity, peak, 0.0, fade_out).set_delay(cast_len + hold)
		tw.chain().tween_callback(circle.queue_free)
		return circle

	mat.set_shader_parameter("time_offset", randf() * 4.0)
	set_intensity.call(0.0)
	tw.tween_method(set_intensity, 0.0, peak, fade_in)
	tw.tween_interval(hold)
	tw.tween_method(set_intensity, peak, 0.0, fade_out)
	tw.tween_callback(circle.queue_free)
	return circle


## 2D: spawns `scene` under `parent` at `at` (local/parent space or global_position),
## plays `"cast"` -> `"loop"` -> fade out -> free.
static func spawn_2d(
	scene: PackedScene,
	parent: Node,
	at: Vector2,
	hold: float = 1.5,
	fade_in: float = 0.25,
	fade_out: float = 0.4,
	play_cast: bool = true,
	tint: Color = Color.WHITE,
	scale_factor: float = 1.0
) -> AnimatedSprite2D:
	assert(scene != null, "MagicCircleCaster.spawn_2d: scene must not be null")
	assert(parent != null, "MagicCircleCaster.spawn_2d: parent must not be null")
	var circle := scene.instantiate() as AnimatedSprite2D
	assert(circle != null, "MagicCircleCaster.spawn_2d: scene root must be AnimatedSprite2D")
	var cast := play_cast and circle.sprite_frames != null and circle.sprite_frames.has_animation(&"cast")
	if cast:
		circle.autoplay = ""
	parent.add_child(circle)
	circle.position = at
	circle.scale *= scale_factor
	var tw := circle.create_tween()
	if cast:
		circle.modulate = Color(tint.r, tint.g, tint.b, tint.a)
		circle.play(&"cast")
		circle.animation_finished.connect(func() -> void: circle.play(&"loop"), CONNECT_ONE_SHOT)
		var cast_fps := maxf(0.001, circle.sprite_frames.get_animation_speed(&"cast"))
		var cast_len := float(circle.sprite_frames.get_frame_count(&"cast")) / cast_fps
		tw.tween_interval(cast_len + hold)
	else:
		var anim_name := circle.animation if not String(circle.animation).is_empty() else &"loop"
		if circle.sprite_frames != null and circle.sprite_frames.has_animation(anim_name):
			var fc := circle.sprite_frames.get_frame_count(anim_name)
			if fc > 0:
				circle.frame = randi() % fc
			circle.play(anim_name)
		circle.modulate = Color(tint.r, tint.g, tint.b, 0.0)
		tw.tween_property(circle, "modulate:a", tint.a, fade_in)
		tw.tween_interval(hold)
	tw.tween_property(circle, "modulate:a", 0.0, fade_out)
	tw.tween_callback(circle.queue_free)
	return circle
