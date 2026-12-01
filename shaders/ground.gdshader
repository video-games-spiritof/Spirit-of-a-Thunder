// The top of a stage: a circuit board. Dark, unpowered board with etched
// copper, vias and silkscreen footprints; powered board lit in neon with
// blinking SMD LEDs; chip sockets for the places; golden traces for the
// streams (45° bends, pads where they end or split); the Ethernet ports'
// slots; the Tigris as a main bus. It runs on the GPU from small per-cell data
// textures, drawn flat (one pixel per world pixel) and projected onto the
// board's top face.
shader_type canvas_item;
render_mode blend_disabled;

// Per cell (linear filtering gives smooth blends): R power, B faint current, A trace.
uniform sampler2D cells : filter_linear, repeat_disable;
// Per cell, exact: R the trace's link bits / 15 (N 1, E 2, S 4, W 8), G 1 on the power pad.
uniform sampler2D links : filter_nearest, repeat_disable;
uniform vec2 grid = vec2(24.0, 24.0);
uniform int seed = 1;
uniform float time_s = 0.0;
// The region's board: base and dark patches, and the neon of powered copper.
uniform vec4 board_base : source_color = vec4(0.133, 0.161, 0.290, 1.0);
uniform vec4 board_dark : source_color = vec4(0.110, 0.133, 0.247, 1.0);
uniform vec4 accent : source_color = vec4(0.176, 0.886, 0.902, 1.0);
uniform vec4 hi : source_color = vec4(0.659, 0.973, 1.0, 1.0);
// Sites: geom is (cx, cy, rx, ry) in pixels, or a rect (x0, y0, x1, y1) for
// ports and the Tigris. info is (kind, progress, alive, extra).
uniform int site_count = 0;
uniform vec4 site_geom[12];
uniform vec4 site_info[12];

const float POND = 0.0;   // CPU socket
const float MEADOW = 2.0; // LED matrix
const float BASIN = 4.0;  // power regulator
const float MARSH = 5.0;  // memory bank
const float FALL = 6.0;   // Ethernet port
const float TEMPLE = 7.0; // the huge CPU
const float SHRINE = 8.0; // the core
const float TIGRIS = 9.0; // the main bus

const int TILE = 16;

// Palette (DawnBringer 32 plus neon and metal tones).
const vec3 C_n = vec3(0.478, 0.322, 0.078);
const vec3 C_l = vec3(0.757, 0.541, 0.118);
const vec3 C_W = vec3(0.910, 0.714, 0.188);
const vec3 C_w = vec3(0.965, 0.835, 0.361);
const vec3 C_f = vec3(1.0, 0.953, 0.769);
const vec3 C_white = vec3(1.0);
const vec3 C_k = vec3(0.133, 0.125, 0.204);
const vec3 C_y = vec3(0.984, 0.949, 0.212);
const vec3 C_g = vec3(0.600, 0.898, 0.314);
const vec3 C_c = vec3(0.176, 0.886, 0.902);
const vec3 C_C = vec3(0.659, 0.973, 1.0);
const vec3 C_m = vec3(1.0, 0.165, 0.616);
const vec3 C_h = vec3(0.102, 0.106, 0.149);
const vec3 C_H = vec3(0.212, 0.224, 0.306);
const vec3 C_z = vec3(0.831, 0.847, 0.894);
const vec3 C_Z = vec3(0.588, 0.612, 0.690);
const vec3 C_j = vec3(0.353, 0.376, 0.455);
const vec3 C_u = vec3(0.063, 0.071, 0.133);
const vec3 C_U = vec3(0.141, 0.165, 0.282);

// What is etched into the unpowered board at a pixel.
const int ETCH_NONE = 0;
const int ETCH_TRACE = 1;
const int ETCH_VIA = 2;
const int ETCH_HOLE = 3;
const int ETCH_SILK = 4;

float hashf(int x, int y, int s) {
	uint h = (uint(x) * 374761393u) ^ (uint(y) * 668265263u) ^ (uint(s) * 2246822519u);
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = h ^ (h >> 16u);
	return float(h) / 4294967295.0;
}

float smooth3(float t) { return t * t * (3.0 - 2.0 * t); }

