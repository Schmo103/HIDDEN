shader_type sky;
// Shows a painted sky. The picture only holds what is above the horizon, plus a few degrees below it.

uniform sampler2D picture : source_color, filter_linear, repeat_enable;
// Part of a full 180 degree panorama, from straight up, that the picture covers.
uniform float coverage : hint_range(0.1, 1.0) = 0.527344;

void sky() {
	float across = atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5;
	float down = acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI / coverage;
	COLOR = textureLod(picture, vec2(across, clamp(down, 0.001, 0.998)), 0.0).rgb;
}
