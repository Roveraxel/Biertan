// A pixel picture lying on the ground: every texel keeps an even size at any zoom, with an edge one screen pixel soft.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint = vec4(1.0);

void fragment() {
	vec2 size = vec2(textureSize(tex, 0));
	vec2 p = UV * size;
	vec2 w = max(fwidth(p), vec2(0.0001));
	vec2 seam = floor(p + 0.5);
	vec2 q = (seam + clamp((p - seam) / w, -0.5, 0.5)) / size;
	ALBEDO = (max(w.x, w.y) < 1.0 ? textureLod(tex, q, 0.0) : texture(tex, UV)).rgb * tint.rgb;
}
