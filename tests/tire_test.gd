# Tire-pile test: proves the Kilnz GLB loads, has real torus geometry, and is
# wired into the game scene with its invisible collision anchor intact.
# Run: godot --headless --path ~/workspace/zcorpse --script res://tests/tire_test.gd
extends SceneTree

var _failures := 0

func _check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		_failures += 1
		print("FAIL: ", label)

func _count_mesh_instances(node: Node) -> Array:
	var out: Array = []
	for c in node.get_children():
		if c is MeshInstance3D:
			out.append(c)
		out.append_array(_count_mesh_instances(c))
	return out

func _triangles(node: Node) -> int:
	var total := 0
	for mi in _count_mesh_instances(node):
		var m: Mesh = mi.mesh
		if m != null:
			for s in range(m.get_surface_count()):
				total += m.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
	return total

func _init() -> void:
	# --- 1. GLB loads as a PackedScene ---
	var glb := load("res://models/tire-pile.glb") as PackedScene
	_check(glb != null, "tire-pile.glb loads as PackedScene")
	if glb == null:
		quit(1)
		return
	var inst: Node = glb.instantiate()
	_check(inst != null, "tire-pile.glb instantiates")
	root.add_child(inst)
	var meshes := _count_mesh_instances(inst)
	_check(meshes.size() == 3, "tire GLB has 3 meshes (got %d)" % meshes.size())
	_check(_triangles(inst) == 1728, "tire GLB has 1728 triangles (got %d)" % _triangles(inst))
	var aabb := AABB()
	for mi in meshes:
		# get_aabb() is local to the mesh; compose with the mesh's own
		# transform (parent pile root sits at origin) for pile-space bounds.
		var local_aabb: AABB = (mi as MeshInstance3D).get_aabb()
		aabb = aabb.merge((mi as MeshInstance3D).transform * local_aabb)
	# Pile is ~0.76 wide (2 x 0.38 outer radius) and ~0.8 tall (3 tires).
	_check(aabb.size.x > 0.70 and aabb.size.x < 0.85, "tire pile width ~0.76 (got %.2f)" % aabb.size.x)
	_check(aabb.size.y > 0.70 and aabb.size.y < 0.90, "tire pile height ~0.8 (got %.2f)" % aabb.size.y)
	inst.queue_free()

	# --- 2. Game scene builds tire piles from the GLB ---
	var game_scene := load("res://game.tscn") as PackedScene
	_check(game_scene != null, "game.tscn loads")
	if game_scene == null:
		quit(1)
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	# Tire anchors are the only invisible anchors with a cylinder shape
	# (fence/shack/car anchors are boxes); count only those.
	var pile_count := 0
	var anchor_count := 0
	var junk_cameras := 0
	var stack: Array = [game]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh == null:
			for c in n.get_children():
				if c is StaticBody3D:
					for g in c.get_children():
						if g is CollisionShape3D and (g as CollisionShape3D).shape is CylinderShape3D:
							anchor_count += 1
							break
					break
		if n.name == "Tire1":
			pile_count += 1
		if n.name == "untitled":
			for c in n.get_children():
				if c is Camera3D:
					junk_cameras += 1
	_check(pile_count >= 1, "at least 1 Kilnz tire pile in the game scene (got %d)" % pile_count)
	_check(anchor_count >= 1, "at least 1 invisible collision anchor (got %d)" % anchor_count)
	_check(anchor_count == pile_count, "anchors match piles (%d vs %d)" % [anchor_count, pile_count])
	_check(junk_cameras == 0, "no Kilnz default cameras left in tire piles (got %d)" % junk_cameras)

	print("TIRE TEST: %d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)
