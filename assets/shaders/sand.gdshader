shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 crust : source_color = vec3(0.935, 0.797, 0.568);
uniform vec3 amber : source_color = vec3(0.848, 0.584, 0.358);
uniform vec3 coral : source_color = vec3(0.745, 0.385, 0.247);
uniform vec3 dark : source_color = vec3(0.405, 0.238, 0.228);
varying vec3 pos;
varying vec3 norm;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = pos.xz + pos.y * vec2(0.68, -0.61);
	vec2 large = texture(noise_tex, uv * 0.032).rg;
	vec2 small = texture(noise_tex, uv * 0.19).rg;
	vec3 grain = texture(noise_tex, uv * 0.56).rgb;
	float depth = max(0.0, UV.x + (large.r - 0.5) * 0.7 + (small.r - 0.5) * 0.21);
	float strata = pos.y * 6.0 + large.x * 5.0 + small.y * 0.4;
	float ripple = (uv.y + 0.39 * uv.x + large.r * 0.6 + small.r * 0.055) * 21.0;
	float wind = smoothstep(0.55, 1.0, norm.y) * (1.0 - smoothstep(0.0, 0.55, depth));
	float bands = sin(strata) * 0.024 + sin(strata * 3.13) * 0.009;
	vec3 sand = mix(crust, amber, smoothstep(0.20, 1.0, depth));
	sand = mix(sand, coral, smoothstep(2.4, 3.6, depth));
	sand = mix(sand, dark, smoothstep(6.6, 8.5, depth));
	sand *= 1.0 + (large.r - 0.5) * 0.17 + (large.g - 0.5) * 0.09 + (grain.g - 0.5) * 0.052;
	sand *= 1.0 + bands * (1.0 - wind) + sin(ripple) * wind * (0.008 + 0.034 * small.r);
	sand *= 1.0 + (grain.b - 0.5) * 0.14 - 0.20 * smoothstep(0.81, 0.96, grain.b);
	vec3 bump = vec3(grain.g - 0.5, grain.b - 0.5, grain.r - 0.5) * 0.16;
	bump += vec3(-0.027,0.0,-0.078) * cos(ripple) * wind;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump, 0.0)).xyz);
	ALBEDO = sand;
	ROUGHNESS = 0.92;
	SPECULAR = 0.16;
}
