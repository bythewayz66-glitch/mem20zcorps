extends SceneTree
## Headless checks for the v1.12.0 normalise + swap (real La Jara map):
## swap data validity, GLB existence, footprint fit, placement clearance,
## cops (friendly < 50 Noise, hostile >= 50), GLB traffic, lamp GLBs,
## rail along the real SLRG line, MST day/night, road/sidewalk textures,
## and the Playto memorial by the shack. Direct _process(delta) calls
## drive the actors so the checks are deterministic.
## Run: timeout 180 godot --headless --path ~/workspace/zcorpse --script res://tests/swap_test.gd

var _passed := 0
var _failed := 0


func _check(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


func _report() -> Dictionary:
	var text := FileAccess.get_file_as_string("res://models/swap/_report.json")
	if text == "":
		return {}
	var parsed: Variant = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}


func _walk(root: Node) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for c in nd.get_children():
			stack.append(c)
		out.append(nd)
	return out


func _has_glb_mesh(n: Node) -> bool:
	for nd in _walk(n):
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
			return true
	return false


func _seg_dist_2d(p: Vector2, a: Vector3, b: Vector3) -> float:
	var vx := b.x - a.x
	var vz := b.z - a.z
	var l2 := vx * vx + vz * vz
	if l2 < 0.001:
		return Vector2(p.x - a.x, p.y - a.z).length()
	var t := clampf(((p.x - a.x) * vx + (p.y - a.z) * vz) / l2, 0.0, 1.0)
	return Vector2(p.x - (a.x + t * vx), p.y - (a.z + t * vz)).length()


func _near_railway(p: Vector3, max_d: float) -> bool:
	for r in TownReal.RAILWAYS:
		var pts: Array = (r as Dictionary)["points"]
		for i in range(pts.size() - 1):
			if _seg_dist_2d(Vector2(p.x, p.z), pts[i], pts[i + 1]) < max_d:
				return true
	return false


func _inside_building(p: Vector3) -> bool:
	for b in TownReal.BUILDINGS:
		var bd: Dictionary = b
		if absf(p.x - float(bd["x"])) <= float(bd["w"]) / 2.0 and absf(p.z - float(bd["z"])) <= float(bd["d"]) / 2.0:
			return true
	return false


