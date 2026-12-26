class_name Duel
extends RefCounted
## What it takes to beat each boss. They hover and drop in much the same way, but every one has its own answer:
##   0 the Magnetar     stomp it while it lies open
##   1 the Cold Heart   knock its own icicles into it while it rests; two for each hit when it is nearly beaten
##   2 the Regulator    be on the live coil when it takes aim, and out of the way when it lands
##   3 the Rootmother   cut all three of her lifelines before the first grows back; they only open once she has come down
##   4 the Devourer     catch falling stars and throw them in while it breathes in; it takes more and more of them
## Things in play are in boss.gear. boss.fed counts what has gone in so far, boss.held the stars he carries,
## boss.ripe whether the lifelines are open.

const HINTS: Array[String] = ["Stomp it while it lies open", "Knock its fallen ice into it while it rests", "Lure it down onto the live coil", "Cut all three lifelines before they grow back", "Catch falling stars. Throw them in while it breathes in"]
const ICE_SPEED := 27.0
const COIL := 1.6            # how close to the coil it has to land
const ORDER: Array[int] = [1, 2, 0, 2, 1, 0]

static func wake(w: WorldSim) -> void:
	var b := w.boss
	b.gear = []; b.fed = 0; b.held = 0; b.turn = 0; b.grow = 0.0; b.ripe = false
	if b.kind == 2:
		for x: float in [8.0, 20.0, 32.0]: b.gear.append({pos = Vector2(b.x0 + x, b.floor), on = false})
		_charge(b)
	elif b.kind == 3:
		for q: Vector2 in [Vector2(9.2, 3.1), Vector2((b.x1 - b.x0) * 0.5, 0.9), Vector2(33.2, 3.1)]: b.gear.append({pos = Vector2(b.x0, b.floor) + q, cut = false})

static func sleep(b: Dictionary) -> void:
	b.gear = []; b.fed = 0; b.held = 0; b.turn = 0; b.grow = 0.0; b.ripe = false

## How many it takes for the next hit.
static func need(b: Dictionary) -> int:
	match int(b.kind):
		1: return 1 if b.hp > 2 else 2
		4: return 1 + (int(b.most) - int(b.hp)) * 3 / int(b.most)
	return 1

static func hover_time(b: Dictionary, rage: float) -> float:
	match int(b.kind):
		1: return 2.9 - rage * 0.25      # always long enough for two falls of ice
		2: return 3.0 - rage * 0.35
		3: return 2.8 - rage * 0.35
	return 2.4 - rage * 0.45

static func rest_time(b: Dictionary) -> float:
	return [0.0, 3.2, 0.6, 1.9, 0.8][b.kind]

static func _charge(b: Dictionary) -> void:
	for i in b.gear.size(): b.gear[i].on = i == ORDER[int(b.turn) % ORDER.size()]

## A new round begins.
static func hover(w: WorldSim) -> void:
	var b := w.boss
	if b.kind == 2: _charge(b)
	if b.kind == 3 and b.gear.all(func(g: Dictionary) -> bool: return g.cut): _regrow(b)

static func _regrow(b: Dictionary) -> void:
	for g in b.gear: g.cut = false
	b.grow = 0.0

static func step(w: WorldSim, rage: float, dt: float) -> void:
	var b := w.boss
	match int(b.kind):
		1: _ice(w, dt)
		2:
			if b.state == "hover" and b.hp < b.most and b.t >= 1.0 and b.t - dt < 1.0:      # later on it changes its mind
				var next := 0
				for i in b.gear.size():
					if b.gear[i].on: next = (i + 1) % b.gear.size()
				for i in b.gear.size(): b.gear[i].on = i == next
				w.events.append([&"switch", b.gear[next].pos])
		3:
			if b.grow > 0.0 and b.state != "hit":
				b.grow -= dt
				if b.grow <= 0.0:
					_regrow(b)
					w.events.append([&"switch_off", b.gear[1].pos])
		4: _stars(w, dt)

## An icicle has come down: it stays where it stuck, three at most.
static func stick(w: WorldSim, x: float) -> void:
	var b := w.boss
	if b.is_empty() or b.kind != 1 or b.state in ["dead", "sleep", "hit"]: return
	for g in b.gear:
		if absf(g.pos.x - x) < 1.2 and not g.fly: return
	if b.gear.size() >= 3: b.gear.pop_front()
	b.gear.append({pos = Vector2(x, b.floor + 0.6), fly = false, dir = 0.0, t = 0.0})

