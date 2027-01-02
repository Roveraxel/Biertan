// Long wet hair: each ribbon is a bundle, parted into strands, thinner towards the end.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, alpha_to_coverage;
float h1(float p) { return fract(sin(p * 91.7) * 43758.5); }
void fragment() {
	float id = floor(UV.x * 9.0); float gap = abs(fract(UV.x * 9.0) - 0.5) * 2.0; float end = 0.45 + 0.55 * h1(id + floor(COLOR.r * 300.0));
	ALPHA = smoothstep(end + 0.05, end - 0.05, UV.y) * smoothstep(1.02 - 0.55 * UV.y, 0.85 - 0.55 * UV.y, gap); ALPHA_SCISSOR_THRESHOLD = 0.45; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * 256.0;
	ALBEDO = COLOR.rgb * (0.7 + 0.7 * h1(id + 3.0)); ROUGHNESS = 0.42; SPECULAR = 0.35; BACKLIGHT = COLOR.rgb * 0.2;
}
