<p align="center">
  <img src="source/docs/pictures/title.jpg" alt="360 Snowboarding title screen: four riders around the fire in a log cabin" width="100%">
</p>

<h3 align="center">Four riders. Nine courses. One warm hut at the top.</h3>

<p align="center">
  An original snowboarding game that looks and plays like something<br>
  you'd have found in a cartridge slot in 1999.
</p>

<p align="center">
  <a href="360-Snowboarding-windows.zip?raw=true"><img src="source/docs/pictures/download.png" alt="Download for Windows" width="420"></a><br>
  <sub>58 MB zip · nothing to install · keyboard or Xbox-style controller</sub><br>
  <sub>Or the same game in one web page: <a href="360_Snowboarding.html"><b>360_Snowboarding.html</b></a>, 43 MB</sub>
</p>

<p align="center">
  <img src="source/docs/pictures/clean-360.gif" alt="A rider leaves a big kicker, spins a 360 holding an Indy grab, and lands it clean for 1000 points" width="640"><br>
  <sub><b>360 INDY. CLEAN. +1000.</b></sub>
</p>

## Drop in

1. **[Download the zip](360-Snowboarding-windows.zip?raw=true)** and unzip it.
2. Double-click **`360 Snowboarding.exe`**.
3. Windows may warn you, because the file isn't signed. Choose **More info**, then **Run anyway**.

No Windows, or no wish to unzip anything? Open **[360_Snowboarding.html](360_Snowboarding.html)**, press GitHub's download button
(*Download raw file*) and double-click what you get. It runs in your browser, with no internet needed. The sound starts with your first key press.

First time on a board? Choose **RIDE**, then **TRAINING** on the notice board.

## The courses

| | |
|:---:|:---:|
| <img src="source/docs/pictures/emberwood.jpg" alt="Emberwood"><br>**EMBERWOOD**<br>Forest at dawn. Ride *through* the lightning-split pine. | <img src="source/docs/pictures/lanternfall.jpg" alt="Lanternfall"><br>**LANTERNFALL**<br>Village at dusk. The quick way down is over the roofs. |
| <img src="source/docs/pictures/glassthroat.jpg" alt="Glassthroat"><br>**GLASSTHROAT**<br>Icy gorge. Gentle hands, or you're in the wall. | <img src="source/docs/pictures/kilowatt.jpg" alt="Kilowatt"><br>**KILOWATT**<br>Night run. Big kickers, bright lights, dark gaps. |
| <img src="source/docs/pictures/whiteroom.jpg" alt="The White Room"><br>**THE WHITE ROOM**<br>Blizzard summit. Deep powder and not much view. | <img src="source/docs/pictures/blackvent.jpg" alt="Blackvent"><br>**BLACKVENT**<br>A volcano, resting. Under the lava arch, past the steam. |
| <img src="source/docs/pictures/deadlode.jpg" alt="Deadlode"><br>**DEADLODE**<br>Ghost mine at sunset. In at the top of the mill, out at the bottom. | <img src="source/docs/pictures/wreckwater.jpg" alt="Wreckwater"><br>**WRECKWATER**<br>Frozen coast, northern lights, and a ship in two halves. |
| <img src="source/docs/pictures/scrapyard.jpg" alt="Scrapyard"><br>**SCRAPYARD**<br>Trick park. A jump line, a half-pipe, dead snowcats. | |

Every race course hides a shortcut. Look for the orange arrow.

## The riders

<img src="source/docs/pictures/riders.jpg" alt="Jonas, Brick, Mika and Grant" width="100%">

| | Speed | Turn | Jump | Balance | |
|---|:---:|:---:|:---:|:---:|---|
| **JONAS** | ●●●○○ | ●●●○○ | ●●●○○ | ●●●○○ | Good at everything, bad at nothing |
| **BRICK** | ●●●●○ | ●●○○○ | ●●○○○ | ●●●●● | Fast in a straight line. Do not bump. |
| **MIKA** | ●●●○○ | ●●●●○ | ●●●●○ | ●●○○○ | Flashy. Falls over a lot. |
| **GRANT** | ●●●○○ | ●●●○○ | ●●●○○ | ●●●●○ | Steady. Annoyingly steady. |

