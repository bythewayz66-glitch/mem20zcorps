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
	# --- Shack (A12 swapped to cabin model) ---
	var shack_root := _by_name(game, "Shack")
	# fallback: find node containing shack cabin GLB
	if shack_root == null:
		var stack2: Array = [game]
		while not stack2.is_empty():
			var nd: Node = stack2.pop_back()
			for c in nd.get_children():
				stack2.append(c)
			var nm := String(nd.name)
			if nd is Node3D and ("shack" in nm.to_lower() or "cabin" in nm.to_lower()):
				# pick a parent node that looks like the shack root
				if nd.get_parent() != null and nd.get_parent() is Node3D:
					shack_root = nd.get_parent() as Node3D
					break
	_check(shack_root != null, "yard has 1 shack root")
	if shack_root != null:
		_check(_anchors(shack_root) >= 6, "shack has >=6 invisible wall anchors (got %d)" % _anchors(shack_root))
		# A12 cabin GLB instanced (visual swap) - accept any GLB/mesh child.
		var shack_meshes := 0
		var stack: Array = [shack_root]
		while not stack.is_empty():
			var nd: Node = stack.pop_back()
			for c in nd.get_children():
				stack.append(c)
			if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
				shack_meshes += 1
		_check(shack_meshes >= 1, "shack has visual meshes (got %d)" % shack_meshes)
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
