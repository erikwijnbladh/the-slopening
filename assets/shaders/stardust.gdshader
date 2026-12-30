shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_add, depth_draw_never;

// Each billboard represents a whole association of stars or a tiny spiral
// galaxy. Reusing the catalogue's centres makes holes match the sight.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform bool distant = false;
uniform float time = 0.;
uniform float collapse = 0.;
uniform float reveal = 1.;
uniform vec3 mouth = vec3(0.);
varying flat vec3 dust;
varying flat vec3 options;

void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	options = INSTANCE_CUSTOM.xyz;
	dust = COLOR.rgb;
	float size = length(MODEL_MATRIX[0].xyz);
	float fall = smoothstep(.0, .66, collapse - .29 * options.z);
	float spring = smoothstep(.0,.81,reveal - .17*options.x);
	float theta = fall * 4.1 + (1.-spring) * .79;
	vec2 turn = vec2(cos(theta), sin(theta));
	pos.xy = mat2(turn, vec2(-turn.y,turn.x))*pos.xy;
	pos = mix(pos * (.047+.953*spring), mouth, fall*fall);
	vec3 at = (VIEW_MATRIX*vec4(pos,1.)).xyz;
	float scale = (1.-fall) * spring * (distant ? 1.0 : 1.21);
	at.xy += VERTEX.xy * size * scale;
	POSITION = PROJECTION_MATRIX*vec4(at,1.);
	if (INSTANCE_CUSTOM.w < .5) POSITION = vec4(3.,3.,3.,1.);
}

vec3 cluster(vec2 v, float r) {
	// Blue dust, a scatter of fine pinpricks and an occasional
	// four-point glint. The ellipses face the lens as the player spins.
	vec2 uv = v*3.;
	vec2 cell = floor(uv);
	vec2 texel = (cell+.5)/512.+options.xy;
	vec3 noise = textureLod(noise_tex,texel,0.).rgb;
	vec2 point = fract(uv)-.5-(noise.rb-.5)*.81;
	float f = length(point);
	float sparkle = pow(clamp(noise.b,0.,1.),4.)*(.92+.19*cos(time*2.7+options.x*17.));
	float weight = 1.-smoothstep(.0,1.,r);
	float grain = 1.-smoothstep(.013,.113,f);
	float soft = texture(noise_tex,v*.042+options.xy).g;
	float cloud = (.032+soft*.141) * weight * weight;
	float sun = (1.-smoothstep(.0,.086,r));
	float halo = pow(max(0.,1.-r*2.),5.)*.17;
	float glint = smoothstep(.93,.985,options.z)*(1.-smoothstep(.0,.027,min(abs(v.x),abs(v.y))));
	float beam = glint*(1.-smoothstep(.0,.67,r));
	float hot = (.82*sun+.42*halo)*(.31+.69*options.z)+.45*beam;
	vec3 light = mix(dust,vec3(1.),.43);
	return dust*(cloud+.13*halo) + light*(.95*hot+.89*grain*weight*sparkle);
}

vec3 spiral(vec2 v) {
	// A full spiral even when close enough to look down the lens.
	float angle = options.x*6.283185;
	vec2 tilt = vec2(cos(angle),sin(angle));
	vec2 p = mat2(tilt,vec2(-tilt.y,tilt.x))*v;
	p.y /= .19+.81*options.y;
	float r=length(p);
	float a=atan(p.y,p.x+.00001);
	float arms=.5+.5*cos(a*(2.+step(.73,options.y))+8.9*log(.22+r)+options.z*4.);
	float n=texture(noise_tex,.137*p+options.xy).b;
	float fuzz=texture(noise_tex,.097*p+options.xy).g;
	float fade=1.-smoothstep(.099,.95,r+n*.074);
	float ring=pow(arms,3.8)*(.19+.57*n)+.09*fuzz;
	float middle=pow(max(0.,1.-r),6.);
	float light=pow(max(0.,1.-2.8*r),3.);
	float mist=pow(max(0.,1.-length(v)*.84),2.65);
	vec3 core=mix(vec3(1.,.823,.58),vec3(.817,.87,1.),options.z);
	return ((dust*ring*fade+.87*core*middle)+vec3(1.,.92,.8)*light+dust*.184*mist)*(.57+.59*options.z);
}

void fragment() {
	vec2 v = UV*2.-1.;
	float r = length(v);
	vec3 light;
	if (distant) {
		light = spiral(v);
	} else {
		light = cluster(v,r);
	}
	ALBEDO = light;
	ALPHA = 1.;
}
