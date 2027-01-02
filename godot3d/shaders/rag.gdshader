// Cloth that has lain in the ground: threadbare, earth up from the hem, old blood down the front.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 dye = vec3(1.0);
uniform float blood = 1.0;
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 u = UV; float n = n2(u * 9.0) * 0.5 + n2(u * 23.0) * 0.3 + n2(u * 61.0) * 0.2; float low = u.y > 0.0 ? 0.55 * smoothstep(0.22, 0.0, u.y) : smoothstep(-1.15, -0.45, u.y);
	float thin = smoothstep(0.66, 0.74, n2(u * 14.0 + 5.0) * 0.55 + n2(u * 47.0) * 0.45); float mesh = step(0.5, h2(floor(u * 420.0)));
	if (thin * mesh > 0.5) discard;
	vec3 a = COLOR.rgb * dye * texture(weave, u * 9.0).rgb * 1.75; a *= mix(0.62, 1.1, n);
	a = mix(a, vec3(0.045, 0.033, 0.022) * (0.6 + n), clamp(smoothstep(0.42, 0.75, n + low * 0.42) * 0.85, 0.0, 1.0));
	float run = n2(vec2(u.x * 26.0, u.y * 2.2)) * 0.6 + n2(vec2(u.x * 60.0, u.y * 5.0)) * 0.4; float front = smoothstep(0.17, 0.05, abs(u.x + 0.01)); a = mix(a, vec3(0.055, 0.008, 0.005) * (0.7 + n), smoothstep(0.50, 0.58, run + front * 0.10 - (1.0 - front)) * 0.9 * blood * smoothstep(-0.95, -1.25, u.y));
	ALBEDO = a; ROUGHNESS = 0.97; SPECULAR = 0.1; NORMAL_MAP = texture(nor, u * 9.0).rgb; NORMAL_MAP_DEPTH = 0.8; BACKLIGHT = a * 0.2;
}
