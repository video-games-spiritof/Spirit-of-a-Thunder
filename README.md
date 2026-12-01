# Spirit of a Thunder (Godot)

A relaxing, contemplative game inspired by Terra Nil. You are the spirit of a thunder, a spark of golden current on a dead motherboard. You drag your light along new traces to sleeping chips, wait while they power up, and grow new branches until the whole board hums again, city by city, across Iraq.

It started as a fork of *Spirit of a River*: every map is **part of a computer**. The valleys are circuit boards, the streams are **golden traces**, the places are chips and sockets, and the soundtrack is **synthwave**.

This is the **Godot 4.7 port** (GDScript, Compatibility renderer) of the Rust/macroquad version (v2.5), built on the architecture of the [Spirit of a River Godot port](https://github.com/video-games-spiritof/Spirit-of-a-River). It plays the same as the Rust version. It's built for modest hardware: Intel Macs, old laptops and integrated GPUs.

## The look

| *Spirit of a River* | *Spirit of a Thunder* |
|---|---|
| Dry earth | Dark, unpowered circuit board: etched copper, vias, silkscreen footprints |
| Life spreading | Powered board: copper lights up in neon, SMD LEDs blink. Nothing grows out of it |
| Stream | Golden trace, cell to cell, with 45° bends and pads where it ends or splits; light pulses along it |
| Spring | Gold power pad ringed with screws |
| Boulders, plants, dry litter | Nothing: the boards are clear, with no obstacles and no loose components |
| Pond / stone basin / reed marsh / meadow | CPU socket / power regulator / memory bank / LED matrix |
| Grove / old tree | Capacitor bank / Tesla coil (plasma arcs once powered) |
| Water temple | A huge CPU chip (6×6 cells): gold pads along its edges, traces in to the heat spreader, an engraved bolt that glows as it charges. No fountains |
| Shrine / puzzle steles | Core chip / transistors |
| Waterfall / three-waves sign / plunge pool | Ethernet port at the board's edge (once linked it fires a laser beam straight out) / Ethernet symbol whose eight pins light up / the beam from the stage before, coming in level through the back edge onto the power pad |
| Fade between stages | A fast data transfer: the screen darkens and streaks of light race past |
| Island's earth layers | The board's edge: solder mask, copper and core layers, status LEDs |
| Sky | Synthwave night with a neon grid scrolling toward the horizon |
| Animals | None |

Travel always runs across the boards, forward or back, never up or down.

Each region is its own board colour, with its own neon: **marshes** teal board and green light, **plains** navy board and cyan light, **desert** purple board and magenta light, **mountains** charcoal board and violet light.

## Play

While you play, the only text is a **timer** centred at the top (`MM:SS.t`). It starts with the level, skips pauses, keeps running through travel between stages, and stops the moment every place is alive. It's red and breathes slowly (about 4 s a breath), like the ending line, **"Security breached"** (Mosul: "The Tigris flows again.").

| Action | Control |
|---|---|
| Lead a stream | Left-drag from the light (the power pad, a trace, or a powered place). A soft glowing white line along the traces shows where a new branch can start |
| Undo the current stream (or the last held puzzle transistor) | ↶ button (top-left), or `Z` / `Backspace` |
| Travel between stages | Rest the cursor on an Ethernet sign |
| Pause | `Space` |
| Fullscreen | `F` or `F11` (starts fullscreen) |
| Leave a valley | ⌂ button (top-right), or `Esc` |
| Leave the map | Menu button, or `Esc` |
| After the ending | Click to return to the country map |

**Rules**
- You start with **one branch** (the lightning bolt, top-left). Drag a stream into a place and it locks to it; the ring fills on its own in **2 s**.
- Once a place is alive, the board powers up around it (lit copper, blinking LEDs; nothing pops out of it) and you gain **one new branch**.
- There are no obstacles: only the places themselves, the power pad, and the rule that streams can't run alongside each other. A puff of smoke and a low buzz tell you when a stream can't go somewhere.
- **Undo** only affects the stream you're drawing, or the last transistor held in an unsolved puzzle.
- When every place on a stage is alive, a faint current lights the rest of its board.

## Journey

You revitalize **Iraq, 14 cities**, from Nasiriyah to Mosul:
1. four levels in a line: **Nasiriyah → Samawah → Diwaniyah → Najaf** (1, 2, 3, then 4 stages);
2. three branches, **Karbala**, **Hillah** and **Kut**, all needed to open **Baghdad**;
3. **Samarra → Kirkuk** and **Baqubah → Sulaymaniyah**, both needed to open **Erbil**;
4. **Erbil → Mosul**, where the journey ends by **joining the Tigris** (the main bus).

The map is a circuit layout: Iraq is a board outlined in cyan, with etched copper. Every revitalized city powers up the circuitry around it, and the Tigris, the Euphrates and the Shatt al-Arab turn from dull copper into gold traces through powered land. Points: **silver pad** = not yet available, **glowing cyan** = available, **green LED** = revitalized. Hover over a point to see its name; click a cyan one to go there. Replaying a revitalized city doesn't change your progress. When all 14 are alive: "The land breathes again."

**Regions.** Marshes (Nasiriyah: the memory bank), river plains (the LED matrix), western desert (Samawah, Najaf, Karbala: the power regulator) and northern mountains (Kirkuk, Sulaymaniyah, Erbil, Mosul: the capacitor bank).

**Stages.**
- **Two stages (Samawah):** an Ethernet port on the right edge links to a second board, whose power pad the beam reaches through its back edge. Reaching the port costs your branch, refunded when you arrive. Branch points travel with you.
- **Three stages (Diwaniyah):** first board → the **huge CPU** in the centre (it gives back two branches and powers its board in three steps: a first ring, a second ring, then everything) → a **puzzle** of transistors **I**, **II**, joined in order (white ring = its turn, red = locked, gold = held). Solving it powers the **core**.
- **Four stages (Najaf and after):** a main board with two ports; right → CPU → transistor **I**; left → one place, transistors **II** and **III**, and the core. The puzzle spans the valley.
- **Mosul:** the dark main bus lies along the main board's back edge; it takes a stream once everything else is alive.

## Menu and saves

- **New game:** choose one of 3 journeys (overwriting a used one asks first). **Continue:** each slot shows how many cities are revitalized. **Options:** sound volume.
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

They check the city graph and merges, that every valley is generated with all places reachable and every ring fills in 2 s, and they **auto-play** Nasiriyah, Diwaniyah, Najaf and Mosul to the end (a small bot in `tests/autoplay.gd` finds stream paths). About half a minute.

Screenshots (needs a display, or `xvfb-run`):

```sh
godot --path . res://tests/shot.tscn -- <city|menu|map> <seconds of auto-play> out.png [stage]
```

## Replacing art

Every sprite is **one PNG per sprite** in `assets/sprites/`, loaded by name. To repaint one, open it in your editor (Aseprite, Pixelorama…), paint over it keeping transparent pixels transparent, and save it with the same name; Godot re-imports it on its own. Sprites stand on their **bottom-centre**, so a taller one simply grows upward. A missing PNG shows nothing (with a warning) rather than crashing.

| Sprite | Used for |
|---|---|
| `Core`, `CoreGlow` | The core (shrine), and its glow as it powers up |
| `Transistor` | Puzzle points |
| `Capacitor`, `Inductor`, `DeadCap` | The capacitor bank (grove), dead then live |
| `Coil`, `Plasma` | The Tesla coil (old tree) and its arcs |
| `LedBar`, `BentPins`, `Pins`, `TallPins` | The LED matrix, the memory bank and the main bus |
| `Screw`, `LitScrew` | Rings around the power pad, the CPU socket and the power regulator |
| `EthPort`, `EthPortLit` | Ethernet ports (waterfalls) |
| `Undo`, `Home`, `Bolt`, `Led` | HUD icons (and map markers) |

Drawn in code rather than as PNGs: the board (`shaders/ground.gdshader`), the board's edge, the huge CPU (`Render.draw_cpu`), the laser beams, rings, numerals and the Ethernet sign.

The palette is DawnBringer 32 plus neon and metal tones (`Gfx.PAL` in `scripts/gfx.gd`).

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
| `scripts/main.gd` + `scenes/main.tscn` | App: menus over a living board, save slots, options, country map, valleys; the stage viewport and lighting |
| `scripts/valley.gd` | One valley: stages, travel along the beams, input, undo rules, puzzle sync, HUD, timer, ending, synthwave backdrop |
| `scripts/world.gd` | Generation: 24×24 stages, power pad, places, CPU, transistors, core, layouts per city |
| `scripts/river.gd` | Branches and points, drawing rules, locking, puzzle holding/solving, undo |
| `scripts/life.gd` | Places filling and powering up, power spreading over the board |
| `scripts/effects.gd` | Particles: sparkles, falling sparks, ripples of light, the core's spark jets, smoke |
| `scripts/country.gd` | Cities, links, regions, border and rivers |
| `scripts/country_map.gd` | The circuit-layout map and its markers |
| `scripts/render.gd` | Board edge, board shader parameters, y-sorted sprites, the CPU, rings, numerals, Ethernet sign, laser beams |
| `scripts/gfx.gd` | Sprite loading and drawing, isometric projection, palette, shapes, text |
| `scripts/audio.gd` | Autoload `Sfx`: music layers and sound effects |
| `scripts/save.gd` | Autoload `Saves`: 3 slots and volume |
| `scripts/ctl.gd`, `scripts/layer.gd`, `scripts/rng.gd` | Input state, delegated drawing layers, deterministic noise |
| `shaders/ground.gdshader` | The board, computed on the GPU from per-cell data: etched copper, powered neon, chip sockets, golden traces (from each cell's link bits), port slots, ground planes, the main bus |
| `shaders/post.gdshader` | Lighting: glow, grading, neon tint, vignette |

**How a stage is drawn.** Each stage is drawn small (384×266 px) into a `SubViewport`, in three layers: the board's edge, its top (the shader), then sprites sorted by depth. A `TextureRect` scales it to the screen with nearest filtering and the lighting shader. The laser beams, the HUD, the timer and the menus are drawn on top at screen resolution, so the beams can reach past the board.

## Tuning knobs

| What | Where |
|---|---|
| Fill time / power radius per place | `World.fill_time`, `World.bloom_radius` |
| Power spreading speed | `Life.GROW_RATE` |
| Spacing between places | `World._try_generate` |
| Cities and links | `Country.CITIES` |
| Board colours per region | `Render.board` |
| Projection | `Gfx.ISO_K`, `ISO_TOP`, `ISO_DEPTH` |

## Versions

- **v3.0 (now):** moved to Godot 4.7 (GDScript), on the architecture of the *Spirit of a River* Godot port: one PNG per sprite, the board computed on the GPU, synthwave sounds saved as WAVs, export presets for Windows, macOS (universal) and Linux, headless tests with an auto-playing bot.
- **v2.5 and before:** the Rust/macroquad version: v2.5 level arrival beam and no loose components; v2.4 laser beams from the ports and no obstacles; v2.3 2 s rings, breathing red timer and ending, Ethernet ports, the huge CPU, transistors; v2.2 nothing pops out of the board, the timer, "Security breached"; v2.1 the motherboard look; v2.0 golden water, no wildlife, synthwave.
