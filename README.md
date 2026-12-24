# Orbit Runner

A 2.5D platformer about a tiny star-born runner. Built for Fedora Linux first, Windows second.

**Status:** World 1, The Shattered Halo, can be played from start to finish: a hub, five levels, a boss, a hidden exit, original music, saves and two-player co-op.

- Play: `./play.sh`
- Go straight to a level (1 to 5; 6 and 7 are practice courses): `./play.sh -- --course=2`
- Watch the bot play a level: `./play.sh -- --bot --course=1`
- Make the music again: `tools/music.py` (needs numpy and ffmpeg)
- Fetch the scanned rocks, plants and cloth (`play.sh` does this the first time): `tools/fetch_assets.py`
- Run every check: `tools/regress.sh`
- Take a picture: `tools/shot.sh out.png 18.5`
- Measure speed: `tools/shot.sh bench 12 2560 1440`

**Two players:** with two controllers, press A on the second to join and View to leave. With one, choose "Second player: join" in the pause menu: player one has the controller, player two the keyboard.

**Graphics settings** (pause, Settings), measured at 1440p on an RTX 3070 Ti: Low 4.9 ms a frame, Medium 5.8, High 7 to 9, Ultra 11.4. 60 fps needs 16.7 or less.

Progress is saved in `~/.local/share/godot/app_userdata/Orbit Runner/progress.json`.

The engine is Godot 4.7.1, kept in `.tools/` (not in git). All movement numbers are at the top of `sim/player_sim.gd`.

| | Controller | Keyboard |
|---|---|---|
| Run | Left stick / d-pad | Arrows or A D |
| Jump, hold in the air to glide | A | Space |
| Strike: spin, home in on drones, throw fire with solar power | X | J |
| Carry a shell (hold), throw it (let go) | X | J |
| Run (hold); hold when still to charge a dash | B or RB | K or Shift |
| Orbit (hold) | RT or Y | L or E |
| Roll, slam, enter a wormhole | Down | Down or S |
| Riding: second leap in the air | A | Space |
| Riding: charge | X | J |
| Riding: hop off | Down + A | Down + Space |
| Back to checkpoint | View | R |
| Pause | Menu | Esc |