float value_noise(vec2 p, int s) {
	vec2 i = floor(p);
	vec2 f = p - i;
	float tx = smooth3(f.x);
	float ty = smooth3(f.y);
	int ix = int(i.x);
	int iy = int(i.y);
	float a = hashf(ix, iy, s);
	float b = hashf(ix + 1, iy, s);
	float c = hashf(ix, iy + 1, s);
	float d = hashf(ix + 1, iy + 1, s);
	return mix(mix(a, b, tx), mix(c, d, tx), ty);
}

float fbm(vec2 p, int s, int octaves) {
	float sum = 0.0;
	float amp = 1.0;
	float freq = 1.0;
	float norm = 0.0;
	for (int o = 0; o < octaves; o++) {
		sum += amp * value_noise(p * freq, s + o * 1013);
		norm += amp;
		amp *= 0.5;
		freq *= 2.0;
	}
	return sum / norm;
}

vec3 led_col(float hb) {
	int k = int(hb * 997.0) % 5;
	if (k == 0) return C_c;
	if (k == 1) return C_m;
	if (k == 2) return C_y;
	if (k == 3) return C_g;
	return C_C;
}

// Etched copper: traces 2 px wide between nodes at the cell centres (sometimes
// at 45°), vias where a trace ends or (often) splits, and silkscreen outlines.
bool e_right(int x, int y, int nw) { return x >= 0 && x + 1 < nw && hashf(x, y, seed + 20) < 0.42; }
bool e_down(int x, int y, int nh) { return y >= 0 && y + 1 < nh && hashf(x, y, seed + 21) < 0.36; }
bool e_diag(int x, int y, int nw, int nh) { return x >= 0 && y >= 0 && x + 1 < nw && y + 1 < nh && hashf(x, y, seed + 22) < 0.08; }

int degree(int nx, int ny, int nw, int nh) {
	int d = 0;
	if (e_right(nx, ny, nw)) d++;
	if (e_down(nx, ny, nh)) d++;
	if (e_diag(nx, ny, nw, nh)) d++;
	if (e_right(nx - 1, ny, nw)) d++;
	if (e_down(nx, ny - 1, nh)) d++;
	if (e_diag(nx - 1, ny - 1, nw, nh)) d++;
	return d;
}

int etch(int px, int py) {
	int nw = int(grid.x);
	int nh = int(grid.y);
	// Vias: a 6×6 ring (corners cut) with a 2×2 hole around a node.
	int nx = (px + 2 - TILE / 2) / TILE;
	int ny = (py + 2 - TILE / 2) / TILE;
	if (px + 2 >= TILE / 2 && py + 2 >= TILE / 2 && nx < nw && ny < nh) {
		int dx = px - (nx * TILE + TILE / 2);
		int dy = py - (ny * TILE + TILE / 2);
		if (dx >= -2 && dx <= 3 && dy >= -2 && dy <= 3) {
			int dg = degree(nx, ny, nw, nh);
			if (dg == 1 || (dg >= 3 && hashf(nx, ny, seed + 24) < 0.5)) {
				bool corner = (dx == -2 || dx == 3) && (dy == -2 || dy == 3);
				if (!corner) {
					return (dx >= 0 && dx <= 1 && dy >= 0 && dy <= 1) ? ETCH_HOLE : ETCH_VIA;
				}
			}
		}
	}
	// Horizontal traces: from node (hx, hy) to the next one.
	int hx = (px - TILE / 2) / TILE;
	int oy = py - TILE / 2;
	if (px >= TILE / 2 && oy >= 0) {
		int hy = oy / TILE;
		int ly = oy - hy * TILE;
		if (ly <= 1 && e_right(hx, hy, nw)) return ETCH_TRACE;
		// The trace from the node to the left ends on this node (inclusive).
		if (ly <= 1 && px - TILE / 2 - hx * TILE == 0 && e_right(hx - 1, hy, nw)) return ETCH_TRACE;
	}
	// Vertical traces.
	int ox = px - TILE / 2;
	if (ox >= 0 && py >= TILE / 2) {
		int vx = ox / TILE;
		int lx = ox - vx * TILE;
		int vy = (py - TILE / 2) / TILE;
		if (lx <= 1 && e_down(vx, vy, nh)) return ETCH_TRACE;
		if (lx <= 1 && py - TILE / 2 - vy * TILE == 0 && e_down(vx, vy - 1, nh)) return ETCH_TRACE;
	}
	// Diagonal traces (down-right).
	if (py >= TILE / 2) {
		int dy0 = (py - TILE / 2) / TILE;
		int k = py - TILE / 2 - dy0 * TILE;
		int rest = px - TILE / 2 - k;
		if (rest >= 0) {
			int dx0 = rest / TILE;
			int off = rest - dx0 * TILE;
			if (off <= 1 && e_diag(dx0, dy0, nw, nh)) return ETCH_TRACE;
		}
	}
	// Silkscreen footprints, 2 px wide, on a 32 px grid.
	int bx = px / 32;
	int by = py / 32;
	if (hashf(bx, by, seed + 23) < 0.18) {
		int x0 = bx * 32 + 4;
		int y0 = by * 32 + 4;
		int fw = 14 + int(hashf(bx, by, seed + 25) * 8.0);
		int fh = 10;
		int lx = px - x0;
		int ly = py - y0;
		if (lx >= 0 && lx < fw && ly >= 0 && ly <= fh) {
			if (ly <= 1 || ly >= fh - 1 || lx <= 1 || lx >= fw - 2) return ETCH_SILK;
		}
	}
	return ETCH_NONE;
}

