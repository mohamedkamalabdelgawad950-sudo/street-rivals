shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Leather / alcantara with a real grain normal, roughness variation and a
// soft sheen. Grain is triplanar in model space.
uniform sampler2D grain_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain_rough : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.06, 0.06, 0.065);
uniform float grain_scale = 26.0;
uniform float normal_strength = 0.55;
uniform float base_rough = 0.62;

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
}

void fragment() {
	vec3 n = normalize(mnrm);
	ALBEDO = tint * (0.55 + triplanar(grain_albedo, mpos, n, grain_scale).r * 1.4);
	ROUGHNESS = clamp(triplanar(grain_rough, mpos, n, grain_scale).r * 0.7 + base_rough * 0.5, 0.15, 1.0);
	METALLIC = 0.0;
	SPECULAR = 0.35;
	vec3 nm = triplanar(grain_normal, mpos, n, grain_scale) * 2.0 - 1.0;
	vec3 pv = (VIEW_MATRIX * MODEL_MATRIX * vec4(vec3(nm.xy, 0.0) * normal_strength, 0.0)).xyz;
	NORMAL = normalize(NORMAL + pv);
}
