shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 crust : source_color = vec3(0.935, 0.797, 0.568);
uniform vec3 amber : source_color = vec3(0.773, 0.51, 0.32);
uniform vec3 coral : source_color = vec3(0.745, 0.385, 0.247);
uniform vec3 dark : source_color = vec3(0.405, 0.238, 0.228);
// North-to-south collection wave, enabled only for the last sweep.
uniform float sweep_z = -100.0;
#include "res://assets/shaders/colored_sand.gdshaderinc"

varying vec3 pos;
varying vec3 norm;

void vertex() {
	if (sweep_z > -40.0) {
		float push = smoothstep(0.0, 3.75, sweep_z - VERTEX.z);
		VERTEX.y = mix(VERTEX.y, -0.75, push);
	}
	// Meshes use island coordinates. Keep strata on each falling piece.
	pos = VERTEX;
	norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = pos.xz + pos.y * vec2(0.68, -0.61);
	vec2 large = texture(noise_tex, uv * 0.032).rg;
	vec2 small = texture(noise_tex, uv * 0.19).rg;
	vec3 weight = pow(abs(norm),vec3(3.0));
	weight /= weight.x+weight.y+weight.z;
	vec3 grain = texture(noise_tex,pos.zy*0.54).rgb*weight.x + texture(noise_tex,pos.xz*.54).rgb*weight.y + texture(noise_tex,pos.xy*.54).rgb*weight.z;
	float depth = max(0.0, UV.x + (large.r - 0.5) * 0.29 + (small.r - 0.5) * 0.097);
	float strata = pos.y * 6.0 + large.x * 5.0 + small.y * 0.4;
	float ripple = (uv.y + 0.39 * uv.x + large.r * 0.6 + small.r * 0.055) * 21.0;
	float range_fade = 1.0 - smoothstep(8.0, 29.0, length(VERTEX));
	float wind = range_fade * smoothstep(0.62, 1.0, norm.y) * (1.0 - smoothstep(0.0, 0.55, depth));
	float bands = sin(strata) * 0.024 + sin(strata * 3.13) * 0.009;
	vec3 sand = mix(crust, amber, smoothstep(0.068, 0.467, depth));
	sand = mix(sand, coral, smoothstep(2.4, 3.6, depth));
	sand = mix(sand, dark, smoothstep(6.6, 8.5, depth));
	if (sculpture > 0) sand = pigment(pos,small.r);
	sand *= 1.0 + (large.r - 0.5) * 0.17 + (large.g - 0.5) * 0.09 + (grain.g - 0.5) * 0.052;
	sand *= 1.0 + bands * (1.0 - wind) + sin(ripple) * wind * (0.006 + 0.026 * small.r);
	sand *= 1.0 + (grain.b - 0.5) * 0.14 - 0.20 * smoothstep(0.81, 0.96, grain.b);
	vec3 bump = vec3(grain.g - 0.5, grain.b - 0.5, grain.r - 0.5) * 0.16;
	bump += vec3(-0.016,0.0,-0.055) * cos(ripple) * wind;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump, 0.0)).xyz);
	// Crumbling pieces can turn their darker underside toward the camera.
	ALBEDO = FRONT_FACING ? sand : sand * 0.72;
	ROUGHNESS = 0.92;
	SPECULAR = 0.16;
}
