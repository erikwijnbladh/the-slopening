shader_type sky;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 drift = vec2(0.);
uniform float time = 0.;
uniform float distance_fade = 0.;

vec2 seed(vec2 id) {
	vec3 n = fract(vec3(id.xyx)*vec3(.1031,.1030,.0973));
	n += dot(n,n.yzx+33.33);
	return fract((n.xx+n.yz)*n.zy);
}

vec3 stars(vec2 p,float f,float brightness) {
	vec2 uv = p*f;
	vec2 id = floor(uv);
	vec2 s = seed(id);
	vec2 coord = (fract(uv)-.5)-(s-.5)*.67;
	float lum = fract((s.x+4.732*s.y)*9.311);
	float level = lum*lum*lum;
	float r = .009+.033*level;
	float core = length(coord);
	float intensity = 1.-smoothstep(r*.31,r*1.12,core);
	float sparkle = max(.0,1.-core*5.2);
	float rays = max(0.,.97-abs(coord.x)*82.)+max(0.,.97-abs(coord.y)*82.);
	float value = intensity + sparkle*sparkle*(.3+rays*step(.87,level));
	vec3 tint = mix(vec3(.491,.773,.99),vec3(1.,.903,.69),smoothstep(.39,.64,s.y));
	return tint*value*brightness*level*(.93+.11*sin(time*2.7+43.1*s.x));
}

void sky() {
	vec2 p = EYEDIR.xy/max(.14,-EYEDIR.z);
	vec2 q = p+drift;
	float d = abs(q.y-.49*q.x-.124);
	vec3 n = texture(noise_tex,q*.373+vec2(.7,.221)).rgb;
	float fog = texture(noise_tex,q*.136+n.g*.021).r;
	float halo = pow(max(.0,1.-d*.89),2.);
	float band = pow(clamp(1.25-d*2.67+fog-.79,.0,1.),2.);
	float sparkle = n.r*.46+fog*.54;
	vec3 shade = mix(vec3(.031,.035,.121),vec3(.05,.074,.192),.74+.61*p.y);
	shade += mix(vec3(.116,.139,.362),vec3(.257,.101,.311),smoothstep(-.28,.6,q.x))*halo*pow(sparkle,1.25);
	shade += vec3(.19,.297,.396)*band*pow(sparkle,2.22);
	shade += vec3(.051,.114,.134)*max(.0,n.r-.417);
	shade += .018*(n.b-.5);
	vec3 glints = stars(p+drift*1.3,14.,1.3)+stars(q+18.74,33.,1.24)+stars(p+drift*.5,78.,.7);
	COLOR = mix(shade+glints,vec3(.003,.004,.018),distance_fade);
}
