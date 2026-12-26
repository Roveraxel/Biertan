// A building cut out of the picture, set in depth at the line of its foot: whoever stands behind it is covered. Every texel keeps an even size at any zoom, with an edge one screen pixel soft.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never, blend_mix;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint = vec4(1.0);
uniform vec3 lamp_a = vec3(0.0);   // a light somebody carries: ground x, ground z, reach; no reach, no darkness
uniform vec3 lamp_b = vec3(0.0);
uniform vec3 night = vec3(0.05, 0.05, 0.07);
varying vec3 stands;

float reach(vec3 lamp) {
	return lamp.z <= 0.0 ? 0.0 : smoothstep(1.0, 0.25, distance(stands.xz, lamp.xy) / lamp.z);
}
vec3 carried() {
	return lamp_a.z + lamp_b.z <= 0.0 ? vec3(1.0) : mix(night, vec3(1.0), min(1.0, reach(lamp_a) + reach(lamp_b)));
}
void vertex() {
	stands = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);   // which piece of the texture: corner, size

void fragment() {
	vec2 size = vec2(textureSize(tex, 0));
	vec2 at = part.xy + UV * part.zw;
	vec2 p = at * size;
	vec2 w = max(fwidth(p), vec2(0.0001));
	vec2 seam = floor(p + 0.5);
	vec2 q = (seam + clamp((p - seam) / w, -0.5, 0.5)) / size;
	vec4 c = max(w.x, w.y) < 1.0 ? textureLod(tex, q, 0.0) : texture(tex, at);
	ALBEDO = c.rgb * tint.rgb * carried();
	ALPHA = c.a * tint.a;
}
