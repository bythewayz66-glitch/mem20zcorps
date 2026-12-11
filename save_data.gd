class_name GameSave
extends RefCounted
## Persistent save for ZCorpse: tokens, upgrades, avatar, level unlocks,
## best results, and the current run (autosaved at the start of each wave).
## Also holds the launch parameters the title screen hands to the game scene
## (static vars survive scene changes inside one run of the app).

const SAVE_PATH := "user://zcorpse_save.json"
const OPTIONS_PATH := "user://zcorpse_options.json"

static var launch_level: int = 0
static var launch_run: Dictionary = {}


static func default_save() -> Dictionary:
	return {
		"tokens": 0,
		"upgrades": {
			"health": 0, "speed": 0, "regen": 0,
			"pistol_damage": 0, "pistol_rate": 0, "pistol_mag": 0, "pistol_reload": 0,
			"shotgun_unlock": 0,
			"shotgun_damage": 0, "shotgun_rate": 0, "shotgun_mag": 0, "shotgun_reload": 0,
			"smg_unlock": 0,
			"smg_damage": 0, "smg_rate": 0, "smg_mag": 0, "smg_reload": 0,
			"rifle_unlock": 0,
			"rifle_damage": 0, "rifle_rate": 0, "rifle_mag": 0, "rifle_reload": 0,
			"sniper_unlock": 0,
			"sniper_damage": 0, "sniper_rate": 0, "sniper_mag": 0, "sniper_reload": 0,
			"ak_unlock": 0,
			"ak_damage": 0, "ak_rate": 0, "ak_mag": 0, "ak_reload": 0,
			"fence": 0, "barbed": 0, "spikes": 0, "porch": 0,
			"turret": 0, "electric": 0, "mines": 0, "repair": 0,
		},
		"avatar": {"outfit": 0, "hat": 0, "arms": 0, "outfits_owned": [0], "hats_owned": [0], "arms_owned": [0]},
		"unlocked": 0,
		"best": {},
		"powers": ["heal"],
		"active_skill": "heal",
		"special_currency": 0,
		"special_currency_collected": [],
		"special_upgrades": {"armor": 0, "power": 0, "luck": 0},
		"districts_cleared": [],
		"tower_floor": 0,
		"run": null,
	}


static func default_options() -> Dictionary:
	return {
		"master": 0.8, "music": 0.6, "sfx": 0.9,
		"sensitivity": 1.0, "vibration": true,
		"shadows": true, "glow": true, "msaa": 2,
		"quality": "High", "scale": 1.0, "particles": 1.0,
	}


static func _merge(base: Dictionary, loaded: Dictionary) -> Dictionary:
	for k in loaded.keys():
		if base.has(k) and typeof(base[k]) == TYPE_DICTIONARY and typeof(loaded[k]) == TYPE_DICTIONARY:
			base[k] = _merge(base[k], loaded[k])
		else:
			base[k] = loaded[k]
	return base


static func load_save() -> Dictionary:
	var d := default_save()
	if not FileAccess.file_exists(SAVE_PATH):
		return d
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return d
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		d = _merge(d, parsed)
	return d


static func write_save(d: Dictionary) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


static func load_options() -> Dictionary:
	var d := default_options()
	if not FileAccess.file_exists(OPTIONS_PATH):
		return d
	var f := FileAccess.open(OPTIONS_PATH, FileAccess.READ)
	if f == null:
		return d
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		d = _merge(d, parsed)
	return d


static func write_options(d: Dictionary) -> void:
	var f := FileAccess.open(OPTIONS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


static func reset_all() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	if FileAccess.file_exists(OPTIONS_PATH):
		DirAccess.remove_absolute(OPTIONS_PATH)
