shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 foam : source_color = vec3(0.936, 0.998, 0.98);
uniform vec3 shoal : source_color = vec3(0.35, 0.877, 0.813);
uniform vec3 mid : source_color = vec3(0.028, 0.674, 0.753);
uniform vec3 deep : source_color = vec3(0.084, 0.411, 0.628);
uniform vec3 horizon : source_color = vec3(0.485, 0.758, 0.866);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float r = length(world.xz);
	// Round the outside of the mesh into a continuous horizon.
	if(r>190.0) {
		vec2 radial = normalize(world.xz);
		float edge = 280.0 / max(abs(radial.x),abs(radial.y));
		VERTEX.xz = radial * mix(190.0,345.0,(r-190.0)/(edge-190.0));
		world.xz = VERTEX.xz;
	}
	float swell = sin(r * 2.05 + TIME * 1.1) * 0.065 + sin(world.x * 2.8 + TIME * 1.71) * 0.019;
	VERTEX.y += swell;
}

void fragment() {
	vec2 p = world.xz;
	float r = length(p);
	float a = atan(p.y, p.x);
	float shore = 30.75 + 0.48 * sin(a * 7.0) + 0.32 * sin(a * 12.0);
	float tide = r - shore + sin(r * 1.7 + TIME * 1.1) * 0.21;
	vec3 noise = texture(noise_tex, p * 0.082 + vec2(TIME * 0.012, 0.0)).rgb;
	vec2 current = texture(noise_tex, p * vec2(0.021, 0.11) - vec2(TIME * 0.003, TIME * 0.017)).rg;
	float wave = noise.g * 0.28 + current.y * 0.57 + current.x * 0.15;
	vec3 sea = mix(shoal, mid, smoothstep(0.0, 9.0, tide + 4.0 * noise.x));
	sea = mix(sea, deep, smoothstep(6.0, 48.0, tide + 6.0 * noise.x));
	sea += (wave - 0.5) * 0.13 * (1.0 - smoothstep(85.0, 170.0, r));
	sea = mix(sea, horizon, smoothstep(44.0, 210.0, r) * 0.77);
	float roll = sin(tide * 3.42 + noise.x + TIME * 1.1) + 0.38 * noise.y;
	float foaminess = (1.0 - smoothstep(0.35, 2.68, tide)) * smoothstep(0.81, 1.16, roll);
	foaminess += 1.0 - smoothstep(0.21, 0.71, tide + noise.g * 0.5);
	foaminess += 0.6 * smoothstep(0.776, 0.846, wave);
	vec3 sun_dir = normalize(vec3(-0.865, 0.72, 0.275));
	vec3 glance = normalize(CAMERA_POSITION_WORLD - world);
	float path = max(0.0, dot(normalize(sun_dir.xz), normalize(-glance.xz)));
	float spec = smoothstep(0.63, 0.77, wave) * pow(path, 8.0);
	float fade = 1.0 - smoothstep(128.0, 245.0, r);
	ALBEDO = mix(sea, foam, min(1.0, foaminess * fade)) + spec * vec3(1.3, 1.2, 0.8) * fade;
}
