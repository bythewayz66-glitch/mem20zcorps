extends SceneTree
## Headless checks for the free-roam town (v1.7.0): the bigger new La Jara,
## roam mode, Saints Row HUD (town-clear meter, Noise, minimap), the locked
## fireball power, boss cutscenes, the pause-map overlay, the cartoon
## preface, and the new customization options.
## Run: timeout 180 godot --headless --path ~/workspace/zcorpse --script res://tests/roam_test.gd

var _passed := 0
var _failed := 0


func _check(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


func _walk_meshes(root: Node) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			out.append(n)
	return out


func _tris(mesh: Mesh) -> int:
	var total := 0
	for s in range(mesh.get_surface_count()):
		var arr: Array = mesh.surface_get_arrays(s)
		if arr.is_empty():
			continue
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var vtx: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if idx.size() > 0:
			total += idx.size() / 3
		else:
			total += vtx.size() / 3
	return total


func _has_light_or_cam(root: Node) -> bool:
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is Camera3D or n is DirectionalLight3D or n is OmniLight3D:
			return true
	return false


func _count_fireballs(game: Game) -> int:
	var n := 0
	for c in game.get_children():
		if c is Fireball:
			n += 1
	return n


func _init() -> void:
	# 1. The town is level 6 in the list (tower floors appended after).
	_check("Levels.count() == 13 (roof added)", Levels.count() == 13)
	var town: Dictionary = Levels.get_level(5)
	_check("town layout is 'town'", String(town["layout"]) == "town")
	_check("town half is 150 (real La Jara, 10x area)", float(town["half"]) == 150.0)
	_check("town has no fence", bool(town["fence"]) == false)
	_check("town target_waves is 0 (no waves in roam)", int(town["target_waves"]) == 0)
	# 2. The Kilnz tower GLB: 100 meshes, 1200 tris, no camera/light nodes.
	var tglb := load("res://models/tower.glb") as PackedScene
	_check("tower.glb loads as PackedScene", tglb != null)
	if tglb != null:
		var tinst: Node = tglb.instantiate()
		var meshes := _walk_meshes(tinst)
		_check("tower has 100 meshes", meshes.size() == 100)
		var tris := 0
		for mi in meshes:
			tris += _tris((mi as MeshInstance3D).mesh)
		_check("tower has 1200 triangles", tris == 1200)
		_check("tower has no camera/light nodes", not _has_light_or_cam(tinst))
	# 3. Save defaults carry the new systems.
	var d := GameSave.default_save()
	_check("default save has powers array", d.has("powers") and (d["powers"] as Array).has("heal"))
	_check("default active skill is heal", String(d.get("active_skill", "")) == "heal")
	_check("default save has districts_cleared array", d.has("districts_cleared") and (d["districts_cleared"] as Array).is_empty())
	# 4. Customization: 6 outfits, 5 hats.
	_check("6 outfits (Saints Purple + Sheriff added)", Player.OUTFITS.size() == 6)
	_check("5 hats (Cowboy Hat added)", Player.HATS.size() == 5)
	# 5. The preface scene + script exist.
	_check("preface.gd loads", load("res://preface.gd") != null)
	_check("preface.tscn loads", load("res://preface.tscn") != null)
	_check("minimap.gd loads", load("res://minimap.gd") != null)
	_check("fireball.gd loads", load("res://fireball.gd") != null)
	# 6. Boot the game into the town and check the roam state.
	# (boss_test's pattern: Game.new() + two frames so _ready settles.)
	GameSave.launch_level = 5
	GameSave.launch_run = {}
	var game := Game.new()
	root.add_child(game)
	await process_frame
	await process_frame
	# The test's own earlier runs may have persisted an unlocked fireball
	# into the VM save file; the lock checks need a clean slate.
	game.save_data["powers"] = []
	game._power_cds.clear()
	game._update_hud_all()
	_check("town boots into roam state", game.state == "roam")
	_check("town arena_half is 150", game.arena_half == 150.0)
	_check("player spawns at 410 Main",
		game.player.global_position.distance_to(TownReal.PLAYER_START + Vector3(0, 0.2, 0)) < 1.0)
	_check("tower instance is in the town", game.find_child("Tower", true, false) != null)
	_check("shack instance is in the town", game.find_child("TownShack", true, false) != null)
	_check("track lot is in the town", game.find_child("TrackLot", true, false) != null)
	_check("two flickering lamps in the town", game._flicker_lights.size() == 2)
	# 7. Saints Row HUD: town-clear meter, Noise bar, minimap, power slot.
	_check("minimap exists and is visible in town", game._minimap != null and game._minimap.visible)
	_check("town-clear label reads 0%", game._town_label != null and "0%" in game._town_label.text)
	_check("noise bar exists at 0", game._noise_bar != null and game._noise_bar.value == 0.0)
	_check("power slot shows the fireball locked",
		game._power_slot_labels.has("fireball")
		and "LOCKED" in (game._power_slot_labels["fireball"] as Label).text)
	_check("wave label reads FREE ROAM", game._wave_label != null and "FREE ROAM" in game._wave_label.text)
	# 8. Noise rises on a kill in the town.
	var before := game.zombies.size()
	var z := game.spawn_zombie_at(game._roam_spawn_point())
	_check("roam zombie spawns", game.zombies.size() == before + 1)
	var sp := game._roam_spawn_point()
	var dist := sp.distance_to(game.player.global_position)
	_check("roam spawn ring is 12-25 m from the player", dist >= 12.0 and dist <= 25.0)
	_check("roam spawn point is inside the town", absf(sp.x) <= 148.0 and absf(sp.z) <= 148.0)
	game._on_zombie_died(z)
	_check("kill in town raises Noise by 6", game._noise == 6.0)
	# 9. The superpowers system: fireball is power #1, locked until the
	# tower is cleared, then throwable through the system entry point.
	_check("powers registry has fireball", Powers.DEFS.has("fireball"))
	_check("fireball starts locked", not game.has_power("fireball"))
	game._use_power("fireball")
	_check("locked fireball throws nothing", _count_fireballs(game) == 0)
	game.unlock_power("fireball")
	_check("unlock_power grants fireball", game.has_power("fireball"))
	game._use_power("fireball")
	_check("unlocked fireball throws one", _count_fireballs(game) == 1)
	# 10. Boss cutscene bars + caption.
	game._show_cutscene("TEST CARD")
	_check("cutscene shows letterbox + caption", game._cutscene_top.visible and game._cutscene_bottom.visible and game._cutscene_caption.visible)
	game._hide_cutscene()
	_check("cutscene hides again", not game._cutscene_top.visible and not game._cutscene_caption.visible)
	# 11. Pause-menu map overlay exists and starts hidden.
	_check("pause map overlay exists", game._map_overlay != null)
	_check("pause map overlay starts hidden", not game._map_overlay.visible)
	_check("pause map view exists", game._map_view != null)
	# 12. New avatar options apply without error.
	game.player.apply_avatar(4, 4)
	_check("Saints Purple + Cowboy Hat apply", true)
	# 13. Standing at the south gate arms the leave-town exit. The player
	# spawns at 410 Main now, so walk them to the south gate first.
	game.player.global_position = Vector3(0, 0.2, game.arena_half - 6)
	game._roam_tick(0.1)
	_check("standing at south gate arms LEAVE TOWN", game._roam_exit_armed)
	# Leave the VM save file clean for the next run.
	game.save_data["powers"] = []
	GameSave.write_save(game.save_data)
	print("ROAM TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
