// Everything built in the town: a photographed texture, coloured by the paint of each house (COLOR, with the daylight of
// each corner already in it). The texture directions come from the face itself, as tools/town3d.py lays them.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 mean = vec3(0.3);
uniform float size = 2.0;       // metres one picture covers
uniform float rough = 0.9;
uniform float bump = 1.0;
uniform float chroma = 0.35;    // how much of the photograph's own colour stays
uniform float metal = 0.0;
uniform float dirt = 0.0;       // damp and mud at the foot of the walls
uniform float thin = 0.0;       // cloth: the sun comes through
uniform float moss = 0.0;       // roofs: tiles burnt unevenly, soot, lichen on the old ones
uniform float wear = 0.0;       // old limewash: washed out, streaked, gone to the stone in places
uniform sampler2D under : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D under_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying float flat_;
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 t = abs(NORMAL.y) > 0.97 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL));
	flat_ = abs(NORMAL.y);
	TANGENT = t; BINORMAL = normalize(cross(NORMAL, t));
}
void fragment() {
	vec2 uv = UV / size;
	vec3 c = texture(tex, uv).rgb;
	vec3 w = vec3(0.3, 0.59, 0.11);
	vec3 r = mix(vec3(dot(c, w) / dot(mean, w)), c / mean, chroma);
	float big = n2(UV * 0.35) * 0.6 + n2(UV * 1.3) * 0.4;
	vec3 a = COLOR.rgb * r * (0.84 + 0.32 * big);
	if (dirt > 0.0 && flat_ < 0.9) {
		float e = wp.y - 0.35 - 0.7 * n2(wp.xz * 1.7) * n2(wp.xz * 0.5);
		a *= mix(vec3(0.50, 0.44, 0.36), vec3(1.0), clamp(1.0 - dirt + dirt * smoothstep(-0.4, 0.5, e), 0.0, 1.0));
	}
	if (moss > 0.0) {
		float id = h2(floor(vec2(UV.x / 0.19, UV.y / 0.23))); a *= 0.72 + 0.5 * id; a = mix(a, a * vec3(0.72, 0.80, 0.86), step(0.82, fract(id * 7.3)));
		float k = n2(UV * 0.55 + 4.0) * 0.55 + n2(UV * 2.3) * 0.30 + n2(UV * 9.0) * 0.15; a *= mix(0.62, 1.05, smoothstep(0.25, 0.6, k));
		float li = smoothstep(0.60, 0.70, n2(UV * 0.7 + 21.0) * 0.5 + n2(UV * 4.1) * 0.25 + n2(UV * 17.0) * 0.25); a = mix(a, vec3(0.16, 0.165, 0.095) * (0.6 + r.g * 0.5) * COLOR.a, li * 0.75);
	}
	vec3 nm = texture(nor, uv).rgb; float nd = bump;
	if (wear > 0.0 && flat_ < 0.5) {
		float l = dot(a, w); float wash = n2(UV * 0.45 + 7.0) * 0.6 + n2(UV * 2.1) * 0.4;
		a = mix(a, l * vec3(1.16, 1.05, 0.88), 0.34 + 0.40 * smoothstep(0.35, 0.8, wash));
		float run = n2(vec2(UV.x * 2.6, UV.y * 0.35)) * 0.6 + n2(vec2(UV.x * 11.0, UV.y * 1.3)) * 0.4; a *= mix(0.90, 1.04, smoothstep(0.2, 0.75, run));
		float f = n2(UV * 0.8 + 3.0) * 0.50 + n2(UV * 2.9) * 0.28 + n2(UV * 9.0) * 0.15 + n2(UV * 31.0) * 0.07;
		float th = 0.76 - 0.17 * smoothstep(1.9, 0.0, wp.y); float g = smoothstep(th, th + 0.012, f); float rim = smoothstep(th - 0.035, th, f) * (1.0 - g);
		vec3 st = texture(under, UV / 1.5).rgb; a = mix(a * (1.0 - 0.28 * rim), st * 1.05 * COLOR.a, g); nm = mix(nm, texture(under_n, UV / 1.5).rgb, g); nd = mix(nd, 1.7, g);
	}
	ALBEDO = min(a, vec3(0.92)); ROUGHNESS = rough; METALLIC = metal; SPECULAR = 0.35;
	NORMAL_MAP = nm; NORMAL_MAP_DEPTH = nd;
	BACKLIGHT = a * thin; AO = COLOR.a; AO_LIGHT_AFFECT = 0.25;
}
