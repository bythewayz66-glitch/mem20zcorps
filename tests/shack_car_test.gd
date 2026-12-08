# Shack + car test: proves the Kilnz shack and the sedan GLBs are wired in
# with invisible collision anchors, the roof pitch, windows/bongs/light
# intact, and the sedan colour variants plus the wrecked tilt.
# Run: godot --headless --path ~/workspace/zcorpse --script res://tests/shack_car_test.gd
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

func _by_name(node: Node, target: String) -> Node:
	for mi in _mesh_list(node):
		if mi.name == target:
			return mi
	return null

func _anchors(node: Node) -> int:
	var n := 0
	for mi in _mesh_list(node):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			for c in m.get_children():
				if c is StaticBody3D:
					n += 1
					break
	return n

func _glb_roots(game: Node, meshes: int, tris: int, prefix := "untitled") -> Array:
	var out: Array = []
	var stack: Array = [game]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if (n.name == prefix or String(n.name).begins_with(prefix)) and _mesh_list(n).size() == meshes and _triangles(n) == tris:
			out.append(n)
	return out

func _color_close(a: Color, b: Color, eps: float = 0.005) -> bool:
	return absf(a.r - b.r) < eps and absf(a.g - b.g) < eps and absf(a.b - b.b) < eps

func _albedo(mi: MeshInstance3D) -> Color:
	var m := mi.mesh
	if m == null:
		return Color(-1, -1, -1)
	var mat := m.surface_get_material(0) as StandardMaterial3D
	if mat == null:
		return Color(-1, -1, -1)
	return mat.albedo_color

func _test_yard() -> void:
	GameSave.launch_level = 0
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	# --- Shack (v2: 43 meshes, 516 tris) ---
	var shacks := _glb_roots(game, 43, 516)
	_check(shacks.size() == 1, "yard has 1 Kilnz shack (got %d)" % shacks.size())
	if shacks.size() == 1:
		var glb: Node = shacks[0]
		var shack_root: Node = glb.get_parent()
		_check(_anchors(shack_root) == 6, "shack has 6 invisible wall anchors (got %d)" % _anchors(shack_root))
		var rb := _by_name(glb, "RoofBack") as MeshInstance3D
		var rf := _by_name(glb, "RoofFront") as MeshInstance3D
		_check(rb != null and is_equal_approx(rb.rotation.x, deg_to_rad(20.0)), "roof back slab pitched +20 deg")
		_check(rf != null and is_equal_approx(rf.rotation.x, deg_to_rad(-20.0)), "roof front slab pitched -20 deg")
		# v2 detail: chimney, ajar door, shutters, railing, steps, trim.
		_check(_by_name(glb, "Chimney") != null, "shack v2 has a chimney")
		_check(_by_name(glb, "ChimneyCap") != null, "shack v2 has a chimney cap")
		var door := _by_name(glb, "Door") as MeshInstance3D
		_check(door != null and is_equal_approx(door.rotation.y, deg_to_rad(35.0)), "shack v2 door is ajar (35 deg)")
		var shutters := 0
		var balusters := 0
		var rails := 0
		var steps := 0
		for mi in _mesh_list(glb):
			var nm := (mi as MeshInstance3D).name
			if nm.begins_with("Shutter"):
				shutters += 1
			if nm.begins_with("Baluster"):
				balusters += 1
			if nm.begins_with("Rail"):
				rails += 1
			if nm.begins_with("Step"):
				steps += 1
		_check(shutters == 4, "shack v2 has 4 shutters (got %d)" % shutters)
		_check(balusters == 4, "shack v2 has 4 balusters (got %d)" % balusters)
		_check(rails == 2, "shack v2 has 2 porch rails (got %d)" % rails)
		_check(steps == 2, "shack v2 has 2 porch steps (got %d)" % steps)
		_check(_by_name(glb, "SignBoard") != null, "shack v2 has a sign board")
		_check(_by_name(glb, "Fascia") != null, "shack v2 has a fascia")
		var windows := 0
		var bongs := 0
		for mi in _mesh_list(shack_root):
			var p := (mi as MeshInstance3D).position
			# Code windows are 1.4 wide; the v2 shutters sit at the same
			# y/z but are only 0.5 wide, so check the width too.
			if is_equal_approx(p.z, 3.16) and is_equal_approx(p.y, 2.4) and is_equal_approx((mi as MeshInstance3D).get_aabb().size.x, 1.4):
				windows += 1
			if is_equal_approx(p.y, 1.28) and (mi as MeshInstance3D).mesh is CylinderMesh:
				bongs += 1
		_check(windows == 2, "shack keeps its 2 warm windows (got %d)" % windows)
		_check(bongs == 3, "shack keeps its 3 bongs (got %d)" % bongs)
		_check(game._porch_lights.size() >= 1, "porch light still registered")
	# --- Blue sedan (1 mesh, 39191 tris, scaled 0.3) ---
	var cars := _glb_roots(game, 1, 39191, "sedan-")
	_check(cars.size() == 1, "yard has 1 sedan (got %d)" % cars.size())
	if cars.size() == 1:
		var glb: Node = cars[0]
		var car_root: Node = glb.get_parent()
		_check(_anchors(car_root) == 2, "car has 2 invisible anchors (got %d)" % _anchors(car_root))
		_check(String(car_root.get_meta("sedan_variant")) == "blue", "yard sedan is blue (got %s)" % str(car_root.get_meta("sedan_variant")))
		_check(_by_name(glb, "Sedan") != null, "sedan GLB carries the Sedan mesh")
		_check((glb as Node3D).scale.is_equal_approx(Vector3(0.3, 0.3, 0.3)), "sedan is scaled 0.3 (got %s)" % str((glb as Node3D).scale))
		var lights := 0
		for mi in _mesh_list(car_root):
			if is_equal_approx((mi as MeshInstance3D).position.z, 2.36):
				lights += 1
		_check(lights == 2, "blue sedan keeps its 2 headlights (got %d)" % lights)
		_check(is_equal_approx((car_root as Node3D).rotation.z, 0.0), "blue sedan is not tilted")
	game.queue_free()
	await process_frame

