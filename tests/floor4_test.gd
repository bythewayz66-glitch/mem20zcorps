extends SceneTree
## Headless checks for tower floor 4 (v1.15.0): Opencode Inc executive
## board floor — 12 board zombies + 6 hider aides (toughest human zombies,
## ~2x exec HP, slower, heavy hits), boardroom built from office furniture
## (no boardroom_table.glb reuse), Floor 5 stairwell locked, +150 tokens
## first clear only.
## Run: timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/floor4_test.gd

var _passed := 0
var _failed := 0


func _check(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


func _solid_dist(p: Vector3, solids: Array) -> float:
	var best := 1e9
	for s in solids:
		var sd: Dictionary = s
		var dx := maxf(absf(p.x - float(sd["x"])) - float(sd["w"]) / 2.0, 0.0)
		var dz := maxf(absf(p.z - float(sd["z"])) - float(sd["d"]) / 2.0, 0.0)
		best = minf(best, sqrt(dx * dx + dz * dz))
	return best


func _init() -> void:
	_check("Levels has 13 entries (roof added)", Levels.count() == 13)
	_check("TOWER_F4_INDEX is 9", Levels.TOWER_F4_INDEX == 9)
	var f4l := Levels.get_level(Levels.TOWER_F4_INDEX)
	_check("floor 4 level layout is tower", String(f4l["layout"]) == "tower")
	_check("floor 4 level half is 15", float(f4l["half"]) == 15.0)
	var f4 := TowerData.floor_def(4)
	_check("floor 4 def exists", not f4.is_empty())
	_check("floor 4 has 12 zombies", int(f4.get("count", 0)) == 12)
	_check("floor 4 has 6 hiders", int(f4.get("hiders", 0)) == 6)
	_check("floor 4 kind is board", String(f4.get("kind", "")) == "board")
	_check("board hp mul is 3.0", is_equal_approx(TowerData.BOARD_HP_MUL, 3.0))
	_check("board speed mul is 0.642", is_equal_approx(TowerData.BOARD_SPEED_MUL, 0.642))
	_check("board dmg mul is 3.0", is_equal_approx(TowerData.BOARD_DMG_MUL, 3.0))
	_check("board score is 225", TowerData.BOARD_SCORE == 225)
	_check("next floor after 3 is 4", TowerData.next_enterable_floor(3) == 4)
	_check("next floor after 4 is 5 (floor 5 now built)", TowerData.next_enterable_floor(4) == 5)
	_check("clear bonus is 150", TowerData.CLEAR_BONUS == 150)

	# Employee baseline.
	GameSave.launch_level = Levels.TOWER_F1_INDEX
	GameSave.launch_run = {}
	var f1game := Game.new()
	root.add_child(f1game)
	await process_frame
	await process_frame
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

	# Exec baseline.
	GameSave.launch_level = Levels.TOWER_F2_INDEX
	GameSave.launch_run = {}
	var f2game := Game.new()
	root.add_child(f2game)
	await process_frame
	await process_frame
	var exec_hp := 0.0
	var exec_sp := 0.0
	var exec_dmg := 0.0
	if not f2game.zombies.is_empty():
		var ex := f2game.zombies[0] as Zombie
		exec_hp = ex.max_hp
		exec_sp = ex.speed
		exec_dmg = ex.damage
	_check("exec hp is 86.25", is_equal_approx(exec_hp, 86.25))
	f2game.queue_free()
	await process_frame

	# Boot floor 4.
	GameSave.launch_level = Levels.TOWER_F4_INDEX
	GameSave.launch_run = {}
	var game := Game.new()
	root.add_child(game)
	await process_frame
	await process_frame

	_check("game state is tower", game.state == "tower")
	_check("12 board zombies spawned", game.zombies.size() == 12)
	var dormant := 0
	var board_count := 0
	var board_hp := 0.0
	var board_sp := 0.0
	var board_dmg := 0.0
	var board_score := 0
	for z in game.zombies:
		var zz := z as Zombie
		if zz.dormant:
			dormant += 1
		if zz.get_node_or_null("BoardTie") != null:
			board_count += 1
			if board_hp == 0.0:
				board_hp = zz.max_hp
				board_sp = zz.speed
				board_dmg = zz.damage
				board_score = zz.score_value
	_check("hiders dormant at spawn (some may wake)", dormant > 0 and dormant <= 6)
	_check("all 12 are board zombies", board_count == 12)
	_check("board hp is ~172.5 (3x employee)", is_equal_approx(board_hp, emp_hp * 3.0))
	_check("board hp is ~2x exec", is_equal_approx(board_hp, exec_hp * 2.0))
	_check("board speed is ~1.2", is_equal_approx(board_sp, 1.20054))
	_check("board speed slower than exec", board_sp < exec_sp)
	_check("board damage is ~27", is_equal_approx(board_dmg, 27.0))
	_check("board damage heavier than exec", board_dmg > exec_dmg)
	_check("board score is 225 (above exec 150)", board_score == 225)
	_check("wave label names floor 4", game._wave_label.text == "OPENCODE INC — FLOOR 4")
	_check("left label counts 12", game._left_label.text == "ZOMBIES: 12")
	_check("player spawns at the south door", game.player.position.z >= 13.0)

	# Decor: boardroom built from office furniture set, NOT boardroom_table.glb.
	var has_boardroom_table := false
	var has_board_desk := false
	var has_board_chair := false
	var has_bookshelf := false
	var has_coatstand := false
	var leather_chairs := 0
	var has_painting := false
	for c in game.get_children():
		var nm := String(c.name)
		if nm == "BoardroomTable":
			has_boardroom_table = true
		if nm == "BoardTableDesk" or nm == "BoardSideDesk":
			has_board_desk = true
		if nm == "BoardChair" or nm == "BoardSideChair":
			has_board_chair = true
		if nm.begins_with("BoardChair"):
			leather_chairs += 1
		if nm == "BoardPainting":
			has_painting = true
		if nm == "BoardBookshelf":
			has_bookshelf = true
		if nm == "BoardCoatStand":
			has_coatstand = true
	_check("does NOT reuse boardroom_table.glb centerpiece", not has_boardroom_table)
	_check("boardroom desks placed (from office_desk.glb)", has_board_desk)
	_check("boardroom chairs placed", has_board_chair)
	_check("14 leather board chairs (12 sides + head/foot)", leather_chairs == 14)
	_check("Victorian paintings hung on east wall", has_painting)
	_check("bookshelf placed", has_bookshelf)
	_check("coatstand placed", has_coatstand)
	_check("office_desk.glb exists", FileAccess.file_exists("res://models/swap/office_desk.glb"))
	_check("office_chair.glb exists", FileAccess.file_exists("res://models/swap/office_chair.glb"))
	_check("floor4_leather_chair.glb exists", FileAccess.file_exists("res://models/swap/floor4_leather_chair.glb"))
	_check("floor4_victorian_painting.glb exists", FileAccess.file_exists("res://models/swap/floor4_victorian_painting.glb"))
	_check("office_bookshelf.glb exists", FileAccess.file_exists("res://models/swap/office_bookshelf.glb"))
	_check("office_coatstand.glb exists", FileAccess.file_exists("res://models/swap/office_coatstand.glb"))

	# Layout / solids.
	_check("board table area blocks", game.tower_blocked(Vector3(-0.8, 0, 0.0)))
	_check("open floor is not blocked", not game.tower_blocked(Vector3(6, 0, 0)))
	_check("wall edge is blocked", game.tower_blocked(Vector3(0, 0, 14.8)))
	var all_clear := true
	for z in game.zombies:
		if game.tower_blocked((z as Zombie).global_position):
			all_clear = false
	_check("no zombie spawned inside furniture", all_clear)

	# Hiders crouch by furniture.
	var near_furniture := 0
	for i in range(mini(6, game.zombies.size())):
		if _solid_dist((game.zombies[i] as Zombie).global_position, game._tower_solids) < 2.0:
			near_furniture += 1
	_check("hiders crouch by furniture", near_furniture >= 4)

	# Hider wakes.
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

	# Floor 5 stairwell locked.
	game.player.position = Vector3(13.5, 0.2, 0.0)
	game._tower_tick(0.1)
	_check("floor 5 prompt shows", game._prompt_label.visible and game._prompt_label.text.begins_with("FLOOR 5"))
	_check("floor 5 prompt has no action", game._prompt_action == "")
	game._do_prompt_action()
	_check("floor 5 prompt changes nothing", game.state == "tower")
	game.player.position = Vector3(0, 0.2, 0.0)
	game._tower_tick(0.1)
	_check("floor 5 prompt hides when walking away", not game._prompt_label.visible)

	# Clear floor.
	game._exit_tower()
	_check("exit blocked before clear", game.state == "tower")
	game.save_data["tower_floor"] = 3
	var tokens_before := int(game.save_data["tokens"])
	var dead: Array = []
	for z in game.zombies:
		dead.append(z)
	for z in dead:
		(z as Zombie).take_damage(99999.0, false)
	_check("all floor 4 zombies dead", game.zombies.is_empty())
	game._tower_tick(0.1)
	_check("floor marked cleared", game._tower_cleared)
	_check("tower_floor saved as 4", int(game.save_data.get("tower_floor", 0)) == 4)
	_check("first-clear bonus paid (+150)", int(game.save_data["tokens"]) - tokens_before == TowerData.CLEAR_BONUS)
	_check("banner names the clear", game._banner.text.begins_with("FLOOR 4 CLEAR!"))
	game.player.position = Vector3(0, 0.2, -13.0)
	game._tower_tick(0.1)
	_check("stairwell prompt shows after clear", game._prompt_label.visible and game._prompt_action == "exit_tower")

	game.queue_free()
	await process_frame

	# Town door prompt.
	GameSave.launch_level = Levels.TOWN_INDEX
	GameSave.launch_run = {}
	var town := Game.new()
	root.add_child(town)
	await process_frame
	await process_frame
	_check("town boots in roam", town.state == "roam")
	var door := TownReal.TOWER_POS + Vector3(0, 0, 5.6)
	town.save_data["tower_floor"] = 3
	town.player.position = door
	town._roam_tick(0.1)
	_check("door prompt names floor 4 after floor 3 cleared", town._prompt_label.visible and town._prompt_label.text.contains("FLOOR 4"))
	town.save_data["tower_floor"] = 4
	town._roam_tick(0.1)
	_check("door prompt names floor 5 after floor 4 cleared (floor 5 now built)", town._prompt_label.visible and town._prompt_label.text.contains("FLOOR 5"))
	town.queue_free()
	await process_frame

	print("floor4_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
