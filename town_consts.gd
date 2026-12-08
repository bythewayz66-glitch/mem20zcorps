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
