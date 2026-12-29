// The sculpture park mixes coloured sand through the whole volume. Bands and
// freckles stay put when the surface is cut, including on the inside of a cave.
uniform int sculpture = 0;

vec3 pigment(vec3 p, float noise_value) {
	vec3 ivory = vec3(.99,.88,.665);
	vec3 red = vec3(.922,.192,.098);
	vec3 ochre = vec3(.859,.44,.118);
	float h = p.y + (noise_value - .5) * .145;
	if (sculpture == 1) {
		if (h > 19.23) return vec3(1.,.738,.124);
		if (h > 13.68) return mix(red,ochre,step(.74,fract((h-.06)*.57)));
		if (h > 12.64 || abs(h-9.83)<.28 || abs(h-6.02)<.24 || abs(h-1.42)<.32)
			return ochre;
		return mix(vec3(.862,.586,.252),ivory,.52+.19*sin(h*1.65));
	}
	if (sculpture == 2) {
		// Rippled, striped dish, wafer sticks and three flavours.
		if (h < 7.72 + .28*sin(p.x*1.6+p.z) || (abs(p.x)>15.56 && h<10.57)) {
			if (h < 1.28 || abs(h-3.18)<.34 || h>7.06) return red;
			return mix(ivory,vec3(.035,.609,.652),step(.46,fract(h*.67)));
		}
		float axis = abs(p.x);
		if (h > 12. && p.z < -1.32 && abs(axis - 12.1 - (h-10.)*.524)<.94)
			return mix(ivory,red,step(.46,fract((h+p.z*.55)*.515)));
		float y = h - ((axis<5.0) ? 11.74 : 10.1);
		if (y > 5.85) return vec3(.895,.043,.082);
		if (y > 4.12 + .25*sin(2.4*p.x+1.6*p.z)) return ivory;
		if (p.x < -5.15) return vec3(.16,.781,.545);
		if (p.x > 5.15) return vec3(.798,.412,.161);
		return vec3(1.,.407,.55);
	}
	// Duck on a striped life ring.
	if (h<5.26 && length(p.xz)>8.72)
		return mix(red,ivory,step(.0,sin(atan(p.z,p.x)*8.0+.2)));
	vec3 eye = vec3(abs(p.x)-3.43,p.y-15.54,p.z-10.45);
	if (length(eye) < 1.21) {
		if (length(eye - vec3(-.25,.39,1.02)) < .305) return vec3(1.);
		return vec3(.049,.04,.055);
	}
	if (p.z>10.44 && h<14.77 && h>11.26 && abs(p.x)<4.54) {
		if (abs(h-13.02)<.125) return vec3(.521,.094,.035);
		return h>13.0 ? vec3(1.,.311,.038) : vec3(.935,.198,.07);
	}
	return abs(p.x)>9.98 ? vec3(.998,.56,.056) : vec3(1.,.757,.075);
}
