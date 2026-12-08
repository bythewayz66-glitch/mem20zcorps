class_name TownData
extends RefCounted
## Shared free-roam town constants (v1.7.0). Lives in its own file so
## game.gd and minimap.gd can both read the landmarks without a cyclic
## class reference between them.

const TOWER_POS := Vector3(0, 0, -40)
const SHACK_POS := Vector3(-30, 0, 28)
const TRACK_POS := Vector3(30, 0, 28)
const ROAM_CAP := 8
const DISTRICTS := 8

## Ambient NPC sidewalk routes (v1.9.0). Each entry is a ping-pong
## segment [from, to] an NPC walks back and forth on. They are placed
## to stay clear of every building footprint, lamp post and parked car:
## Main Street sidewalks sit at x = +/-6.5 (lamps at +/-5, parked blue
## car ends at x = 5.95, blocks start at |x| = 10); the cross-street
## sidewalks sit at z = -11.6 and z = 11 (clear of the z = -6 block,
## which spans z = -11..-1, and the z = 20 block, which spans 15..25).
## Data-driven on purpose: the real-La-Jara-map rebuild replaces these
## routes with real sidewalk paths and the NPC/traffic code is unchanged.
const NPC_ROUTES := [
	[Vector3(-6.5, 0, -44), Vector3(-6.5, 0, 44)],
	[Vector3(6.5, 0, -44), Vector3(6.5, 0, 44)],
	[Vector3(-44, 0, -11.6), Vector3(44, 0, -11.6)],
	[Vector3(-44, 0, 11), Vector3(44, 0, 11)],
]

## Ambient traffic routes (v1.9.0). Each entry is {points, loop}:
## loop = true follows the points as a closed circuit, loop = false
## ping-pongs between the first and last point. All points sit on road
## centerlines: Main Street lanes at x = +/-2, cross streets at
## z = +/-16. The rectangle loop uses only real roads (Main + both
## cross streets). Main Street runs stop at z = -34 because the tower
## (z = -44.75..-35.25) blocks the north end of the road.
const TRAFFIC_LOOPS := [
	{"points": [Vector3(2, 0, 16), Vector3(2, 0, -16), Vector3(-2, 0, -16), Vector3(-2, 0, 16)], "loop": true},
	{"points": [Vector3(2, 0, -34), Vector3(2, 0, 44)], "loop": false},
	{"points": [Vector3(-2, 0, 44), Vector3(-2, 0, -34)], "loop": false},
	{"points": [Vector3(-44, 0, 16), Vector3(44, 0, 16)], "loop": false},
	{"points": [Vector3(44, 0, -16), Vector3(-44, 0, -16)], "loop": false},
]

## Traffic spawn table (v1.9.0): {kind, variant, loop index, start point}.
## 7 vehicles: 3 sedans on the rectangle loop, 1 truck + 1 sedan on
## Main Street, 1 motorcycle + 1 bicycle on the cross streets.
const TRAFFIC_SPAWNS := [
	{"kind": "car", "variant": "red", "loop": 0, "at": 0},
	{"kind": "car", "variant": "blue", "loop": 0, "at": 1},
	{"kind": "car", "variant": "purple", "loop": 0, "at": 2},
	{"kind": "truck", "variant": "", "loop": 1, "at": 0},
	{"kind": "car", "variant": "red", "loop": 2, "at": 0},
	{"kind": "motorcycle", "variant": "", "loop": 3, "at": 0},
	{"kind": "bike", "variant": "", "loop": 4, "at": 0},
]
