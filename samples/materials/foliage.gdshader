shader_type spatial;
// Leaves, grass and flowers: cut-out texture, stepped light, light through leaves, and wind.
render_mode cull_disabled, specular_disabled, depth_prepass_alpha;

uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float cutout : hint_range(0.0, 1.0) = 0.4;
uniform float light_through : hint_range(0.0, 1.0) = 0.45;

group_uniforms wind;
uniform float wind_strength : hint_range(0.0, 0.5) = 0.06;
uniform float wind_speed : hint_range(0.0, 5.0) = 1.4;
uniform float bend_height = 1.0;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = clamp(VERTEX.y / bend_height, 0.0, 1.0);
	float gust = sin(TIME * wind_speed + world.x * 0.35 + world.z * 0.25) + 0.4 * sin(TIME * wind_speed * 2.7 + world.x * 1.7);
	VERTEX.xz += vec2(gust, gust * 0.6) * wind_strength * bend * bend;
}

void fragment() {
	vec4 texel = texture(albedo_texture, UV);
	ALBEDO = texel.rgb * tint.rgb * COLOR.rgb;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = cutout;
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	ROUGHNESS = 1.0; // the ink pass reads 1.0 as "foliage" and draws thinner lines
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float shadow = LIGHT_IS_DIRECTIONAL ? ATTENUATION : 1.0;
	float falloff = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float steps = 0.6 * smoothstep(-0.10, 0.02, facing) + 0.4 * smoothstep(0.42, 0.50, facing);
	steps += light_through * smoothstep(0.0, 1.0, -dot(VIEW, LIGHT));
	DIFFUSE_LIGHT += steps * shadow * falloff * LIGHT_COLOR / PI;
}
