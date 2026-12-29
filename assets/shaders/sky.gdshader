shader_type sky;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sun = vec3(-0.865, 0.72, 0.275);
uniform vec3 blue : source_color = vec3(0.078, 0.411, 0.705);
uniform vec3 horizon : source_color = vec3(0.847, 0.95, 0.967);
uniform vec3 cloud : source_color = vec3(1.0, 0.992, 0.946);
uniform vec3 shadow : source_color = vec3(0.681, 0.823, 0.897);

float puff(vec2 p) {
	vec2 n = texture(noise_tex, p * 0.21).rg;
	float d = texture(noise_tex, p * 0.69).g;
	return n.r + (n.g - 0.5) * 0.38 + (d - 0.5) * 0.14;
}
void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = max(0.0, dir.y);
	vec3 day = mix(horizon, blue, pow(smoothstep(-0.005, 0.89, h), 0.33));
	vec2 p = (dir.xz / (0.18 + h)) * vec2(0.66, 0.77) + vec2(0.124, 0.632);
	float c = puff(p);
	float edge = smoothstep(0.485, 0.55, c);
	float rim = puff(p * 0.991 + sun.xz * 0.021);
	float light = clamp(0.68 + (c - rim) * 2.4 - (c - 0.6) * 1.65 + h * 0.3, 0.0, 1.0);
	vec3 puff_color = mix(shadow, cloud, light);
	day = mix(day, puff_color, edge * smoothstep(0.01, 0.14, h) * 0.96);
	float glare = max(0.0, dot(dir, normalize(sun)));
	day += vec3(0.68,0.54,0.33) * pow(glare, 26.0);
	day += vec3(0.68,0.61,0.43) * pow(glare, 240.0);
	// Extend the sea past the finite wave mesh to the true horizon.
	vec3 ocean = mix(vec3(0.084,0.411,0.628),vec3(0.485,0.758,0.866),0.77);
	day = mix(ocean,day,smoothstep(-.0014,.0016,dir.y));
	COLOR = mix(day, vec3(3.0,2.4,1.9), smoothstep(0.99945, 0.99962, glare));
}
