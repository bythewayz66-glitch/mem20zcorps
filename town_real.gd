class_name TownReal
extends RefCounted
## Real La Jara, generated from OpenStreetMap by
## town-map/gen_town.py — do not hand-edit, re-run the generator.
## Centre is 410 Main St (the free-roam spawn); 0.5 scale, so the
## 600 m real downtown core is the ~300 m / 10x-area town.

const HALF := 150.0
const PLAYER_START := Vector3(0, 0, 0)
const SHACK_POS := Vector3(17.4, 0, 68.9)
const TOWER_POS := Vector3(-86.2, 0, -24.0)
const TRACK_POS := Vector3(110.0, 0, 60.0)

## Buildings: {x, z, w, d, h, name} — axis-aligned footprint
## rects (the real footprints are tilted ~12 deg; the AABB is the
## primitive approximation) + height. Named ones keep their name
## for the pause-map labels.
const BUILDINGS := [
	{"x": 135.4, "z": -7.9, "w": 34.2, "d": 40.0, "h": 5.0, "name": ""},
	{"x": -84.0, "z": 121.7, "w": 6.4, "d": 7.6, "h": 5.0, "name": "Subway"},
	{"x": -123.4, "z": 126.6, "w": 17.9, "d": 12.0, "h": 7.0, "name": ""},
	{"x": 2.4, "z": -18.7, "w": 8.5, "d": 7.1, "h": 7.0, "name": ""},
	{"x": -26.3, "z": 31.7, "w": 2.1, "d": 2.1, "h": 5.0, "name": ""},
	{"x": -26.6, "z": 33.8, "w": 2.1, "d": 2.1, "h": 5.0, "name": ""},
	{"x": 11.7, "z": -21.8, "w": 13.3, "d": 22.2, "h": 7.0, "name": ""},
	{"x": -29.8, "z": 21.7, "w": 15.1, "d": 40.0, "h": 5.0, "name": "Circle K Mill"},
	{"x": 93.3, "z": 0.7, "w": 5.7, "d": 9.6, "h": 7.0, "name": ""},
	{"x": -73.9, "z": 27.3, "w": 5.3, "d": 9.3, "h": 5.0, "name": "Conoco"},
	{"x": -32.7, "z": -121.0, "w": 20.7, "d": 12.9, "h": 7.0, "name": ""},
	{"x": -27.4, "z": -61.5, "w": 10.3, "d": 8.6, "h": 7.0, "name": ""},
	{"x": -49.8, "z": -35.6, "w": 16.9, "d": 18.3, "h": 7.0, "name": ""},
	{"x": -46.0, "z": -85.2, "w": 10.0, "d": 8.1, "h": 7.0, "name": ""},
	{"x": -61.6, "z": 28.9, "w": 10.4, "d": 13.4, "h": 5.0, "name": "Alta"},
	{"x": 57.0, "z": -11.7, "w": 9.9, "d": 21.0, "h": 7.0, "name": ""},
	{"x": 76.4, "z": -8.1, "w": 12.3, "d": 22.2, "h": 7.0, "name": ""},
	{"x": 36.4, "z": -16.5, "w": 14.5, "d": 23.1, "h": 7.0, "name": ""},
	{"x": -120.6, "z": 112.5, "w": 19.4, "d": 15.1, "h": 7.0, "name": ""},
	{"x": -117.5, "z": 117.4, "w": 8.9, "d": 6.7, "h": 7.0, "name": ""},
	{"x": 9.0, "z": 15.0, "w": 11.3, "d": 22.6, "h": 7.0, "name": ""},
	{"x": 16.6, "z": 16.1, "w": 10.9, "d": 21.9, "h": 7.0, "name": ""},
	{"x": 22.4, "z": 18.3, "w": 7.5, "d": 9.2, "h": 7.0, "name": ""},
	{"x": 4.0, "z": -31.4, "w": 11.0, "d": 7.3, "h": 7.0, "name": ""},
	{"x": 31.8, "z": 21.4, "w": 5.4, "d": 6.1, "h": 7.0, "name": ""},
	{"x": 10.3, "z": -39.9, "w": 10.2, "d": 6.1, "h": 5.0, "name": ""},
	{"x": -9.4, "z": 42.1, "w": 11.3, "d": 11.5, "h": 7.0, "name": ""},
	{"x": 62.4, "z": -8.6, "w": 8.4, "d": 16.9, "h": 7.0, "name": ""},
	{"x": 4.1, "z": 8.6, "w": 6.4, "d": 11.6, "h": 7.0, "name": ""},
	{"x": 48.1, "z": 56.9, "w": 18.0, "d": 7.7, "h": 7.0, "name": ""},
	{"x": 24.9, "z": -14.7, "w": 6.4, "d": 13.0, "h": 7.0, "name": ""},
	{"x": 80.9, "z": -1.4, "w": 5.2, "d": 10.1, "h": 7.0, "name": ""},
	{"x": -4.1, "z": 69.5, "w": 5.7, "d": 4.3, "h": 7.0, "name": ""},
	{"x": 5.7, "z": 46.0, "w": 2.9, "d": 6.4, "h": 7.0, "name": ""},
	{"x": 27.2, "z": 27.7, "w": 10.6, "d": 5.8, "h": 7.0, "name": ""},
	{"x": 33.0, "z": -49.7, "w": 3.1, "d": 2.8, "h": 5.0, "name": ""},
	{"x": 40.6, "z": -46.6, "w": 4.1, "d": 3.4, "h": 5.0, "name": ""},
	{"x": -11.8, "z": 60.7, "w": 9.2, "d": 6.4, "h": 7.0, "name": "La Jara Police Department"},
	{"x": -7.1, "z": 10.9, "w": 9.9, "d": 20.8, "h": 7.0, "name": ""},
	{"x": -1.3, "z": 11.5, "w": 9.0, "d": 19.5, "h": 7.0, "name": ""},
	{"x": 87.6, "z": -5.2, "w": 12.1, "d": 21.0, "h": 7.0, "name": ""},
	{"x": -4.6, "z": 62.8, "w": 8.0, "d": 8.3, "h": 7.0, "name": ""},
	{"x": 17.5, "z": 50.9, "w": 21.7, "d": 7.5, "h": 7.0, "name": ""},
	{"x": 47.5, "z": 41.8, "w": 11.5, "d": 10.9, "h": 7.0, "name": ""},
	{"x": 28.0, "z": 40.8, "w": 6.1, "d": 11.5, "h": 7.0, "name": ""},
	{"x": 18.8, "z": 41.0, "w": 8.5, "d": 12.2, "h": 7.0, "name": ""},
	{"x": 19.2, "z": -17.7, "w": 10.6, "d": 17.4, "h": 7.0, "name": ""},
	{"x": -74.7, "z": 148.2, "w": 10.2, "d": 9.6, "h": 5.0, "name": ""},
	{"x": -18.9, "z": -25.2, "w": 7.2, "d": 12.4, "h": 5.0, "name": ""},
]

