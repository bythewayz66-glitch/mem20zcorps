extends SceneTree
## Headless checks for the ambient town (v1.9.0): sidewalk NPCs with
## proximity chatter + Noise flee, road traffic (cars/truck/motorcycle/
## bike) with yield, and collision avoidance — nobody walks or drives
## through a building. Direct _process(delta) calls drive the actors so
## the checks are deterministic instead of depending on frame timing.
## Run: timeout 180 godot --headless --path ~/workspace/zcorpse --script res://tests/ambient_test.gd

var _passed := 0
var _failed := 0


func _check(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


func _init() -> void:
	# 1. Route data exists and is shaped right.
	_check("4 NPC sidewalk routes", TownReal.NPC_ROUTES.size() == 4)
	_check("4 traffic loops", TownReal.TRAFFIC_LOOPS.size() == 4)
	_check("7 traffic spawns", TownReal.TRAFFIC_SPAWNS.size() == 7)
	for r in TownReal.NPC_ROUTES:
		_check("NPC route has 2 endpoints", (r as Array).size() == 2)
	# 2. Boot the town.
	GameSave.launch_level = 5
	GameSave.launch_run = {}
	var game := Game.new()
	root.add_child(game)
	await process_frame
	await process_frame
	_check("town boots into roam state", game.state == "roam")
	# 3. Collision footprints match the real town (TownReal buildings).
	var b0: Dictionary = TownReal.BUILDINGS[0]
	_check("inside a real building is blocked",
		game.roam_blocked(Vector3(float(b0["x"]), 0, float(b0["z"]))))
	_check("inside tower is blocked", game.roam_blocked(TownReal.TOWER_POS))
	_check("inside shack is blocked", game.roam_blocked(TownReal.SHACK_POS))
	_check("410 Main spawn is open", not game.roam_blocked(TownReal.PLAYER_START))
	_check("track lot is open", not game.roam_blocked(TownReal.TRACK_POS))
	_check("sidewalk is open", not game.roam_blocked((TownReal.NPC_ROUTES[0] as Array)[0]))
	_check("Main Street is open", not game.roam_blocked(Vector3(0, 0, 0)))
	# 4. Slide step against a real wall: the Subway's east face (outward
	# is +x there, so from sits just outside the inset footprint).
	var b1: Dictionary = TownReal.BUILDINGS[1]
	var bx := float(b1["x"])
	var bz := float(b1["z"])
	var bw := float(b1["w"])
	var face_x := bx + bw / 2.0 - 1.5  # east edge of the inset footprint
	var slid: Vector3 = game.roam_slide_step(Vector3(face_x + 0.5, 0, bz), Vector3(-1, 0, 1))
	_check("slide along wall keeps x, moves z",
		absf(slid.x - (face_x + 0.5)) < 0.01 and absf(slid.z - (bz + 1.0)) < 0.01)
	var open_step: Vector3 = game.roam_slide_step(Vector3(0, 0, 0), Vector3(1, 0, 0))
	_check("open step is full step", open_step == Vector3(1, 0, 0))
	var stuck: Vector3 = game.roam_slide_step(Vector3(face_x + 0.2, 0, bz), Vector3(-1, 0, 0))
	_check("step straight into wall stays put", stuck == Vector3(face_x + 0.2, 0, bz))
	# 5. Every route point is clear of buildings (sampled every 2 m).
	var routes_clear := true
	for r in TownReal.NPC_ROUTES:
		var a: Vector3 = (r as Array)[0]
		var b: Vector3 = (r as Array)[1]
		var n := int(a.distance_to(b) / 2.0)
		for i in range(n + 1):
			if game.roam_blocked(a.lerp(b, float(i) / float(n))):
				routes_clear = false
	_check("all NPC route samples are clear", routes_clear)
	var loops_clear := true
	for ld in TownReal.TRAFFIC_LOOPS:
		var pts: Array = (ld as Dictionary)["points"]
		for i in range(pts.size()):
			var p0: Vector3 = pts[i]
			var p1: Vector3 = pts[(i + 1) % pts.size()]
			if not bool((ld as Dictionary)["loop"]) and i == pts.size() - 1:
				continue
			var n2 := int(p0.distance_to(p1) / 2.0)
			for j in range(n2 + 1):
				if game.roam_blocked(p0.lerp(p1, float(j) / float(n2))):
					loops_clear = false
	_check("all traffic loop samples are clear", loops_clear)
	# 6. The population spawns: 10 NPCs, 7 vehicles, all four kinds.
	_check("10 NPCs spawn", game._npcs.size() == 10)
	var all_npc := true
	for n in game._npcs:
		if not (n is TownNPC) or (n as TownNPC).route.size() != 2:
			all_npc = false
	_check("all NPCs are TownNPCs with a route", all_npc)
	_check("7 traffic vehicles spawn", game._traffic.size() == 7)
	var kinds := {"car": 0, "truck": 0, "motorcycle": 0, "bike": 0}
	for v in game._traffic:
		var k: String = (v as TrafficVehicle).kind
		kinds[k] = int(kinds.get(k, 0)) + 1
	_check("4 traffic cars", int(kinds["car"]) == 4)
	_check("1 traffic truck", int(kinds["truck"]) == 1)
	_check("1 traffic motorcycle", int(kinds["motorcycle"]) == 1)
	_check("1 traffic bicycle", int(kinds["bike"]) == 1)
	# 7. NPCs walk their route.
	var npc: TownNPC = game._npcs[0]
	var p0: Vector3 = npc.global_position
	npc._process(0.5)
	var moved: float = npc.global_position.distance_to(p0)
	_check("NPC walks (moves on _process)", moved > 0.3)
	# 8. NPCs flee loud noise / a close player, then calm down.
	game._noise = 50.0
	game.player.global_position = npc.global_position + Vector3(1.5, 0.2, 0)
	npc._process(0.5)
	_check("loud Noise + close player flees", npc.state == "flee")
	var d0: float = npc.global_position.distance_to(game.player.global_position)
	npc._process(0.5)
	var d1: float = npc.global_position.distance_to(game.player.global_position)
	_check("fleeing NPC gains distance", d1 > d0)
	game._noise = 0.0
	game.player.global_position = Vector3(-40, 0.2, -40)
	npc._process(0.5)
	npc._process(0.5)
	_check("calm NPC walks again", npc.state == "walk")
	# 9. Proximity chatter: bubble shows when the player is near — 4 m,
	# inside chatter range (9 m) but outside the flee radius (2.5 m).
	game.player.global_position = npc.global_position + Vector3(4, 0.2, 0)
	npc._chatter_t = 0.01
	npc._process(0.1)
	_check("chatter bubble shows up close", npc._bubble.visible)
	_check("chatter bubble has text", npc._bubble.text.length() > 0)
	# 10. Traffic moves along its route.
	var veh: TrafficVehicle = game._traffic[0]
	var v0: Vector3 = veh.global_position
	veh._process(0.5)
	_check("traffic moves on _process", veh.global_position.distance_to(v0) > 0.5)
	# 11. Traffic yields to a player standing in front of it.
	veh._process(0.5)
	veh._process(0.5)
	game.player.global_position = veh.global_position + veh._facing() * 3.0 + Vector3(0, 0.2, 0)
	veh._process(0.1)
	_check("traffic yields to player ahead", veh.yielding)
	var vy0: Vector3 = veh.global_position
	veh._process(0.5)
	_check("yielding traffic stays put", veh.global_position.distance_to(vy0) < 0.01)
	game.player.global_position = Vector3(-40, 0.2, -40)
	veh._process(0.1)
	_check("traffic resumes once the player is clear", not veh.yielding)
	# 12. Roam zombies slide along walls instead of entering buildings.
	# Zombie just east of the Subway's inset west face, player far west.
	var zb: Dictionary = TownReal.BUILDINGS[1]
	var zbx := float(zb["x"])
	var zbbw := float(zb["w"])
	var zbbz := float(zb["z"])
	var wall_x := zbx - zbbw / 2.0 + 1.5
	var z := game.spawn_zombie_at(Vector3(wall_x + 1.0, 0, zbbz))
	game.player.global_position = Vector3(zbx - 30.0, 0.2, zbbz)
	z._process(0.5)
	z._process(0.5)
	z._process(0.5)
	_check("zombie pressed on a wall does not clip through", z.global_position.x >= wall_x - 0.01)
	# 13. Chatter audio exists and traffic honk exists (procedural).
	_check("chatter stream builds", AudioGen.chatter() != null)
	_check("horn stream builds", AudioGen.horn() != null)
	print("AMBIENT TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
