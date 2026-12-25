# 360 Snowboarding: the manual

Everything about playing the game. The short version is on the [front page](../../README.md).

## Play

Double-click `360 Snowboarding.exe`. There is nothing to install.
Windows may show a SmartScreen notice because the file is not signed: choose *More info*, then *Run anyway*.

| Action | Keyboard | Xbox-style controller |
| --- | --- | --- |
| Carve | A / D or arrows | Left stick |
| Dig the edge in | Shift + direction | Stick fully over, or X |
| Tuck | W | RT |
| Crouch, release to jump | Space | A |
| Pitch in the air | W nose down, S nose up | Left stick up / down |
| Spin in the air | Shift + A / D | X + left stick |
| Wind up for a faster spin | Space + Shift + A / D, release Space | A + X + left stick, release A |
| Grab, back hand | K or E | RB |
| Grab, front hand | J or Q | LB |
| Get up sooner after a fall | Tap Space | Tap A |
| Brake | S | LT |
| Restart / pause | R / Esc | View / Start |
| Picture: 420 lines, 520 lines, HD or 240 lines | F2 | |
| Back to the hut | M while paused | Y while paused |
| Skip a lesson (Training) | N | Y |
| Fullscreen | F11 | |
| Telemetry for tuning | F1 | Right-stick click |
| Quit | Alt+F4, or QUIT on the title | |

Everything except Esc, Start and the F keys can be changed under OPTIONS, for each player and for controllers. Menus
always answer to the arrow keys, Space, Enter and Esc, and to the d-pad, A and B.

### Options and records

The title has RIDE, RECORDS, OPTIONS and QUIT. Options are also in the pause menu.

| Option | What it does |
| --- | --- |
| Music, sound | Volume from 0 to 10 |
| Picture | 240 lines (320x240), 420 lines (the default), 520 lines, or HD, which draws at the window's own height up to 1080 |
| Fullscreen, rumble | On or off |
| Keys, controller | Pick a row and press the new key. If another row had it, the two swap. |

Records keeps the best race time, time attack, gate challenge and trick score on each course, your most points in a
championship and how many you have won.
Everything is saved in `%APPDATA%\Godot\app_userdata\360 Snowboarding`.
The browser version (`360_Snowboarding.html`) keeps its own saves, inside the browser: clearing the browser's data
erases them, and they are not shared with the Windows version.
The game was called Coldline before version 1.0.1. Saves from then are copied over the first time it starts.

### Setting up a run

The menu is the riders' hut at the top of the mountain. Each choice has its own corner and the camera walks between them.

| Corner | What you choose |
| --- | --- |
| Notice board | Mode |
| Window | Course: the real slope is outside the glass |
| Fireside | Rider |
| Board rack | Board |
| Door | Nothing: go through it to ride |

| Action | Keyboard | Controller | Mouse |
| --- | --- | --- | --- |
| Flick through choices | A / D or arrows | Stick or d-pad | Click an arrow |
| Choose, and walk on | Space or Enter | A | Click anywhere else |
| Go back | Esc or Backspace | B | Right click |
| Skip straight to the door | Tab | Start | |
| Quit | F10 | | |

In Versus, player 2 chooses a rider and board after player 1. For a Championship you choose Single or Versus instead of a
course.

| Mode | What it is |
| --- | --- |
| Race | You against the other three riders. |
| Time Attack | Four riders against the clock, and nobody waits for anybody. Your best run comes back as a ghost, and is saved. |
| Trick Attack | 90 seconds, four riders, highest score wins. Reach the bottom and you go back to the top. |
| Gate Challenge | Pass between the poles. Each miss costs two seconds, for the rivals too. |
| Training | Nine lessons on the practice slope. |
| Versus | Two players, split screen, with two rivals. |
| Championship | All eight races in a row, for one player or two. |

In Versus, player 1 has WASD, Space, Shift, Q and E. Player 2 has the arrows, N to jump, B to dig in, and comma and
period to grab. With one controller, it goes to player 2. With two, each player has one.

| Rider | Speed | Turn | Jump | Balance |
| --- | --- | --- | --- | --- |
| Jonas | 3 | 3 | 3 | 3 |
| Brick | 4 | 2 | 2 | 5 |
| Mika | 3 | 4 | 4 | 2 |
| Grant | 3 | 3 | 3 | 4 |

| Board | Suits |
| --- | --- |
| Nomad | Anything. No strengths, no weaknesses. |
| Arrow | Straight, fast courses. Poor at spinning. |
| Hopper | Jumps and tricks. Slower. |
| Drifter | Deep snow. Slides on ice. |
| Razor | Ice. Bogs down in deep snow. |
| Anvil | Rough races. Hard to knock down, slow to turn. |

