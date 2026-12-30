shader_type spatial;
// Draws ink where depth or surface direction changes sharply.
// Lives on a quad under the camera and needs the Forward+ renderer.
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform sampler2D normal_roughness_texture : hint_normal_roughness_texture, filter_nearest;
uniform vec4 ink_colour : source_color = vec4(0.05, 0.04, 0.09, 1.0);
uniform float ink_strength : hint_range(0.0, 1.0) = 0.85;
uniform float line_width : hint_range(0.5, 4.0) = 1.0;
uniform float depth_sensitivity : hint_range(0.0, 1.0) = 0.5;
uniform float crease_sensitivity : hint_range(0.0, 1.0) = 0.5;
uniform float foliage_ink : hint_range(0.0, 1.0) = 0.25;
uniform float fade_distance = 140.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float distance_at(vec2 uv, mat4 inverse_projection) {
	vec4 view = inverse_projection * vec4(uv * 2.0 - 1.0, texture(depth_texture, uv).r, 1.0);
	return -view.z / view.w;
}

void fragment() {
	vec2 pixel = line_width / VIEWPORT_SIZE;
	vec2 offsets[4] = {vec2(pixel.x, 0.0), vec2(-pixel.x, 0.0), vec2(0.0, pixel.y), vec2(0.0, -pixel.y)};
	float centre = distance_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec4 here = texture(normal_roughness_texture, SCREEN_UV);
	vec3 centre_normal = here.xyz * 2.0 - 1.0;
	float curve = -4.0 * centre;
	float crease = 0.0;
	float nearest = centre;
	for (int i = 0; i < 4; i++) {
		float there = distance_at(SCREEN_UV + offsets[i], INV_PROJECTION_MATRIX);
		curve += there;
		nearest = min(nearest, there);
		crease = max(crease, 1.0 - dot(centre_normal, texture(normal_roughness_texture, SCREEN_UV + offsets[i]).xyz * 2.0 - 1.0));
	}
	float depth_limit = mix(0.20, 0.01, depth_sensitivity);
	float crease_limit = mix(1.0, 0.15, crease_sensitivity);
	float line = smoothstep(depth_limit, depth_limit * 2.0, abs(curve) / nearest);
	line = max(line, smoothstep(crease_limit, crease_limit * 1.6, crease) * 0.8);
	line *= mix(1.0, foliage_ink, step(0.97, here.a));
	line *= 1.0 - smoothstep(fade_distance * 0.3, fade_distance, nearest);
	ALBEDO = ink_colour.rgb;
	ALPHA = line * ink_strength;
}
