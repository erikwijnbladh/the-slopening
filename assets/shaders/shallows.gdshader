shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_mix, depth_draw_never;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float clock;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float r=length(world.xz);
	float swell=sin(r*2.05+clock*1.1)*.063+sin(world.x*2.8+clock*1.71)*.02;
	VERTEX.y+=swell;
}

void fragment() {
	vec2 p=world.xz;
	float r=length(p);
	float a=atan(p.y,p.x);
	float shore=30.75+.48*sin(a*7.)+.32*sin(a*12.);
	vec3 noise=texture(noise_tex,p*.082+vec2(clock*.012,.0)).rgb;
	float tide=r-shore+sin(r*1.7+clock*1.22)*.21;
	vec2 current=texture(noise_tex,p*vec2(.021,.11)-clock*vec2(.003,.017)).rg;
	float wave=noise.g*.28+current.y*.57+current.x*.15;
	vec3 sea=mix(vec3(.23,.901,.831),vec3(.017,.637,.705),smoothstep(.0,10.,tide+3.*noise.x));
	sea=mix(sea,vec3(.031,.37,.599),smoothstep(8.,75.,tide+14.*current.r));
	float roll=sin(tide*3.42+noise.x+clock*1.1)+.38*noise.y;
	float foam=(1.-smoothstep(.35,2.68,tide))*smoothstep(.81,1.16,roll);
	foam+=1.-smoothstep(.21,.71,tide+noise.g*.5)+.6*smoothstep(.73,.82,wave);
	sea+=(wave-.48)*.24;
	ALBEDO=mix(sea,vec3(.923,1.,.992),min(1.,foam));
	ALPHA=1.-smoothstep(35.,69.,r);
}
