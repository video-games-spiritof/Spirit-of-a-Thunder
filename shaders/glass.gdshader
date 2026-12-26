// The faces of a hologram part: near-black glass that takes its colour when powered.
// COLOR: the powered colour, and in alpha the progress at which it lights.
// UV: how strongly it glows, and how clear the glass is.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 accent;
uniform float progress = 1.0;
uniform float now;

varying flat vec3 tone;

void vertex() {
	float on = smoothstep(COLOR.a, COLOR.a + 0.05, progress);
	float lit = 0.55 + 0.45 * NORMAL.y + 0.2 * NORMAL.x;
	vec3 glass = accent * UV.y * (0.6 + 0.9 * lit) * (0.55 + 0.75 * on);
	tone = mix(glass, COLOR.rgb * (0.72 + 0.28 * lit), on * UV.x * (0.93 + 0.07 * sin(now * 2.0 + COLOR.a * 9.0)));
}

void fragment() {
	ALBEDO = tone;
}
