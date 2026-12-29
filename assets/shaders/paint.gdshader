shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float grit = 1.0;
varying vec3 local;
void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = local.xy + vec2(local.z * 0.81, local.z * -0.62);
	vec3 grain = texture(noise_tex, p * vec2(0.94,1.48)).rgb;
	float dry = texture(noise_tex, p * vec2(0.42,3.8)).r;
	float rough = clamp(UV.x,0.12,1.0);
	float detail = ((dry - 0.5) * 0.082 + (grain.r - 0.5) * 0.078 + (grain.b - 0.5) * 0.047) * grit;
	vec3 paint = mix(COLOR.rgb * 12.92, 1.055 * pow(COLOR.rgb, vec3(1.0/2.4)) - 0.055, step(vec3(0.00313), COLOR.rgb));
	ALBEDO = paint * (1.0 + detail * rough);
	ROUGHNESS = clamp(rough + detail * 0.5, 0.06, 1.0);
	METALLIC = UV.y;
	SPECULAR = 0.36;
}
