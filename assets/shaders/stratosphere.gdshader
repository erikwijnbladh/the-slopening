shader_type sky;

// The plane under the inn is tangent to the ocean at (0,-.45,0).
// The eye and ray hit are expressed in radii to keep the shore in focus.
uniform vec3 eye = vec3(.0,1.005,.0);
uniform mat3 to_map;
uniform float planet = 12000.;
uniform float clock = 0.;
uniform vec3 sunlight = vec3(.36,.044,-.933);
uniform float altitude = 0.;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

vec2 seed(vec2 id) {
	vec3 v = fract(vec3(id.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.xx+v.yz)*v.zy);
}

vec3 sparkle(vec2 p,float f) {
	vec2 cell = p*f;
	vec2 s = seed(floor(cell));
	vec2 st = fract(cell)-.5-(s-.5)*.8;
	float bright = pow(s.x,4.);
	float l = length(st);
	float r = .021+.01*s.y+.027*bright;
	float core = 1.-smoothstep(.0,r,l);
	float line = max(.0,1.-l*4.3);
	float halo = line*line*(.32+.54*(max(.0,1.-abs(st.x)*67.)+max(.0,1.-abs(st.y)*67.)));
	vec3 hue = mix(vec3(.71,.91,1.),vec3(1.,.88,.59),step(.79,s.y));
	return hue*bright*(core+halo*bright);
}

float puff(vec2 p) {
	vec3 a = texture(noise_tex,p).rgb;
	vec3 b = texture(noise_tex,p*3.1-vec2(.63,.39)).rgb;
	float depth = a.r*.56+a.g*.28+b.r*.23+b.g*.13-.106;
	return depth;
}

vec3 earth(vec3 p,vec3 ray,float path,vec3 sun,float facing) {
	vec3 n = to_map*p;
	vec2 uv = vec2(.5+atan(n.x,n.z)/TAU,.5-asin(clamp(n.y,-1.,1.))/PI);
	vec2 dx=dFdx(uv);
	vec2 dy=dFdy(uv);
	dx.x-=round(dx.x);
	dy.x-=round(dy.x);
	vec3 m = textureGrad(relief,uv,dx,dy).rgb;
	vec2 coords = p.xz*planet;
	float r=length(coords);
	float wave=texture(noise_tex,coords*vec2(.0072,.044)+clock*.007).g;
	vec3 surface=texture(noise_tex,coords*vec2(.081,.055)-clock*vec2(.004,.012)).rgb;
	float lag=texture(noise_tex,coords*vec2(.011,.026)+clock*vec2(.004,-.012)).r;
	float a=atan(p.z,p.x);
	float shore=30.75+.48*sin(a*7.)+.32*sin(a*12.);
	float tide=r-shore+.35*sin(clock*1.53+surface.r*2.);
	float spray=(1.-smoothstep(.3,2.95,tide))*smoothstep(.69,1.2,sin(tide*3.1+clock*1.21+lag*2.)+.4*wave);
	float caustic=(1.-smoothstep(.23,1.,tide))+.67*spray+.78*smoothstep(.714,.887,wave*.7+surface.g*.3);
	vec3 reef=vec3(.13,.852,.821);
	vec3 blue=vec3(.038,.611,.691);
	vec3 sea=mix(reef,blue,smoothstep(.6,12.,tide+wave*6.));
	vec2 w=vec2(p.x-.6*p.z,p.z+.6*p.x);
	vec3 swirls=texture(noise_tex,w*1.5).rgb;
	float basin=.25*swirls.r+.37*swirls.g+.36*puff(w*4.11);
	vec3 deep=mix(vec3(.012,.124,.367),vec3(.028,.471,.76),smoothstep(.24,.76,basin));
	deep+=vec3(.024,.045,.059)*sin(basin*19.91+swirls.b*.43)*.535;
	sea=mix(sea,mix(vec3(.031,.37,.599),deep,smoothstep(83.,880.,r)),smoothstep(8.,75.,tide+14.*lag));
	float white=mix(wave*.34+surface.g*.45+lag*.21,basin,smoothstep(.0,1280.,r));
	sea+=(white-.44)*.158;
	sea=mix(sea,vec3(.84,.966,1.),clamp(caustic,0.,1.)*(1.-smoothstep(0.,222.,r)));
	sea=mix(sea,vec3(.08,.804,.84),smoothstep(.31,.49,m.r)*.914);
	float coast=smoothstep(.485,.527,m.r);
	float lat=abs(n.y);
	float lush=clamp(.19+swirls.r*.39+swirls.g*.41+basin*.35-lat*.41,0.,1.);
	vec3 ground=mix(vec3(.74,.725,.364),vec3(.048,.443,.224),lush);
	ground=mix(ground,mix(vec3(.82,.437,.193),vec3(1.,.787,.443),swirls.g),smoothstep(.21,.60,m.b));
	ground=mix(ground,vec3(.506,.332,.221),m.g*.88);
	ground*=.89+.31*basin;
	ground=mix(ground,vec3(1.,.925,.696),1.-smoothstep(.477,.576,m.r));
	ground=mix(ground,vec3(.874,.944,1.),smoothstep(.811,.986,max(m.g,lat+basin*.05)));
	// Golden sun glints shorten to a single streak as we climb.
	vec3 halfway=normalize(sun-ray);
	float sheen=clamp(dot(halfway,p),0.,1.);
	float scatter=pow(sheen,51.);
	float glint=pow(sheen,492.);
	float high=smoothstep(.008,.123,altitude);
	float fresnel=pow(1.-facing,3.);
	sea+=vec3(.812,.557,.283)*(scatter*.216+glint*1.08+pow(sheen,2490.)*.83);
	vec2 tangent=normalize(ray.xz);
	float glitter=pow(max(0.,dot(tangent,normalize(sun.xz))),14.);
	float snow=smoothstep(.603,.756,wave*.58+surface.g*.42);
	sea+=vec3(1.,.896,.625)*snow*glitter*(1.-high)*1.41;
	float sunup=max(.096,dot(sun,p)+.174);
	float day=smoothstep(-.21,.17,sunup);
	vec3 ground_rgb=mix(sea,ground,coast);
	ground_rgb*=mix(vec3(.047,.06,.237),vec3(1.,.985,.962),day);
	ground_rgb=mix(ground_rgb,vec3(.023,.128,.26),.17*high);
	// A second cloud deck casts its own shadow on the water.
	vec2 c=vec2(w.x+.018*swirls.r,w.y+.029*swirls.g);
	vec2 under=c*1.715+vec2(.43,.58);
	float shade=smoothstep(.57,.687,puff(under+sun.xz*.023));
	ground_rgb*=1.-shade*.33*high;
	float cover=puff(under)*.69+.31*puff(under*.21+vec2(.41,.6));
	vec3 cloud=mix(vec3(.456,.662,.86),vec3(1.,.992,.934),smoothstep(.418,.685,cover));
	cloud*=.87+.28*(cover-puff(under+vec2(.021,-.026)))+.09*swirls.b;
	ground_rgb=mix(ground_rgb,cloud,smoothstep(.463,.57,cover)*.897*smoothstep(302.,1591.,r+271.*(swirls.b-.5)));
	// Grazing incidence and optical depth at the limb.
	float warmth=pow(clamp(dot(ray,sun),0.,1.),8.);
	vec3 fill=mix(vec3(.329,.708,1.),vec3(1.,.739,.469),warmth);
	float haze=1.-exp(-path*mix(39.,1.101,smoothstep(.001,.043,altitude)));
	ground_rgb=mix(ground_rgb,fill,clamp(fresnel*.87+haze*.34,0.,.966));
	ground_rgb+=mix(vec3(.186,.478,.97),vec3(1.,.401,.136),warmth)*pow(1.-facing,17.);
	return ground_rgb;
}

