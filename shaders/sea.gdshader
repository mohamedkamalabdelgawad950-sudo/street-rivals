shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Sea for the corniche. The ripple only perturbs the normal: no vertex work, so
// the coarse polar fan stays cheap. Ripple detail fades with distance, because
// a high-frequency pattern on a far mesh aliases into white noise.
uniform vec3 deep_col : source_color = vec3(0.02, 0.17, 0.33);
uniform vec3 shallow_col : source_color = vec3(0.06, 0.33, 0.46);
uniform vec3 sky_col : source_color = vec3(0.62, 0.80, 0.96);
uniform float detail = 1.0;

float ripple(vec2 p, float t) {
	float a = sin(p.x * 0.16 + t * 1.1) * sin(p.y * 0.13 - t * 0.9);
	float b = sin((p.x + p.y) * 0.31 + t * 1.7) * 0.45;
	float c = sin((p.x - p.y) * 0.67 - t * 1.4) * 0.20;
	float d = (sin(p.x * 2.3 + t * 3.6) * sin(p.y * 2.1 - t * 3.1) * 0.10) * detail;
	return a + b + c + d;
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// fade the ripple out with distance so the horizon is smooth, not noisy
	float dist = length(world - CAMERA_POSITION_WORLD);
	float fade = 1.0 / (1.0 + dist * 0.010);
	float n = ripple(world.xz, TIME) * fade;
	NORMAL = normalize(NORMAL + vec3(n * 0.30, 0.0, n * 0.24));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	// shallow water near the beach, deep water out to the horizon
	float near = clamp(1.0 - dist / 260.0, 0.0, 1.0);
	// far away the surface is seen at a grazing angle: spread the highlight and
	// let the water settle into a flat haze instead of a speckled white band
	float far = clamp(dist / 420.0, 0.0, 1.0);
	ALBEDO = mix(deep_col, shallow_col, near * 0.75 + clamp(n * 0.5, 0.0, 0.25));
	ROUGHNESS = mix(0.10, 0.62, far);
	METALLIC = 0.0;
	SPECULAR = mix(0.55, 0.15, far);
	// sky reflection at grazing angles only: this is the water's blue, not a
	// flat white emission over the whole surface
	EMISSION = sky_col * fres * 0.22 * (1.0 - far * 0.62) + vec3(0.74, 0.80, 0.84) * far * 0.09;
}
