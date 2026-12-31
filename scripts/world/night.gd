extends Sky
# Night sky over Saraban: a hazy red moon with soft craters, a warm horizon glow,
# sparse sharp stars. The `day` uniform is driven by the in-game clock.

func _init() -> void:
	var s := Shader.new()
	s.code = """shader_type sky;

uniform float day = 0.0;

float hash13(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash13(i);
	float n100 = hash13(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash13(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash13(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash13(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash13(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash13(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash13(i + vec3(1.0, 1.0, 1.0));
	return mix(mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise3(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);

	// sky gradient: dusty horizon into a nearly black zenith
	vec3 horizon = vec3(0.055, 0.024, 0.032);
	vec3 zenith = vec3(0.003, 0.004, 0.010);
	vec3 col = mix(horizon, zenith, pow(up, 0.5));
	// thin high clouds catching a little light
	float cloud = fbm(vec3(d.xz / max(d.y + 0.25, 0.05) * 2.0, 1.7));
	col += vec3(0.04, 0.024, 0.028) * smoothstep(0.5, 0.9, cloud) * smoothstep(0.45, 0.05, up) * 0.6;

	// stars (they drown in the dust haze during the day)
	vec3 sd = d * 240.0;
	float star = hash13(floor(sd));
	float twinkle = 0.65 + 0.35 * sin(TIME * (1.0 + hash13(floor(sd) + 7.0) * 2.0));
	float stars = step(0.9972, star) * step(0.02, d.y) * 0.7 * twinkle
		+ step(0.9994, star) * step(0.02, d.y) * 0.45 * twinkle;
	col += stars * (1.0 - day * 0.96);

	// the moon: a hazy rust-red disc with soft maria and a wide halo
	vec3 md = normalize(vec3(-0.25, 0.4, -0.9));
	float a = distance(d, md);
	float R = 0.062;
	float disc = smoothstep(R, R * 0.9, a);
	float maria = fbm(d * 45.0) * 0.5 + fbm(d * 130.0) * 0.3;
	vec3 moon = mix(vec3(0.86, 0.54, 0.34), vec3(0.5, 0.24, 0.15), maria);
	moon += vec3(1.0, 0.8, 0.6) * exp(-a * 48.0) * 0.25;
	float moonfade = 1.0 - day * 0.88;
	col += vec3(0.5, 0.2, 0.1) * exp(-a * 7.5) * 0.42 * moonfade;
	col = mix(col, moon * (0.25 + 0.75 * moonfade), disc * (0.35 + 0.65 * moonfade));

	// day: not a clean sky — a low, dusty, brownish glare through a sand haze
	float haze = fbm(vec3(d.xz / max(d.y + 0.18, 0.04) * 1.4, 3.1));
	vec3 daycol = mix(vec3(0.52, 0.35, 0.22), vec3(0.20, 0.17, 0.15), clamp(pow(up, 0.55) * 1.25, 0.0, 1.0));
	daycol += vec3(0.16, 0.11, 0.07) * smoothstep(0.35, 0.95, haze) * (1.0 - up * 0.6);
	COLOR = mix(col, daycol, day);
}"""
	var m := ShaderMaterial.new()
	m.shader = s
	sky_material = m
