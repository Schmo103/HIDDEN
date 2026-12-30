shader_type spatial;
// Meadow ground. Vertex colour red paints the dirt path, green paints the forest floor.
render_mode specular_disabled;

uniform sampler2D dirt_texture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 dirt_tint : source_color = vec4(1.0);
uniform vec4 grass_dark : source_color = vec4(0.10, 0.26, 0.16, 1.0);
uniform vec4 grass_light : source_color = vec4(0.36, 0.52, 0.20, 1.0);
uniform sampler2D patches : repeat_enable, filter_linear_mipmap;
uniform float patch_size = 38.0;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 place = world_position.xz;
	float broad = texture(patches, place / patch_size).r;
	float fine = texture(patches, place / 6.0).r;
	float tone = floor((broad * 0.7 + fine * 0.3) * 5.0) / 4.0;
	vec3 grass = mix(grass_dark.rgb, grass_light.rgb, clamp(tone, 0.0, 1.0));
	vec3 dirt = texture(dirt_texture, place / 4.0).rgb;
	float path = smoothstep(0.45, 0.52, COLOR.r + (fine - 0.5) * 0.5);
	float forest = smoothstep(0.4, 0.6, COLOR.g + (fine - 0.5) * 0.6);
	ALBEDO = mix(mix(grass, dirt * 0.8, forest), dirt * dirt_tint.rgb, path);
	ROUGHNESS = 1.0;
}

void light() {
	float amount = dot(NORMAL, LIGHT) * (LIGHT_IS_DIRECTIONAL ? ATTENUATION : 1.0);
	float falloff = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	DIFFUSE_LIGHT += (0.65 * smoothstep(0.02, 0.08, amount) + 0.35 * smoothstep(0.38, 0.46, amount)) * falloff * LIGHT_COLOR / PI;
}
