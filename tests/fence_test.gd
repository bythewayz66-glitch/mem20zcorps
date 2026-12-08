# Fence test: proves the Kilnz fence GLB is wired into every segment with the
# invisible collision anchor, damage tint, break and repair all intact, and
# that the street layout keeps its solid concrete boxes.
# Run: godot --headless --path ~/workspace/zcorpse --script res://tests/fence_test.gd
extends SceneTree

var _failures := 0

func _check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		_failures += 1
		print("FAIL: ", label)

func _mesh_list(node: Node) -> Array:
	var out: Array = []
	for c in node.get_children():
		if c is MeshInstance3D:
			out.append(c)
		out.append_array(_mesh_list(c))
	return out

func _triangles(node: Node) -> int:
	var total := 0
	for mi in _mesh_list(node):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m != null:
			for s in range(m.get_surface_count()):
				total += m.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
	return total

func _glb_child(anchor: MeshInstance3D) -> Node:
	for c in anchor.get_children():
		if c.name == "untitled":
			return c
	return null

func _make_game() -> Node:
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	return game

func _test_yard() -> void:
	GameSave.launch_level = 0
	var game := _make_game()
	await process_frame
	await process_frame
	var segs: Array = game.fence_segments
	_check(segs.size() == 16, "yard has 16 fence segments (got %d)" % segs.size())
	var glb_ok := 0
	var tint_ok := 0
	var ew_ok := 0
	for seg in segs:
		var anchor: MeshInstance3D = seg["mesh"]
		if anchor.mesh != null:
			continue
		var glb := _glb_child(anchor)
		if glb == null:
			continue
		glb_ok += 1
		var shape_ok := _mesh_list(glb).size() == 7 and _triangles(glb) == 84
		var all_tinted := true
		for mi in _mesh_list(glb):
			if (mi as MeshInstance3D).material_override != seg["mat"]:
				all_tinted = false
		if shape_ok and all_tinted:
			tint_ok += 1
		if int(seg["side"]) >= 2:
			if is_equal_approx((glb as Node3D).rotation.y, PI / 2.0):
				ew_ok += 1
		else:
			if is_equal_approx((glb as Node3D).rotation.y, 0.0):
				ew_ok += 1
	_check(glb_ok == 16, "all 16 yard segments carry the Kilnz GLB (got %d)" % glb_ok)
	_check(tint_ok == 16, "all 16 GLBs have 7 meshes / 84 tris with the segment material (got %d)" % tint_ok)
	_check(ew_ok == 16, "east/west GLBs rotated 90 degrees, north/south unrotated (got %d)" % ew_ok)

	# Damage, break, repair on segment 0.
	var seg0: Dictionary = segs[0]
	var hp0 := float(seg0["hp"])
	var mat: StandardMaterial3D = seg0["mat"]
	game.damage_fence_segment(0, 50.0)
	_check(is_equal_approx(float(seg0["hp"]), hp0 - 50.0), "fence damage reduces HP (%.0f -> %.0f)" % [hp0, float(seg0["hp"])])
	_check(mat.albedo_color.r < 0.32, "fence damage darkens the tint (r=%.2f)" % mat.albedo_color.r)
	game.damage_fence_segment(0, 100000.0)
	_check(bool(seg0["alive"]) == false, "fence segment breaks at 0 HP")
	await process_frame
	var body_gone := false
	for c in (seg0["mesh"] as MeshInstance3D).get_children():
		if c is StaticBody3D and (c as StaticBody3D).collision_layer == 0 and (c as StaticBody3D).collision_mask == 0:
			body_gone = true
	_check(body_gone, "broken segment leaves physics (layer/mask 0)")
	await create_timer(0.7).timeout  # let the break tween finish
	game._repair_fence()
	await process_frame
	var body_back := false
	for c in (seg0["mesh"] as MeshInstance3D).get_children():
		if c is StaticBody3D and (c as StaticBody3D).collision_layer == 1 and (c as StaticBody3D).collision_mask == 1:
			body_back = true
	_check(body_back, "repaired segment returns to physics (layer/mask 1)")
	_check(bool(seg0["alive"]) == true, "repair revives the segment")
	_check(is_equal_approx(float(seg0["hp"]), float(seg0["max_hp"])), "repair refills HP to max")
	_check(mat.albedo_color == Color(0.32, 0.22, 0.13), "repair resets the wood color")
	_check(is_equal_approx((seg0["mesh"] as MeshInstance3D).rotation.x, 0.0), "repair stands the segment back up")
	_check((seg0["mesh"] as MeshInstance3D).position == seg0["pos"], "repair restores the segment position")
	game.queue_free()
	await process_frame

func _test_street() -> void:
	var street_idx := -1
	for i in range(Levels.count()):
		if String(Levels.get_level(i)["layout"]) == "street":
			street_idx = i
			break
	_check(street_idx >= 0, "street level found (index %d)" % street_idx)
	if street_idx < 0:
		return
	GameSave.launch_level = street_idx
	var game := _make_game()
	await process_frame
	await process_frame
	var segs: Array = game.fence_segments
	_check(segs.size() == 16, "street has 16 fence segments (got %d)" % segs.size())
	var solid := 0
	var no_glb := 0
	for seg in segs:
		var anchor: MeshInstance3D = seg["mesh"]
		if anchor.mesh != null:
			solid += 1
		if _glb_child(anchor) == null:
			no_glb += 1
	_check(solid == 16, "street segments keep their solid concrete boxes (got %d)" % solid)
	_check(no_glb == 16, "street segments carry no wooden GLB (got %d)" % no_glb)
	game.queue_free()
	await process_frame

func _init() -> void:
	# GLB-level shape check first (same numbers as the CLI validate).
	var glb := load("res://models/fence-segment.glb") as PackedScene
	_check(glb != null, "fence-segment.glb loads as PackedScene")
	if glb != null:
		var inst: Node = glb.instantiate()
		root.add_child(inst)
		_check(_mesh_list(inst).size() == 7, "fence GLB has 7 meshes (got %d)" % _mesh_list(inst).size())
		_check(_triangles(inst) == 84, "fence GLB has 84 triangles (got %d)" % _triangles(inst))
		inst.queue_free()
		await process_frame
	await _test_yard()
	await _test_street()
	print("FENCE TEST: %d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)
