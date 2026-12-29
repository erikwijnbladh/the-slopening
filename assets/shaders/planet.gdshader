shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D excavation : repeat_disable, filter_nearest;
uniform int body = 0;
uniform float time = 0.;
uniform vec3 sunlight = vec3(-.72,.66,.54);
uniform float disappear = 0.;
uniform vec3 focus = vec3(0.);
uniform float force = 0.;
uniform float width = .08;

varying vec3 local;
varying vec3 beam;
varying vec3 outward;
varying float layer;
varying float top;
varying float column;
varying float jitter;
varying float attraction;
varying float flare;

float cut(float id) {
	vec2 cell = vec2(mod(id,128.),floor(id/128.));
	return floor(textureLod(excavation,(cell+.5)/128.,0.).r*255.+.5);
}

void vertex() {
	float depth = floor(texture(excavation,UV).r*255.+.5);
	layer = depth;
	vec3 centre = NORMAL;
	float id = floor(UV.y*128.)*128.+floor(UV.x*128.);
	flare = float(mod(id*71.+29.,139.)<5.);
	jitter = fract(sin(dot(UV,vec2(23.3181,61.409)))*1234.112);
	float surface = (depth==0.) ? 1. : 1.005-depth*.20;
	float peak = 0.;
	if (depth==0. && body==0) {
		peak = COLOR.r/12.;
	} else if (depth>0.) {
		peak = .008*jitter;
	}
	float dist = length(focus-centre);
	attraction = force*(1.-smoothstep(width*.65,width+.075,dist));
	float lift = attraction*(.011+.008*sin(time*31.+jitter*19.));
	top = step(0.,UV2.x);
	vec3 pos = VERTEX;
	local = pos;
	outward = mat3(MODELVIEW_MATRIX)*pos;
	beam = normalize(transpose(mat3(MODELVIEW_MATRIX))*sunlight);
	float rise = smoothstep(jitter*.41,.61+jitter*.39,disappear);
	float radius = surface+peak+lift;
	// Avoid drawing a full radius of invisible walls under every tile.
	if (top<.5) {
		float low = max(cut(abs(UV2.x)-1.),cut(UV2.y));
		if (low>depth) radius = 1.-low*.2-.005;
	}
	column = radius;
	VERTEX = mix(pos,centre, rise)*radius + centre*rise*.31;
	if (depth>2.5) {
		VERTEX = centre*.395;
	}
}

vec3 oceans(vec3 p, vec3 n, float grit, vec3 sun, vec3 view_dir) {
	vec2 lonlat = vec2(.5+atan(p.x,p.z)/TAU, .5-asin(clamp(p.y,-1.,1.))/PI);
	// Prevent the sampler from seeing the date line as a huge mip footprint.
	vec2 dx = dFdx(lonlat);
	vec2 dy = dFdy(lonlat);
	dx.x -= round(dx.x);
	dy.x -= round(dy.x);
	vec3 field = textureGrad(relief,lonlat,dx,dy).rgb;
	vec2 wind = p.xy+p.z*vec2(.65,-.42);
	vec3 fleck = texture(noise_tex,wind*.71).rgb;
	float beach = field.r;
	float rock = field.g;
	float tropic = abs(p.y);
	float polar = smoothstep(.895,.947,tropic+fleck.g*.046-.023);
	float shelf = smoothstep(.25,.50,beach);
	vec3 deep = mix(vec3(.045,.214,.615),vec3(.039,.53,.88),.56+.42*p.y+grit*.13);
	vec3 sea = mix(deep,vec3(.035,.821,.885),shelf);
	float breakers = smoothstep(.455,.49,beach);
	sea = mix(sea, vec3(.71,.99,.97), breakers*.94);
	float streak = texture(noise_tex,wind*vec2(1.7,5.3)+time*vec2(.003,.012)).r;
	vec3 half_dir = normalize(sun+view_dir);
	float reflection = pow(clamp(dot(n,half_dir),0.,1.),55.);
	sea += vec3(.99,.88,.61)*reflection*(.11+smoothstep(.42,.64,streak)*.62);
	sea += vec3(.72,.91,.93)*smoothstep(.793,.836,streak)*.55;
	vec3 sand = vec3(1.,.839,.484);
	float green = smoothstep(.5,.555,beach);
	float jungle = 1.-smoothstep(.04,.69,tropic);
	float condition = clamp(fleck.r*.76+jungle*.58-.22,.0,1.);
	vec3 grass = mix(vec3(.70,.837,.253),vec3(.036,.636,.336),condition);
	grass = mix(grass,vec3(.076,.48,.35),smoothstep(.65,.82,fleck.r)*.63);
	grass = mix(grass,vec3(.20,.589,.396),smoothstep(.72,.861,tropic));
	grass = mix(grass,mix(vec3(.996,.845,.465),vec3(.99,.649,.263),fleck.r),smoothstep(.31,.59,field.b+(grit-.5)*.11));
	grass = mix(grass, vec3(.686,.438,.282),smoothstep(.35,.8,rock)*.79);
	vec3 earth = mix(sand,grass,green);
	float ice = max(smoothstep(.842,.95,rock*.85+fleck.g*.3),polar*step(.50,beach));
	ice = max(ice,smoothstep(.974,.989,tropic+fleck.g*.018));
	ice = max(ice,float(p.y<-.93));
	vec3 pale = mix(vec3(.723,.929,.984),vec3(1.,1.,.987),fleck.r);
	vec3 color = mix(sea,earth,smoothstep(.49,.505,beach));
	return mix(color,pale,ice);
}

