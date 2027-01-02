// Lambskin, hair and beard: thin shells one over the other, each with fewer curls left in it. COLOR.a says how far out a shell lies.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, alpha_to_coverage;
uniform vec3 dye = vec3(1.0);
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 u = UV * 95.0; u += vec2(n2(u * 1.7), n2(u * 1.7 + 9.0)) * 1.1 * COLOR.a;
	float n = n2(u) * 0.62 + n2(UV * 420.0) * 0.38;
	float k = 0.16 + 0.50 * COLOR.a; ALPHA = COLOR.a > 0.21 ? smoothstep(k - 0.12, k + 0.12, n) : 1.0; ALPHA_SCISSOR_THRESHOLD = 0.5; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * 900.0;
	ALBEDO = COLOR.rgb * dye * (0.8 + 2.0 * n); ROUGHNESS = 1.0; SPECULAR = 0.12; BACKLIGHT = COLOR.rgb * 0.25;
}
