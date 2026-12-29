shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 uv = world.xz * 0.13;
	vec3 a = texture(noise_tex,uv + vec2(0.015*TIME,-0.01*TIME)).rgb;
	vec3 b = texture(noise_tex,uv * 0.75 + vec2(-0.01*TIME,0.0)).rgb;
	float line = smoothstep(0.30,0.38,1.15*a.g - b.g) + smoothstep(0.24,0.29,b.g-a.g);
	vec2 tile = abs(fract((world.xz + a.r * 0.12 + b.r * 0.07)*2.65)-0.5);
	float seam = smoothstep(0.42,0.465,max(tile.x,tile.y));
	ALBEDO = vec3(0.058,0.72,0.86)*(0.91+0.22*b.r) + line*0.136 + seam*0.047;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4((a.g-b.r)*0.28,0.0,(b.g-a.r)*0.35,0.0)).xyz);
	SPECULAR = 0.58;
	ROUGHNESS = 0.18;
}
