shader_type spatial;
// Slow, murky water. It flows along UV y, gets clearer where it is shallow and gathers foam at its banks.
render_mode diffuse_burley, specular_disabled, depth_draw_always;

uniform sampler2D ripples : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scum : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;

uniform vec4 shallow_color : source_color = vec4(0.30, 0.38, 0.27, 1.0);
uniform vec4 deep_color : source_color = vec4(0.05, 0.10, 0.09, 1.0);
uniform vec4 foam_color : source_color = vec4(0.62, 0.66, 0.52, 1.0);
uniform vec4 sheen_color : source_color = vec4(0.36, 0.46, 0.46, 1.0);
// Metres you can see into it.
uniform float clarity : hint_range(0.05, 3.0) = 0.55;
uniform float foam_width : hint_range(0.0, 0.5) = 0.10;
uniform float flow_speed : hint_range(0.0, 2.0) = 0.35;
uniform float ripple_strength : hint_range(0.0, 1.0) = 0.45;
uniform float glint : hint_range(0.0, 4.0) = 1.6;

float depth_behind(vec2 screen_uv, mat4 inverse_projection) {
	vec4 behind = inverse_projection * vec4(screen_uv * 2.0 - 1.0, texture(depth_texture, screen_uv).r, 1.0);
	return -behind.z / behind.w;
}

void fragment() {
	float drift = TIME * flow_speed;
	vec2 along = vec2(UV.x, UV.y + drift);
	vec3 wide = texture(ripples, along * vec2(0.55, 0.35)).rgb * 2.0 - 1.0;
	vec3 fine = texture(ripples, vec2(UV.x * 1.3 + 0.4, UV.y + drift * 1.6) * vec2(1.1, 0.8)).rgb * 2.0 - 1.0;
	vec2 slope = (wide.xy + fine.xy * 0.7) * ripple_strength;
	NORMAL = normalize(NORMAL + TANGENT * slope.x + BINORMAL * slope.y);

	// Bend what lies below, but never let something in front of the water leak in.
	float surface = -VERTEX.z;
	vec2 bent = SCREEN_UV + slope * 0.03;
	float below = depth_behind(bent, INV_PROJECTION_MATRIX) - surface;
	if (below < 0.0) {
		bent = SCREEN_UV;
		below = depth_behind(bent, INV_PROJECTION_MATRIX) - surface;
	}
	float murk = 1.0 - exp(-max(below, 0.0) / clarity);
	float murk_step = floor(murk * 5.0 + 0.5) / 5.0;
	vec3 water = mix(shallow_color.rgb, deep_color.rgb, mix(murk, murk_step, 0.6));

	// Flecks drift in rafts, foam clings to whatever breaks the surface.
	vec2 swirl = slope * 0.12;
	float raft = texture(scum, along * vec2(0.22, 0.09) + swirl).r;
	float fleck = texture(scum, along * vec2(1.9, 0.9) + swirl + 0.3).r;
	float bank = 1.0 - smoothstep(0.0, foam_width, depth_behind(SCREEN_UV, INV_PROJECTION_MATRIX) - surface);
	float foam = smoothstep(0.55, 0.60, raft) * smoothstep(0.50, 0.56, fleck) * 0.45;
	foam = max(foam, 0.8 * step(0.35, bank * (0.4 + fleck)));

	float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float sheen = smoothstep(0.16, 0.22, grazing) * 0.25 + smoothstep(0.36, 0.44, grazing) * 0.35;
	ALBEDO = mix(mix(water, sheen_color.rgb, sheen), foam_color.rgb, foam);
	float see_through = (1.0 - murk) * (1.0 - foam) * (1.0 - sheen);
	EMISSION = texture(screen_texture, bent).rgb * see_through;
	ALBEDO *= 1.0 - see_through;
}

void light() {
	float shadow = LIGHT_IS_DIRECTIONAL ? ATTENUATION : 1.0;
	float falloff = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float facing = smoothstep(0.0, 0.35, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += facing * shadow * falloff * LIGHT_COLOR / PI;
	// Lamps break up into long painted glints.
	float mirrored = dot(reflect(-VIEW, NORMAL), LIGHT);
	float shine = smoothstep(0.90, 0.93, mirrored) * 0.35 + smoothstep(0.975, 0.985, mirrored) * 0.65;
	SPECULAR_LIGHT += shine * glint * shadow * sqrt(falloff) * LIGHT_COLOR / PI;
}
