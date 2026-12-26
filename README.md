# Spirit of a Thunder (Godot)

A relaxing, contemplative game inspired by Terra Nil. You are the spirit of a thunder, a spark of golden current on a dead motherboard. You drag your light along new traces to sleeping chips, wait while they power up, and grow new branches until the whole computer is yours, part by part, from the power supply to the security chip.

It started as a fork of *Spirit of a River*: every map is **part of a computer**. The valleys are circuit boards, the streams are **golden traces**, the places are chips and sockets, and the soundtrack is **synthwave**.

It's made with **Godot 4.7** (GDScript, Compatibility renderer) and built for modest hardware: Intel Macs, old laptops and integrated GPUs.

## The look

The game is a low-poly **hologram**: dark glass parts drawn by their glowing edges, on a board seen by a fixed camera, over a near-black background with faint scan lines. The golden current is the brightest thing on screen.

| In the game | What it is |
|---|---|
| Unpowered board | Dark glass with a hairline grid, dim copper and dim outlines |
| Power spreading | Copper, vias and status lights take the zone's neon. Nothing rises out of the board: every part is there from the start, and only lights up, piece by piece |
| Stream | Golden trace with 45° bends; light races along it |
| Spring | Gold power pad ringed with screws |
| Places | CPU socket (3×2), power regulator (2×2), capacitor bank (3×3), LED matrix (3×3), Tesla coil (2×2, plasma arcs once powered), memory bank (4×3) |
| Special parts | The huge CPU (6×6), transistors I to III, the core (a crystal between four gold pylons), the main bus |
| Links between stages | Ethernet ports that fire a level laser beam; the beam from the stage before comes in through the back edge |
| Fade between stages | A fast data transfer: the screen darkens and streaks of light race past |

Travel always runs across the boards, forward or back, never up or down.

Each zone of the machine has its own neon: **power** green, **memory** magenta, **core** cyan, **inputs and outputs** violet. Everything else is shared.

## Play

While you play, the only text is a **timer** centred at the top (`MM:SS.t`). It starts with the level, skips pauses, keeps running through travel between stages, and stops the moment every place is alive. It's red and breathes slowly (about 4 s a breath), like the ending line, **"Security breached"**.

| Action | Control |
|---|---|
| Lead a stream | Left-drag from the light (the power pad, a trace, or a powered place). A soft glowing white line along the traces shows where a new branch can start |
| Undo the current stream (or the last held puzzle transistor) | ↶ button (top-left), or `Z` / `Backspace` |
| Travel between stages | Rest the cursor on an Ethernet sign |
| Pause | `Space` |
| Fullscreen | `F` or `F11` (starts fullscreen) |
| Show the frame rate | `F3` |
| Leave a valley | ⌂ button (top-right), or `Esc` |
| Leave the map | Menu button, or `Esc` |
| After the ending | Click to return to the motherboard |

**Rules**
- You start with **one branch** (the lightning bolt, top-left). Drag a stream into a place and it locks to it; the ring fills on its own in **2 s**.
- Once a place is alive, the board powers up around it (lit copper, blinking LEDs; nothing pops out of it) and you gain **one new branch**.
- There are no obstacles: only the places themselves, the power pad, and the rule that streams can't run alongside each other. A puff of smoke and a low buzz tell you when a stream can't go somewhere.
- **Undo** only affects the stream you're drawing, or the last transistor held in an unsolved puzzle.
- When every place on a stage is alive, a faint current lights the rest of its board.

## Journey

You breach a **computer, in 14 parts**, in the order the current reaches them:
1. four levels in a line: **Power supply → Voltage regulator → Clock → BIOS** (1, 2, 3, then 4 stages);
2. three branches, **Memory**, **Chipset** and **Storage**, all needed to open the **CPU**;
3. **Graphics card → Display output** and **USB controller → USB ports**, both needed to open the **Network card**;
4. **Network card → Security chip**, where the journey ends by joining the **main bus**.

The map is the **motherboard** itself, in 3D, with those parts on it. A breached part lights up in its zone's neon, wakes the copper around it, and sends golden current along the traces to the parts it powers. A **pulsing cyan ring** marks the parts you can enter; a faint ring, those still locked. Point at a part to see its name, click it to enter. Replaying a breached part doesn't change your progress. When all 14 are breached: "The machine is yours."

**Zones.** Each always has its signature place: power (power supply, voltage regulator, clock) the power regulator; memory (BIOS, memory, storage) the memory bank; core (chipset, CPU, security chip) the LED matrix; inputs and outputs (graphics card, display output, USB controller, USB ports, network card) the capacitor bank.

