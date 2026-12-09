extends SceneTree
## Headless checks for tower floor 2 (v1.13.0): Opencode Inc exec floor
## — 30 exec zombies (1.5x employee HP, slower, hit harder, suited with
## ties), 10 dormant hiders placed by the furniture, boardroom-table
## centerpiece + office GLB decor, Floor 3 stairwell locked, +150 tokens
## first clear only, tower door opens the next floor, and the world map
## still lists only the 6 map levels (tower floors are street-entered).
## Run: timeout 180 godot --headless --path ~/workspace/zcorpse --script res://tests/floor2_test.gd

var _passed := 0
var _failed := 0


func _check(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


# Distance from a point to the nearest furniture solid (0 = inside it).
func _solid_dist(p: Vector3, solids: Array) -> float:
	var best := 1e9
	for s in solids:
		var sd: Dictionary = s
		var dx := maxf(absf(p.x - float(sd["x"])) - float(sd["w"]) / 2.0, 0.0)
		var dz := maxf(absf(p.z - float(sd["z"])) - float(sd["d"]) / 2.0, 0.0)
		best = minf(best, sqrt(dx * dx + dz * dz))
	return best


func _init() -> void:
	# Level table + tower data.
	_check("Levels has 10 entries (floor 4 added)", Levels.count() == 10)
	_check("TOWER_F2_INDEX is 7", Levels.TOWER_F2_INDEX == 7)
	var f2l := Levels.get_level(Levels.TOWER_F2_INDEX)
	_check("floor 2 level layout is tower", String(f2l["layout"]) == "tower")
	_check("floor 2 level half is 15", float(f2l["half"]) == 15.0)
	var f2 := TowerData.floor_def(2)
	_check("floor 2 has 30 zombies", int(f2.get("count", 0)) == 30)
	_check("floor 2 has 10 hiders", int(f2.get("hiders", 0)) == 10)
	_check("floor 2 kind is exec", String(f2.get("kind", "")) == "exec")
	_check("exec hp mul is 1.5", is_equal_approx(TowerData.EXEC_HP_MUL, 1.5))
	_check("exec speed mul is 0.85", is_equal_approx(TowerData.EXEC_SPEED_MUL, 0.85))
	_check("exec dmg mul is 1.5", is_equal_approx(TowerData.EXEC_DMG_MUL, 1.5))
	_check("next floor after 0 is 1", TowerData.next_enterable_floor(0) == 1)
	_check("next floor after 1 is 2", TowerData.next_enterable_floor(1) == 2)
	_check("next floor after 2 is 3 (floor 3 now built)", TowerData.next_enterable_floor(2) == 3)

	# Employee baseline: boot floor 1 and record one zombie's stats.
	GameSave.launch_level = Levels.TOWER_F1_INDEX
	GameSave.launch_run = {}
	var f1game := Game.new()
	root.add_child(f1game)
	await process_frame
	await process_frame
	_check("floor 1 boots in tower state", f1game.state == "tower")
	var emp_hp := 0.0
	var emp_sp := 0.0
	var emp_dmg := 0.0
	if not f1game.zombies.is_empty():
		var ez := f1game.zombies[0] as Zombie
		emp_hp = ez.max_hp
		emp_sp = ez.speed
		emp_dmg = ez.damage
	_check("employee hp is 57.5", is_equal_approx(emp_hp, 57.5))
	f1game.queue_free()
	await process_frame

	# Boot floor 2.
	GameSave.launch_level = Levels.TOWER_F2_INDEX
	GameSave.launch_run = {}
	var game := Game.new()
	root.add_child(game)
	await process_frame
	await process_frame

	_check("game state is tower", game.state == "tower")
	_check("30 execs spawned", game.zombies.size() == 30)
	var dormant := 0
	var ties := 0
	var exec_hp := 0.0
	var exec_sp := 0.0
	var exec_dmg := 0.0
	for z in game.zombies:
		var zz := z as Zombie
		if zz.dormant:
			dormant += 1
		if zz.get_node_or_null("ExecTie") != null:
			ties += 1
		if exec_hp == 0.0:
			exec_hp = zz.max_hp
			exec_sp = zz.speed
			exec_dmg = zz.damage
	# 10 spawn dormant; a few wake on the first frames because the player
	# spawns at the south door and some hiders are within 8 m of it.
	_check("hiders dormant at spawn", dormant > 0 and dormant <= 10)
	_check("every exec wears a tie", ties == 30)
	_check("exec hp is 1.5x employee", is_equal_approx(exec_hp, emp_hp * 1.5))
	_check("exec speed is 0.85x employee", is_equal_approx(exec_sp, emp_sp * 0.85))
	_check("exec damage is 1.5x employee", is_equal_approx(exec_dmg, emp_dmg * 1.5))
	_check("exec score is 150", (game.zombies[0] as Zombie).score_value == 150)
	_check("exec scale is 1.08", is_equal_approx((game.zombies[0] as Zombie).scale.x, 1.08))
	_check("wave label names floor 2", game._wave_label.text == "OPENCODE INC — FLOOR 2")
	_check("left label counts 30", game._left_label.text == "ZOMBIES: 30")
	_check("player spawns at the south door", game.player.position.z >= 13.0)
	_check("fade rect exists", game._fade_rect != null)

	# Exec-office decor: boardroom table centerpiece + office GLBs.
	var table_found := false
	for c in game.get_children():
		if c.name == "BoardroomTable":
			table_found = true
	_check("boardroom table GLB placed", table_found)
	_check("boardroom table blocks", game.tower_blocked(Vector3(0, 0, -2)))
	_check("desk blocks", game.tower_blocked(Vector3(9, 0, -8)))
	_check("bookshelf wall blocks", game.tower_blocked(Vector3(-13.2, 0, 6)))
	_check("coat stand blocks", game.tower_blocked(Vector3(12, 0, 0)))
	_check("open floor is not blocked", not game.tower_blocked(Vector3(0, 0, 0)))
	_check("wall edge is blocked", game.tower_blocked(Vector3(0, 0, 14.8)))
	var all_clear := true
	for z in game.zombies:
		if game.tower_blocked((z as Zombie).global_position):
			all_clear = false
	_check("no zombie spawned inside furniture", all_clear)

	# Hiders crouch by the furniture: at least 8 of the first 10 spawned
	# (the hiders, in spawn order) within 1.6 m of a solid. Dormant-only
	# would be flaky — a hider near the south door wakes on the first
	# frames but has barely moved, so spawn order is the stable handle.
	var near_furniture := 0
	for i in range(mini(10, game.zombies.size())):
		if _solid_dist((game.zombies[i] as Zombie).global_position, game._tower_solids) < 1.6:
			near_furniture += 1
	_check("hiders crouch by furniture", near_furniture >= 8)

	# A hider wakes when the player gets close.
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

	# Floor 3 stairwell door is locked: prompt shows, nothing happens.
	game.player.position = Vector3(13.5, 0.2, 0.0)
	game._tower_tick(0.1)
	_check("floor 3 prompt shows", game._prompt_label.visible and game._prompt_label.text.begins_with("FLOOR 3"))
	_check("floor 3 prompt has no action", game._prompt_action == "")
	game._do_prompt_action()
	_check("floor 3 prompt changes nothing", game.state == "tower")
	game.player.position = Vector3(0, 0.2, 0.0)
	game._tower_tick(0.1)
	_check("floor 3 prompt hides when walking away", not game._prompt_label.visible)

	# Exit is gated until the floor is clear.
	game._exit_tower()
	_check("exit blocked before clear", game.state == "tower")

	# Clear the floor: every zombie dies, bonus pays once, stairwell opens.
	game.save_data["tower_floor"] = 1
	var tokens_before := int(game.save_data["tokens"])
	var dead: Array = []
	for z in game.zombies:
		dead.append(z)
	for z in dead:
		(z as Zombie).take_damage(99999.0, false)
	_check("all execs dead", game.zombies.is_empty())
	game._tower_tick(0.1)
	_check("floor marked cleared", game._tower_cleared)
	_check("tower_floor saved as 2", int(game.save_data.get("tower_floor", 0)) == 2)
	_check("first-clear bonus paid", int(game.save_data["tokens"]) - tokens_before == TowerData.CLEAR_BONUS)
	_check("banner names the clear", game._banner.text.begins_with("FLOOR 2 CLEAR!"))
	# Stairwell prompt appears at the north door.
	game.player.position = Vector3(0, 0.2, -13.0)
	game._tower_tick(0.1)
	_check("stairwell prompt shows after clear", game._prompt_label.visible and game._prompt_action == "exit_tower")
	_check("stairwell prompt text", game._prompt_label.text.begins_with("LEAVE THE TOWER"))

	game.queue_free()
	await process_frame

	# Tower door prompt in the roam town follows the next floor.
	GameSave.launch_level = Levels.TOWN_INDEX
	GameSave.launch_run = {}
	var town := Game.new()
	root.add_child(town)
	await process_frame
	await process_frame
	_check("town boots in roam", town.state == "roam")
	var door := TownReal.TOWER_POS + Vector3(0, 0, 5.6)
	town.save_data["tower_floor"] = 0
	town.player.position = door
	town._roam_tick(0.1)
	_check("door prompt names floor 1 when floor 1 uncleared", town._prompt_label.visible and town._prompt_label.text.contains("FLOOR 1"))
	town.save_data["tower_floor"] = 1
	town._roam_tick(0.1)
	_check("door prompt names floor 2 after floor 1 cleared", town._prompt_label.visible and town._prompt_label.text.contains("FLOOR 2"))
	town.save_data["tower_floor"] = 2
	town._roam_tick(0.1)
	_check("door prompt names floor 3 after floor 2 cleared (floor 3 now built)", town._prompt_label.visible and town._prompt_label.text.contains("FLOOR 3"))
	town.player.position = Vector3(0, 0.2, 0)
	town._roam_tick(0.1)
	_check("door prompt hides when walking away", not town._prompt_label.visible)
	town.queue_free()
	await process_frame

	# World map lists only the 6 map levels — tower floors stay off it.
	var map_scene := load("res://world_map.tscn") as PackedScene
	var wmap := map_scene.instantiate() as Control
	root.add_child(wmap)
	await process_frame
	var node_count := 0
	var free_roam_button := false
	for c in wmap.get_children():
		if c is VBoxContainer:
			node_count += 1
			for b in (c as VBoxContainer).get_children():
				if b is Button and (b as Button).text == "FREE ROAM":
					free_roam_button = true
	_check("world map has 6 level nodes", node_count == 6)
	_check("world map last node is FREE ROAM", free_roam_button)
	wmap.queue_free()
	await process_frame

	print("floor2_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
