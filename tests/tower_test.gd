extends SceneTree
## Headless checks for the tower side quest (v1.11.0): Opencode Inc floor 1
## — the interact/door system with fade-to-black transitions, 45 zombies
## (15 dormant hiders), interior collision, floor clear + stairwell exit.
## Run: timeout 180 godot --headless --path ~/workspace/zcorpse --script res://tests/tower_test.gd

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
	# Level table + tower data.
	_check("Levels has 13 entries (roof added)", Levels.count() == 13)
	_check("TOWN_INDEX is 5", Levels.TOWN_INDEX == 5)
	_check("TOWER_F1_INDEX is 6", Levels.TOWER_F1_INDEX == 6)
	_check("TOWER_F2_INDEX is 7", Levels.TOWER_F2_INDEX == 7)
	var tl := Levels.get_level(Levels.TOWER_F1_INDEX)
	_check("tower level layout is tower", String(tl["layout"]) == "tower")
	_check("tower level half is 13", float(tl["half"]) == 13.0)
	var f1 := TowerData.floor_def(1)
	_check("floor 1 has 45 zombies", int(f1.get("count", 0)) == 45)
	_check("floor 1 has 15 hiders", int(f1.get("hiders", 0)) == 15)
	_check("save default tower_floor is 0", int(GameSave.default_save().get("tower_floor", -1)) == 0)

	# Boot the tower floor directly (boss_test's pattern).
	GameSave.launch_level = Levels.TOWER_F1_INDEX
	GameSave.launch_run = {}
	var game := Game.new()
	root.add_child(game)
	await process_frame
	await process_frame

	_check("interact action registered", InputMap.has_action("interact"))
	_check("game state is tower", game.state == "tower")
	_check("45 zombies spawned", game.zombies.size() == 45)
	var dormant := 0
	for z in game.zombies:
		if (z as Zombie).dormant:
			dormant += 1
	# 15 spawn dormant; a few wake on the first frames because the player
	# spawns at the south door and some hiders are within 8 m of it.
	_check("hiders dormant at spawn", dormant > 0 and dormant <= 15)
	_check("wave label names the floor", game._wave_label.text == "OPENCODE INC — FLOOR 1")
	_check("left label counts 45", game._left_label.text == "ZOMBIES: 45")
	_check("player spawns at the south door", game.player.position.z > 10.0)
	_check("fade rect exists", game._fade_rect != null)
	_check("prompt label exists and starts hidden", game._prompt_label != null and not game._prompt_label.visible)
	_check("interact button exists and starts hidden", game._interact_btn != null and not game._interact_btn.visible)

	# Interior collision: desks block, open floor does not, slides work.
	_check("desk point is blocked", game.tower_blocked(Vector3(6, 0, -7)))
	_check("open floor is not blocked", not game.tower_blocked(Vector3(0, 0, 0)))
	_check("wall edge is blocked", game.tower_blocked(Vector3(0, 0, 12.8)))
	var slid := game.tower_slide_step(Vector3(6, 0, -5.0), Vector3(1.0, 0, -1.0))
	_check("slide moves along the desk, not through it", slid == Vector3(7, 0, -5.0) and not game.tower_blocked(slid))
	var all_clear := true
	for z in game.zombies:
		if game.tower_blocked((z as Zombie).global_position):
			all_clear = false
	_check("no zombie spawned inside furniture", all_clear)

	# A hider wakes when the player gets close, and stays asleep far away.
	var hider: Zombie = null
	for z in game.zombies:
		if (z as Zombie).dormant:
			hider = z as Zombie
			break
	_check("found a hider", hider != null)
	if hider != null:
		game.player.position = hider.global_position + Vector3(0, 0, 20.0)
		hider._process(0.1)
		_check("hider stays dormant at 20 m", hider.dormant)
		game.player.position = hider.global_position + Vector3(0, 0, 5.0)
		hider._process(0.1)
		_check("hider wakes within 8 m", not hider.dormant)

	# Exit is gated until the floor is clear.
	game._exit_tower()
	_check("exit blocked before clear", game.state == "tower")
	# Next-floor door (east wall) is gated until the floor is clear.
	game.player.position = Vector3(11.5, 0.2, 0.0)
	game._tower_tick(0.1)
	_check("next-floor door locked before clear", game._prompt_label.visible and game._prompt_action == "" and game._prompt_label.text.begins_with("FLOOR 2 — CLEAR FLOOR 1 FIRST"))

	# Clear the floor: every zombie dies, bonus pays once, stairwell opens.
	game.save_data["tower_floor"] = 0
	var tokens_before := int(game.save_data["tokens"])
	var dead: Array = []
	for z in game.zombies:
		dead.append(z)
	for z in dead:
		(z as Zombie).take_damage(99999.0, false)
	_check("all zombies dead", game.zombies.is_empty())
	game._tower_tick(0.1)
	_check("floor marked cleared", game._tower_cleared)
	_check("tower_floor saved as 1", int(game.save_data.get("tower_floor", 0)) == 1)
	_check("first-clear bonus paid", int(game.save_data["tokens"]) - tokens_before == TowerData.CLEAR_BONUS)
	_check("banner names the clear", game._banner.text.begins_with("FLOOR 1 CLEAR!"))
	# Stairwell prompt appears at the north door.
	game.player.position = Vector3(0, 0.2, -11.0)
	game._tower_tick(0.1)
	_check("stairwell prompt shows after clear", game._prompt_label.visible and game._prompt_action == "exit_tower")
	_check("stairwell prompt text", game._prompt_label.text.begins_with("LEAVE THE TOWER"))
	# Walking away hides the prompt.
	game.player.position = Vector3(0, 0.2, 0.0)
	game._tower_tick(0.1)
	_check("stairwell prompt hides when walking away", not game._prompt_label.visible)
	# Clearing the floor unlocks the next-floor door in the same visit
	# (no leaving and re-entering the tower).
	game.player.position = Vector3(11.5, 0.2, 0.0)
	game._tower_tick(0.1)
	_check("next-floor door unlocks after clear", game._prompt_label.visible and game._prompt_action == "enter_next_floor")
	_check("next-floor prompt names floor 2", game._prompt_label.text.begins_with("ENTER FLOOR 2"))

	game.queue_free()
	await process_frame

	# Tower door prompt in the roam town.
	GameSave.launch_level = Levels.TOWN_INDEX
	GameSave.launch_run = {}
	var town := Game.new()
	root.add_child(town)
	await process_frame
	await process_frame
	_check("town boots in roam", town.state == "roam")
	var door := TownReal.TOWER_POS + Vector3(0, 0, 5.6)
	town.player.position = door
	town._roam_tick(0.1)
	_check("tower door prompt shows", town._prompt_label.visible and town._prompt_action == "enter_tower")
	_check("door prompt names the tower", town._prompt_label.text.contains("OPENCODE INC"))
	town.player.position = Vector3(0, 0.2, 0)
	town._roam_tick(0.1)
	_check("door prompt hides when walking away", not town._prompt_label.visible)

	print("tower_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
