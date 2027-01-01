shader_type sky;

// Mountain map: late afternoon sun sitting just above the ridge. The disc and
// its halo are drawn in the sky shader itself, so the glow costs nothing on
// mobile and needs no screen-space pass.
uniform vec3 zenith : source_color = vec3(0.13, 0.21, 0.40);
uniform vec3 horizon : source_color = vec3(0.88, 0.60, 0.38);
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
	// disc, tight halo, wide haze: the disc has to read as a disc from the
	// chase camera, so it is drawn wide enough to survive the tonemap
	c += sun_col * (smoothstep(0.99950, 0.99978, s) * 14.0 + pow(s, 150.0) * 1.2 + pow(s, 14.0) * 0.35 + pow(s, 3.0) * 0.12) * glow;
	COLOR = c;
}