// The board at a pixel, powered by `power` (0 = dark, 1 = fully lit).
vec3 board_px(int px, int py, float power) {
	vec3 base = board_base.rgb;
	vec3 light = base * 1.13;
	vec3 etc = base * 1.7;
	vec2 f = vec2(float(px), float(py));
	float blot = fbm(f * 0.035, seed + 12, 3);
	vec3 mask = blot > 0.64 ? light : (blot < 0.36 ? board_dark.rgb : base);
	int e = etch(px, py);
	vec3 dry = mask;
	if (e == ETCH_TRACE) dry = etc;
	else if (e == ETCH_VIA) dry = mix(etc, C_Z, 0.35);
	else if (e == ETCH_HOLE) dry = C_u;
	else if (e == ETCH_SILK) dry = mix(mask, C_z, 0.22);
	if (power <= 0.0) return dry;
	if (e == ETCH_TRACE) {
		// Light runs along the traces.
		float pulse = pow(0.5 + 0.5 * sin(float(px + py) * 0.18 - time_s * 3.0), 4.0);
		return mix(dry, mix(accent.rgb, hi.rgb, pulse), 0.35 + 0.65 * power);
	}
	if (e == ETCH_VIA) return mix(dry, hi.rgb, power);
	if (e == ETCH_HOLE) return dry;
	if (e == ETCH_SILK) return mix(dry, accent.rgb, 0.35 * power);
	// SMD LEDs on a 6 px grid.
	int bx = px / 6;
	int by = py / 6;
	float hb = hashf(bx, by, seed + 77);
	int mx = px - bx * 6;
	int my = py - by * 6;
	if (power > 0.8 && hb < 0.05 && mx >= 2 && mx <= 4 && my >= 2 && my <= 3) {
		vec3 led = led_col(hb);
		return sin(time_s * 1.3 + hb * 200.0) > -0.6 ? led : mix(led, dry, 0.6);
	}
	return mix(dry, accent.rgb, 0.08 * power);
}

float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
	return length(a + ab * t - p);
}

vec2 link_edge(int bit, vec2 o) {
	if (bit == 1) return o + vec2(8.0, 0.0);
	if (bit == 4) return o + vec2(8.0, 16.0);
	if (bit == 8) return o + vec2(0.0, 8.0);
	return o + vec2(16.0, 8.0);
}

