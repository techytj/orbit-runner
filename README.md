# Orbit Runner

A 2.5D platformer about a tiny star-born runner. Built for Fedora Linux first, Windows second.

**Status:** stage 2. Two courses in the finished art style: 1 is classic platforming with a creature to ride, 2 is speed and orbiting.

- Play: `./play.sh`
- Start on the speed course: `./play.sh -- --course=2`
- Watch the bot play: `./play.sh -- --bot`
- Fetch the scanned rocks, plants and cloth (`play.sh` does this the first time): `tools/fetch_assets.py`
- Run every check: `tools/regress.sh`
- Take a picture: `tools/shot.sh out.png 18.5`
- Measure speed: `tools/shot.sh bench 12 2560 1440`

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
