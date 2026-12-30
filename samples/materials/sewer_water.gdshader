shader_type spatial;
// Slow, murky water: streaks of lighter paint drift along the tunnel, which runs along UV y.
render_mode diffuse_burley, specular_disabled;

uniform sampler2D streaks : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 deep_color : source_color = vec4(0.10, 0.16, 0.13, 1.0);
uniform vec4 streak_color : source_color = vec4(0.27, 0.36, 0.25, 1.0);
uniform float flow_speed : hint_range(0.0, 2.0) = 0.25;

void fragment() {
	float drift = TIME * flow_speed;
	float wide = texture(streaks, vec2(UV.x * 0.9, (UV.y + drift) * 0.12)).r;
	float fine = texture(streaks, vec2(UV.x * 1.7 + 0.4, (UV.y + drift * 1.7) * 0.2)).g;
	float paint = smoothstep(0.62, 0.66, wide) * 0.6 + smoothstep(0.66, 0.68, fine) * 0.4;
	ALBEDO = mix(deep_color.rgb, streak_color.rgb, paint);
	ROUGHNESS = 0.4;
}

#include "painted_light.gdshaderinc"
