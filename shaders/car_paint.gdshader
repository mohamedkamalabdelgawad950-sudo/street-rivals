shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Car paint: base colour, metal flakes, a clearcoat layer and a fine
// orange-peel normal. Flakes and peel are sampled in model space so they do
// not swim while the car moves (the model has one UV layout only).
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D peel_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float flake_strength = 0.10;
uniform float flake_scale = 320.0;
uniform float clearcoat_amt = 0.92;
uniform float clearcoat_rough = 0.045;
uniform float rough = 0.30;
uniform float metallic_amt = 0.60;
uniform float peel_scale = 34.0;
uniform float peel_strength = 0.10;
// the body skin is pushed a hair inward so thin trims (sill, arch lips,
// carbon) sit cleanly on top instead of z-fighting into black speckles
uniform float body_inset = 0.003;

varying vec3 mpos;
varying vec3 mnrm;

float hash13(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.11, 0.27, 0.39));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

vec3 triplanar(sampler2D tex, vec3 p, vec3 n, float scale) {
	vec3 blend = pow(abs(n), vec3(4.0));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);
	vec3 x = texture(tex, p.zy * scale).xyz;
	vec3 y = texture(tex, p.xz * scale).xyz;
	vec3 z = texture(tex, p.xy * scale).xyz;
	return x * blend.x + y * blend.y + z * blend.z;
}

void vertex() {
	mpos = VERTEX;
	mnrm = NORMAL;
	VERTEX += NORMAL * body_inset;
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb * tint;
	METALLIC = metallic_amt;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	CLEARCOAT = clearcoat_amt;
	CLEARCOAT_ROUGHNESS = clearcoat_rough;
	vec3 perturb = vec3(0.0);
	if (flake_strength > 0.0001) {
		vec3 cell = floor(mpos * flake_scale);
		vec3 jitter = vec3(hash13(cell + 3.7), hash13(cell + 7.1), hash13(cell + 11.3)) - 0.5;
		float on = step(0.55, hash13(cell));
		perturb += jitter * flake_strength * on;
	}
	// orange peel: a very shallow wobble in the clearcoat
	vec3 peel = triplanar(peel_tex, mpos, normalize(mnrm), peel_scale) * 2.0 - 1.0;
	perturb += vec3(peel.xy, 0.0) * peel_strength;
	vec3 pv = (VIEW_MATRIX * MODEL_MATRIX * vec4(perturb, 0.0)).xyz;
	NORMAL = normalize(NORMAL + pv);
}
