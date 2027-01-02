// The photographed sky; by night the same clouds, with the sun turned down to a moon.
shader_type sky;
uniform sampler2D pano : source_color, filter_linear;
uniform vec3 tint = vec3(1.0);
uniform float most = 60.0;
void sky() { COLOR = min(texture(pano, SKY_COORDS).rgb, vec3(most)) * tint; }
