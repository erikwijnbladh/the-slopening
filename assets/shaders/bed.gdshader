shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 limestone : source_color = vec3(0.696, 0.602, 0.491);
uniform vec3 border : source_color = vec3(0.862, 0.769, 0.62);
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 large = texture(noise_tex, pos.xz * 0.067).rgb;
	vec3 small = texture(noise_tex, pos.xz * 0.45).rgb;
	vec3 c = mix(limestone, border, smoothstep(21.3, 27.1, length(pos.xz) + large.g * 2.3));
	float wet = smoothstep(0.0, 0.36, -pos.y + 0.10 * large.x);
	float grain = 0.86 + large.r * 0.17 + large.g * 0.084 + small.b * 0.08;
	ALBEDO = c * grain * (1.0 - wet * 0.39);
	ROUGHNESS = 0.93 - 0.61 * wet;
	NORMAL = normalize(NORMAL + (small - 0.5) * 0.081);
}