## Streets: {name, width, points} — real OSM polylines, drawn as
## road strips and used for the current-street minimap label.
const STREETS := [
	{"name": "East Main Street", "width": 7.0, "points": [Vector3(44.7, 0, 3.4), Vector3(38.8, 0, 2.1), Vector3(-11.1, 0, -8.5)]},
	{"name": "West Main Street", "width": 7.0, "points": [Vector3(-11.1, 0, -8.5), Vector3(-28.0, 0, -11.8), Vector3(-35.3, 0, -13.3), Vector3(-72.6, 0, -20.7)]},
	{"name": "1st Street", "width": 6.0, "points": [Vector3(125.9, 0, -98.4), Vector3(97.7, 0, -104.4), Vector3(69.8, 0, -110.4), Vector3(40.5, 0, -116.5), Vector3(11.2, 0, -122.6), Vector3(-3.9, 0, -125.7), Vector3(-49.1, 0, -134.6), Vector3(-105.1, 0, -145.8)]},
	{"name": "Mulberry Street", "width": 6.0, "points": [Vector3(-142.2, 0, 24.7), Vector3(-136.4, 0, -3.6), Vector3(-130.4, 0, -33.2)]},
	{"name": "Mulberry Street", "width": 6.0, "points": [Vector3(-111.9, 0, -28.4), Vector3(-106.3, 0, -58.5), Vector3(-99.9, 0, -88.2)]},
	{"name": "Mulberry Street", "width": 6.0, "points": [Vector3(-114.3, 0, -91.2), Vector3(-105.1, 0, -145.8)]},
	{"name": "East Main Street", "width": 7.0, "points": [Vector3(101.8, 0, 15.6), Vector3(95.3, 0, 14.2), Vector3(51.4, 0, 4.8), Vector3(44.7, 0, 3.4)]},
	{"name": "2nd Street", "width": 6.0, "points": [Vector3(-114.3, 0, -91.2), Vector3(-129.3, 0, -94.3), Vector3(-145.1, 0, -98.6)]},
	{"name": "2nd Street", "width": 6.0, "points": [Vector3(114.1, 0, -42.5), Vector3(86.0, 0, -48.6), Vector3(56.9, 0, -54.8), Vector3(29.6, 0, -60.8), Vector3(0.1, 0, -67.3), Vector3(-15.7, 0, -70.6), Vector3(-17.9, 0, -71.1), Vector3(-60.5, 0, -80.0), Vector3(-99.9, 0, -88.2)]},
	{"name": "4th Street", "width": 6.0, "points": [Vector3(129.1, 0, 140.8), Vector3(119.8, 0, 139.1), Vector3(105.3, 0, 136.0), Vector3(77.6, 0, 130.1), Vector3(49.0, 0, 124.0), Vector3(20.3, 0, 118.0), Vector3(-7.7, 0, 111.5), Vector3(-36.2, 0, 105.0), Vector3(-51.8, 0, 101.7), Vector3(-57.5, 0, 100.4), Vector3(-81.3, 0, 96.1), Vector3(-97.4, 0, 93.2), Vector3(-126.4, 0, 87.0)]},
	{"name": "3rd Street", "width": 6.0, "points": [Vector3(138.3, 0, 83.9), Vector3(116.9, 0, 79.4), Vector3(89.2, 0, 73.5), Vector3(61.3, 0, 67.6), Vector3(32.9, 0, 61.6), Vector3(3.5, 0, 55.4), Vector3(-23.1, 0, 49.8), Vector3(-39.9, 0, 46.3), Vector3(-46.5, 0, 44.9), Vector3(-85.6, 0, 36.6), Vector3(-113.8, 0, 30.7), Vector3(-142.2, 0, 24.7)]},
	{"name": "Walnut Street", "width": 7.0, "points": [Vector3(20.3, 0, 118.0), Vector3(32.9, 0, 61.6), Vector3(38.4, 0, 34.4), Vector3(43.3, 0, 10.6), Vector3(44.7, 0, 3.4)]},
	{"name": "Elementary Street", "width": 7.0, "points": [Vector3(107.3, 0, 16.8), Vector3(101.8, 0, 15.6)]},
	{"name": "2nd Avenue", "width": 6.0, "points": [Vector3(-99.9, 0, -88.2), Vector3(-114.3, 0, -91.2)]},
	{"name": "Broadway Avenue", "width": 6.0, "points": [Vector3(14.5, 0, -132.8), Vector3(11.2, 0, -122.6), Vector3(0.1, 0, -67.3), Vector3(-5.0, 0, -37.9), Vector3(-11.1, 0, -8.5), Vector3(-12.9, 0, 0.6), Vector3(-17.1, 0, 21.2), Vector3(-23.1, 0, 49.8), Vector3(-36.2, 0, 105.0)]},
	{"name": "Poplar Street", "width": 6.0, "points": [Vector3(77.6, 0, 130.1), Vector3(89.2, 0, 73.5), Vector3(95.3, 0, 45.4), Vector3(101.8, 0, 15.6), Vector3(103.1, 0, 9.4), Vector3(107.8, 0, -12.8), Vector3(114.1, 0, -42.5), Vector3(125.9, 0, -98.4)]},
	{"name": "Walnut Street", "width": 7.0, "points": [Vector3(44.7, 0, 3.4), Vector3(46.3, 0, -3.5), Vector3(51.2, 0, -25.4), Vector3(56.9, 0, -54.8), Vector3(69.8, 0, -110.4)]},
	{"name": "Joe S. Chavez Drive", "width": 6.0, "points": [Vector3(-72.6, 0, -20.7), Vector3(-111.9, 0, -28.4), Vector3(-130.4, 0, -33.2)]},
]

