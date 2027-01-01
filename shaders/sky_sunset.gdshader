shader_type sky;

// Mountain map: late afternoon sun sitting just above the ridge. The disc and
// its halo are drawn in the sky shader itself, so the glow costs nothing on
// mobile and needs no screen-space pass.
uniform vec3 zenith : source_color = vec3(0.20, 0.30, 0.50);
uniform vec3 horizon : source_color = vec3(0.99, 0.76, 0.48);
uniform vec3 below : source_color = vec3(0.45, 0.38, 0.34);
uniform vec3 sun_dir = vec3(0.0, 0.12, -1.0);
uniform vec3 sun_col : source_color = vec3(1.0, 0.88, 0.66);
uniform float glow = 1.0;

void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 c;
	if (y >= 0.0) {
		c = mix(horizon, zenith, pow(clamp(y, 0.0, 1.0), 0.42));
	} else {
		c = mix(horizon, below, pow(clamp(-y, 0.0, 1.0), 0.35));
	}
	float s = max(dot(normalize(d), normalize(sun_dir)), 0.0);
	c += sun_col * (pow(s, 320.0) * 8.0 + pow(s, 22.0) * 0.60 + pow(s, 4.0) * 0.22) * glow;
	COLOR = c;
}