### Racing

Four riders start level. Your place is at the top right, rivals show as coloured dots on the map, and the split flags
give your gap to the leader. The standings fill in as riders cross the line.

| Rival | Rides like this |
| --- | --- |
| Brick | Heavy and direct. Quick in a straight line, slow to turn, hard to push. |
| Mika | Light and flashy. Swings wide, tricks off jumps, likes the shortcut, makes the most mistakes. |
| Grant | Steady. Few mistakes and hard to knock over. |

Rivals use the same board physics as you and are never given extra speed. They ease off when you are well behind and
push harder when you are ahead. You can lean on them: a firm hit from the side puts them down, and the same goes for you.
Riders who are down cannot be hit.

In Trick Attack your place goes by points. In Gate Challenge it goes by time with the misses added.

### The championship

Emberwood, Lanternfall, Glassthroat, Kilowatt, The White Room, Blackvent, Deadlode and Wreckwater, one after another,
with the same riders throughout.
Single is you against three rivals. Versus is two players in split screen against two rivals.

| Place | 1st | 2nd | 3rd | 4th |
| --- | --- | --- | --- | --- |
| Points | 10 | 6 | 3 | 1 |

The standings come up after every race. Whoever has the most points at the end is the champion. A tie goes to the rider
with more races won, then to the lower total time. Press on before everyone is down and the rest are placed as they
stand. There are no restarts, and leaving for the hut or closing the game gives the championship up.

### Courses

| Course | Terrain | Landmark | Shortcut |
| --- | --- | --- | --- |
| Emberwood | Forest at dawn: rollers, frozen creek, powder, iced chute | A split pine you ride through | Right, after the first split flags |
| Lanternfall | Village at dusk: lanes, steps, ramps | Clock tower | Left, over the rooftops |
| Glassthroat | Icy gorge: a frozen river between rock walls | Frozen waterfall arch | Right, up on the ledge |
| Kilowatt | Night run: rollers and kickers under floodlights | Derelict cable-car station | Left, under the lift line |
| The White Room | Blizzard summit: deep powder, ridges, drops | Half-buried observatory | Left, off the cornice |
| Blackvent | Volcano under an ash cloud: a ridge, a weave between lava tongues, warm ground, an empty lava channel | Broken lava arch | Left, along the top of a lava ridge |
| Deadlode | Ghost mine at sunset: quarry benches, the mill, one narrow street, a railway yard | The ore mill: in at the top, out at the bottom | Right, on the ore-cart trestle and over its gap |
| Wreckwater | Frozen coast at night: wind-polished headlands, a fishing village, sea ice | The Halvard, a cargo ship broken in two | Left, up the drift onto her deck and off the broken end |
| Scrapyard | Trick park: jump line and half-pipe | Snowcat graveyard | none |
| Proving Ground | Practice slope | | |

Each shortcut saves about a second and a half if you ride it cleanly.

Where the snow changes on the three newest courses:

| Course | Ice | Powder |
| --- | --- | --- |
| Blackvent | Where steam has melted the snow and it froze again | Hollows between the lava ridges |
| Deadlode | The quarry, on the side the sun never reaches | Between the houses, off the street |
| Wreckwater | The headlands; keep right for a strip of good snow. A last patch before the finish | Beside the ship, and at the edges by the harbour |

| | | |
|:---:|:---:|:---:|
| <img src="pictures/blackvent.jpg" alt="Blackvent"><br>**BLACKVENT** | <img src="pictures/deadlode.jpg" alt="Deadlode"><br>**DEADLODE** | <img src="pictures/wreckwater.jpg" alt="Wreckwater"><br>**WRECKWATER** |

Anyone wedged for a couple of seconds, or getting nowhere for six, is put back on the piste.

### Tricks

| Grab | Hand | Stick as you press | Points |
| --- | --- | --- | --- |
| Indy | back | centred | 100 |
| Tail | back | back (S) | 180 |
| Crail | back | forward (W) | 260 |
| Melon | front | centred | 110 |
| Nose | front | forward (W) | 180 |
| Method | front | back (S) | 280 |

Spins count in half turns, 180 to 1080. Points are only paid on landing: x1.25 clean, x0.5 sketchy, nothing for a fall.
Spin and grab together pay x1.3, starting backwards x1.2, and repeating a trick pays less each time.
Let go of a spin a little early: the faster it is, the longer it takes to stop. You cannot correct your pitch while
holding a grab, and touching down with a hand on the board, or still spinning, counts against the landing.
The trick name turns blue in the air when the board is square enough to land.

Damage makes landings less forgiving. Fill the meter and you are knocked out for a few seconds.
