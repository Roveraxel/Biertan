// Small panes in lead. COLOR.r: somebody is at home; COLOR.g: a tall church window; COLOR.b: chance.
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec2 p = UV * (COLOR.g > 0.5 ? vec2(7.0, 7.0) : vec2(9.0, 7.0));
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.5;
	vec2 f = abs(fract(q) - 0.5); float lead = smoothstep(0.43, 0.47, max(f.x, f.y));
	vec2 id = floor(q); float h = fract(sin(dot(id, vec2(12.9, 78.2)) + COLOR.b * 40.0) * 43758.5);
	vec3 pane = mix(vec3(0.035, 0.045, 0.045), vec3(0.07, 0.085, 0.075), h);
	ALBEDO = mix(pane, vec3(0.03), lead); ROUGHNESS = mix(0.08 + 0.18 * h, 0.7, lead); SPECULAR = 0.7;
	NORMAL = normalize(NORMAL + (h - 0.5) * 0.10 * vec3(1.0, 0.6, 0.0));
	EMISSION = COLOR.r > 0.5 ? vec3(1.0, 0.50, 0.16) * (0.35 + 0.5 * h) * (1.0 - lead) * 0.9 : vec3(0.0);
}
