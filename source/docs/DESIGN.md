# 360 SNOWBOARDING: design plan

A weighty, skill-based 3D snowboarding game for Windows with the look and pace
of a late-90s 64-bit console title. The name, riders, boards, courses
and art are original and generated from code in this repository. The music and sounds are by people, under open licences.

Alternative titles: **Whitewake**, **Edgefall**, **Blue Hour**, **Rime Runners**.

## Technology

| Choice | Reason |
| --- | --- |
| Godot 4.6, GDScript | One self-contained `.exe`, controller support, fast iteration. |
| Compatibility renderer (OpenGL 3) | Runs on integrated laptop graphics; the art style needs nothing more. |
| Custom board physics, not a rigid body | Carving, slip and landings need exact, tunable control. It is also cheap enough for a full field of AI riders. |
| Height-field mountain + analytic ramps | Nothing to fall through or snag on; the ramp lip is exact at any speed. |
| Physics at 120 Hz, interpolated drawing | Same feel at any frame rate. |
| Lighting computed per vertex in gamma space | Reproduces the period look, and is very cheap. |

## The feel, in rules

1. **Gravity is the engine.** Steeper is faster. Nothing else adds speed except a low stance (less drag).
2. **Two kinds of turn.** Up to about 3/4 stick the board *carves*: wide, clean, almost free.
   Beyond that the edge *digs*: the nose swings faster than the board can follow, so it slips, sprays and scrubs speed.
   This is not scripted. It falls out of a lateral grip limit.
3. **Snow changes the limit.** Packed grips. Ice has little grip, so only gentle turns hold. Powder grips softly but drags.
4. **Low stance trades steering for speed.** Tuck, or hold the jump button to charge.
5. **Flight is a commitment.** Match the board to the slope before touching down:
   clean keeps speed, sketchy wobbles, bad crashes. Severity is the worst of
   tilt error, heading error and impact, so a steep landing forgives and a flat one punishes.

## Content plan

**Riders** (original): four, with stats for speed, turning, jump and balance.
- *Jonas Varga*: all-rounder. Blue, black and red, with a diagonal slash. The default pick.
- *Tobias "Brick" Brickley*: heavy, fast, slow to turn. Dark green, black and orange, with a saw-tooth yoke.
- *Mika Sorrel*: light, turns and jumps well, loses speed. Orange and black harlequin, piped in blue.
- *Grant Halloran*: high balance, hard to knock over. Red with black and blue hoops.

**Boards**: six, along three trade-offs: edge grip vs glide, length vs spin, stiffness vs forgiveness.

| Course | Time and weather | Terrain idea | Landmark | Shortcut |
| --- | --- | --- | --- | --- |
| Emberwood | Forest, dawn | Rollers, frozen creek, powder copses, iced chute | A giant split pine, still smouldering, you ride through | Glade behind a knoll, inside the long bend |
| Lanternfall | Village, dusk | Lanes, roofs, steps | Clock tower square hung with lanterns | Across the rooftops |
| Glassthroat | Icy gorge | Ice, walls, narrow lines | Frozen waterfall arch | Ledge above the ice river |
| Kilowatt | Night, floodlit | Kickers, rollers | Derelict cable-car station, lit up | Under the pylon line |
| The White Room | Blizzard summit | Ridges, deep powder, drop-offs | Half-buried observatory dome | Cornice drop |
| Blackvent | Volcano, late afternoon under an ash cloud | Crater ridge, weave between lava tongues, thermal field, lava channel | A broken lava arch, still hot deep in its cracks | Along the top of a lava ridge |
| Deadlode | Ghost mine, sunset | Quarry benches, a mill to ride through, a street, a railway yard | The ore mill, stepping down the hill | The ore-cart trestle, with a gap to jump |
| Wreckwater | Frozen coast, polar night with an aurora | Icy headlands, village, wreck, sea ice | A cargo ship in two halves, the piste between them | Up a drift onto the deck, off the torn end |
| Scrapyard (park) | Clear noon | Half-pipe, jumps | Snowcat graveyard | none |

**Modes**: Race, Time Attack (ghost), Trick Attack and Gate Challenge, all against the AI; Training; 2-player split-screen;
Championship (every race in turn, for one or two).

