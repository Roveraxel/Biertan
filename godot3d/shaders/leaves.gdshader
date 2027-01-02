// Leaves and grass: cut out, lit through, moved by the wind.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway = 0.05;
uniform bool tuft = false;
uniform vec3 tint = vec3(1.0);
varying vec3 v_t;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = tuft ? (1.0 - UV.y) : 1.0;
	float s = sin(TIME * 1.3 + w.x * 0.35 + w.z * 0.28) + 0.5 * sin(TIME * 3.1 + w.x * 1.9 + w.y * 1.3);
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(s, 0.25 * s, s * 0.6)) * sway * h;
	float k = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 437.5);
	v_t = mix(vec3(0.86, 0.95, 0.80), vec3(1.25, 1.06, 0.80), k) * tint * (tuft ? mix(0.55, 1.15, h) : COLOR.r * 1.25);
	if (tuft) NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec4 t = texture(tex, UV);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = t.rgb * v_t; ROUGHNESS = 0.9; ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42;
	BACKLIGHT = t.rgb * v_t * 0.55;
}