void fragment() {
	vec2 size = grid * float(TILE);
	int px = int(floor(UV.x * size.x));
	int py = int(floor(UV.y * size.y));
	vec2 pf = vec2(float(px) + 0.5, float(py) + 0.5);
	vec4 cell = texture(cells, pf / size);
	float na = fbm(vec2(float(px), float(py)) * 0.09, seed + 10, 2) - 0.5;
	float h = hashf(px, py, seed + 3);
	vec3 col = vec3(0.0);
	bool has = false;

	// Ethernet ports: a slot at the board's edge with gold contacts; data races through once linked.
	for (int k = 0; k < site_count; k++) {
		vec4 g = site_geom[k];
		vec4 info = site_info[k];
		if (info.x != FALL) continue;
		float p = info.y;
		bool right = info.w > 0.5;
		if (pf.x > g.x && pf.x < g.z && pf.y > g.y && pf.y < g.w) {
			float along = right ? pf.y : pf.x;
			float across = right ? pf.x : pf.y;
			bool pour = p > 0.0 && (right ? pf.y < g.y + (g.w - g.y) * min(p * 1.2, 1.0) : pf.x < g.x + (g.z - g.x) * min(p * 1.2, 1.0));
			if (pour) {
				bool lane = int(across) % 3 == 0;
				float dash = sin((along - time_s * 140.0 + across * 7.0) * 0.25);
				col = (lane && dash > 0.7) ? C_C : ((lane && dash > 0.3) ? C_w : C_u);
			} else {
				col = int(along) % 4 < 2 ? C_n : C_u;
			}
			has = true;
		}
	}

	// The Tigris: the main bus, parallel lanes lighting up gold from the left as it fills.
	for (int k = 0; k < site_count; k++) {
		if (site_info[k].x != TIGRIS) continue;
		vec4 g = site_geom[k];
		float p = site_info[k].y;
		float edge = g.w - 4.0;
		if (pf.x >= g.x && pf.x < g.z && pf.y >= g.y && pf.y < edge) {
			bool wet = pf.x < g.x + (g.z - g.x) * (p * 1.1);
			bool lane = int(pf.y - g.y) % 5 < 2;
			if (pf.y > edge - 1.5) {
				col = C_Z;
			} else if (wet) {
				float pulse = pow(sin(pf.x * 0.25 - time_s * 8.0 + (pf.y - g.y) * 0.7) * 0.5 + 0.5, 6.0);
				col = lane ? mix(C_W, C_f, pulse) : mix(board_dark.rgb, C_n, 0.45);
			} else {
				col = lane ? board_base.rgb * 1.7 : board_dark.rgb;
			}
			has = true;
		}
	}

	// Metal ground planes under the CPU, the core and the transistors.
	if (!has) {
		for (int k = 0; k < site_count; k++) {
			float kind = site_info[k].x;
			if (!(kind == TEMPLE || kind == SHRINE || kind >= 100.0)) continue;
			vec4 g = site_geom[k];
			vec2 d = (pf - g.xy) / (g.zw + 3.0);
			float e = max(abs(d.x), abs(d.y));
			if (e < 1.0) {
				int tx = int(pf.x - g.x + 64.0);
				int ty = int(pf.y - g.y + 64.0);
				bool hatch = (tx + ty) % 8 < 2 || (tx - ty + 64) % 8 < 2;
				bool cpu = kind == TEMPLE;
				vec3 plate = cpu ? mix(C_H, C_n, 0.25) : C_H;
				vec3 line = cpu ? C_n : C_j;
				col = e > 0.94 ? C_Z : (hatch ? line : plate);
				has = true;
				break;
			}
		}
	}

	// Chip sockets: square, lit from the centre out as they fill.
	for (int k = 0; k < site_count; k++) {
		float kind = site_info[k].x;
		if (!(kind == POND || kind == BASIN || kind == MARSH || kind == MEADOW)) continue;
		vec4 g = site_geom[k];
		vec2 r = kind == BASIN ? vec2(12.0, 11.0) : ((kind == MARSH || kind == MEADOW) ? g.zw + vec2(4.0, 3.0) : g.zw + 1.0);
		float p = site_info[k].y;
		bool alive = site_info[k].z > 0.5;
		vec2 d = (pf - g.xy) / r;
		float e = max(abs(d.x), abs(d.y));
		int lx = int(pf.x - g.x + 64.0);
		int ly = int(pf.y - g.y + 64.0);
		if (e < 1.0) {
			bool lit = e < p * 1.02;
			if (e > 0.88) {
				col = alive ? accent.rgb : ((d.y < -0.88 || d.x < -0.88) ? C_z : C_Z);
			} else if (kind == POND) {
				// CPU socket: a grid of pins.
				bool pin = lx % 4 < 2 && ly % 4 < 2;
				if (pin && lit) col = (h < 0.05 && sin(time_s * 3.0 + h * 400.0) > 0.8) ? C_white : C_W;
				else if (pin) col = C_j;
				else col = lit ? mix(C_h, C_n, 0.55) : C_h;
			} else if (kind == BASIN) {
				// Power regulator: concentric rings.
				bool ring = int(e * r.x) % 4 < 2;
				if (ring) col = lit ? C_W : C_j;
				else col = lit ? mix(C_u, C_l, 0.4) : C_u;
			} else if (kind == MARSH) {
				// Memory bank: slots with contacts, lit from the left.
				bool lit2 = (d.x + 1.0) * 0.5 < p * 1.02;
				bool slot = ly % 6 < 3;
				bool contact = lx % 4 < 2;
				if (slot && contact) col = lit2 ? C_W : C_j;
				else if (slot) col = lit2 ? mix(C_h, accent.rgb, 0.35) : C_h;
				else col = lit2 ? mix(C_U, accent.rgb, 0.12) : C_U;
			} else {
				// LED matrix.
				bool dot = lx % 4 < 2 && ly % 4 < 2;
				if (dot && lit) {
					float hb = hashf(lx / 4, ly / 4, seed + 31);
					vec3 led = led_col(hb * 991.0 / 997.0);
					col = sin(time_s * 2.0 + hb * 60.0) > -0.3 ? led : mix(led, C_h, 0.5);
				} else {
					col = dot ? C_U : C_h;
				}
			}
			has = true;
			break;
		} else if (e < 1.1) {
			col = alive ? mix(accent.rgb, board_base.rgb, 0.55) : C_u;
			has = true;
			break;
		}
	}

	// Traces: gold, cell to cell, with a 45° bend at each turn and a pad where
	// a trace ends or splits. The power pad is a big gold square.
	if (!has) {
		int cx = min(px / TILE, int(grid.x) - 1);
		int cy = min(py / TILE, int(grid.y) - 1);
		vec2 cuv = (vec2(float(cx), float(cy)) + 0.5) / grid;
		vec4 lk = texture(links, cuv);
		vec2 o = vec2(float(cx * TILE), float(cy * TILE));
		vec2 mid = o + vec2(8.0);
		vec2 q = abs(pf - mid);
		float pad_d = max(q.x, q.y);
		if (lk.g > 0.5 && pad_d < 6.5) {
			col = pad_d < 2.0 ? C_k : (pad_d < 3.0 ? C_l : (pad_d < 5.5 ? C_W : C_n));
			has = true;
		} else if (texture(cells, cuv).a > 0.5) {
			int l = int(round(lk.r * 15.0));
			int count = 0;
			int b0 = 0;
			int b1 = 0;
			float dmin = 1e9;
			for (int bit = 1; bit <= 8; bit *= 2) {
				if ((l & bit) != 0) {
					if (count == 0) b0 = bit; else if (count == 1) b1 = bit;
					count++;
					dmin = min(dmin, seg_dist(pf, mid, link_edge(bit, o)));
				}
			}
			bool bend = count == 2 && l != 5 && l != 10;
			float d = bend ? seg_dist(pf, link_edge(b0, o), link_edge(b1, o)) : dmin;
			bool pad = count != 2;
			float to_mid = length(pf - mid);
			if (pad) d = min(d, to_mid - 1.5);
			if (pad && to_mid < 1.5) {
				col = C_n;
				has = true;
			} else if (d < 1.2) {
				float pulse = sin((pf.x + pf.y) * 0.22 - time_s * 5.0);
				col = pulse > 0.9 ? C_white : (pulse > 0.6 ? C_f : C_w);
				has = true;
			} else if (d < 2.6) {
				col = C_W;
				has = true;
			} else if (d < 3.3) {
				col = C_l;
				has = true;
			} else if (d < 6.0) {
				// The trace's glow on the board.
				col = mix(board_px(px, py, 1.0), C_W, 0.28 * (1.0 - (d - 3.3) / 2.7));
				has = true;
			}
		}
	}

	// The board: dark, or lit where power returned.
	if (!has) {
		float gv = cell.r + na * 0.45;
		// Once the whole stage lives, every trace carries a little current.
		float mv = cell.b + (na - 0.5) * 0.5;
		float power;
		if (gv > 0.56) power = 1.0;
		else if (gv > 0.5) power = 0.6;
		else if (mv > 0.5) power = 0.45;
		else power = min(cell.r * 0.6, 0.25);
		col = board_px(px, py, power);
	}
	COLOR = vec4(col, 1.0);
}
