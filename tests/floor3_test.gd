extends SceneTree
## Headless checks for tower floor 3 (v1.14.0): Opencode Inc security
## floor — 25 security guards (fastest zombie type, 8 hiders in lockers /
## break room) + 1 guard captain in the security office (~3x employee HP),
## security decor GLBs, Floor 4 stairwell locked, +150 tokens first clear
## only, and the world map still lists only the 6 map levels.
## Run: timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/floor3_test.gd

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
	_check("Levels has 12 entries (floor 5 added)", Levels.count() == 12)
	_check("TOWER_F3_INDEX is 8", Levels.TOWER_F3_INDEX == 8)
	var f3l := Levels.get_level(Levels.TOWER_F3_INDEX)
	_check("floor 3 level layout is tower", String(f3l["layout"]) == "tower")
	_check("floor 3 level half is 15", float(f3l["half"]) == 15.0)
	var f3 := TowerData.floor_def(3)
	_check("floor 3 def exists", not f3.is_empty())
	_check("floor 3 has 25 zombies (guards)", int(f3.get("count", 0)) == 25)
	_check("floor 3 has 8 hiders", int(f3.get("hiders", 0)) == 8)
	_check("floor 3 kind is security", String(f3.get("kind", "")) == "security")
	_check("security hp mul is 1.252", is_equal_approx(TowerData.SECURITY_HP_MUL, 1.252))
	_check("security speed mul is 1.15", is_equal_approx(TowerData.SECURITY_SPEED_MUL, 1.15))
	_check("security dmg mul is 1.222", is_equal_approx(TowerData.SECURITY_DMG_MUL, 1.222))
	_check("security score is 125", TowerData.SECURITY_SCORE == 125)
	_check("captain hp mul is 3.0", is_equal_approx(TowerData.CAPTAIN_HP_MUL, 3.0))
	_check("captain speed mul is 1.15", is_equal_approx(TowerData.CAPTAIN_SPEED_MUL, 1.15))
	_check("captain dmg mul is 1.778", is_equal_approx(TowerData.CAPTAIN_DMG_MUL, 1.778))
	_check("captain score is 200", TowerData.CAPTAIN_SCORE == 200)
	_check("next floor after 1 is 2", TowerData.next_enterable_floor(1) == 2)
	_check("next floor after 2 is 3", TowerData.next_enterable_floor(2) == 3)
	_check("next floor after 3 is 4 (floor 4 now built)", TowerData.next_enterable_floor(3) == 4)
	_check("clear bonus is 150", TowerData.CLEAR_BONUS == 150)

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
	_check("employee speed is 1.87", is_equal_approx(emp_sp, 1.87))
	_check("employee damage is 9", is_equal_approx(emp_dmg, 9.0))
	f1game.queue_free()
	await process_frame

	# Exec baseline: boot floor 2 to compare speed.
	GameSave.launch_level = Levels.TOWER_F2_INDEX
	GameSave.launch_run = {}
	var f2game := Game.new()
	root.add_child(f2game)
	await process_frame
	await process_frame
	var exec_sp := 0.0
	if not f2game.zombies.is_empty():
		exec_sp = (f2game.zombies[0] as Zombie).speed
	_check("exec speed is 0.85x employee (slower)", is_equal_approx(exec_sp, emp_sp * 0.85))
	f2game.queue_free()
	await process_frame

	# Boot floor 3.
	GameSave.launch_level = Levels.TOWER_F3_INDEX
	GameSave.launch_run = {}
	var game := Game.new()
	root.add_child(game)
	await process_frame
	await process_frame

	_check("game state is tower", game.state == "tower")
	_check("26 zombies spawned (25 guards + 1 captain)", game.zombies.size() == 26)
	var dormant := 0
	var guard_count := 0
	var captain_count := 0
	var guard_hp := 0.0
	var guard_sp := 0.0
	var guard_dmg := 0.0
	var captain_hp := 0.0
	var captain_sp := 0.0
	var captain_dmg := 0.0
	for z in game.zombies:
		var zz := z as Zombie
		if zz.dormant:
			dormant += 1
		var is_captain := zz.get_node_or_null("CaptainBarL") != null
		var is_guard := zz.get_node_or_null("SecurityBadge") != null
		if is_captain:
			captain_count += 1
			captain_hp = zz.max_hp
			captain_sp = zz.speed
			captain_dmg = zz.damage
		elif is_guard:
			guard_count += 1
			if guard_hp == 0.0:
				guard_hp = zz.max_hp
				guard_sp = zz.speed
				guard_dmg = zz.damage
	# Hiders are dormant at spawn (some may wake if near player spawn).
	_check("hiders dormant at spawn (some may wake)", dormant > 0 and dormant <= 8)
	_check("25 guards spawned", guard_count == 25)
	_check("1 captain spawned", captain_count == 1)
	_check("guard hp is ~72 (1.252x employee)", is_equal_approx(guard_hp, emp_hp * 1.252))
	_check("guard speed is ~2.15", is_equal_approx(guard_sp, 2.1505))
	_check("guard damage is ~11", is_equal_approx(guard_dmg, 10.998))
	_check("guard speed is fastest (faster than employee)", guard_sp > emp_sp)
	_check("guard speed is fastest (faster than exec)", guard_sp > exec_sp)
	_check("captain hp is ~172.5 (3x employee)", is_equal_approx(captain_hp, emp_hp * 3.0))
	_check("captain hp is ~3x employee (ratio)", is_equal_approx(captain_hp / emp_hp, 3.0))
	_check("captain speed is guard-like", is_equal_approx(captain_sp, guard_sp))
	_check("captain damage is heavier than guards", captain_dmg > guard_dmg)
	_check("captain damage is ~16", is_equal_approx(captain_dmg, 16.002))
	_check("guard score is 125 (between 100 and 150)", guard_count > 0 and (game.zombies[0] as Zombie).score_value == 125)
	# Find a guard score/captain score from actual nodes.
	var cap_score := 0
	var guard_score := 0
	for z in game.zombies:
		var zz := z as Zombie
		if zz.get_node_or_null("CaptainBarL") != null:
			cap_score = zz.score_value
		elif zz.get_node_or_null("SecurityBadge") != null:
			guard_score = zz.score_value
	_check("guard score is 125", guard_score == 125)
	_check("captain score is 200 (above exec 150)", cap_score == 200)
	_check("wave label names floor 3", game._wave_label.text == "OPENCODE INC — FLOOR 3")
	_check("left label counts 26", game._left_label.text == "ZOMBIES: 26")
	_check("player spawns at the south door", game.player.position.z >= 13.0)
	_check("fade rect exists", game._fade_rect != null)

	# Decor GLBs present (files on disk).
	_check("security_camera.glb exists", FileAccess.file_exists("res://models/swap/security_camera.glb"))
	_check("security_monitor_bank.glb exists", FileAccess.file_exists("res://models/swap/security_monitor_bank.glb"))
	_check("security_cctv_camera.glb exists", FileAccess.file_exists("res://models/swap/security_cctv_camera.glb"))
	_check("security_body_scanner.glb exists", FileAccess.file_exists("res://models/swap/security_body_scanner.glb"))
	_check("security_turnstile.glb exists", FileAccess.file_exists("res://models/swap/security_turnstile.glb"))
	_check("security_locker.glb exists", FileAccess.file_exists("res://models/swap/security_locker.glb"))
	_check("security_light.glb exists", FileAccess.file_exists("res://models/swap/security_light.glb"))

	# Decor placed in scene.
	var has_locker := false
	var has_scanner := false
	var has_turnstile := false
	var has_monitor := false
	var has_cctv := false
	var has_sec_cam := false
	var has_sec_light := false
	var has_office_desk := false
	for c in game.get_children():
		var nm := String(c.name)
		if nm == "SecurityLocker":
			has_locker = true
		elif nm == "BodyScannerCheckpoint":
			has_scanner = true
		elif nm == "SecurityTurnstile":
			has_turnstile = true
		elif nm == "CCTVMonitorBank" or nm == "DeskMonitor" or nm == "SecurityOfficeMonitor":
			has_monitor = true
		elif nm == "CCTVCamera":
			has_cctv = true
		elif nm == "SecurityCameraEntry" or nm == "SecurityCameraWest":
			has_sec_cam = true
		elif nm == "SecurityLight":
			has_sec_light = true
		elif nm == "SecurityOfficeDesk":
			has_office_desk = true
	_check("locker placed in scene", has_locker)
	_check("body scanner checkpoint placed", has_scanner)
	_check("turnstile placed in scene", has_turnstile)
	_check("monitor bank placed in scene", has_monitor)
	_check("CCTV camera placed in scene", has_cctv)
	_check("security camera placed in scene", has_sec_cam)
	_check("security light placed in scene", has_sec_light)
	_check("security office desk placed", has_office_desk)

	# Solids / layout.
	_check("locker blocks (collision)", game.tower_blocked(Vector3(-13.6, 0, 4.0)))
	_check("security office desk blocks", game.tower_blocked(Vector3(-10.5, 0, -10.5)))
	_check("open floor is not blocked", not game.tower_blocked(Vector3(0, 0, 0)))
	_check("wall edge is blocked", game.tower_blocked(Vector3(0, 0, 14.8)))
	var all_clear := true
	for z in game.zombies:
		if game.tower_blocked((z as Zombie).global_position):
			all_clear = false
	_check("no zombie spawned inside furniture", all_clear)

	# Hiders crouch by lockers/break room: at least 5 of the first 8 spawned
	# (the hiders) within 2.0 m of a solid or anchor-adjacent area.
	var near_furniture := 0
	for i in range(mini(8, game.zombies.size())):
		if _solid_dist((game.zombies[i] as Zombie).global_position, game._tower_solids) < 2.0:
			near_furniture += 1
	_check("hiders crouch by lockers/break room furniture", near_furniture >= 5)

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

	# Floor 4 stairwell door is locked: prompt shows, nothing happens.
	game.player.position = Vector3(13.5, 0.2, 0.0)
	game._tower_tick(0.1)
	_check("floor 4 prompt shows", game._prompt_label.visible and game._prompt_label.text.begins_with("FLOOR 4"))
	_check("floor 4 prompt has no action", game._prompt_action == "")
	game._do_prompt_action()
	_check("floor 4 prompt changes nothing", game.state == "tower")
	game.player.position = Vector3(0, 0.2, 0.0)
	game._tower_tick(0.1)
	_check("floor 4 prompt hides when walking away", not game._prompt_label.visible)

	# Exit is gated until the floor is clear.
	game._exit_tower()
	_check("exit blocked before clear", game.state == "tower")

	# Clear the floor: every zombie dies, bonus pays once, stairwell opens.
	game.save_data["tower_floor"] = 2
	var tokens_before := int(game.save_data["tokens"])
	var dead: Array = []
	for z in game.zombies:
		dead.append(z)
	for z in dead:
		(z as Zombie).take_damage(99999.0, false)
	_check("all floor 3 zombies dead", game.zombies.is_empty())
	game._tower_tick(0.1)
	_check("floor marked cleared", game._tower_cleared)
	_check("tower_floor saved as 3", int(game.save_data.get("tower_floor", 0)) == 3)
	_check("first-clear bonus paid (+150)", int(game.save_data["tokens"]) - tokens_before == TowerData.CLEAR_BONUS)
	_check("banner names the clear", game._banner.text.begins_with("FLOOR 3 CLEAR!"))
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
	town.save_data["tower_floor"] = 2
	town.player.position = door
	town._roam_tick(0.1)
	_check("door prompt names floor 3 after floor 2 cleared", town._prompt_label.visible and town._prompt_label.text.contains("FLOOR 3"))
	town.save_data["tower_floor"] = 3
	town._roam_tick(0.1)
	_check("door prompt names floor 4 after floor 3 cleared (floor 4 now built)", town._prompt_label.visible and town._prompt_label.text.contains("FLOOR 4"))
	town.player.position = Vector3(0, 0.2, 0)
	town._roam_tick(0.1)
	_check("door prompt hides when walking away", not town._prompt_label.visible)
	town.queue_free()
	await process_frame

	# World map still lists only the 6 map levels.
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

	print("floor3_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