Whoever you don't pick, you race. They ride by the same physics as you, make their own mistakes, and can be knocked over.

## The hut

There's no menu, just a cabin. Walk from corner to corner and pick what you need.

| | |
|:---:|:---:|
| <img src="source/docs/pictures/modes.jpg" alt="Seven posters on the notice board"><br>**Seven modes** on the notice board | <img src="source/docs/pictures/boards.jpg" alt="The board rack"><br>**Six boards** on the rack, none of them best at everything |

**Race** · **Time Attack** against three rivals and your own ghost · **Trick Attack** · **Gate Challenge** · **Training** · **Versus** · **Championship**, all eight races for one player or two

<p align="center">
  <img src="source/docs/pictures/versus.jpg" alt="Two players, split screen" width="640"><br>
  <sub>Versus: two players, one sofa, two rivals in the way.</sub>
</p>

## Controls

| | Keyboard | Controller |
|---|:---:|:---:|
| Carve | <kbd>A</kbd> <kbd>D</kbd> | Left stick |
| Dig the edge in | <kbd>Shift</kbd> + <kbd>A</kbd> <kbd>D</kbd> | <kbd>X</kbd> + stick |
| Tuck / brake | <kbd>W</kbd> / <kbd>S</kbd> | <kbd>RT</kbd> / <kbd>LT</kbd> |
| Jump | Hold <kbd>Space</kbd>, let go | Hold <kbd>A</kbd>, let go |
| Spin in the air | <kbd>Shift</kbd> + <kbd>A</kbd> <kbd>D</kbd> | <kbd>X</kbd> + stick |
| Level the board in the air | <kbd>W</kbd> <kbd>S</kbd> | Stick up, down |
| Grab | <kbd>J</kbd> <kbd>K</kbd> | <kbd>LB</kbd> <kbd>RB</kbd> |
| Restart / pause | <kbd>R</kbd> / <kbd>Esc</kbd> | View / Start |

Everything you ride with can be changed under **OPTIONS**.

> **Three things nobody tells you**
> - Match the board to the slope before you land. That's the difference between *CLEAN* and *CAUGHT AN EDGE*.
> - Let go of a spin early. The faster it is, the longer it takes to stop.
> - When the trick name turns **blue**, you're lined up. Land it.

The [full manual](source/docs/MANUAL.md) has every grab, board, rival and shortcut.

## Under the bonnet

Built in [Godot 4.6](https://godotengine.org). Every rider, tree, mountain and letter is made by code: no model files, no
downloaded textures. The picture is drawn at 420 lines with small, blurry textures, and the lettering at 360, in square pixels.
Set **PICTURE** to **240 LINES** in the options for the full 320x240 experience.

It all lives in [`source/`](source/), with notes on running, testing and building it.

## Credits

Music by **Kevin MacLeod**, **Joth**, **Fupi**, **cynicmusic** and **Kim Lightyear**. The board on snow is a real board on real snow, recorded by
**Nox_Sound**, one of twenty people on Freesound whose recordings are in the game.

"Enter the Party", "Club Diver", "In a Heartbeat", "Southern Gothic", "Got Funk" and "Aces High" by Kevin MacLeod
([incompetech.com](https://incompetech.com)), licensed under
[Creative Commons: By Attribution 4.0](https://creativecommons.org/licenses/by/4.0/), shortened to repeat.
["Aurora"](https://opengameart.org/content/aurora) by Kim Lightyear, licensed under
[Creative Commons: By Attribution 3.0](https://creativecommons.org/licenses/by/3.0/), shortened to repeat.
Everyone is listed in [CREDITS.md](source/art/CREDITS.md).
