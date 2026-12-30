shader_type spatial;
// Painted cloth: seen from both sides, and it sways more the further down it hangs.
render_mode diffuse_burley, specular_disabled, cull_disabled;

uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.5;

group_uniforms sway;
uniform float sway_amount : hint_range(0.0, 0.2) = 0.035;
uniform float sway_speed : hint_range(0.0, 5.0) = 1.3;
// Heights in metres between which the sway grows from nothing to full.
uniform float still_above = 2.8;
uniform float loose_below = 1.0;

void vertex() {
	float looseness = smoothstep(still_above, loose_below, VERTEX.y);
	float around = atan(VERTEX.x, VERTEX.z);
	float wave = sin(TIME * sway_speed + around * 3.0 - VERTEX.y * 2.5)
			+ 0.5 * sin(TIME * sway_speed * 2.3 + around * 7.0);
	VERTEX.xz += normalize(VERTEX.xz + vec2(0.0001)) * wave * sway_amount * looseness;
}

void fragment() {
	ALBEDO = texture(albedo_texture, UV).rgb;
	NORMAL_MAP = texture(normal_texture, UV).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
	ROUGHNESS = 0.9;
}

#include "painted_light.gdshaderinc"