func _test_road() -> void:
	var road_idx := -1
	for i in range(Levels.count()):
		if String(Levels.get_level(i)["layout"]) == "road":
			road_idx = i
			break
	_check(road_idx >= 0, "road level found (index %d)" % road_idx)
	if road_idx < 0:
		return
	GameSave.launch_level = road_idx
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var cars := _glb_roots(game, 1, 39191, "sedan-")
	_check(cars.size() == 3, "road has 3 wrecked sedans (got %d)" % cars.size())
	var variants: Array = []
	var tilted := 0
	var lights := 0
	for glb in cars:
		var car_root: Node = (glb as Node).get_parent()
		variants.append(String(car_root.get_meta("sedan_variant")))
		if is_equal_approx((car_root as Node3D).rotation.z, 0.28):
			tilted += 1
		for mi in _mesh_list(car_root):
			if is_equal_approx((mi as MeshInstance3D).position.z, 2.36):
				lights += 1
	_check(variants.has("red") and variants.has("blue") and variants.has("purple"), "road wrecks are red, blue and purple (got %s)" % str(variants))
	_check(tilted == 3, "all 3 wrecked sedans tilted (got %d)" % tilted)
	_check(lights == 0, "wrecked sedans have no headlights (got %d)" % lights)
	game.queue_free()
	await process_frame

func _init() -> void:
	for spec in [["shack", "res://models/shack.glb", 43, 516], ["car-blue", "res://models/car-blue.glb", 6, 408], ["car-red", "res://models/car-red.glb", 6, 408]]:
		var glb := load(spec[1]) as PackedScene
		_check(glb != null, "%s loads as PackedScene" % spec[0])
		if glb == null:
			continue
		var inst: Node = glb.instantiate()
		root.add_child(inst)
		_check(_mesh_list(inst).size() == spec[2], "%s has %d meshes (got %d)" % [spec[0], spec[2], _mesh_list(inst).size()])
		_check(_triangles(inst) == spec[3], "%s has %d triangles (got %d)" % [spec[0], spec[3], _triangles(inst)])
		inst.queue_free()
		await process_frame
	await _test_yard()
	await _test_road()
	print("SHACK+CAR TEST: %d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)
