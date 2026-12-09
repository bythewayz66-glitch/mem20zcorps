extends SceneTree
## Headless checks for tower floor 5 (v1.17.0): Opencode Inc monster
## lair — 20 lab-made monsters + 8 caged monsters (dormant until the
## player gets within 8 m, then they break out), lair decor (cages,
## chains, lab equipment, broken containment, bones, green glow), roof
## door locked until the roof ships, first clear pays +150 tokens and
## unlocks fireball permanently.
## Run: timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/floor5_test.gd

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
	_check("TOWER_F5_INDEX is 11", Levels.TOWER_F5_INDEX == 11)
	_check("TRACK_INDEX is 10 (track remains)", Levels.TRACK_INDEX == 10)
	var f5l := Levels.get_level(Levels.TOWER_F5_INDEX)
	_check("floor 5 level layout is tower", String(f5l["layout"]) == "tower")
	_check("floor 5 level half is 15", float(f5l["half"]) == 15.0)
	var f5 := TowerData.floor_def(5)
	_check("floor 5 def exists", not f5.is_empty())
	_check("floor 5 has 20 zombies", int(f5.get("count", 0)) == 20)
	_check("floor 5 has 8 hiders", int(f5.get("hiders", 0)) == 8)
	_check("floor 5 kind is monster", String(f5.get("kind", "")) == "monster")
	_check("monster hp mul is 4.348", is_equal_approx(TowerData.MONSTER_HP_MUL, 4.348))
	_check("monster speed mul is 0.589", is_equal_approx(TowerData.MONSTER_SPEED_MUL, 0.589))
	_check("monster dmg mul is 3.9", is_equal_approx(TowerData.MONSTER_DMG_MUL, 3.9))
	_check("monster score is 300", TowerData.MONSTER_SCORE == 300)
	_check("next floor after 4 is 5", TowerData.next_enterable_floor(4) == 5)
	_check("next floor after 5 replays 5 (no roof floor entry)", TowerData.next_enterable_floor(5) == 5)
	_check("clear bonus is 150", TowerData.CLEAR_BONUS == 150)

	# Decor GLBs present on disk.
	_check("monster skeleton GLB present", FileAccess.file_exists("res://models/swap/monster_skeleton.glb"))
	_check("monster cage GLB present", FileAccess.file_exists("res://models/swap/monster_cage_skeleton.glb"))
	_check("monster bones GLB present", FileAccess.file_exists("res://models/swap/monster_bones_set.glb"))
	_check("monster containment GLB present", FileAccess.file_exists("res://models/swap/monster_containment_cell.glb"))
	_check("monster stasis tube GLB present", FileAccess.file_exists("res://models/swap/monster_stasis_tube.glb"))
	_check("monster specimen tank GLB present", FileAccess.file_exists("res://models/swap/monster_specimen_tank.glb"))
	_check("monster specimen rack GLB present", FileAccess.file_exists("res://models/swap/monster_specimen_rack.glb"))
	_check("monster bone warrior GLB present", FileAccess.file_exists("res://models/swap/monster_bone_warrior.glb"))

	# Baselines: employee (F1) and board (F4).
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

	GameSave.launch_level = Levels.TOWER_F4_INDEX
	GameSave.launch_run = {}
	var f4game := Game.new()
	root.add_child(f4game)
	await process_frame
	await process_frame
	var board_hp := 0.0
	var board_dmg := 0.0
	var board_sp := 0.0
	if not f4game.zombies.is_empty():
		var bz := f4game.zombies[0] as Zombie
		board_hp = bz.max_hp
		board_dmg = bz.damage
		board_sp = bz.speed
	_check("board hp baseline is ~172.5", is_equal_approx(board_hp, 172.5))
	f4game.queue_free()
	await process_frame

	# Boot floor 5.
	GameSave.launch_level = Levels.TOWER_F5_INDEX
	GameSave.launch_run = {}
	var game := Game.new()
	root.add_child(game)
	await process_frame
	await process_frame

	_check("game state is tower", game.state == "tower")
	_check("20 monsters spawned", game.zombies.size() == 20)
	var dormant := 0
	var monster_count := 0
	var monster_hp := 0.0
	var monster_sp := 0.0
	var monster_dmg := 0.0
	var monster_score := 0
	var dormant_z: Zombie = null
	for z in game.zombies:
		var zz := z as Zombie
		if zz.dormant:
			dormant += 1
			if dormant_z == null:
				dormant_z = zz
		if zz.get_node_or_null("MonsterSkeleton") != null:
			monster_count += 1
			if monster_hp == 0.0:
				monster_hp = zz.max_hp
				monster_sp = zz.speed
				monster_dmg = zz.damage
				monster_score = zz.score_value
	_check("hiders dormant at spawn (8 caged)", dormant > 0 and dormant <= 8)
	_check("all 20 are monster zombies", monster_count == 20)
	_check("monster hp is ~250.0", is_equal_approx(monster_hp, emp_hp * TowerData.MONSTER_HP_MUL))
	_check("monster hp is above board", monster_hp > board_hp)
	_check("monster damage is above board", monster_dmg > board_dmg)
	_check("monster speed is slower than board", monster_sp < board_sp)
	_check("monster score is 300", monster_score == 300)
	_check("monster score is above board score", monster_score > TowerData.BOARD_SCORE)
	_check("wave label names floor 5", game._wave_label.text == "OPENCODE INC — FLOOR 5")
	_check("left label counts 20", game._left_label.text == "ZOMBIES: 20")
	_check("player spawns at the south door", game.player.position.z >= 13.0)
	_check("fade rect exists", game._fade_rect != null)

	# Caged monster wakes when player approaches within 8m.
	if dormant_z != null:
		_check("dormant monster starts dormant", dormant_z.dormant)
		dormant_z._attack_cd = 0.0
		game.player.position = dormant_z.global_position + Vector3(0, 0, 2.0)
		dormant_z._process(0.016)
		_check("caged monster wakes within 8m", not dormant_z.dormant)
	else:
		_check("dormant monster starts dormant", false)
		_check("caged monster wakes within 8m", false)

	# Lair decor present.
	var cage_count := 0
	var has_stasis := false
	var has_tank := false
	var has_rack := false
	var has_cell := false
	var has_bones := false
	var has_warrior := false
	var chain_count := 0
	for c in game.get_children():
		if String(c.name).begins_with("MonsterCage"):
			cage_count += 1
		if String(c.name).begins_with("StasisTube"):
			has_stasis = true
		if String(c.name).begins_with("SpecimenTank"):
			has_tank = true
		if String(c.name).begins_with("SpecimenRack"):
			has_rack = true
		if String(c.name).begins_with("ContainmentCell"):
			has_cell = true
		if String(c.name).begins_with("MonsterBones"):
			has_bones = true
		if c.name == "BoneWarriorStatue":
			has_warrior = true
		if String(c.name).begins_with("ChainLink"):
			chain_count += 1
	_check("8 monster cages placed", cage_count == 8)
	_check("stasis tube placed", has_stasis)
	_check("specimen tank placed", has_tank)
	_check("specimen rack placed", has_rack)
	_check("containment cell placed", has_cell)
	_check("bones decor placed", has_bones)
	_check("bone warrior statue placed", has_warrior)
	_check("chain links placed (code)", chain_count > 20)
	_check("cage blocks", game.tower_blocked(Vector3(-10.5, 0, -9.0)))
	_check("containment cell blocks", game.tower_blocked(Vector3(-12.5, 0, 0.0)))
	_check("central table blocks", game.tower_blocked(Vector3(0.0, 0, 0.0)))

	# Roof door (east wall): locked until cleared, then enters roof (Build 5).
	game.player.position = Vector3(game.arena_half - 1.2, 0, 0)
	game._tower_tick(0.1)
	_check("roof door prompt shown at east door", game._prompt_label.visible and game._prompt_label.text.contains("ROOF"))
	_check("roof door says clear floor 5 first before clear", game._prompt_label.text.contains("CLEAR FLOOR 5 FIRST"))

	# First clear pays +150 tokens and unlocks fireball.
	game.save_data["tower_floor"] = 4
	game.save_data["tokens"] = 10
	game.save_data["powers"] = []
	game._tower_cleared = false
	# Kill all monsters to trigger clear.
	for z in game.zombies.duplicate():
		var zz := z as Zombie
		if is_instance_valid(zz) and zz.is_alive():
			zz.die()
	await process_frame
	await process_frame
	game._tower_tick(0.1)
	_check("floor cleared", game._tower_cleared)
	_check("tower_floor saved as 5", int(game.save_data.get("tower_floor", 0)) == 5)
	_check("first clear pays +150 tokens", int(game.save_data.get("tokens", 0)) >= 160)
	_check("fireball unlocked on first clear", "fireball" in (game.save_data.get("powers", []) as Array))
	_check("banner mentions fireball", game._banner.text.contains("FIREBALL"))
	# Roof door should now offer entry to roof.
	game.player.position = Vector3(game.arena_half - 1.2, 0, 0)
	game._tower_tick(0.1)
	_check("roof door offers ENTER ROOF after clear", game._prompt_label.visible and game._prompt_label.text.contains("ENTER ROOF"))
	_check("roof prompt action is enter_roof", game._prompt_action == "enter_roof")

	# Second clear does not re-award.
	var tokens_after := int(game.save_data.get("tokens", 0))
	game._tower_cleared = false
	game.zombies.clear()
	game._tower_tick(0.1)
	_check("second clear does not add bonus", int(game.save_data.get("tokens", 0)) == tokens_after)
	_check("fireball still unlocked", "fireball" in (game.save_data.get("powers", []) as Array))

	game.queue_free()
	await process_frame

	print("floor5_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
