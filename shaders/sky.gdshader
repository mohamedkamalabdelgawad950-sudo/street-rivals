shader_type sky;

// Egyptian coastal daylight: deep blue overhead, hazy pale blue at the horizon.
uniform vec3 zenith : source_color = vec3(0.03, 0.22, 0.68);
uniform vec3 horizon : source_color = vec3(0.45, 0.70, 0.94);
uniform vec3 below : source_color = vec3(0.46, 0.53, 0.60);

void sky() {
	float y = EYEDIR.y;
	if (y >= 0.0) {
		COLOR = mix(horizon, zenith, pow(clamp(y, 0.0, 1.0), 0.35));
	} else {
		COLOR = mix(horizon, below, pow(clamp(-y, 0.0, 1.0), 0.35));
	}
}
