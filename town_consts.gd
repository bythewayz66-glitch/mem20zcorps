class_name TownData
extends RefCounted
## Shared free-roam town constants. The map itself (landmarks, buildings,
## streets, NPC/traffic routes) moved to TownReal in v2.0.0 — generated
## from OpenStreetMap by town-map/gen_town.py. This file keeps only the
## tuning numbers so game.gd and minimap.gd don't duplicate them.

const ROAM_CAP := 8
const DISTRICTS := 8
