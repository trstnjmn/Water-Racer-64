shader_type spatial;
render_mode cull_disabled;

// Mirrors the four GerstnerWave entries in res://src/water/wave_manager.gd.
// xy = wave direction, z = amplitude, w = wavelength.
uniform vec4 wave_direction_amplitude[4];
// x = steepness, y = speed scale, z = phase offset, w = unused.
uniform vec4 wave_shape[4];
uniform float simulation_time = 0.0;

const float GRAVITY = 9.81;

varying float v_wave_height;

void vertex() {
	vec3 displacement = vec3(0.0);
	vec3 tangent_x = vec3(1.0, 0.0, 0.0);
	vec3 tangent_z = vec3(0.0, 0.0, 1.0);

	for (int i = 0; i < 4; i++) {
		vec4 direction_amplitude = wave_direction_amplitude[i];
		vec4 shape = wave_shape[i];

		vec2 direction = normalize(direction_amplitude.xy);
		float amplitude = direction_amplitude.z;
		float wavelength = max(direction_amplitude.w, 0.1);
		float steepness = shape.x;
		float speed_scale = shape.y;
		float phase_offset = shape.z;

		float wave_number = TAU / wavelength;
		float angular_frequency = sqrt(GRAVITY * wave_number) * speed_scale;
		float phase = wave_number * dot(direction, VERTEX.xz) - angular_frequency * simulation_time + phase_offset;
		float sin_phase = sin(phase);
		float cos_phase = cos(phase);
		float qa = steepness / wave_number;

		displacement.x += direction.x * qa * cos_phase;
		displacement.z += direction.y * qa * cos_phase;
		displacement.y += amplitude * sin_phase;

		tangent_x.x -= qa * direction.x * direction.x * wave_number * sin_phase;
		tangent_x.z -= qa * direction.x * direction.y * wave_number * sin_phase;
		tangent_x.y += amplitude * direction.x * wave_number * cos_phase;

		tangent_z.x -= qa * direction.y * direction.x * wave_number * sin_phase;
		tangent_z.z -= qa * direction.y * direction.y * wave_number * sin_phase;
		tangent_z.y += amplitude * direction.y * wave_number * cos_phase;
	}

	VERTEX += displacement;
	NORMAL = normalize(cross(tangent_z, tangent_x));
	v_wave_height = displacement.y;
}

void fragment() {
	vec3 deep_color = vec3(0.006, 0.045, 0.09);
	vec3 shallow_color = vec3(0.025, 0.26, 0.34);
	float height_mix = smoothstep(-0.8, 0.8, v_wave_height);
	vec3 water_color = mix(deep_color, shallow_color, height_mix);

	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 3.0);

	ALBEDO = mix(water_color, vec3(0.30, 0.55, 0.72), fresnel * 0.35);
	ALBEDO += vec3(0.06, 0.14, 0.16) * smoothstep(0.35, 0.85, v_wave_height);
	ROUGHNESS = mix(0.16, 0.05, fresnel);
	METALLIC = 0.0;
	SPECULAR = 0.5;
}
