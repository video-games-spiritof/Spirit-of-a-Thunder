// The glowing edges of a hologram part. Each edge is a quad widened on screen,
// so lines keep the same thickness everywhere and never flicker.
// VERTEX: one end. UV + UV2.x: the way to the other end. UV2.y: which side.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 accent;
uniform float progress = 1.0;
uniform float width = 1.7;
// How bright an unpowered edge is.
uniform float dim = 0.38;

varying flat vec3 tone;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 w = MODELVIEW_MATRIX * vec4(VERTEX + vec3(UV, UV2.x), 1.0);
	// Slightly toward the camera, in front of the faces it outlines.
	v.z += 0.04;
	w.z += 0.04;
	vec4 a = PROJECTION_MATRIX * v;
	vec4 b = PROJECTION_MATRIX * w;
	vec2 d = (b.xy - a.xy) * VIEWPORT_SIZE;
	d = length(d) > 0.001 ? normalize(d) : vec2(1.0, 0.0);
	float px = width * max(VIEWPORT_SIZE.y / 900.0, 0.7);
	a.xy += vec2(-d.y, d.x) * UV2.y * px / VIEWPORT_SIZE;
	POSITION = a;
	float on = smoothstep(COLOR.a, COLOR.a + 0.05, progress);
	tone = mix(accent * dim, COLOR.rgb, on);
}

void fragment() {
	ALBEDO = tone;
}
