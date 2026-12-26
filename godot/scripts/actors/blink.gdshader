// The whole figure white for the blink of a blow.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D tex : source_color, filter_nearest;
uniform float k = 1.0;

void fragment() {
	ALBEDO = vec3(1.0, 0.97, 0.9);
	ALPHA = step(0.5, texture(tex, UV).a) * k * 0.85;
}
