shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

varying vec3 tone;

void vertex() {
	tone = COLOR.rgb;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float day = dot(n,normalize(vec3(-.72,.8,.41)));
	float sheen = pow(max(dot(n,normalize(VIEW+vec3(-.42,.77,.24))),0.),14.);
	float edge = pow(1.-max(0.,dot(n,VIEW)),3.);
	vec3 fill = vec3(.79,.81,.912)+vec3(.39,.34,.256)*day;
	ALBEDO = tone*fill+vec3(.21,.32,.4)*edge+vec3(.398,.366,.261)*sheen;
}
