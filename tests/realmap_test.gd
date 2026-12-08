extends SceneTree
## Headless checks for the real-La-Jara town (v2.0.0): the generated
## TownReal data (OSM buildings/streets, 410 Main spawn, 407 Walnut
## shack, tower past Main's west end, southeast track lot), the bigger
## 150 m arena, the current-street minimap label, and the pause-map
## labels. Run: timeout 180 godot --headless --path ~/workspace/zcorpse --script res://tests/realmap_test.gd

var _passed := 0
var _failed := 0


func _check(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


func _walk_meshes(root: Node) -> int:
	var n := 0
	var stack: Array = [root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for c in nd.get_children():
			stack.append(c)
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
			n += 1
	return n


func _street_names() -> Array:
	var out: Array = []
	for s in TownReal.STREETS:
		var nm := String((s as Dictionary)["name"])
		if nm not in out:
			out.append(nm)
	return out


func _init() -> void:
	# 1. The generated data.
	_check("town half is 150 (10x area)", TownReal.HALF == 150.0)
	_check("spawn is 410 Main (origin)", TownReal.PLAYER_START == Vector3(0, 0, 0))
	_check("shack is 407 Walnut, set back from the road",
		TownReal.SHACK_POS.distance_to(Vector3(17.4, 0, 68.9)) < 0.2)
	_check("tower is past Main's west end",
		TownReal.TOWER_POS.distance_to(Vector3(-86.2, 0, -24.0)) < 0.2)
	_check("track lot is southeast",
		TownReal.TRACK_POS.distance_to(Vector3(110.0, 0, 60.0)) < 0.2)
	_check("49 real buildings", TownReal.BUILDINGS.size() == 49)
	var names := _street_names()
	_check("Main Street is in the data", "East Main Street" in names and "West Main Street" in names)
	_check("Walnut Street is in the data", "Walnut Street" in names)
	_check("3rd Street is in the data", "3rd Street" in names)
	_check("4th Street is in the data", "4th Street" in names)
	_check("Broadway Avenue is in the data", "Broadway Avenue" in names)
	_check("named buildings kept (Subway, Conoco, Police)",
		"Subway" in str(TownReal.BUILDINGS) and "La Jara Police Department" in str(TownReal.BUILDINGS))
	# 2. Everything sits inside the arena.
	var in_bounds := true
	for b in TownReal.BUILDINGS:
		var bd: Dictionary = b
		if absf(float(bd["x"])) > 150.0 or absf(float(bd["z"])) > 150.0:
			in_bounds = false
	_check("all buildings inside the arena", in_bounds)
	var streets_in := true
	for s in TownReal.STREETS:
		for p in (s as Dictionary)["points"]:
			if absf((p as Vector3).x) > 150.0 or absf((p as Vector3).z) > 150.0:
				streets_in = false
	_check("all street points inside the arena", streets_in)
	# 3. Level 6 is the bigger town now.
	var town: Dictionary = Levels.get_level(5)
	_check("town half is 150 in levels", float(town["half"]) == 150.0)
	# 4. Boot the town.
	GameSave.launch_level = 5
	GameSave.launch_run = {}
	var game := Game.new()
	root.add_child(game)
	await process_frame
	await process_frame
	_check("town boots into roam state", game.state == "roam")
	_check("town arena_half is 150", game.arena_half == 150.0)
	_check("player spawns at 410 Main",
		game.player.global_position.distance_to(TownReal.PLAYER_START + Vector3(0, 0.2, 0)) < 1.0)
	_check("tower instance is in the town", game.find_child("Tower", true, false) != null)
	_check("shack instance is in the town", game.find_child("TownShack", true, false) != null)
	_check("track lot is in the town", game.find_child("TrackLot", true, false) != null)
	_check("two flickering lamps in the town", game._flicker_lights.size() == 2)
	_check("10 NPCs spawn on real sidewalks", game._npcs.size() == 10)
	_check("7 traffic vehicles spawn on real roads", game._traffic.size() == 7)
	_check("real town builds a lot of geometry", _walk_meshes(game) >= 300)
	# 5. Current-street label: Main at spawn, Walnut a block east,
	# 4th Street far south.
	_check("current street at spawn is Main Street", game.current_street() == "Main Street")
	game._roam_tick(0.1)
	_check("street label under minimap reads MAIN STREET",
		game._street_label != null and game._street_label.visible
		and game._street_label.text == "MAIN STREET")
	game.player.global_position = Vector3(45, 0.2, 0)
	_check("current street on Walnut is Walnut Street", game.current_street() == "Walnut Street")
	game.player.global_position = Vector3(0, 0.2, 113)
	_check("current street far south is 4th Street", game.current_street() == "4th Street")
	game.player.global_position = Vector3(110, 0.2, 110)
	_check("off-road reads empty (La Jara fallback)", game.current_street() == "")
	# 6. Pause map is the big labelled map.
	_check("pause map overlay exists", game._map_overlay != null)
	_check("pause map view is big", game._map_view != null and game._map_view.big)
	print("REALMAP TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
