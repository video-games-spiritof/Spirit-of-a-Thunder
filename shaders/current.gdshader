// The golden current: a bright trace in a warm glow, with light racing along it.
// UV: position within the run. UV2.x: its half length (-1: a pad), UV2.y: how far
// along the trace it starts. COLOR.r: when it was drawn is in CUSTOM0.x.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float now;

varying vec2 p;
varying flat float half_len;
varying flat float start;
varying flat float born;

void vertex() {
	p = UV;
	half_len = UV2.x;
	start = UV2.y;
	born = CUSTOM0.x;
}

void fragment() {
	const vec3 GOLD = vec3(1.0, 0.80, 0.22);
	float d = half_len < 0.0 ? length(p) - 0.16 : length(vec2(max(abs(p.x) - half_len, 0.0), p.y));
	float age = clamp((now - born) / 0.18, 0.0, 1.0);
	float core = 1.0 - smoothstep(0.15, 0.185, d);
	float hot = 1.0 - smoothstep(0.02, 0.10, d);
	float run = pow(0.5 + 0.5 * sin((start + p.x) * 1.3 - now * 5.0), 10.0);
	float halo = pow(clamp(1.0 - d / 1.0, 0.0, 1.0), 2.2) * 0.5;
	vec3 c = mix(GOLD * 0.88, vec3(1.0, 0.95, 0.68), hot * 0.65);
	c = mix(c, vec3(1.0, 1.0, 0.95), run * core);
	c = mix(c, vec3(1.0), (1.0 - age) * 0.8);
	ALBEDO = mix(GOLD, c, core);
	ALPHA = max(core, halo) * age;
}