static func _ice(w: WorldSim, dt: float) -> void:
	var b := w.boss
	for i in range(b.gear.size() - 1, -1, -1):
		var g: Dictionary = b.gear[i]
		g.t += dt
		if not g.fly:
			if g.t > 9.0: b.gear.remove_at(i)
			continue
		g.pos.x += g.dir * ICE_SPEED * dt
		var hit: bool = b.state == "rest" and absf(g.pos.x - b.pos.x) < b.r + 0.3
		if hit or g.pos.x < b.x0 + 0.4 or g.pos.x > b.x1 - 0.4:
			w.events.append([&"shatter", g.pos])
			b.gear.remove_at(i)
			if hit and _feed(w): return

## One more has gone in. True if that was enough to hurt it.
static func _feed(w: WorldSim) -> bool:
	w.boss.fed += 1
	if w.boss.fed < need(w.boss):
		w.events.append([&"crack", w.boss.pos])
		return false
	w.boss.fed = 0
	w.hit_boss()
	return true

static func _stars(w: WorldSim, dt: float) -> void:
	var b := w.boss
	if b.state == "hover":
		for k in 2:
			var at := 0.35 + k * 0.6
			if b.t >= at and b.t - dt < at and b.gear.size() < 5:
				b.gear.append({pos = Vector2(b.x0 + 4.0 + fposmod(b.turn * 17.3 + k * 13.7, b.x1 - b.x0 - 8.0), b.floor + 14.0), state = "fall", t = 0.0})
	for i in range(b.gear.size() - 1, -1, -1):
		var g: Dictionary = b.gear[i]
		g.t += dt
		if g.state == "fall":
			g.pos.y -= 9.0 * dt
			if g.pos.y <= b.floor + 0.7: g.pos.y = b.floor + 0.7; g.state = "lie"; g.t = 0.0
		elif g.state == "lie":
			if g.t > 4.2: b.gear.remove_at(i)      # burnt out
		else:
			g.pos = (g.pos as Vector2).move_toward(b.pos, 30.0 * dt)
			if g.pos.distance_to(b.pos) > 0.6: continue
			b.gear.remove_at(i)
			if b.state != "inhale": w.events.append([&"spark", b.pos])      # its mouth was shut
			elif _feed(w): return

## A blow lands here: from his hands, his fist, a slam or a shot. dir is the way it was going.
static func blow(w: WorldSim, at: Vector2, reach: float, dir: float) -> void:
	var b := w.boss
	if b.is_empty() or b.state in ["dead", "sleep", "hit"]: return
	if b.kind == 1:
		for g in b.gear:
			if g.fly or at.distance_to(g.pos) > reach + 0.4: continue
			g.fly = true
			g.dir = signf(g.pos.x - at.x) if absf(g.pos.x - at.x) > 0.35 else dir
			w.events.append([&"kick", g.pos])
	elif b.kind == 3 and b.ripe:
		for g in b.gear:
			if g.cut or at.distance_to(g.pos) > reach + 0.6: continue
			g.cut = true
			if b.grow <= 0.0: b.grow = 10.0 - (b.most - b.hp) * 0.6
			w.events.append([&"crack", g.pos])
		if b.gear.all(func(g: Dictionary) -> bool: return g.cut):
			b.grow = 0.0
			w.hit_boss()

## Stars are caught by touching them.
static func touch(p: PlayerSim) -> void:
	var b := p.world.boss
	if b.is_empty() or b.kind != 4 or b.state == "dead": return
	for i in range(b.gear.size() - 1, -1, -1):
		var g: Dictionary = b.gear[i]
		if g.state != "fly" and b.held < 3 and p.pos.distance_to(g.pos) < 1.3:
			b.gear.remove_at(i)
			b.held += 1
			p.events.append(&"grab")

## Strike throws one, while there is a mouth to throw it into. True if the press was used.
static func toss(p: PlayerSim) -> bool:
	var b := p.world.boss
	if b.is_empty() or b.kind != 4 or b.state != "inhale" or b.held <= 0: return false
	b.held -= 1
	b.gear.append({pos = p.pos + p.up * 0.6, state = "fly", t = 0.0})
	p.events.append(&"throw")
	return true

## True if it came down on the live coil.
static func jammed(b: Dictionary) -> bool:
	return b.kind == 2 and b.gear.any(func(g: Dictionary) -> bool: return g.on and absf(g.pos.x - b.pos.x) < COIL)

## Said only to someone who has lost to it twice: working it out is half the fight.
static func hint(b: Dictionary) -> String:
	return HINTS[b.kind] if int(b.get("tries", 0)) >= 2 and not b.state in ["sleep", "dead"] else ""