## Railways: San Luis & Rio Grande line — real OSM polylines
## (way id in a comment). The v1.12.0 swap lays track pieces
## along these lines; see TownSwap STANDALONE kind "rail".
const RAILWAYS := [
	{"id": 99190963, "name": "", "points": [Vector3(-7.8, 0, -107.2), Vector3(-12.2, 0, -97.4), Vector3(-17.9, 0, -71.1), Vector3(-20.6, 0, -58.4), Vector3(-26.4, 0, -40.7), Vector3(-31.0, 0, -28.6), Vector3(-35.3, 0, -13.3), Vector3(-40.9, 0, 16.1), Vector3(-46.5, 0, 44.9), Vector3(-57.5, 0, 100.4), Vector3(-66.9, 0, 144.9)]},  # way 99190963
	{"id": 309336160, "name": "Alamosa-Antonio Branch", "points": [Vector3(-51.8, 0, 101.7), Vector3(-39.9, 0, 46.3), Vector3(-28.0, 0, -11.8), Vector3(-15.7, 0, -70.6), Vector3(-7.8, 0, -107.2), Vector3(-3.9, 0, -125.7)]},  # way 309336160
]

## NPC sidewalk routes: [from, to] ping-pong segments.
const NPC_ROUTES := [
	[Vector3(-69.9, 0, -13.9), Vector3(107.0, 0, 23.2)],
	[Vector3(-67.3, 0, -26.6), Vector3(109.7, 0, 10.4)],
	[Vector3(14.8, 0, 112.7), Vector3(40.2, 0, -5.5)],
	[Vector3(-137.1, 0, 32.4), Vector3(-11.9, 0, 58.8)],
]

