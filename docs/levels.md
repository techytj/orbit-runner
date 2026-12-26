# The forty levels

Five worlds, seven levels and a secret one in each.

Rules for every level:
- Its own SHAPE (how the space is laid out) and its own RULE (what you have to think about). Neither is used as the main idea twice.
- No plain run to the right: the way on opens by doing something, or moves at its own pace. Sprinting must never be enough.
- Each idea is taught safely, then made harder, then turned on its head.
- Five stars, all proven reachable. At least 100 small stars, so a careful player earns a life.
- Harder from level to level, and from world to world.
- Nobody gets out. `sim/bounds.gd` closes doors and outer walls upwards and puts a limit on the sky; `tests/test_bounds.gd` tries to climb past every one of them. One wall alone is good for two kicks, so a shaft needs two walls.
- Nothing hangs between 0.7 m and 1.75 m over solid ground: he steps up on lower ledges and walks under higher ones.
- A checkpoint at least every 170 m along the way, or what he has collected must be kept after a fall. The start of a ride never sits closer than a step, or further than an easy jump, from the ground.
- After a level or its play-through changes, run `tools/trails.gd`. It writes `levels/trails.json`, which the checkpoint bar and the guide for lost players follow.
- Stampers come all the way down: `Tidy.stampers` measures the drop. Only the falling face kills; the sides, the head and the pole are solid, and he can't stand on them (`tests/test_stampers.gd`, `tests/test_devices.gd`).
- One Moonling waits in every level. `Tidy.captive` finds it a firm spot on the way through.
- The Time Core (`T` in `course.row`) belongs to World 3. It slows everything but him, so nothing may need it.
- His three gifts have pieces of their own in `course/course.gd`: `starry` (stone he can run up), `burrow` (only the Little Moon fits), `crack` (only the Full Moon breaks it), and `nook_*` for small side treasures.

## 1 The Shattered Halo (moss and moonstone)
| | Level | Shape | Rule |
|---|---|---|---|
| 1 | First Light | a valley with three hills, any order | light three beacons; each one builds part of a bridge |
| 2 | Ringway | a breaking road with forks | every stretch forks: over, under, or straight through on the ram |
| 3 | Hollow Moon | a deep shaft, top to bottom | fall from one small planet's pull to the next |
| 4 | Skyhook | no ground at all | orbit rings and let go at the right moment |
| 5 | Starfall Symphony | a stage that scrolls with the song | floors exist only on their beat |
| 6 | The Old Observatory | a three-storey house of rooms | switches, timed doors, a lens to line up |
| 7 | The Magnetar | arena | boss |
| S | The Far Side | craters | weak gravity under falling stones |

## 2 The Sunken Comet (ice and water)
| 1 | Frostfall | a canyon climbed from the bottom | ropes: swing, climb, leap |
| 2 | Bell Reef | an open bay under water | air runs out; ring the bells in the order they sang |
| 3 | The Drowned Choir | a flooded tower | you set the water level yourself |
| 4 | Ironvein | iron rings and ceilings, walked all the way round | the Magnet |
| 5 | The Thaw | a chimney | the melt rises under you |
| 6 | The Ray Road | the back of a great swimming ray | hold your place on something alive |
| 7 | The Cold Heart | arena | boss |
| S | The Comet's Tail | geyser field | ride jets that keep their own time |

## 3 The Clockwork Sun (brass)
| 1 | Brass Dawn | a town of turning wheels | the ground turns |
| 2 | Solar Wind | open air | glide from draught to draught |
| 3 | The Gravity Loom | rooms with a floor on both sides | turn gravity over by switch |
| 4 | Midnight Engine | a factory line | stampers and belts |
| 5 | The Balance | a hall of scales | your weight moves the other side |
| 6 | The Orrery | planets that travel | step between moving worlds |
| 7 | The Regulator | arena | boss |
| S | Eclipse | two halves of one path | every jump swaps which half is real |

## 4 The Dreaming Grove (a living forest)
| 1 | Sporelight | a canopy climbed by bouncing | caps that throw you, higher each time |
| 2 | The Long Vine | a stem that grows as you ride it | keep up with it, duck and leap; a flower at the foot carries you back up |
| 3 | Lanternless | one road through the dark, always onwards | keep up with the moth that lights it; lamps are the rests |
| 4 | The Sleeping Giant | across a sleeper's body | move only while its eye is shut |
| 5 | Thornmaze | a maze of flowers that lead elsewhere | find three keys and the way back |
| 6 | Stampede | the ram at full charge | steer, jump and smash, no brakes |
| 7 | The Rootmother | arena | boss |
| S | The Upside Garden | one path, walked there and back | on the return everything is overhead |

## 5 The Event Horizon (broken light)
| 1 | The Broken Sky | ruins that put themselves together | the path exists only near you |
| 2 | Echo | tight rooms | your own past follows you, and must not catch you |
| 3 | Lances | a cross of turning beams | shelter, count, go |
| 4 | The Folding Stair | a room that wraps round | leave by one side, come in by the other |
| 5 | Heavy Light | gravity that swells and fades | time each jump to the pull |
| 6 | The Long Memory | one trial from each world, joined | everything you have learnt |
| 7 | The Devourer | arena, then a flight out | last boss |
| S | The First Star | silence | everything at once |

## Bosses
Each has its own answer, in `sim/duel.gd`, and what beats one does nothing to the next. The hint shows after two losses.

| | Boss | How it is beaten | Hits |
|---|---|---|---|
| 1 | The Magnetar | stomp it while it lies open | 5 |
| 2 | The Cold Heart | knock its fallen icicles into it while it rests; two for each of the last hits | 5 |
| 3 | The Regulator | lure it down onto the live coil, which changes while it takes aim | 6 |
| 4 | The Rootmother | cut all three lifelines before the first grows back; they only open after her slam | 4 |
| 5 | The Devourer | catch falling stars and throw them in while it breathes in; it needs more each time | 7 |

`tests/test_bosses.gd` plays each one 24 times and checks that only the right answer hurts it.

## Secret levels
Catching every star in a world opens its secret level. The player is told at once, and on the next visit
to that world's square the camera flies to the hidden door, shows it opening, and the way up stays marked
until it has been entered.
