// The flat, stepped light shared by every painted surface.
group_uniforms light_steps;
uniform float step_softness : hint_range(0.0, 0.5) = 0.05;
uniform float lamp_softness : hint_range(0.0, 1.0) = 0.4;
uniform float middle_tone : hint_range(0.0, 1.0) = 0.55;
uniform float highlight : hint_range(0.0, 1.0) = 0.0;

void light() {
	float facing = dot(NORMAL, LIGHT);
	float shadow = LIGHT_IS_DIRECTIONAL ? ATTENUATION : 1.0;
	float amount = facing * shadow;
	// Lamps get softer steps, otherwise they draw hard rings on walls and ceilings.
	float softness = LIGHT_IS_DIRECTIONAL ? step_softness : lamp_softness;
	float steps = middle_tone * smoothstep(0.02, 0.02 + softness, amount)
			+ (1.0 - middle_tone) * smoothstep(0.42, 0.42 + softness, amount);
	float falloff = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	DIFFUSE_LIGHT += steps * falloff * LIGHT_COLOR / PI;
	float shine = smoothstep(0.90, 0.92, dot(NORMAL, normalize(LIGHT + VIEW)));
	SPECULAR_LIGHT += shine * highlight * shadow * falloff * LIGHT_COLOR / PI;
}
