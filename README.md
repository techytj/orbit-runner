<p align="center"><img src="art/ui/logo.png" width="760" alt="Orbit Runner"></p>

A 2.5D space platformer about a small star-born runner who puts five broken worlds back together. Some of it is careful jumping, some of it is pure speed, and some of it is swinging round planets and letting go at the right moment. It's free, works offline and collects nothing.

![Start screen](docs/title.jpg)

## Download

Get it for Windows, Fedora, Debian/Ubuntu or Arch from the [Releases page](https://github.com/techytj/orbit-runner/releases/latest). The install steps are there too.

To update later, open Settings and press "Check for updates". The game downloads the new version, checks it and installs it; Linux asks for your password first. It only looks when you press the button. The portable zip opens the download page instead.

You need about 1 GB of space and a graphics card with Vulkan; [what PC you need](#what-pc-you-need) has the details. A controller is best, but the keyboard works for everything.

## What's in it

Five worlds, forty levels. Each world has seven levels, the last one a boss, and a secret level that opens when you find every star.

| | |
|---|---|
| ![First Light](docs/first-light.jpg) **The Shattered Halo**: a broken moon and its falling ring | ![The Drowned Choir](docs/drowned-choir.jpg) **The Sunken Comet**: ice above, a sea below |
| ![Brass Dawn](docs/brass-dawn.jpg) **The Clockwork Sun**: wheels, light and machinery | ![The Sleeping Giant](docs/sleeping-giant.jpg) **The Dreaming Grove**: a forest that only wakes at night |
| ![The Devourer](docs/devourer.jpg) **The Event Horizon**: the edge of everything, and what lives there | ![An ending](docs/ending.jpg) Every world has its own ending |

No two levels work the same way. One is climbed on ropes, one is a tower you flood and drain yourself, one is played on the back of a swimming ray, and in one an echo of you follows a second behind. You can't just run through them.

Every boss has to be beaten its own way, and working out how is half the fight. Lose to one twice and the game gives you a hint. In every level a Moonling is shut in a crystal: break it out, and it moves to that world's square.

There are five stars to find in each level, times to beat, power-ups, a creature you can ride, and two-player co-op. You start with three lives, and every 100 small stars earns another. Lose them all and the level starts over. A bar at the top shows how far the next checkpoint is, and if you're stuck for a while, a trail of light shows you which way to go. New to it? The tutorial teaches every move.

## Controls

| | Controller | Keyboard |
|---|---|---|
| Run | Left stick / d-pad | Arrows or A D |
| Jump, hold in the air to glide | A | Space |
| Strike: spin, home in on drones, throw fire with solar power, hold time back with the Time Core | X | J |
| Three strikes in a row: the last one reaches much further | X, X, X | J, J, J |
| Carry a shell (hold), throw it (let go) | X | J |
| Run faster (hold); hold when still to charge a dash | B or RB | K or Shift |
| Orbit (hold near a planet or anchor, let go to sling away) | RT or Y | L or E |
| Comet Fist: hold until it lights up, let go to throw it | X | J |
| Little Moon: hold to curl up small and fit through low gaps | RT or Y | L or E |
| Full Moon: slam while holding orbit, to break cracked stone | RT + Down | L + ↓ |
| Starlight steps: run at stone with stars in it and it holds you, even upside down | Left stick | Arrows or A D |
| Roll, slam, enter a door | Down | Down or S |
| Riding: second leap in the air | A | Space |
| Riding: charge | X | J |
| Riding: hop off | Down + A | Down + Space |
| Back to checkpoint | View | R |
| Pause | Menu | Esc |
| Full screen or window (also in Settings) | | F11 |

In menus, use the stick, d-pad or arrows to move, A or Enter to choose, and B or Esc to go back.

**Your own buttons:** in Settings, open Controller. Choose a move, then press the button you want for it. You can also move with the right stick, change how quickly the stick responds, turn vibration off, or go back to the standard controls. The hints and lessons show whatever you chose.

**Two players:** with two controllers, press A on the second one to join and View to leave. With one controller, choose "Second player: join" in the pause menu. Player one keeps the controller and player two gets the keyboard.

## What PC you need

| | Minimum | Recommended |
|---|---|---|
| **Good for** | 1080p, Low, 60 fps | 1440p, High, 60 fps or more |
| **System** | Windows 10 (64-bit) or a current 64-bit Linux | Windows 11, or Fedora 45 or newer |
| **Processor** | 4 cores, such as Core i5-8400 or Ryzen 3 3100 | 6 cores, such as Core i5-10400 or Ryzen 5 3600 |
| **Memory** | 8 GB | 16 GB |
| **Graphics card** | GeForce GTX 1660 or Radeon RX 5600 XT, 4 GB | GeForce RTX 3060 Ti or Radeon RX 6700 XT, 8 GB |
| **Graphics driver** | Vulkan 1.2, or Direct3D 12 on Windows | the same, up to date |
| **Disk** | 1 GB | 1 GB, on an SSD |

For 1080p on High, an RTX 2060 or RX 6600 should be enough. For 4K, use High on an RTX 3070 Ti or better.

These are partly estimates. I can only measure on one PC, with an RTX 3070 Ti, and worked out the other cards from how fast they are next to it. The game itself uses about 2.5 GB of memory and 1.3 to 2.6 GB on the graphics card.

Average time per frame on that RTX 3070 Ti, in one of the heavier levels (60 fps needs under 16.7 ms):

| | Low | Medium | High | Ultra |
|---|---|---|---|---|
| 1080p | 4.9 ms | 5.9 ms | 5.8 ms | 7.2 ms |
| 1440p | 5.6 ms | 6.2 ms | 7.4 ms | 10.8 ms |
| 4K | 6.2 ms | 10.8 ms | 14.5 ms | 21.6 ms |

**If it runs slowly:** open Settings and lower Graphics. The game also draws a slightly smaller picture by itself, and sharpens it, when a heavy moment might drop below 60.

Your progress is saved in `~/.local/share/godot/app_userdata/Orbit Runner` on Linux and `%APPDATA%\Godot\app_userdata\Orbit Runner` on Windows.

## Building it yourself

You need Linux, Python 3 and [Godot 4.7.1](https://godotengine.org/download/archive/4.7.1-stable/).

1. Put the Godot program at `.tools/godot/godot`.
2. Run `./play.sh`. The first time, it downloads the scanned rocks and plants from Poly Haven (about 200 MB).

| | |
|---|---|
| Go straight to a level (1 to 40) | `./play.sh -- --course=2` |
| Watch a bot play it | `./play.sh -- --bot --course=1` |
| Run every check | `tools/regress.sh` |
| Take a picture without a window (needs gamescope) | `tools/shot.sh out.png 18.5` |
| Measure speed | `tools/shot.sh bench 12 2560 1440` |
| Make the sound again (needs numpy and ffmpeg) | `tools/sound/score.py`, `ambience.py`, `effects.py` |
| Draw the logo and icon again | `tools/logo.py` |
| Build all the packages | `packaging/build.sh` |

The game rules are in `sim/`, which knows nothing about graphics, so a bot can play whole levels in a second or two for testing. The movement numbers are at the top of `sim/player_sim.gd`.

## Credits and licence

The code, characters, music and sounds were made for this game and are under the [MIT licence](LICENSE). The scanned rocks, plants and cloth are from [Poly Haven](https://polyhaven.com) (CC0), the typeface is [Inter](https://rsms.me/inter/), and it runs on the [Godot Engine](https://godotengine.org).