void sky() {
	vec3 ray=normalize(EYEDIR);
	vec3 sun=normalize(sunlight);
	float b=-dot(eye,ray);
	float dist2=dot(cross(eye,ray),cross(eye,ray));
	float facing=sqrt(max(0.,1.-dist2));
	float path=b-facing;
	float rise=smoothstep(.0008,.094,altitude);
	float soft=smoothstep(.011,.151,altitude);
	float alignment=max(0.,dot(ray,sun));
	float focus=pow(alignment,24.);
	float angle=acos(clamp(alignment,0.,1.));
	float edge=max(0.,sqrt(dist2)-1.);
	vec2 uv=vec2(atan(ray.x,-ray.z),asin(ray.y));
	vec2 swirl=texture(noise_tex,uv*.234).rg;
	vec2 clouds=ray.xz/(.154+max(0.,ray.y));
	float puffiness=puff(clouds*.196+vec2(.12,.22));
	vec3 morning=mix(vec3(.988,.754,.534),vec3(.12,.48,.829),smoothstep(-.092,.381,ray.y));
	morning+=vec3(.122,.196,.231)*smoothstep(.0,.155,ray.y)*(1.-smoothstep(.119,.509,ray.y));
	vec3 puffs=mix(vec3(.702,.839,.936),vec3(1.,.961,.848),smoothstep(.48,.65,puffiness));
	float bank=smoothstep(.426,.553,puffiness)*smoothstep(.017,.241,ray.y);
	morning=mix(morning,puffs,bank);
	vec3 nebula=vec3(.008,.015,.05);
	nebula+=vec3(.036,.054,.123)*pow(max(0.,1.-abs(uv.y-.319*uv.x+.47)),2.)*swirl.y;
	nebula+=sparkle(uv+vec2(24.32,7.17),31.)*.82+sparkle(uv,73.)*.73;
	float warmth=pow(alignment,6.);
	vec3 band=mix(vec3(.034,.252,.89),vec3(.978,.33,.079),warmth);
	float rim=exp(-edge*133.);
	float air=exp(-edge*43.);
	vec3 halo=mix(vec3(.43,.879,1.),vec3(1.,.874,.505),warmth);
	vec3 night=nebula+band*(air*.8+.183*exp(-edge*16.))+halo*rim;
	vec3 sky_value=mix(morning,night,rise);
	vec3 land=earth(eye+ray*path,ray,path,sun,facing);
	if (dist2<1. && b>0.) {
		sky_value=land;
	}
	// The sun goes from a hot highlight over the inn to a sliver of dawn.
	float over=1.-smoothstep(.0,.16,facing);
	float flare=focus*mix(.424,.268,soft);
	flare+=(pow(alignment,424.)*.77+pow(alignment,1070.)*.91+1.6*(1.-smoothstep(.012,.016,angle)))*over;
	sky_value+=vec3(1.,.716,.421)*flare;
	float disc=pow(max(0.,alignment),38.)*over;
	sky_value+=vec3(.42,.181,.009)*disc;
	COLOR=sky_value/(vec3(1.)+max(vec3(0.),sky_value-.827)*.741);
}
