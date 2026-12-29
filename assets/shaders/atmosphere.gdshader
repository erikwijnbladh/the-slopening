shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 horizon = vec3(.18,.58,.99);
uniform float strength = 1.;
uniform bool solar = false;
uniform float time = 0.;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying float edge;

void vertex() {
	vec3 center = MODELVIEW_MATRIX[3].xyz;
	float r = length(MODEL_MATRIX[0].xyz);
	edge = length(center)/sqrt(max(.001,dot(center,center)-r*r));
	vec3 axis = normalize(-center);
	vec3 right = normalize(cross(vec3(0.,1.,0.),axis));
	vec3 up = cross(axis,right);
	POSITION = PROJECTION_MATRIX*vec4(center+(VERTEX.x*right+VERTEX.y*up)*r*edge,1.);
}

void fragment() {
	vec2 p = (UV-.5)*3.76;
	float d = length(p);
	float outside = max(0.,d-1.);
	float inside = smoothstep(.63,.998,d);
	float falloff = exp(-outside*6.);
	float halo = exp(-outside*37.)*.57+falloff*.344;
	if (solar) {
		float angle = atan(p.y,p.x)/TAU;
		float noise = texture(noise_tex,vec2(angle*3.,d*.24-time*.047)).r;
		float puffs = texture(noise_tex,p*.34-time*.012).r;
		float fringe = 1.-smoothstep(1.,1.21,d-.21*puffs);
		halo = .92*exp(-outside*12.)+.56*exp(-outside*3.9)*noise+.7*fringe*noise;
	}
	ALBEDO = horizon*halo*inside*strength;
	ALPHA = 1.;
}
