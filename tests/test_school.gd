extends SceneTree
## The tutorial, done the way its cards say, one lesson after another; then skipped the quick way.
const DT := 1.0 / 120.0
var w: WorldSim
var p: PlayerSim
var ok := true

func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good

func tick(k: PlayerInput) -> void:
	p.step(k, DT)
	w.step(DT)
	p.events.clear(); w.events.clear()

func keys(x := 0.0, jump := false, dash := false, down := false, strike := false, orbit := false) -> PlayerInput:
	var k := PlayerInput.new()
	k.x = x; k.jump = jump; k.dash = dash; k.down = down; k.strike = strike; k.orbit = orbit
	return k

## Walk to a place, hopping over anything in the way.
func to(x: float, secs := 6.0) -> void:
	var stuck := 0
	for t in int(secs / DT):
		if absf(p.pos.x - x) < 0.5 and p.mode == PlayerSim.GROUND: break
		var way := signf(x - p.pos.x)
		stuck = stuck + 1 if absf(p.vel.x) < 0.5 and p.mode == PlayerSim.GROUND and absf(p.gs) < 0.5 and t > 30 else maxi(stuck - 1, 0)
		tick(keys(way * (0.45 if absf(p.pos.x - x) < 3.0 else 1.0), stuck > 12 and stuck % 60 < 45 or p.mode == PlayerSim.AIR and p.vel.y > 0.0))
	for t in 30: tick(keys())

func lesson(l: Dictionary, x: float) -> void:
	match l.what:
		"run":
			for t in 240: tick(keys(1.0, false, true))
		"jump":
			for t in 45: tick(keys(0.0, t < 25))
			for t in 60: tick(keys())
		"jump3":
			to(x + 4.0)
			var held := 0
			for t in 420:
				if p.mode == PlayerSim.GROUND and p.gs > 6.0 and held <= 0: held = 14
				held -= 1
				tick(keys(1.0, held > 0))
				if l.open: break
			for t in 90: tick(keys())
		"glide":
			to(x + 6.0)
			for t in 220: tick(keys(1.0, t > 45 and (t < 70 or t > 85 and p.mode == PlayerSim.AIR)))
		"walljump":
			to(x + 12.2)
			var way := 1.0
			var press := 20
			for t in 700:
				if p.mode == PlayerSim.AIR and p.wall_t > 0.0 and press <= -3:
					way = -way; press = 24
				press -= 1
				if p.mode == PlayerSim.GROUND and press < -30: press = 20
				tick(keys(way, press > 0))
				if l.open: break
			for t in 60: tick(keys())
		"stomp":
			var foe := {}
			for c in w.creatures:
				if c.alive and c.pos.x > l.x0 and c.pos.x < l.x: foe = c
			for t in 240:
				if foe.is_empty() or not foe.alive: break
				var gap: float = foe.pos.x - p.pos.x
				tick(keys(clampf(gap, -1.0, 1.0) if absf(gap) > 0.2 else 0.0, absf(gap) < 5.0 and p.vel.y >= 0.0 and p.pos.y < 3.2))
			for t in 90: tick(keys())
		"strike":
			to(x + 8.0)
			for t in 60: tick(keys(0.3, t < 30, false, false, t > 24 and t < 30))
			for t in 90: tick(keys())
		"fist":
			to(x + 8.0)
			for t in 60: tick(keys(0.0, false, false, false, t < 46))
			for t in 120: tick(keys())
		"starstep":
			to(x + 5.0)
			for t in 200: tick(keys(1.0, false, true))
			for t in 120: tick(keys(1.0))
		"shrink":
			to(x + 8.0)
			for t in 420: tick(keys(1.0, false, false, false, false, t < 330))
		"smash":
			to(x + 10.0)
			for t in 90: tick(keys(1.0 if t < 40 else 0.0, t < 30, false, t > 46 and t < 60, false, t > 36))
			for t in 60: tick(keys())
		"dash":
			to(x + 4.0)
			for t in 90: tick(keys(0.0, false, t % 24 < 8, true))
			for t in 120: tick(keys())
		"slam":
			for t in 100: tick(keys(0.0, t < 25, false, t > 40 and t < 50))
		"power":
			to(x + 11.4)
			for t in 60: tick(keys(0.0, t < 35))
			for t in 500:
				var it := {}
				for c in w.creatures:
					if c.alive and c.kind in ["core", "solar"]: it = c
				if it.is_empty() or l.open: break
				tick(keys(clampf(it.pos.x - p.pos.x, -1.0, 1.0)))
		"sling":
			to(x + 12.0)
			var hold := false
			for t in 420:
				if t > 30 and p.mode == PlayerSim.AIR and not l.open: hold = true
				if p.mode == PlayerSim.ORBIT and p.pos.x > x + 24.0 and p.vel.x > 4.0 and p.vel.y > 0.0 or l.open: hold = false
				tick(keys(1.0, t < 40, false, false, false, hold and t > 36))
				if l.open and p.mode == PlayerSim.GROUND: break

func _initialize() -> void:
	w = Worlds.build(Worlds.TUTORIAL)
	p = PlayerSim.new(w)
	for t in 60: tick(keys())
	for l in w.locks:
		if not l.has("what"): continue
		var x: float = maxf(l.x0, -12.0)
		if p.pos.x < x + 1.0 : to(x + 2.0)
		var tries := 0
		while not l.open and tries < 5:
			lesson(l, x)
			tries += 1
		check("%s: done as the card says" % l.title, l.open, "%d tries, at %.0f,%.1f, power %d, lives lost %d" % [tries, p.pos.x, p.pos.y, p.power, p.deaths])
		if not l.open: Lessons.skip(w, p.pos.x)
		to(l.x + 1.6, 9.0)
		if p.pos.x < l.x:      # a gap in the way: over it
			p.mode = PlayerSim.AIR; p.chain = -1; p.pos = Vector2(l.x + 1.6, l.y + 1.0)
			for t in 60: tick(keys())
	check("done with hardly a fall", p.deaths <= 3, "%d" % p.deaths)
	# the impatient way: skip every lesson
	w = Worlds.build(Worlds.TUTORIAL)
	p = PlayerSim.new(w)
	var n := 0
	while not Lessons.now(w, p.pos.x).is_empty() and n < 30:
		var l := Lessons.now(w, p.pos.x)
		Lessons.skip(w, p.pos.x)
		p.mode = PlayerSim.AIR; p.chain = -1; p.pos = Vector2(l.x + 2.0, l.y + 1.0)
		tick(keys())
		n += 1
	check("every lesson can be skipped", n == 15, str(n))
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
