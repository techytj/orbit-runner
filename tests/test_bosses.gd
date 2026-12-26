extends SceneTree
## Every boss can be beaten on one life and without a power, by a player who knows its answer (sim/bot.gd) and
## makes the odd slip. And only by its own answer: what beats one does nothing to the next. -- LEVEL for just one.
const DT := 1.0 / 120.0
const TRIES := 24
var ok := true
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good

func fresh(level: int) -> Array:
	var w := Worlds.build(level)
	w.creatures.clear(); w.chase = {}; w.dust.clear()
	var p := PlayerSim.new(w)
	p.pos = Vector2(w.boss.x0 + 6.0, w.boss.floor + 0.6); p.spawn = p.pos
	return [w, p]

func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for level: int in ([int(only[0])] if only.size() > 0 else [6, 14, 22, 30, 38]):
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var wins := 0
		var secs := 0.0
		var name := ""
		for go in TRIES:
			var both := fresh(level)
			var w: WorldSim = both[0]
			var p: PlayerSim = both[1]
			name = w.boss.name
			var bot := Bot.new()
			var t := 0.0
			var late := go * 5
			while t < 160.0 and w.boss.state != "dead" and p.deaths == 0 and p.dead_t <= 0.0:
				var i := bot.think(p, DT) if late <= 0 else PlayerInput.new()
				late -= 1
				if rng.randf() < 0.002: i.jump = not i.jump
				p.step(i, DT); w.step(DT)
				p.events.clear(); w.events.clear()
				t += DT
			if w.boss.state == "dead": wins += 1; secs += t
		check("%s can be beaten" % name, wins >= TRIES / 4, "%d of %d, %.0f s each" % [wins, TRIES, secs / maxi(wins, 1)])
		_answers(level, name)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)

## Bring it down beside him, and try things on it.
func _down(level: int) -> Array:
	var both := fresh(level)
	var w: WorldSim = both[0]
	var p: PlayerSim = both[1]
	for i in 1200:
		p.hurt_t = 1.0
		p.pos = Vector2(w.boss.x0 + 12.0, w.boss.floor + 30.0); p.vel = Vector2.ZERO
		p.step(PlayerInput.new(), DT); w.step(DT)
		if w.boss.state in ["open", "rest"]: break
	w.waves.clear(); w.roots.clear(); w.bolts.clear()
	return both

func _answers(level: int, name: String) -> void:
	var both := _down(level)
	var w: WorldSim = both[0]
	var p: PlayerSim = both[1]
	var b := w.boss
	var kind: int = b.kind
	b.hp = b.most      # the Regulator may have come down on its coil by itself
	p.hurt_t = 0.0
	p.pos = b.pos + Vector2(0, 2.2); p.vel = Vector2(0, -8); p.mode = PlayerSim.AIR
	for i in 30: p.step(PlayerInput.new(), DT)
	check("%s %s" % [name, "is hurt by a stomp" if kind == 0 else "is not hurt by a stomp"], (b.hp < b.most) == (kind == 0))
	if kind == 0: return
	both = _down(level); w = both[0]; b = w.boss; b.hp = b.most
	match kind:
		1:
			b.gear.clear(); Duel.stick(w, b.pos.x + 6.0)
			Duel.blow(w, b.pos + Vector2(6.9, 0), 1.3, -1.0)
			for i in 60: w.step(DT)
			check("its own ice hurts it", b.hp == b.most - 1)
		2:
			for on: bool in [false, true]:
				b.hp = b.most; b.state = "slam"; b.vy = 0.0; b.pos = b.gear[0].pos + Vector2(0, 6)
				for g in b.gear: g.on = false
				b.gear[0].on = on
				for i in 60: w.step(DT)
				check("landing on a %s coil" % ("live" if on else "dead"), (b.hp < b.most) == on)
		3:
			for k in 2: Duel.blow(w, b.gear[k].pos, 1.0, 1.0)
			check("two lifelines are not enough", b.hp == b.most)
			Duel.blow(w, b.gear[2].pos, 1.0, 1.0)
			check("three are", b.hp == b.most - 1)
			both = _down(level); w = both[0]; b = w.boss
			Duel.blow(w, b.gear[0].pos, 1.0, 1.0)
			for i in 1300: w.step(DT)
			check("and a cut one grows back", not b.gear[0].cut and b.hp == b.most)
		4:
			p = both[1]
			for state: String in ["hover", "inhale"]:
				b.state = state; b.t = 0.3; b.held = 1; b.fed = 0
				p.pos = Vector2(b.pos.x + 3.0, b.floor + 0.5)
				var thrown := Duel.toss(p)
				for i in 60: w.step(DT)
				check("a star thrown while it %ss" % state, thrown == (state == "inhale") and (b.hp < b.most) == thrown)
