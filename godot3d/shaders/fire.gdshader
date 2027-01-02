shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, shadows_disabled, fog_disabled;
uniform float heat = 1.0; uniform vec3 tint = vec3(1.0);
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0, 1, 0), INV_VIEW_MATRIX[2].xyz)), 0), vec4(0, 1, 0, 0), vec4(normalize(INV_VIEW_MATRIX[2].xyz * vec3(1, 0, 1)), 0), MODEL_MATRIX[3]); }
void fragment() {
	vec2 u = vec2(UV.x - 0.5, 1.0 - UV.y);
	float n = n2(vec2(u.x * 5.0, u.y * 3.2 - TIME * 2.6)) * 0.65 + n2(vec2(u.x * 11.0, u.y * 7.0 - TIME * 4.4)) * 0.35;
	float w = 0.34 * (1.0 - u.y) * (0.6 + 0.6 * heat);
	float f = smoothstep(w, w * 0.25, abs(u.x + (n - 0.5) * 0.22 * u.y * 2.0)) * smoothstep(0.35 + 0.6 * heat, 0.0, u.y + (n - 0.4) * 0.5) * smoothstep(0.0, 0.06, u.y);
	ALBEDO = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.78, 0.32), smoothstep(0.35, 0.95, f)) * tint * f * 1.6 * heat;
}
