shader_type spatial;
// Hand-painted look: light falls in flat steps instead of a smooth gradient.
render_mode diffuse_burley, specular_disabled;

uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.5;
uniform vec2 uv_scale = vec2(1.0);
uniform bool world_mapping = false;

group_uniforms glow;
uniform sampler2D glow_texture : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float glow_strength : hint_range(0.0, 16.0) = 0.0;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = (world_mapping ? world_position.xz : UV) * uv_scale;
	ALBEDO = texture(albedo_texture, uv).rgb * tint.rgb * COLOR.rgb;
	if (!world_mapping) {
		NORMAL_MAP = texture(normal_texture, uv).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}
	ROUGHNESS = 0.8;
	EMISSION = texture(glow_texture, uv).rgb * glow_strength;
}

#include "painted_light.gdshaderinc"