**Stages.**
- **Two stages (Voltage regulator):** an Ethernet port on the right edge links to a second board, whose power pad the beam reaches through its back edge. Reaching the port costs your branch, refunded when you arrive. Branch points travel with you.
- **Three stages (Clock):** first board → the **huge CPU** in the centre (it gives back two branches and powers its board in three steps: a first ring, a second ring, then everything) → a **puzzle** of transistors **I**, **II**, joined in order (white ring = its turn, red = locked, gold = held). Solving it powers the **core**.
- **Four stages (BIOS and after):** a main board with two ports; right → CPU → transistor **I**; left → one place, transistors **II** and **III**, and the core. The puzzle spans the valley.
- **Security chip:** the dark main bus lies along the main board's back edge; it takes a stream once everything else is alive.

## Menu and saves

- **New game:** choose one of 3 journeys (overwriting a used one asks first). **Continue:** each slot shows how many parts are breached. **Options:** sound volume.
- **Autosave** happens the moment "Security breached" appears. Leaving a valley early doesn't save it.
- Saves (`save.cfg`):
  - macOS: `~/Library/Application Support/spirit-of-a-thunder/`
  - Windows: `%APPDATA%\spirit-of-a-thunder\`
  - Linux: `~/.local/share/spirit-of-a-thunder/`
- Saves from the Rust version (`save.txt`) and from *Spirit of a River* aren't read by this version.

## Open, run and export

1. Install **Godot 4.7** (standard build, not .NET): https://godotengine.org/download
2. *Import* → pick `project.godot` → *Run* (F5).
3. To export: *Editor → Manage Export Templates → Download*, then *Project → Export*. Presets for Windows, macOS and Linux are ready (`export_presets.cfg`), writing to `build/`.

From a terminal:

```sh
godot --headless --path . --export-release "Windows" build/windows/SpiritOfAThunder.exe
godot --headless --path . --export-release "macOS"   build/macos/SpiritOfAThunder.zip
godot --headless --path . --export-release "Linux"   build/linux/SpiritOfAThunder.x86_64
```

| Platform | How to run an export |
|---|---|
| Windows 10/11 (64-bit) | Double-click `SpiritOfAThunder.exe`. If SmartScreen warns: *More info → Run anyway* |
| macOS 10.13+ (Intel and Apple Silicon) | Unzip, then **right-click → Open** the first time (ad-hoc signed, not notarized). If macOS still refuses: `xattr -cr "Spirit of a Thunder.app"` |
| Linux x86_64 | `./SpiritOfAThunder.x86_64` (needs OpenGL 3.3 and X11 or XWayland) |

## Tests

```sh
godot --headless --path . res://tests/test.tscn
```

They check the machine's layout (no part overlaps another, every link and merge, pointing at each part), that every valley is generated with all places reachable and every ring fills in 2 s, and they **auto-play** the power supply, the clock, the BIOS and the security chip to the end (a small bot in `tests/autoplay.gd` finds stream paths). They also check that the 3D view lines up with the 2D grid, can show every stage of every level, and follows a whole game. About half a minute.

Screenshots (needs a display, or `xvfb-run`):

```sh
godot --path . res://tests/shot.tscn -- <level|menu|map> <seconds of auto-play, or parts breached for the map> out.png [stage]
```

## Changing the art

Every part is **built in code** in `scripts/lowpoly/parts.gd`, from a few boxes, cylinders, rings and crystals. For each piece you choose:
- `glow`: the colour it takes when powered (without one, only its edges light up, in the zone's neon);
- `when`: the progress (0 to 1) at which it lights, which is how a part wakes piece by piece.

The zones' neon colours are `Parts.ACCENT`. The motherboard's parts are built the same way, at the end of the file. The HUD icons, the Ethernet sign and the numerals are vectors in `scripts/icons.gd`.

## Sound

The music and sounds are synthesized (seed 7) and saved as WAVs in `assets/audio/`, so they load instantly. The music is one **synthwave** track: a 16-bar loop at 105 BPM in A minor (Am – F – C – G), split into layers of exactly the same length, so they stay in step.

| Layer | What it is | Behaviour |
|---|---|---|
| `pad` | Detuned supersaw chords, slow filter sweep, sidechain pump on every beat | Always on, grows slightly as places wake |
| `bass` | Eighth-note saw bass, octave jump every fourth note | Joins at the first awakening |
| `drums` | Kick on 1 and 3, gated snare on 2 and 4, eighth-note hats, a roll at the end of the loop | Joins at the second awakening |
| `arp` | Sixteenth-note pulse arpeggio through a dotted-eighth echo | Grows with each awakening |
| `static` | Resonant noise sweep with crackles | Fades as power returns |
| `hum` | Low electric hum and sparks | Follows the length of your streams |

Sound effects: square-wave bleeps as a stream grows (`drip0`–`3`), an echoing arpeggio on connecting (`connect`), a supersaw chord stab on awakening (`awaken`), a low buzz when blocked (`tock`), a falling laser on undo (`undo`), a filter whoosh along the beam (`splash`), small electric sparks once a place lives (`spark0`–`3`), and a thunderclap with a supersaw swell for the ending (`finale`). Replace any WAV with your own of the same name.

## Code layout

| File | Role |
|---|---|
| `scripts/main.gd` + `scenes/main.tscn` | App: menus over a living board, save slots, options, motherboard map, levels; the stage viewport and lighting |
| `scripts/valley.gd` | One valley: stages, travel along the beams, input, undo rules, puzzle sync, HUD, timer, ending, data-transfer effect |
| `scripts/world.gd` | Generation: 24×24 stages, power pad, places, CPU, transistors, core, layouts per level |
| `scripts/river.gd` | Branches and points, drawing rules, locking, puzzle holding/solving, undo |
| `scripts/life.gd` | Places filling and powering up, power spreading over the board |
| `scripts/effects.gd` | Particles: sparkles, falling sparks, ripples of light, the core's spark jets, smoke |
| `scripts/machine.gd` | The 14 parts: names, places on the motherboard, traces, links, zones |
| `scripts/lowpoly/stage3d.gd` | The 3D view of a stage: board, copper, golden traces, parts. Reads the game's state, never changes it |
| `scripts/lowpoly/machine_map.gd` | The motherboard map: parts, traces, spreading light, pointing, markers |
| `scripts/lowpoly/runs.gd` | Copper and current runs, shared by the boards and the map |
| `scripts/lowpoly/parts.gd`, `mesh_kit.gd` | The electronic parts, and the tool that builds their glass and edges |
| `scripts/lowpoly/marks.gd` | Light drawn over the board: beams, plasma, particles, rings, the background and the cursor |
| `scripts/icons.gd` | Vector icons, Ethernet sign, roman numerals |
| `scripts/gfx.gd` | Isometric projection, a few shapes, text |
| `scripts/audio.gd` | Autoload `Sfx`: music layers and sound effects |
| `scripts/save.gd` | Autoload `Saves`: 3 slots and volume |
| `scripts/ctl.gd`, `scripts/layer.gd`, `scripts/rng.gd` | Input state, delegated drawing layers, deterministic noise |
| `shaders/board.gdshader`, `copper.gdshader`, `current.gdshader` | The board's glass and grid, the etched copper lit by per-cell power, the golden traces |
| `shaders/glass.gdshader`, `edge.gdshader` | The parts' faces, and their edges, widened on screen so lines keep the same thickness and don't flicker |

**How a stage is drawn.** A fixed orthographic camera at 30° matches the 2D isometric projection exactly, so input, rings and signs work on the same grid. Nothing uses lights, shadows or textures: every shader is unlit, which keeps it cheap. The golden traces are rebuilt when a stream changes. The 3D picture is never taller than 1080 lines (`MAX_LINES` in `main.gd`), then scaled to the screen. Beams, rings, the HUD, the timer and the menus are drawn on top at screen resolution.

## Tuning knobs

| What | Where |
|---|---|
| Fill time / power radius per place | `World.fill_time`, `World.bloom_radius` |
| Power spreading speed | `Life.GROW_RATE` |
| Spacing between places | `World._try_generate` |
| Parts, places and links | `Machine.PARTS`, `Machine.BENDS` |
| Neon per zone | `Parts.ACCENT` |
| Line thickness | `width` in `shaders/edge.gdshader` |
| Projection | `Gfx.ISO_K`, `ISO_TOP`, `ISO_DEPTH` |

## Versions

- **v3.2 (now):** the map is a 3D motherboard and the 14 levels are its parts; Iraq is gone from the game. Saves carry over.
- **v3.1:** the whole game as a low-poly hologram: 14 cities, map, icons, menus. The pixel art and its renderer are gone. `F3` shows the frame rate.
- **v3.0:** moved to Godot 4.7 (GDScript), on the architecture of the *Spirit of a River* Godot port: one PNG per sprite, the board computed on the GPU, synthwave sounds saved as WAVs, export presets for Windows, macOS (universal) and Linux, headless tests with an auto-playing bot.
- **v2.5 and before:** the Rust/macroquad version: v2.5 level arrival beam and no loose components; v2.4 laser beams from the ports and no obstacles; v2.3 2 s rings, breathing red timer and ending, Ethernet ports, the huge CPU, transistors; v2.2 nothing pops out of the board, the timer, "Security breached"; v2.1 the motherboard look; v2.0 golden water, no wildlife, synthwave.
