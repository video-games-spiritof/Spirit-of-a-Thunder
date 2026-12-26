// Etched copper, vias and status lights: dim until their cells are powered.
// They make way for the golden traces.
// UV: position within the run (cells). UV2.x: its half length (-1: a via,
// -2: a small light); UV2.y: where it starts, for the light running along it.
// CUSTOM0: the centres of the two cells it joins (0..1).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D cells : filter_nearest, repeat_disable;
uniform vec3 accent;
uniform vec3 hi;
uniform float now;

varying vec2 p;
varying flat float half_len;
varying flat float power;
varying flat float start;
varying flat vec3 own;

void vertex() {
	p = UV;
	half_len = UV2.x;
	start = UV2.y;
	own = COLOR.rgb;
	vec4 a = textureLod(cells, CUSTOM0.xy, 0.0);
	vec4 b = textureLod(cells, CUSTOM0.zw, 0.0);
	vec4 c = min(a, b);
	power = max(smoothstep(0.35, 0.75, c.r), smoothstep(0.3, 0.8, c.b) * 0.5);
	if (half_len < -1.5) {
		power = max(max(a.r, a.a), a.b);
	} else if (max(a.a, b.a) > 0.5) {
		VERTEX = vec3(0.0, -50.0, 0.0);
	}
}

void fragment() {
	if (half_len < -1.5) {
		float blink = sin(now * 2.0 + start * 1.7) > -0.3 ? 1.0 : 0.35;
		ALBEDO = mix(accent * 0.12, own, power * blink);
	} else {
		float d;
		float core;
		if (half_len < 0.0) {
			float r = length(p);
			d = abs(r - 0.12);
			core = 1.0 - smoothstep(0.05, 0.075, d);
		} else {
			d = length(vec2(max(abs(p.x) - half_len, 0.0), p.y));
			core = 1.0 - smoothstep(0.045, 0.07, d);
		}
		float run = pow(0.5 + 0.5 * sin((start + p.x) * 1.5 - now * 2.2), 14.0);
		vec3 lit = mix(accent, hi, half_len < 0.0 ? 0.8 : run);
		float halo = pow(clamp(1.0 - d / 0.42, 0.0, 1.0), 2.0) * 0.26 * power;
		ALBEDO = mix(accent, mix(accent * 0.24, lit, power), core);
		ALPHA = max(core, halo);
	}
}
