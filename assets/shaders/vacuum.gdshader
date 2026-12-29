shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform bool hand = true;
uniform float daylight = 1.0;
uniform float running = 0.0;
uniform vec3 paint_override = vec3(0.0);
varying vec3 local;
varying vec3 world_normal;

// Reverse Z. Compress the hand into the near slice to avoid clipping through
// nearby walls, while keeping the gauge and the machine in the same depth pass.
void vertex() {
	local = VERTEX;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (hand) POSITION.z = mix(POSITION.z, POSITION.w, 0.991);
}
void fragment() {
	vec3 base = COLOR.rgb;
	if (paint_override.x > 0.0) {
		base = paint_override;
	}
	vec3 n = normalize(NORMAL);
	vec3 sun = normalize((VIEW_MATRIX * vec4(-0.865, 0.72, 0.275, 0.0)).xyz);
	vec3 key = normalize(vec3(-0.65,0.93,0.73));
	vec3 grain = texture(noise_tex, (local.xy + local.z * vec2(-0.57,0.83)) * 6.0).rgb;
	float rough = max(0.12,UV.x);
	float dirt = (grain.y - 0.5) * 0.045 + (grain.b - 0.5) * 0.041;
	base *= 1.0 + dirt;
	vec3 ambient = mix(vec3(0.196,0.131,0.105),vec3(0.45,0.61,0.77),0.50 + world_normal.y * 0.49);
	float lambert = max(0.0, dot(n,key));
	float direct = max(0.0, dot(n,sun)) * daylight;
	vec3 diffuse = (ambient + vec3(0.53,0.46,0.39) * lambert + direct * vec3(0.34,0.25,0.17));
	float spec = pow(max(0.0, dot(n,normalize(key+VIEW))), 130.0 - rough * 116.0);
	float rim = pow(1.0 - max(0.0,dot(n, VIEW)), 3.2);
	vec3 color = base * diffuse;
	color += vec3(1.0,0.83,0.66) * spec * (1.0 - rough) * 0.32;
	color += rim * vec3(0.078,0.138,0.187) * (1.0 - rough * 0.65);
	color += max(0.0,dot(n,normalize(vec3(0.73,0.4,-0.65)))) * vec3(0.069,0.10,0.139);
	color *= 0.65 + daylight * 0.35;
	if (running > 0.0 && base.g > 0.69 && base.r < 0.22) {
		color += vec3(0.03,0.3,0.24) * running;
	}
	ALBEDO = mix(color * 12.92, 1.055 * pow(color,vec3(1.0/2.4)) - 0.055, step(vec3(0.00313), color));
}
