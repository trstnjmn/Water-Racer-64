shader_type spatial;
render_mode cull_disabled;

// Mirrors the four GerstnerWave entries in res://src/water/wave_manager.gd.
// xy = wave direction, z = amplitude, w = wavelength.
uniform vec4 wave_direction_amplitude[4];
// x = steepness, y = speed scale, z = phase offset, w = unused.
uniform vec4 wave_shape[4];
uniform float simulation_time = 0.0;

// Live wake impulses mirrored from WaveManager by water_mesh.gd.
// xy = origin xz, z = amplitude, w = reach.
uniform vec4 wake_origin_amplitude[32];
// x = wavelength, y = expansion speed, z = lifetime, w = start time.
uniform vec4 wake_shape[32];
// xy = direction bias of the ring.
uniform vec4 wake_direction[32];
uniform int wake_count = 0;

const float GRAVITY = 9.81;

varying float v_wave_height;
varying float v_wake_height;

float wake_height_at(vec2 world_xz) {
	float total = 0.0;
	for (int i = 0; i < 32; i++) {
		if (i >= wake_count) {
			break;
		}
		vec4 origin_amplitude = wake_origin_amplitude[i];
		vec4 shape = wake_shape[i];
		float age = simulation_time - shape.w;
		if (age < 0.0 || age > shape.z) {
			continue;
		}
		vec2 delta = world_xz - origin_amplitude.xy;
		float distance = length(delta);
		if (distance > origin_amplitude.w) {
			continue;
		}
		float wave_number = TAU / max(shape.x, 0.5);
		float ring_radius = shape.y * age;
		float ring_width = max(shape.x * 0.55, 1.0);
		float ring_offset = (distance - ring_radius) / ring_width;
		float envelope = exp(-ring_offset * ring_offset);
		float decay = 1.0 - age / shape.z;
		float edge_falloff = 1.0 - smoothstep(origin_amplitude.w * 0.6, origin_amplitude.w, distance);
		float gain = envelope * decay * edge_falloff;
		if (gain <= 0.0001) {
			continue;
		}
		vec2 direction = wake_direction[i].xy;
		if (dot(direction, direction) > 0.0 && distance > 0.0001) {
			float alignment = clamp(dot(delta / distance, normalize(direction)), 0.0, 1.0);
			gain *= 0.5 + 0.5 * alignment;
		}
		float phase = wave_number * (ring_radius - distance);
		total += origin_amplitude.z * gain * sin(phase);
	}
	return total;
}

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

	// Wake am Welt-XZ auswerten, also nach der horizontalen Gerstner-
	// Verschiebung. WaveManager.get_wave_height() invertiert exakt diese
	// Verschiebung und bewertet Impulse am Weltpunkt: ohne das lief der
	// Schaum ~2 m neben dem Punkt, an dem die Physik den Auftrieb anhebt.
	vec2 world_xz = VERTEX.xz + displacement.xz;
	float wake = wake_height_at(world_xz);
	displacement.y += wake;
	VERTEX += displacement;
	NORMAL = normalize(cross(tangent_z, tangent_x));
	v_wave_height = displacement.y;
	v_wake_height = wake;
}

void fragment() {
	// Blueprint-Palette: Navy-Tiefe, Cyan-Flächen (siehe docs/DESIGN_SYSTEM.md).
	vec3 deep_color = vec3(0.012, 0.075, 0.14);
	vec3 shallow_color = vec3(0.035, 0.42, 0.52);
	float height_mix = smoothstep(-0.8, 0.8, v_wave_height);
	vec3 water_color = mix(deep_color, shallow_color, height_mix);

	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 3.0);

	ALBEDO = mix(water_color, vec3(0.13, 0.83, 0.93), fresnel * 0.28);
	// Leuchtende Kanten auf hohen Wellenkämmen — wireframe-artiger Glow.
	float crest = smoothstep(0.45, 0.95, v_wave_height);
	ALBEDO += vec3(0.04, 0.32, 0.38) * crest;

	// Whitewater on wake crests: hull wakes, ball impacts and splashdowns.
	float foam = smoothstep(0.04, 0.30, v_wake_height);
	ALBEDO = mix(ALBEDO, vec3(0.86, 0.96, 1.0), foam * 0.85);

	ROUGHNESS = mix(0.16, 0.05, fresnel);
	METALLIC = 0.0;
	SPECULAR = 0.5;
}