vec3 bands(vec3 p, float noise_value, vec3 dir) {
	float wind = .023*(noise_value-.5)+.004*sin(p.x*24.+p.z*14.+time*.95);
	float lat = p.y+.93*wind;
	float ribbon = sin(lat*31.4)+.38*sin(lat*55.9+.66)+.22*cos(lat*145.);
	vec3 gold = mix(vec3(.86,.43,.207),vec3(1.,.867,.551),.5+.5*clamp(ribbon,-1.,1.));
	gold = mix(gold,vec3(1.,.964,.79),smoothstep(.6,.95,sin(lat*48.3+.5)));
	gold = mix(gold,vec3(.585,.253,.189),smoothstep(.38,.93,sin(lat*88.9))*smoothstep(-.4,.4,cos(lat*31.)));
	gold = mix(gold,vec3(.19,.664,.675),smoothstep(.76,.985,abs(lat)));
	gold *= .94+.12*noise_value+.047*sin(lat*249.+4.*noise_value);
	// Ring shadow falls in local coordinates and rotates with the bands.
	float t = -p.y / (dir.y+.00001);
	float r = length(p+dir*t);
	if (t>0.) {
		float shadow = smoothstep(1.16,1.21,r)*(1.-smoothstep(1.71,1.76,r));
		gold *= 1.-shadow*(.21+.047*sin(r*77.));
	}
	return gold;
}

vec3 fire(vec3 p, vec2 st, float raw) {
	float detail = texture(noise_tex, st*1.95-vec2(time*.013,0.)).g;
	float plasma = texture(noise_tex, st*.836+vec2(time*.021,-time*.015)+.186*raw).r;
	float turbulence = texture(noise_tex,st*.28-vec2(time*.006,0.)).r;
	float value = .49*plasma+.19*detail+.32*turbulence;
	vec3 heat = mix(vec3(.91,.13,.028),vec3(1.,.62,.038),smoothstep(.36,.58,value));
	heat = mix(heat,vec3(1.,.925,.461),smoothstep(.48,.69,value));
	heat += vec3(.07,.17,.27)*smoothstep(.645,.825,detail);
	heat = mix(heat,vec3(1.,.96,.79),flare*.89);
	return heat;
}

vec3 strata(float depth, float grit, float shine) {
	vec3 base = vec3(.96,.256,.069);
	vec3 hot = vec3(1.,.702,.106);
	if (body==1) {
		base = vec3(.108,.636,.79);
		hot = vec3(.66,.939,.98);
	}
	if (body==2) {
		base = vec3(.976,.837,.315);
		hot = vec3(.96,.29,.12);
	}
	float edge = smoothstep(.37,.54,grit+.18*jitter-.08);
	if (depth<1.5) {
		return mix(base*vec3(.71,.55,.49),base*1.16,edge)+hot*shine*.65;
	}
	return mix(hot*.85, hot*1.18,edge)+vec3(.59,.51,.42)*shine;
}

void fragment() {
	vec3 p = normalize(local);
	vec3 n = normalize(outward);
	vec3 geometric = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	geometric *= sign(dot(geometric,VIEW));
	vec3 sun = normalize(sunlight);
	vec2 st = p.xy+p.z*vec2(-.64,.52);
	float grit = texture(noise_tex,st*.47).r;
	float seam = smoothstep(.63,.775,texture(noise_tex,st*1.2+grit*.073).r);
	float granule = texture(noise_tex,st*vec2(3.47,2.1)).b;
	float facing = max(0.,dot(n,VIEW));
	float rim = pow(1.-facing,3.8);
	vec3 color;
	if (top<.99999) {
		float radius = column;
		vec3 rock = body==0 ? vec3(.565,.192,.149) : (body==1 ? vec3(.223,.14,.319) : vec3(.81,.184,.076));
		vec3 line = body==0 ? vec3(1.,.589,.189) : (body==1 ? vec3(.177,.795,.922) : vec3(1.,.785,.141));
		color = mix(rock,line,.96*smoothstep(.815,.873,radius));
		color = mix(color, line*.87, smoothstep(.78,.97,sin((radius+grit*.008)*113.))*.66);
		color *= .63+.38*max(dot(geometric,sun),0.)+.19*jitter;
	} else if (layer>.5) {
		color = strata(layer,grit,seam);
		color *= .89+.17*jitter;
	} else {
		if (body==0) {
			color = oceans(p,n,grit,sun,VIEW);
		} else if (body==1) {
			color = bands(p,grit,beam);
		} else {
			color = fire(p,st,grit);
		}
		vec3 normal = normalize(mix(n,geometric,body==0?.48:.12));
		float day = dot(normal,sun);
		vec3 light = mix(vec3(.37,.435,.625),vec3(.852,.907,.995),smoothstep(-.341,.14,day));
		light += vec3(.288,.256,.135)*max(0.,day);
		light += vec3(.13,.135,.205)*pow(facing,4.);
		if (body<2) color *= light;
		color *= .922+.121*jitter+.045*granule;
	}
	vec3 glow = body==0 ? vec3(.356,.842,1.) : (body==1 ? vec3(1.,.829,.586) : vec3(1.,.73,.19));
	color = mix(color, glow, rim*.59);
	color += glow*pow(1.-facing,11.)*.433;
	color += vec3(.43,.58,.64)*attraction*(.36+.32*sin(time*24.+jitter*8.35));
	ALBEDO = color;
}
