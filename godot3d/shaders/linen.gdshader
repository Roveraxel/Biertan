// The linen shirt. COLOR.a is the way from the hem or the cuff (half a metre is 1); the red stitching is drawn along it.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float sleeve = 0.0;     // the wide band across the shoulder of the sleeve
uniform vec3 dye = vec3(1.0);
void fragment() {
	vec3 w = texture(weave, UV * 9.0).rgb; vec3 a = COLOR.rgb * dye * w * 1.75;
	float d = COLOR.a * 0.5; vec2 c = vec2(fract(UV.x / 0.020) - 0.5, (d - 0.042) / 0.020);
	float di = abs(c.x) + abs(c.y); float s = step(abs(d - 0.022), 0.0022) + step(abs(d - 0.062), 0.0022) + step(di, 0.46) * step(0.20, di) + step(abs(d - 0.072), 0.003) * step(0.0, c.x);
	if (sleeve > 0.5) {
		float v = (d - 0.385) / 0.022; vec2 q = vec2(fract(UV.x / 0.022) - 0.5, fract(v) - 0.5); float row = floor(v); float e = abs(q.x) + abs(q.y);
		float pat = mod(row, 2.0) < 0.5 ? step(e, 0.47) * step(0.24, e) + step(e, 0.12) : step(abs(abs(q.x) - abs(q.y)), 0.09) * step(e, 0.8) + step(abs(q.x), 0.06) * step(abs(q.y), 0.3);
		s += pat * step(-1.5, row) * step(row, 1.5) + step(abs(d - 0.349), 0.0028) + step(abs(d - 0.432), 0.0028) + step(abs(d - 0.343), 0.0012) + step(abs(d - 0.438), 0.0012);
		float ve = step(d, 0.343) * step(0.10, d) * step(abs(fract(UV.x / 0.115) - 0.5), 0.085); float w2 = fract(d / 0.030) - 0.5; float z2 = (fract(UV.x / 0.115) - 0.5) / 0.085; s += ve * (step(abs(abs(z2) - abs(w2) * 1.5), 0.16) + step(abs(z2) + abs(w2) * 3.0, 0.3));
	}
	float thread = 0.75 + 0.5 * texture(weave, UV * 30.0).g;
	float worn = smoothstep(0.02, 0.0, abs(fwidth(d)) - 0.012);
	a = mix(a, vec3(0.22, 0.022, 0.018) * thread, clamp(s, 0.0, 1.0) * 0.9 * worn);
	a *= mix(vec3(0.62, 0.54, 0.43), vec3(1.0), smoothstep(-0.01, 0.06, d));
	ALBEDO = a; ROUGHNESS = 0.95; SPECULAR = 0.15; NORMAL_MAP = texture(nor, UV * 9.0).rgb; NORMAL_MAP_DEPTH = 0.5; BACKLIGHT = a * 0.15;
}
