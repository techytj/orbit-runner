class_name WorldSim
extends RefCounted
## Everything the game logic knows about a level. No graphics here.

var terrain := Terrain.new()
var planets: Array[Dictionary] = []   # {pos, r, reach, chain}
var anchors: Array[Dictionary] = []   # {pos, reach}
var targets: Array[Dictionary] = []   # {pos, alive, back}
var springs: Array[Dictionary] = []   # {pos, vel}
var boosters: Array[Dictionary] = []  # {pos, speed}
var dust: Array[Dictionary] = []      # {pos, taken}
var checkpoints: Array[Dictionary] = [] # {pos, lit}
var goal_x := INF
var kill_y := -30.0
var start := Vector2(2, 0.5)
var bends: Array[Dictionary] = []     # {x0, x1, turn}: where the course curves through 3D
var signs: Array[Dictionary] = []     # {pos, text}
var time := 0.0

## Gravity direction at a point (unit length).
func down_at(p: Vector2) -> Vector2:
	var best := Vector2.DOWN * -1.0   # y is up here, so down is (0, -1)
	best = Vector2(0, -1)
	var near := INF
	for pl in planets:
		var d: float = p.distance_to(pl.pos) - pl.r
		if d < pl.reach and d < near:
			near = d
			best = (pl.pos - p).normalized()
	return best

func step(dt: float) -> void:
	time += dt
	for t in targets:
		if not t.alive:
			t.back -= dt
			if t.back <= 0.0:
				t.alive = true

## Best homing target: close, and roughly where the player is heading.
func find_target(p: Vector2, dir: Vector2, reach: float) -> int:
	var best := -1
	var score := INF
	for i in targets.size():
		if not targets[i].alive:
			continue
		var to: Vector2 = targets[i].pos - p
		var d := to.length()
		if d > reach or d < 0.01 or to.dot(dir) / d < 0.2:
			continue
		if d < score:
			score = d
			best = i
	return best

func find_anchor(p: Vector2) -> int:
	var best := -1
	var near := INF
	for i in anchors.size():
		var d: float = p.distance_to(anchors[i].pos)
		if d < anchors[i].reach and d < near:
			near = d
			best = i
	return best
