// Magic Circle VFX — additive flipbook shader for Godot 4 (3D).
// Plays an 8x6 black-background loop sheet (and an optional 8x3 cast sheet) on a mesh.
// clock < 0  : loop forever on TIME (drop-in use).
// clock >= 0 : seconds since cast started (driven by MagicCircleCaster): cast frames -> loop.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D sheet : source_color, filter_linear, repeat_disable;
uniform sampler2D cast_sheet : source_color, filter_linear, repeat_disable;
uniform int columns = 8;
uniform int rows = 6;
uniform int frame_count = 48;
uniform int cast_rows = 3;
uniform int cast_frame_count = 24;
uniform float fps = 12.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float intensity : hint_range(0.0, 8.0) = 1.5;
uniform float time_offset = 0.0;
uniform float clock = -1.0;

void fragment() {
	vec2 uvc = clamp(UV, vec2(0.002), vec2(0.998));
	vec3 col;
	if (clock >= 0.0 && clock * fps < float(cast_frame_count)) {
		int f = int(floor(clock * fps));
		vec2 cell = vec2(float(f % columns), float(f / columns));
		col = texture(cast_sheet, (cell + uvc) / vec2(float(columns), float(cast_rows))).rgb;
	} else {
		float t = clock >= 0.0 ? clock * fps - float(cast_frame_count) : (TIME + time_offset) * fps;
		int f = int(floor(t)) % frame_count;
		vec2 cell = vec2(float(f % columns), float(f / columns));
		col = texture(sheet, (cell + uvc) / vec2(float(columns), float(rows))).rgb;
	}
	ALBEDO = col * tint.rgb * intensity;
}
