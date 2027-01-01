shader_type canvas_item;
render_mode unshaded;

// Speed lines + a radial blur that only bites at the edges of the frame, so the
// centre stays sharp (plan item 4). Full-screen pass: turned off at LOW.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float lines = 0.0;      // 0..1 how many streaks
uniform float blur = 0.0;       // 0..6 pixels of edge blur
uniform float aspect = 1.78;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - vec2(0.5);
	c.x *= aspect;
	float r = length(c);
	vec3 sharp = texture(screen_tex, uv).rgb;
	vec3 outc = sharp;
	if (blur > 0.01) {
		vec2 dir = c / max(r, 0.0001);
		vec2 step_uv = dir * (blur * SCREEN_PIXEL_SIZE);
		vec3 acc = vec3(0.0);
		for (int i = 1; i <= 6; i++) {
			acc += texture(screen_tex, uv + step_uv * float(i) * 0.5).rgb;
		}
		vec3 blurred = acc / 6.0;
		float edge = smoothstep(0.16, 0.62, r);
		outc = mix(sharp, blurred, edge * 0.85);
	}
	if (lines > 0.01) {
		float a = atan(c.y, c.x);
		float band = floor(a * 48.0);
		float h = hash11(band + floor(TIME * 9.0) * 0.731);
		float on = step(0.80, h);
		float thin = 1.0 - smoothstep(0.0, 0.45, abs(fract(a * 48.0) - 0.5));
		float reach = smoothstep(0.28, 0.85, r);
		outc += vec3(1.0, 0.97, 0.92) * on * thin * reach * lines * 0.5;
	}
	COLOR = vec4(outc, 1.0);
}