## Architecture

```
src/
  core/      main scene, settings, input bindings
  course/    height field, terrain meshes, ramps, trees and props
    courses/ one script per course: path, slopes, snow, features, palette
    scenery/ how each thing is made: what every piste has (trackside, people) and what one map has (village, gorge, school, volcano, mine, coast...)
  rider/     physics (no nodes, so tests and AI use the same code), tuning, model, roster, rival AI
  race/      grid, contact between riders, order, finishing (no nodes either)
  camera/    chase camera
  fx/        snow spray, carved trail, falling snow, shadow, sky
  audio/     loads and mixes the recordings, music player
  modes/     the rules of each mode: ghost, trick clock, gates, lessons, championship
  hut/       the menu's room: building, painted textures, the riders and boards in it
  ui/        two original typefaces, HUD, menu flow and lettering, pause/options/records sheet
  shaders/
art/         music, recorded sounds and their credits, course pictures
tests/       headless physics checks
tools/       build and capture scripts
```

- `RiderPhysics` takes a `RiderControls` (stick, buttons) and a `TerrainField`. The player,
  the AI, a ghost and a test all drive a rider the same way.
- A course is data: a centreline, a slope profile, a width profile, snow zones, features and a palette.
- Slope objects are built with `SlopeKit` (bars, tubes, plates, snow blankets, all from one sheet of materials) and stood on the hill by
  `Prop`, which adds the shading, shadow and snow. A `Prop` has parts drawn always, only near by, or only from afar. Parts of one
  material in one area are merged into one mesh.
- What is solid is decided by `CourseView` and the scenery functions; the looks use dice of their own, so changing how a thing
  looks never moves anything. `tests/placement.gd` compares the ground and every obstacle with what is written down in
  `tests/placement.json` (version 2.5 for the first courses). On the newer ones it also checks that nothing solid stands within 3 m of the riding.
- A shortcut that takes a line of its own, rather than an offset from the piste, is a `Cutoff`: one curve laid across the inside
  of the bend once the bend is known. `Rockwork` makes faceted rock for whoever needs it.
- A sky can have more than cloud: `afterglow` (a strip of low light), `aurora`, and `sea` with `coast` (pack ice to the horizon and
  headlands instead of mountains) are keys of a course's `look`, and off unless it sets them.
- Textures with lettering on them (`Textures.LETTERED`) are painted on the main thread, never by the loading threads.
- The ground is worked out in strips on several threads (`TerrainField._strip`), so `surface`, `snow` and `flank` must only read. Terms that matter on one stretch of a course are skipped everywhere else.
- `Main` renders the 3D world into a sub-viewport, which gives both picture modes and split-screen from one path.
- A `Seat` is one player's view: viewport, camera, HUD, sound and score. Seats share one 3D world.
- A `GameMode` holds the rules that differ between modes: what puts one rider ahead of another (`Race.rank`), what the
  standings say, and what it tells the rivals to go for. `Tour` keeps a championship's points between its races. `Session` remembers what was picked, `Records` keeps best times and ghosts.
- A board is a set of multipliers on the rider's tuning (`boards.gd`). `tests/boards.gd` checks none is best everywhere.

- `Settings`, `Bindings` and `Records` each own their part of the files in `user://`. `Sheet` is the one list widget behind
  pause, options, controls and records; the hut and the hill both use it.

## Music and sound

Everything heard is made or recorded by people; `art/CREDITS.md` says by whom, and OPTIONS > CREDITS shows it. No tones or
beeps: menus are paper and knuckles on wood, the start is a gate and a crowd, the riding is a real board on real snow.

`tools/cut_music.py` shortens each piece to a loop. It searches for the two places, a whole number of bars apart, where the
music around them is most alike. What comes before the first plays once. `tools/cut_sounds.py` cuts and layers the effects.

