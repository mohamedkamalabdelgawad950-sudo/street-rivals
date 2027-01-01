shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Car paint with a clearcoat layer and metal flakes. The flakes are generated
// from world position instead of a second UV set, because the car model has
// only one UV layout and tiling it would break the livery.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float flake_strength = 0.10;
uniform float flake_scale = 320.0;
uniform float clearcoat_amt = 0.92;
uniform float clearcoat_rough = 0.055;
uniform float rough = 0.30;
uniform float metallic_amt = 0.60;

float hash13(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.11, 0.27, 0.39));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb * tint;
	METALLIC = metallic_amt;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	CLEARCOAT = clearcoat_amt;
	CLEARCOAT_ROUGHNESS = clearcoat_rough;
	if (flake_strength > 0.0001) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 cell = floor(wp * flake_scale);
		vec3 jitter = vec3(hash13(cell + 3.7), hash13(cell + 7.1), hash13(cell + 11.3)) - 0.5;
		float on = step(0.55, hash13(cell));
		NORMAL = normalize(NORMAL + jitter * flake_strength * on);
	}
}
