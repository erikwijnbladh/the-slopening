shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float grit = 1.0;
uniform bool flag = false;
uniform float wind = 0.0;
uniform float bend_start = 0.0;
varying vec3 local;
void vertex() {
	local = VERTEX;
	if (flag) {
		VERTEX.z += VERTEX.x * (sin(5.1*VERTEX.x - TIME*5.7)-0.25) * 0.135;
	}
	if (wind > 0.0) {
		vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float t = TIME * 1.84 + world.x * 0.8 - world.z * 0.63;
		float h = smoothstep(bend_start,bend_start+max(0.61,bend_start),VERTEX.y);
		VERTEX.xz += wind * h * (vec2(0.48,-0.25) + vec2(0.83*sin(t),0.38*cos(t*0.74)));
	}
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
