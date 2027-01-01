shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Sea for the corniche: animated shimmer plus a sky-reflection fresnel, so the
// water reads as water instead of one flat colour. No geometry is displaced
// (the sea mesh is a coarse polar fan), the ripple lives in the normal.
uniform vec3 deep_col : source_color = vec3(0.04, 0.26, 0.44);
uniform vec3 shallow_col : source_color = vec3(0.13, 0.47, 0.63);
uniform vec3 sky_col : source_color = vec3(0.55, 0.75, 0.95);
// extra fine chop, switched off on the lowest graphics level
uniform float detail = 1.0;

float ripple(vec2 p, float t) {
	float a = sin(p.x * 0.22 + t * 1.3) * sin(p.y * 0.17 - t * 1.05);
	float b = sin((p.x + p.y) * 0.41 + t * 2.1) * 0.5;
	float c = sin((p.x - p.y) * 0.93 - t * 1.7) * 0.25;
	float d = (sin(p.x * 3.1 + t * 4.2) * sin(p.y * 2.7 - t * 3.6) * 0.12
		+ sin((p.x * 1.7 - p.y * 2.3) + t * 5.1) * 0.08) * detail;
	return a + b + c + d;
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = ripple(world.xz, TIME);
	// tilt the normal so the sun and the sky slide across the surface
	NORMAL = normalize(NORMAL + vec3(n * 0.22, 0.0, n * 0.18));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep_col, shallow_col, clamp(0.45 + n * 0.35, 0.0, 1.0));
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.65;
	EMISSION = sky_col * fres * 0.35 + vec3(0.6, 0.75, 0.9) * max(n, 0.0) * 0.04;
}
