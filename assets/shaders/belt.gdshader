shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, fog_disabled;

uniform sampler2D excavation : repeat_disable, filter_nearest;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float time = 0.;
uniform float disappear = 0.;
varying vec3 local;
varying float tint;
varying vec3 light;

void vertex() {
	local = VERTEX;
	light = normalize(transpose(mat3(MODELVIEW_MATRIX))*vec3(-.72,.66,.54));
	tint = fract(sin(dot(UV,vec2(23.3181,61.409)))*1234.112);
	float height = texture(excavation,UV).r*255.;
	VERTEX.y += .002*sin(time*1.41+tint*7.);
	VERTEX *= clamp(1.-smoothstep(tint*.37,tint*.37+.48,disappear),0.,1.);
	if (height>.5) VERTEX = vec3(0.);
}

void fragment() {
	float r = length(local.xz);
	float stripe = .6+.16*sin(245.*r)+.12*sin(119.*r)+.06*sin(433.*r);
	vec3 grain = texture(noise_tex,local.xz*.591).rgb;
	vec3 ice = mix(vec3(.644,.444,.548),vec3(.99,.961,.84),stripe);
	if (r<1.38) ice = mix(ice,vec3(.49,.719,.83),.54);
	if (r>1.45 && r<1.59) ice = mix(ice,vec3(1.,.79,.357),.486);
	if (r>1.595) ice = mix(ice,vec3(.861,.407,.338),.65);
	float t = -dot(local,light);
	float shadow = step(0.,t)*(1.-smoothstep(.963,1.021,length(local+light*t)));
	ice *= mix(vec3(1.),vec3(.325,.32,.501),shadow);
	ice *= .87+.12*tint+.13*grain.g+.13*grain.b;
	ALBEDO = ice;
}
