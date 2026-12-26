// The board's top: dark glass with a hairline grid, tinted where power returned.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec2 size = vec2(24.0, 24.0);
uniform sampler2D cells : filter_linear, repeat_disable;
uniform vec3 accent;
varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	vec4 c = texture(cells, at / size);
	float power = max(max(c.r, c.a), c.b * 0.45);
	vec3 col = accent * (0.035 + 0.075 * power);
	vec2 g = abs(fract(at) - 0.5);
	vec2 w = fwidth(at);
	vec2 l = smoothstep(0.5 - w * 1.2, vec2(0.5), g);
	col += accent * max(l.x, l.y) * (0.045 + 0.05 * power);
	ALBEDO = col;
}
