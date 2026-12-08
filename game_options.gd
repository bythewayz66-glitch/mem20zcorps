class_name GameOptions
extends RefCounted
## Options that really do things: audio buses, viewport scaling/MSAA,
## and flags the game scene reads (shadows, glow, particle scale).
## Persisted to disk via GameSave; applied immediately on change.

const QUALITY_PRESETS := {
	"Low": {"scale": 0.6, "msaa": 0, "shadows": false, "glow": false, "particles": 0.5},
	"Medium": {"scale": 0.8, "msaa": 1, "shadows": true, "glow": false, "particles": 0.8},
	"High": {"scale": 1.0, "msaa": 2, "shadows": true, "glow": true, "particles": 1.0},
	"Ultra": {"scale": 1.0, "msaa": 3, "shadows": true, "glow": true, "particles": 1.5},
}

static var current: Dictionary = {}


static func load_all() -> void:
	current = GameSave.load_options()


static func write_all() -> void:
	GameSave.write_options(current)


static func getv(key: String, default: Variant) -> Variant:
	return current.get(key, default)


static func setv(key: String, value: Variant) -> void:
	current[key] = value
	write_all()
	apply()


static func apply_quality(preset: String) -> void:
	if not QUALITY_PRESETS.has(preset):
		return
	for k in QUALITY_PRESETS[preset].keys():
		current[k] = QUALITY_PRESETS[preset][k]
	current["quality"] = preset
	write_all()
	apply()


static func ensure_buses() -> void:
	if AudioServer.get_bus_index("SFX") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
	if AudioServer.get_bus_index("Music") == -1:
		var idx2 := AudioServer.bus_count
		AudioServer.add_bus(idx2)
		AudioServer.set_bus_name(idx2, "Music")


static func _db(vol: float) -> float:
	if vol <= 0.001:
		return -80.0
	return linear_to_db(clampf(vol, 0.0, 1.0))


static func apply() -> void:
	ensure_buses()
	AudioServer.set_bus_volume_db(0, _db(float(current.get("master", 0.8))))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), _db(float(current.get("sfx", 0.9))))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), _db(float(current.get("music", 0.6))))
	var vp := Engine.get_main_loop().root as Viewport
	if vp != null:
		apply_to_viewport(vp)


static func apply_to_viewport(vp: Viewport) -> void:
	var scale := float(current.get("scale", 1.0))
	if scale >= 0.99:
		vp.scaling_3d_mode = 0
		vp.scaling_3d_scale = 1.0
	else:
		vp.scaling_3d_mode = 1
		vp.scaling_3d_scale = scale
	match int(current.get("msaa", 2)):
		0:
			vp.msaa_3d = Viewport.MSAA_DISABLED
		1:
			vp.msaa_3d = Viewport.MSAA_2X
		2:
			vp.msaa_3d = Viewport.MSAA_4X
		_:
			vp.msaa_3d = Viewport.MSAA_8X


static func particle_scale() -> float:
	return float(current.get("particles", 1.0))


static func shadows_on() -> bool:
	return bool(current.get("shadows", true))


static func glow_on() -> bool:
	return bool(current.get("glow", true))


static func brightness() -> float:
	return clampf(float(current.get("brightness", 1.0)), 0.5, 2.0)
