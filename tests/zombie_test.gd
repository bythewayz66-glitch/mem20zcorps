extends SceneTree
## Headless checks for the Kilnz zombie swap (v1.5.0).
## The zombie keeps its primitive anchors (torso/head/arms/legs) so the
## walk swing, fence attack, death fall and headshot math are unchanged;
## each anchor carries a Kilnz GLB child with the real detail (belt, jaw,
## hands, sleeves, shoes). Run: timeout 120 godot --headless --path
## ~/workspace/zcorpse --script res://tests/zombie_test.gd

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
		# Anchors are MeshInstance3Ds with no mesh; only count real meshes.
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			out.append(n)
	return out


func _find_mesh(root: Node, mesh_name: String) -> MeshInstance3D:
	for m in _walk_meshes(root):
		if m.name == mesh_name:
			return m
	return null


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


func _part_tris(path: String) -> int:
	var glb := load(path) as PackedScene
	if glb == null:
		return -1
	var inst := glb.instantiate() as Node3D
	var total := 0
	for m in _walk_meshes(inst):
		total += _tris(m.mesh)
	inst.queue_free()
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


func _init() -> void:
	# 1. Kilnz part GLBs load with the expected mesh/triangle counts.
	_check("torso GLB: 2 meshes", _walk_meshes((load("res://models/zombie-torso.glb") as PackedScene).instantiate()).size() == 2)
	_check("torso GLB: 24 tris", _part_tris("res://models/zombie-torso.glb") == 24)
	_check("head GLB: 2 meshes", _walk_meshes((load("res://models/zombie-head.glb") as PackedScene).instantiate()).size() == 2)
	_check("head GLB: 540 tris", _part_tris("res://models/zombie-head.glb") == 540)
	_check("arm GLB: 3 meshes", _walk_meshes((load("res://models/zombie-arm.glb") as PackedScene).instantiate()).size() == 3)
	_check("arm GLB: 36 tris", _part_tris("res://models/zombie-arm.glb") == 36)
	_check("leg GLB: 2 meshes", _walk_meshes((load("res://models/zombie-leg.glb") as PackedScene).instantiate()).size() == 2)
	_check("leg GLB: 24 tris", _part_tris("res://models/zombie-leg.glb") == 24)

	# 2. A live zombie builds its Kilnz parts under the animated anchors.
	var z := Zombie.new()
	root.add_child(z)
	await process_frame
	await process_frame
	_check("torso anchor has no primitive mesh", z._torso.mesh == null)
	_check("torso anchor carries 2 GLB meshes", _walk_meshes(z._torso).size() == 2)
	_check("head anchor carries 2 GLB meshes", _walk_meshes(z._head).size() == 2)
	_check("arm L anchor carries 3 GLB meshes", _walk_meshes(z._arm_l).size() == 3)
	_check("arm R anchor carries 3 GLB meshes", _walk_meshes(z._arm_r).size() == 3)
	_check("leg L anchor carries 2 GLB meshes", _walk_meshes(z._leg_l).size() == 2)
	_check("leg R anchor carries 2 GLB meshes", _walk_meshes(z._leg_r).size() == 2)
	_check("no Kilnz camera/light survives under the zombie", not _has_light_or_cam(z))

	# 3. Materials: random shirt/skin ride the overrides; belt/legs stay baked.
	var torso_mesh := _find_mesh(z._torso, "Torso")
	_check("torso mesh gets the shirt material", torso_mesh != null and torso_mesh.material_override == z._torso_mat)
	var belt := _find_mesh(z._torso, "Belt")
	_check("belt keeps its baked pants color", belt != null and belt.material_override == null)
	var head_mesh := _find_mesh(z._head, "Head")
	_check("head mesh gets the skin material", head_mesh != null and head_mesh.material_override == z._skin_mat)
	var jaw := _find_mesh(z._head, "Jaw")
	_check("jaw gets the skin material", jaw != null and jaw.material_override == z._skin_mat)
	var sleeve := _find_mesh(z._arm_l, "Sleeve")
	_check("sleeve gets the shirt material", sleeve != null and sleeve.material_override == z._torso_mat)
	var hand := _find_mesh(z._arm_l, "Hand")
	_check("hand gets the skin material", hand != null and hand.material_override == z._skin_mat)
	var leg_mesh := _find_mesh(z._leg_l, "Leg")
	_check("leg keeps its baked pants color", leg_mesh != null and leg_mesh.material_override == null)
	var shoe := _find_mesh(z._leg_l, "Shoe")
	_check("shoe keeps its baked dark color", shoe != null and shoe.material_override == null)

	# 4. Animation anchors and gameplay geometry are unchanged.
	_check("arm L rest rotation is -0.25", is_equal_approx(z._arm_l.rotation.x, -0.25))
	_check("arm R rest rotation is -0.35", is_equal_approx(z._arm_r.rotation.x, -0.35))
	_check("headshot height is 1.62 * scale", is_equal_approx(z.head_height(), z.global_position.y + 1.62 * z.scale.y))
	_check("zombie scale is in the 0.95-1.10 band", z.scale.y >= 0.95 and z.scale.y <= 1.10)

	# 5. Death fall still tips the whole GLB zombie over.
	z.die()
	z._process(0.7)
	_check("death fall tips the zombie flat", is_equal_approx(z.rotation.x, -PI * 0.5))
	_check("death fall sinks the zombie", is_equal_approx(z.position.y, -0.25))

	print("zombie_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