## Traffic loops: {points, loop} — closed rectangle or ping-pong.
const TRAFFIC_LOOPS := [
	{"points": [Vector3(-11.5, 0, -8.3), Vector3(44.9, 0, 3.5), Vector3(32.5, 0, 61.6), Vector3(-23.5, 0, 49.7)], "loop": true},
	{"points": [Vector3(-56.8, 0, -17.8), Vector3(96.6, 0, 14.3)], "loop": false},
	{"points": [Vector3(21.2, 0, 114.1), Vector3(68.5, 0, -106.6)], "loop": false},
	{"points": [Vector3(-135.8, 0, 26.1), Vector3(134.3, 0, 83.0)], "loop": false},
]

## Traffic spawns: {kind, variant, loop, at}.
const TRAFFIC_SPAWNS := [
	{"kind": "car", "variant": "red", "loop": 0, "at": 0},
	{"kind": "car", "variant": "blue", "loop": 0, "at": 1},
	{"kind": "car", "variant": "purple", "loop": 0, "at": 2},
	{"kind": "truck", "variant": "", "loop": 1, "at": 0},
	{"kind": "car", "variant": "red", "loop": 1, "at": 1},
	{"kind": "motorcycle", "variant": "", "loop": 2, "at": 0},
	{"kind": "bike", "variant": "", "loop": 3, "at": 0},
]

## Streetlamps along Main Street + parked cars on Main.
const LAMP_POSITIONS := [Vector3(-69.6, 0, -15.4), Vector3(-43.1, 0, -20.0), Vector3(-20.7, 0, -5.1), Vector3(5.8, 0, -9.8), Vector3(28.3, 0, 5.1), Vector3(54.8, 0, 0.5), Vector3(77.2, 0, 15.4), Vector3(103.7, 0, 10.7)]
const PARKED_CARS := [
	{"pos": Vector3(-17.7, 0, -6.3), "rot": 1.46, "variant": "purple"},
	{"pos": Vector3(41.4, 0, 6.0), "rot": 4.56, "variant": "blue"},
]

