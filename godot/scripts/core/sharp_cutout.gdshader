// A building cut out of the picture, set in depth at the line of its foot: whoever stands behind it is covered. Every texel keeps an even size at any zoom, with an edge one screen pixel soft.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never, blend_mix;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint = vec4(1.0);
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);   // which piece of the texture: corner, size

void fragment() {
	vec2 size = vec2(textureSize(tex, 0));
	vec2 at = part.xy + UV * part.zw;
	vec2 p = at * size;
	vec2 w = max(fwidth(p), vec2(0.0001));
	vec2 seam = floor(p + 0.5);
	vec2 q = (seam + clamp((p - seam) / w, -0.5, 0.5)) / size;
	vec4 c = max(w.x, w.y) < 1.0 ? textureLod(tex, q, 0.0) : texture(tex, at);
	ALBEDO = c.rgb * tint.rgb;
	ALPHA = c.a * tint.a;
}
