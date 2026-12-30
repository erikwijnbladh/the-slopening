shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_add, depth_draw_never;

// A point and a short exposure of its curved path, both in world space.
// Orient the tail on screen after perspective division. This still works
// when the nozzle is rushing past the camera during a tool change.
varying vec2 p;
varying flat vec3 light;
varying flat float span;

void vertex() {
	vec3 head = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	vec3 tail = (VIEW_MATRIX * vec4(INSTANCE_CUSTOM.xyz, 1.)).xyz;
	float radius = max(.00001, length(MODEL_MATRIX[0].xyz));
	vec2 shift = tail.xy * (head.z / min(tail.z, -.01)) - head.xy;
	float speed = length(shift);
	vec2 axis = speed > .00001 ? shift / speed : vec2(1., 0.);
	span = min(3.2, speed / radius);
	p = vec2(mix(-1., 1.+span, UV.x), UV.y * 2. - 1.);
	head.xy += radius * mat2(axis, vec2(-axis.y, axis.x)) * p;
	POSITION = PROJECTION_MATRIX * vec4(head, 1.);
	light = COLOR.rgb;
}

void fragment() {
	float r = length(p);
	float ember = 1. - smoothstep(.027, .187, r);
	float glow = pow(max(0., 1.-r), 2.8);
	float crosslight = (1.-smoothstep(.0,.053,min(abs(p.x),abs(p.y)))) * glow;
	float along = clamp(p.x / max(span, .001), 0., 1.);
	float edge = length(vec2(p.x-along*span, p.y));
	float tail = (1.-smoothstep(.012,.24-.11*along,edge)) * (1.-along);
	float haze = (1.-smoothstep(.01,.55,edge)) * (1.-along);
	float streak = smoothstep(.0,.72,span) * (.58*tail+.11*haze);
	ALBEDO = light*(.64*glow+streak) + vec3(1.,.96,.89)*(.89*ember+.34*crosslight);
	ALPHA = 1.;
}