func _init() -> void:
	var report := _report()
	# 1. Swap data: valid building indices, GLBs exist, footprints fit.
	_check("38 building swaps", TownSwap.BUILDING_SWAPS.size() == 38)
	var swaps_ok := true
	var fit_ok := true
	for s in TownSwap.BUILDING_SWAPS:
		var sd: Dictionary = s
		var idx := int(sd["idx"])
		if idx < 0 or idx >= TownReal.BUILDINGS.size():
			swaps_ok = false
		if not ResourceLoader.exists("res://models/swap/%s.glb" % String(sd["model"])):
			swaps_ok = false
		var rep: Dictionary = report.get(String(sd["model"]), {})
		if rep.is_empty():
			fit_ok = false
			continue
		var sz: Array = rep["size"]
		var rot := float(sd["rot"])
		var fw: float = float(sz[2]) if absf(rot - PI / 2.0) < 0.01 else float(sz[0])
		var fd: float = float(sz[0]) if absf(rot - PI / 2.0) < 0.01 else float(sz[2])
		var lot: Dictionary = TownReal.BUILDINGS[idx]
		if fw > float(lot["w"]) + 0.01 or fd > float(lot["d"]) + 0.01:
			fit_ok = false
	_check("swap indices valid + GLBs exist", swaps_ok)
	_check("swap footprints fit their lots", fit_ok)
	var standalone_ok := true
	for s in TownSwap.STANDALONE:
		var sd: Dictionary = s
		if not ResourceLoader.exists("res://models/swap/%s.glb" % String(sd["model"])):
			standalone_ok = false
	_check("standalone GLBs exist", standalone_ok)
	# v1.20.0 swap pass: Sanremo '70 showpiece (static parked prop).
	var sanremo_in_standalone := false
	for s in TownSwap.STANDALONE:
		var sd: Dictionary = s
		if String(sd.get("model", "")) == "sanremo_70":
			sanremo_in_standalone = true
			_check("sanremo_70 kind is parked", String(sd.get("kind", "")) == "parked")
			_check("sanremo_70 near Track Lot", (sd.get("pos", Vector3.ZERO) as Vector3).distance_to(TownReal.TRACK_POS) < 15.0)
	_check("sanremo_70 in STANDALONE", sanremo_in_standalone)
	_check("sanremo_70 in swap report", report.has("sanremo_70"))
	_check("3 cop routes", TownSwap.COP_ROUTES.size() == 3)
	# 2. Boot the town.
	GameSave.launch_level = 5
	GameSave.launch_run = {}
	var game := Game.new()
	root.add_child(game)
	await process_frame
	await process_frame
	_check("town boots into roam state", game.state == "roam")
	# 3. MST day/night pure functions on fixed UTC times. (Called on the
	# booted instance: the global class cache can lag new static funcs.)
	var noon := Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 12, "day": 8, "hour": 19, "minute": 0, "second": 0})
	_check("19:00 UTC is 12:00 MST", game.mst_hour(int(noon)) == 12)
	var midnight := Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 12, "day": 8, "hour": 7, "minute": 0, "second": 0})
	_check("07:00 UTC is 00:00 MST", game.mst_hour(int(midnight)) == 0)
	var dawn := Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 12, "day": 8, "hour": 13, "minute": 0, "second": 0})
	_check("13:00 UTC is 06:00 MST", game.mst_hour(int(dawn)) == 6)
	_check("noon is day", game.daylight(12) == "day")
	_check("05:00 is dusk", game.daylight(5) == "dusk")
	_check("19:00 is dusk", game.daylight(19) == "dusk")
	_check("midnight is night", game.daylight(0) == "night")
	_check("23:00 is night", game.daylight(23) == "night")
	# 4. Day/night palette follows the real MST hour right now.
	var mode := game.daylight(game.mst_hour(int(Time.get_unix_time_from_system())))
	# Night sun is 2.0 since A3 (v1.26.0) readable-night palette; this
	# check previously expected the old 1.2 and only failed at night.
	var want_sun := 2.0 if mode == "day" else (1.5 if mode == "dusk" else 2.0)
	_check("sun energy matches real MST mode (%s)" % mode, absf(game._sun_energy - want_sun) < 0.01)
	var sm := game._env.sky.sky_material as ProceduralSkyMaterial
	if mode == "day":
		_check("day palette is bright at noon", sm.sky_top_color.r > 0.3)
	elif mode == "night":
		_check("night palette is readable moonlit, not pitch black (A3)", sm.sky_top_color.r > 0.05 and sm.sky_top_color.r < 0.2)
	else:
		_check("dusk palette has an orange horizon", sm.sky_horizon_color.r > 0.5)
	# 5. Swap models are in the scene: buildings, standalone, lamps.
	var swap_nodes := 0
	for nd in _walk(game):
		if (nd as Node).name.begins_with("Swap_"):
			swap_nodes += 1
	_check("swap GLBs instanced (>= 130)", swap_nodes >= 130)
	_check("10 NPCs still spawn", game._npcs.size() == 10)
	_check("7 traffic vehicles still spawn", game._traffic.size() == 7)
	_check("2 flicker lights still", game._flicker_lights.size() == 2)
	var lamp_glbs := 0
	for nd in _walk(game):
		var nm := (nd as Node).name
		# Godot suffixes duplicate sibling names (StreetLamp2, ...).
		if nm.begins_with("StreetLamp") or nm.begins_with("FlickerLamp"):
			lamp_glbs += 1
	_check("8 lamp GLBs instanced", lamp_glbs == 8)
	# 6. Road + sidewalk textures.
	var asphalt := 0
	var concrete := 0
	for nd in _walk(game):
		if nd is MeshInstance3D:
			var mi := nd as MeshInstance3D
			var m := mi.material_override as StandardMaterial3D
			if m != null and m.albedo_texture != null:
				var rp := m.albedo_texture.resource_path
				if rp.ends_with("asphalt_1k.jpg"):
					asphalt += 1
				if rp.ends_with("concrete_pavement_1k.jpg"):
					concrete += 1
	_check("asphalt texture on road strips", asphalt >= 10)
	_check("concrete texture on sidewalks", concrete >= 4)
	# 7. Rails lie along the real SLRG line.
	var rails := 0
	var rails_on_line := 0
	for nd in _walk(game):
		var nm := (nd as Node).name
		if nm.begins_with("Swap_rail_"):
			rails += 1
			if _near_railway((nd as Node3D).global_position, 5.0):
				rails_on_line += 1
	_check("rail pieces instanced (P1 rework: continuous line)", rails >= 40)
	_check("rail pieces sit on the real line", rails_on_line == rails and rails > 0)
	# 8. Standalone ground pieces don't sit inside another building.
	# Except: entries with "hide" own that lot (prim hidden by the
	# game, e.g. Vidonis on the Alta lot), and the school court sits
	# inside school lot 0 by design (validated clear of the school).
	var clear_ok := true
	for s in TownSwap.STANDALONE:
		var sd: Dictionary = s
		if String(sd["kind"]) == "ground" and not sd.has("hide") and String(sd["model"]) != "school_court":
			if _inside_building(sd["pos"]):
				clear_ok = false
	_check("standalone ground pieces clear of buildings", clear_ok)
	# 9. Playto memorial by the shack.
	var playto: Node3D = null
	for nd in _walk(game):
		if (nd as Node).name == "Swap_dog_playto":
			playto = nd as Node3D
	_check("Playto instance exists", playto != null)
	if playto != null:
		_check("Playto is by the shack door",
			playto.global_position.distance_to(Vector3(19.5, 0, 70.5)) < 1.0
			and playto.global_position.distance_to(TownReal.SHACK_POS) < 5.0)
		_check("Playto has a visible mesh", _has_glb_mesh(playto))
	# 10. Cops: 3 spawn with GLB visuals, separate from the 10 NPCs.
	_check("3 cops spawn", game._cops.size() == 3)
	var cops_ok := true
	for c in game._cops:
		var cp := c as TownNPC
		if not cp.cop or cp.cop_model == "" or not _has_glb_mesh(cp):
			cops_ok = false
	_check("cops carry a GLB visual", cops_ok)
	# 11. Traffic truck/motorcycle/bike carry a GLB mesh (not primitives).
	var glb_traffic := true
	for v in game._traffic:
		var tv := v as TrafficVehicle
		if tv.kind in ["truck", "motorcycle", "bike"] and not _has_glb_mesh(tv):
			glb_traffic = false
	_check("truck/motorcycle/bike use GLB models", glb_traffic)
	# 12. Cop behaviour: friendly below Noise 50, hostile at/above 50.
	var cop: TownNPC = game._cops[0]
	game.player.global_position = Vector3(-40, 0.2, -40)
	game._noise = 10.0
	var zb := game.spawn_zombie_at(cop.global_position + Vector3(1.0, 0, 0))
	var hp0: float = zb.hp
	cop._process(1.0)
	_check("cop attacks zombie while Noise < 50", zb.hp < hp0)
	game._noise = 60.0
	game.player.global_position = cop.global_position + Vector3(1.0, 0.2, 0)
	var php0: float = game.player.health
	cop._process(1.0)
	_check("cop attacks player at Noise >= 50", game.player.health < php0)
	# 13. Clouds drift.
	_check("6 clouds over the town", game._clouds.size() == 6)
	var c0: Vector3 = (game._clouds[0] as Dictionary)["node"].position
	game._process(1.0)
	var c1: Vector3 = (game._clouds[0] as Dictionary)["node"].position
	_check("clouds drift east", c1.x > c0.x)
	print("SWAP TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
