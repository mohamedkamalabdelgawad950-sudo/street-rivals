shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Real 2x2 twill carbon: tiled albedo, roughness and normal, sampled
// triplanar in model space so the weave keeps a constant real-world size
// whatever the UV layout of the part is.
uniform sampler2D weave_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D weave_rough : filter_linear_mipmap, repeat_enable;
uniform float weave_scale = 9.0;
uniform float normal_strength = 0.85;
uniform float clearcoat_amt = 0.85;
uniform float clearcoat_rough = 0.08;
uniform float base_rough = 0.34;
// lift the carbon off the body skin: without this the sill/diffuser panels
// z-fight with the paint and show up as black speckles
uniform float grow = 0.004;

varying vec3 mpos;
varying vec3 mnrm;

vec3 triplanar(sampler2D tex, vec3 p, vec3 n, float scale) {
	vec3 blend = pow(abs(n), vec3(4.0));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);
	return texture(tex, p.zy * scale).xyz * blend.x
		+ texture(tex, p.xz * scale).xyz * blend.y
		+ texture(tex, p.xy * scale).xyz * blend.z;
}

void vertex() {
	mpos = VERTEX;
	mnrm = NORMAL;
	VERTEX += NORMAL * grow;
}

void fragment() {
	vec3 n = normalize(mnrm);
	ALBEDO = triplanar(weave_albedo, mpos, n, weave_scale);
	ROUGHNESS = clamp(triplanar(weave_rough, mpos, n, weave_scale).r * 0.6 + base_rough * 0.5, 0.05, 1.0);
	METALLIC = 0.35;
	SPECULAR = 0.5;
	CLEARCOAT = clearcoat_amt;
	CLEARCOAT_ROUGHNESS = clearcoat_rough;
	vec3 nm = triplanar(weave_normal, mpos, n, weave_scale) * 2.0 - 1.0;
	vec3 pv = (VIEW_MATRIX * MODEL_MATRIX * vec4(vec3(nm.xy, 0.0) * normal_strength, 0.0)).xyz;
	NORMAL = normalize(NORMAL + pv);
}