| Course | Tempo | Character |
| --- | --- | --- |
| The hut | 87 | Slow groove |
| Emberwood | 130 | Heavy electronic drums and bass |
| Lanternfall | 120 | Light organ funk |
| Glassthroat | 143 | Drum and bass, icy bells |
| Kilowatt | 140 | Dark club beat |
| The White Room | fast | Drum and bass, wide swells |
| Blackvent | 130 | Hard industrial electronics, dark and driving |
| Deadlode | 126 | Banjos, twelve-string guitar and percussion, dark |
| Wreckwater | 160 | Cold, spacious electronics at a fast pace |
| Scrapyard, Proving Ground | 98 | Hip-hop funk, piano and horns |

## Browser version

`360_Snowboarding.html` is the same project, exported for the web without threads and packed into one page by
`tools/build_web.sh`. It runs from disk. What it needs of its own is kept apart from the game:

- `src/core/web.gd` does what a browser does differently: rumble, the letters on the keys, full screen, and the music while
  a slope is built. In every other version it does nothing new.
- `tools/web/loader.js` hands the engine its files from inside the page. `tools/web/audio.js` takes the place of Godot's sound worklet.
- Without threads nothing else can happen while a slope is built, so 15 seconds of sound are mixed first and play meanwhile.
- `audio/general/default_playback_type.web` is 0 (stream). The web default leaves out the limiter, and the points that music repeats from.
- `cloudflare/` is the same game for a web host that limits the size of a file: a page, and the game in pieces of up to 20 MB
  that it downloads. It only works from a web address, not from disk.
- Options for the command line go after a `#`: `360_Snowboarding.html#-- course=kilowatt`

## Visual rules

A 64-bit or early 128-bit console game shown at 420 lines. The picture is sharp; what is in it is not.

- Palette is overcast and muted: bright snow, near-black forest, brown stone, grey cloud. Colour belongs to riders and signs.
- Every surface has a painted texture, 64 pixels a side by default. Up to 128 for trees, house fronts, bark, rock and
  landmarks, and for the shared sheet of materials ("kit": sixteen tiles of 32). Pictures taken in code (tree stands, the crowd),
  signs, the mountains and the sky are larger, because each covers many things or half the view.
  Textures carry photo-like grain and painted-in shading.
- Snow is streaked along the direction of travel, which is most of the sense of speed.
- Textures use three-point filtering (`tex3`), so enlarged texels look soft and slightly diamond-shaped.
- Things on the slope are built the way the real ones are: what holds them up, how the parts join, where snow settles, where
  they rust or rot. Realism comes from that, never from effects.
- Nothing hovers and nothing looks set down on top. Every object follows the snow under its whole footprint, darkens towards
  the ground, casts a soft contact shadow and has snow heaped round its foot and lying on what faces up.
- Firelight on snow is amber near the source and fades into the snow's own colour. It must never turn pink.
- Trees come at three distances: real trunk and boughs near by, crossed cards that are pictures of those same trees, then
  whole stands on one card. They dissolve into each other. Stone banks and log fences edge the piste. All are solid.
- At speed the racing line, ramp lips, edge poles, arrows and riders must stand out. Scenery stays duller than they are.
- Budget for any one player's view: 130,000 triangles and 400 draw calls. `tools/slope_shots.gd -- <course> cost` measures it.
- Riders are men with natural proportions, a painted face and about 1,200 triangles. Limbs and jacket are skinned over two
  bones each. Outfits are loud colour blocks in red, blue, black, orange and dark green, each in its own 90s cut, with a race number.
- The shadow is the rider's own mesh, flattened onto the snow in one flat tone.
- Light is per vertex. No antialiasing, no post effects.
- The HUD and menus are laid out at 240 lines, drawn at 360 and enlarged in square pixels: smoked-grey leaning strips, yellow numbers, and
  letters built of bars like the figures on a microwave clock, with a slight lean (`SegFont`). Signs in the world have a chunkier face (`BitFont`).

## Stages

| # | Stage | Status |
| --- | --- | --- |
| 1 | Plan and structure | done |
| 2 | One rider, one test slope, physics tuned | done |
| 3 | Tricks, landings, crashes | done |
| 4 | One finished course, final visuals, HUD | done |
| 5 | AI racers, race flow | done |
| 6 | Remaining courses, riders, boards, modes | done |
| 7 | Menus, music, records, final Windows build | done, awaiting play-test notes |
