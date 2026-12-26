## The journey through the machine: its parts (the levels), how current reaches
## them, their zones, and where they sit on the motherboard.
class_name Machine
extends RefCounted

const COUNT := 14
## The last part: its level ends by joining the main bus.
const LAST := COUNT - 1

## The motherboard, in cells.
const W := 30
const H := 24

## [name, model, x, z, width, depth, height, parts it powers]. Four parts in a
## line, as a computer starts; three branches that all lead to the CPU; two
## branches that meet again at the network card; and the security chip.
const PARTS := [
	["Power supply", "Supply", 2.9, 20.6, 4.4, 4.4, 2.3, [1]], # 0
	["Voltage regulator", "Vrm", 9.4, 20.8, 4.2, 3.0, 1.1, [2]], # 1
	["Clock", "Clock", 4.6, 14.2, 2.6, 1.8, 0.8, [3]], # 2
	["BIOS", "Bios", 9.2, 14.2, 2.6, 2.6, 0.5, [4, 5, 6]], # 3
	["Memory", "Ram", 5.4, 6.4, 4.4, 5.4, 1.6, [7]], # 4
	["Chipset", "Chipset", 14.6, 13.6, 3.4, 3.4, 0.9, [7]], # 5
	["Storage", "Ssd", 17.4, 20.6, 5.6, 2.2, 0.5, [7]], # 6
	["CPU", "Cpu", 14.6, 6.4, 6.0, 6.0, 0.9, [8, 10]], # 7
	["Graphics card", "Gpu", 23.6, 14.4, 8.4, 3.4, 1.7, [9]], # 8
	["Display output", "Video", 28.4, 20.0, 2.4, 4.0, 1.2, [12]], # 9
	["USB controller", "UsbChip", 21.6, 3.0, 2.6, 2.6, 0.5, [11]], # 10
	["USB ports", "UsbPorts", 28.3, 3.4, 2.4, 3.8, 1.5, [12]], # 11
	["Network card", "Network", 27.4, 9.2, 3.2, 2.8, 1.9, [13]], # 12
	["Security chip", "Security", 22.0, 9.0, 3.0, 3.0, 1.9, []], # 13
]

## Bends of the traces that can't run straight: [from, to] -> points.
const BENDS := {
	Vector2i(1, 2): [Vector2(4.6, 16.0)],
	Vector2i(3, 4): [Vector2(5.4, 10.4)],
	Vector2i(3, 5): [Vector2(14.0, 14.2)],
	Vector2i(3, 6): [Vector2(15.6, 20.6)],
	Vector2i(6, 7): [Vector2(18.2, 19.8), Vector2(18.2, 10.0)],
	Vector2i(7, 8): [Vector2(19.0, 10.8), Vector2(20.6, 12.4)],
	Vector2i(7, 10): [Vector2(17.6, 6.4), Vector2(21.0, 3.0)],
	Vector2i(8, 9): [Vector2(24.8, 16.4)],
	Vector2i(9, 12): [Vector2(28.4, 10.2)],
	Vector2i(11, 12): [Vector2(28.3, 8.3)],
}


static func title(i: int) -> String:
	return PARTS[i][0]


static func next_of(i: int) -> Array:
	return PARTS[i][7]


static func place(i: int) -> Vector2:
	return Vector2(PARTS[i][2], PARTS[i][3])


## The path of the trace from part `a` to part `b`, on the motherboard.
static func trace(a: int, b: int) -> PackedVector2Array:
	var out := PackedVector2Array([place(a)])
	out.append_array(PackedVector2Array(BENDS.get(Vector2i(a, b), [])))
	out.append(place(b))
	return out


## How many links a part sits from the power supply: it sets how many stages
## its level has.
static func step(level: int) -> int:
	var d := []
	d.resize(COUNT)
	d.fill(-1)
	d[0] = 0
	var q := [0]
	while not q.is_empty():
		var c: int = q.pop_front()
		for nx in next_of(c):
			if d[nx] == -1:
				d[nx] = d[c] + 1
				q.append(nx)
	return d[level]


## The zone of the machine a part belongs to: it sets its neon and its places.
static func zone(level: int) -> int:
	match level:
		0, 1, 2: return World.Zone.POWER
		3, 4, 6: return World.Zone.MEMORY
		5, 7, 13: return World.Zone.CORE
	return World.Zone.IO


## Which parts can be entered: the power supply, any breached part, and any part
## whose every source is breached (the CPU needs all three, the network card both).
static func unlocked(done: Array) -> Array:
	var u := []
	u.resize(COUNT)
	u.fill(false)
	u[0] = true
	for i in COUNT:
		var preds := []
		for j in COUNT:
			if next_of(j).has(i):
				preds.append(j)
		var all_done := not preds.is_empty()
		for j in preds:
			if not done[j]:
				all_done = false
		if done[i] or all_done:
			u[i] = true
	return u
