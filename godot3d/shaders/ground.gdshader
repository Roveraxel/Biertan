// The ground of the citadel: mask r = cobbles, g = earth, b = garden bed, a = daylight; the rest is grass.
shader_type spatial;
uniform sampler2D mask : repeat_disable, filter_linear;
uniform vec4 rect;      // x0, z0, width, depth of the mask in the world
uniform sampler2D cob : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cob_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gras : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gras_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool only_grass = false;
varying vec3 wp;
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1, 0, 0); BINORMAL = vec3(0, 0, -1); }
void fragment() {
	vec2 p = wp.xz;
	vec2 jag = vec2(n2(p * 1.1) + 0.5 * n2(p * 3.7), n2(p * 1.1 + 31.0) + 0.5 * n2(p * 3.7 + 17.0)) - 0.75;
	vec2 muv = (p + jag * 1.3 - rect.xy) / rect.zw;
	vec4 m = texture(mask, muv);
	if (muv.x < 0.0 || muv.y < 0.0 || muv.x > 1.0 || muv.y > 1.0) m = vec4(0.0, 0.0, 0.0, 1.0);
	if (only_grass) m = vec4(0.0, 0.15 * step(0.62, n2(p * 0.4)), 0.0, 1.0);
	float nz = n2(p * 0.9) * 0.6 + n2(p * 3.1) * 0.4;
	vec2 uc = p / 2.2;
	vec3 c = texture(cob, uc).rgb; float ch = dot(c, vec3(0.33));
	float wc = smoothstep(0.35, 0.62, m.r + (ch - 0.28) * 0.5 + (nz - 0.5) * 0.45);
	float we = smoothstep(0.30, 0.70, m.g + m.r + m.b + (nz - 0.5) * 0.5);
	vec3 d = texture(dirt, p / 3.1).rgb; vec3 g = texture(gras, p / 2.3).rgb;
	g *= mix(vec3(0.58, 0.72, 0.50), vec3(1.08, 1.12, 0.84), n2(p * 0.13) * 0.6 + n2(p * 0.7) * 0.4) * 1.35;
	d *= mix(vec3(0.50, 0.44, 0.38), vec3(0.78, 0.70, 0.60), n2(p * 0.31)); d = mix(d, d * vec3(0.55, 0.48, 0.42), smoothstep(0.3, 0.7, m.b));
	c *= mix(vec3(0.58, 0.55, 0.51), vec3(0.86, 0.82, 0.76), n2(p * 0.22) * 0.55 + n2(p * 1.4) * 0.45);
	float wet = smoothstep(0.58, 0.74, n2(p * 0.17 + 7.0) * 0.7 + n2(p * 0.9) * 0.3) * wc;
	vec3 a = mix(g, d, we); a = mix(a, c, wc);
	ALBEDO = a * mix(1.0, 0.62, wet) * mix(0.35, 1.0, m.a);
	ROUGHNESS = mix(0.95, 0.42, wet * (1.0 - ch)); SPECULAR = 0.4;
	vec3 n = mix(texture(gras_n, p / 2.3).rgb, texture(dirt_n, p / 3.1).rgb, we); NORMAL_MAP = mix(n, texture(cob_n, uc).rgb, wc); NORMAL_MAP_DEPTH = mix(0.8, 1.5, wc);
	AO = m.a; AO_LIGHT_AFFECT = 0.3;
}
