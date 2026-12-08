extends SceneTree
## Headless checks for the Gorethax boss (v1.6.0).
## Sketchfab import by Atahan3D (CC-BY) — NOT a Kilnz model: one static
## mesh, no animations, no camera/light nodes. Boss of Level 1 (yard)
## only: wave 5 and every 5th wave after that. Run: timeout 180 godot
## --headless --path ~/workspace/zcorpse --script res://tests/boss_test.gd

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


func _count_tokens(game: Game) -> int:
	var n := 0
	for c in game.get_children():
		if c is Token:
			n += 1
	return n


func _init() -> void:
	# 1. The Gorethax GLB loads as one big textured mesh, nothing else.
	var glb := load("res://models/gorethax.glb") as PackedScene
	_check("gorethax GLB loads", glb != null)
	var inst := (glb.instantiate() as Node3D) if glb != null else null
	var meshes := _walk_meshes(inst) if inst != null else []
	_check("gorethax GLB: 1 mesh", meshes.size() == 1)
	var tris := 0
	if meshes.size() == 1:
		tris = _tris((meshes[0] as MeshInstance3D).mesh)
	_check("gorethax GLB: 310507 tris", tris == 310507)
	_check("gorethax GLB: over 300k tris", tris > 300000)
	var mat: Material = null
	if meshes.size() == 1:
		mat = (meshes[0] as MeshInstance3D).mesh.surface_get_material(0)
	_check("gorethax mesh has a material", mat != null)
	_check("gorethax material keeps its baked texture",
		mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null)
	_check("gorethax GLB: no camera/light nodes", inst != null and not _has_light_or_cam(inst))
	if inst != null:
		inst.queue_free()

	# 2. Boss-wave rules are yard-only, wave 5 and every 5th after.
	_check("wave 5 yard is a boss wave", Boss.is_boss_wave(5, "yard"))
	_check("wave 4 yard is not a boss wave", not Boss.is_boss_wave(4, "yard"))
	_check("wave 10 yard is a boss wave", Boss.is_boss_wave(10, "yard"))
	_check("wave 15 yard is a boss wave", Boss.is_boss_wave(15, "yard"))
	_check("wave 5 front is not a boss wave", not Boss.is_boss_wave(5, "front"))
	_check("wave 5 street is not a boss wave", not Boss.is_boss_wave(5, "street"))
	_check("appearance 1 HP is 2000", is_equal_approx(Boss.hp_for(1), 2000.0))
	_check("appearance 2 HP is 3000", is_equal_approx(Boss.hp_for(2), 3000.0))
	_check("appearance 3 HP is 4000", is_equal_approx(Boss.hp_for(3), 4000.0))

	# 3. A live boss builds the GLB mesh, feet on the ground, boss stats.
	var b := Boss.new()
	root.add_child(b)
	await process_frame
	await process_frame
	b.setup(1)
	_check("boss scale is 2.5x", is_equal_approx(b.scale.y, 2.5))
	_check("boss HP is 2000", is_equal_approx(b.max_hp, 2000.0) and is_equal_approx(b.hp, 2000.0))
	_check("boss speed is 1.0 (slower than a zombie)", is_equal_approx(b.speed, 1.0))
	_check("boss player damage is 35", is_equal_approx(b.damage, 35.0))
	_check("boss token drop is 50", b.token_drop == 50)
	_check("boss score value is 1000", b.score_value == 1000)
	_check("boss mesh instance exists", b._mesh != null)
	_check("boss mesh sits feet-on-ground (lift 0.89)",
		b._mesh != null and is_equal_approx(b._mesh.get_parent().position.y, 0.89))
	_check("boss head height scales with scale",
		is_equal_approx(b.head_height(), b.global_position.y + 0.78 * b.scale.y))

	# 4. Damage: headshots double, lethal damage kills and tips him over.
	b.take_damage(100.0, true)
	_check("headshot deals double damage", is_equal_approx(b.hp, 1800.0))
	b.take_damage(100.0, false)
	_check("body shot deals single damage", is_equal_approx(b.hp, 1700.0))
	# GDScript lambdas capture locals by value, so box the flag in an array.
	var died := [false]
	b.died.connect(func(_bb: Boss) -> void: died[0] = true)
	b.take_damage(9999.0, false)
	_check("lethal damage kills the boss", not b.is_alive())
	_check("boss emits died on death", died[0])
	b._process(0.7)
	_check("death fall tips the boss flat", is_equal_approx(b.rotation.x, -PI * 0.5))
	_check("death fall sinks the boss", is_equal_approx(b.position.y, -0.25))
	b.queue_free()

	# 5. Game integration: wave 4 yard has no boss; wave 5 spawns him and
	# killing him drops exactly 50 tokens and hides the boss bar.
	GameSave.launch_level = 0
	GameSave.launch_run = {}
	var game := Game.new()
	root.add_child(game)
	await process_frame
	await process_frame
	_check("game starts on the yard level", String(game.level["layout"]) == "yard")
	game.start_wave(4)
	await process_frame
	_check("no boss on wave 4", game.boss == null)
	_check("boss bar hidden on wave 4", not game._boss_box.visible)
	game.start_wave(5)
	await process_frame
	_check("boss spawns on wave 5", game.boss != null and game.boss.is_alive())
	_check("boss bar visible on wave 5", game._boss_box.visible)
	_check("boss bar shows full 2000 HP",
		is_equal_approx(game._boss_bar.max_value, 2000.0) and is_equal_approx(game._boss_bar.value, 2000.0))
	_check("spawned boss HP is 2000", game.boss != null and is_equal_approx(game.boss.hp, 2000.0))
	var tokens_before := _count_tokens(game)
	var score_before := game.score
	game.boss.take_damage(99999.0, false)
	await process_frame
	_check("boss is gone after death", game.boss == null)
	_check("boss death drops exactly 50 tokens", _count_tokens(game) - tokens_before == 50)
	_check("boss death pays 1000 score + 100 x wave bonus",
		game.score - score_before == 1000 + 100 * 5)
	_check("boss bar hidden after death", not game._boss_box.visible)
	game.queue_free()

	print("boss_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
