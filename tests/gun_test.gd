extends SceneTree
## Headless checks for the Kilnz gun swap (v1.5.0).
## The first-person viewmodel gun and the third-person gun in Jesse's
## hands are Kilnz GLBs, swapped per weapon; the muzzle flash moves to
## each gun's muzzle. Run: timeout 120 godot --headless --path
## ~/workspace/zcorpse --script res://tests/gun_test.gd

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
	# 1. Kilnz gun GLBs load with the expected mesh/triangle counts.
	_check("pistol GLB: 4 meshes", _walk_meshes((load("res://models/gun-pistol.glb") as PackedScene).instantiate()).size() == 4)
	_check("pistol GLB: 48 tris", _part_tris("res://models/gun-pistol.glb") == 48)
	_check("shotgun GLB: 4 meshes", _walk_meshes((load("res://models/gun-shotgun.glb") as PackedScene).instantiate()).size() == 4)
	_check("shotgun GLB: 132 tris", _part_tris("res://models/gun-shotgun.glb") == 132)
	_check("smg GLB: 4 meshes", _walk_meshes((load("res://models/gun-smg.glb") as PackedScene).instantiate()).size() == 4)
	_check("smg GLB: 132 tris", _part_tris("res://models/gun-smg.glb") == 132)
	_check("rifle GLB: 5 meshes", _walk_meshes((load("res://models/gun-rifle.glb") as PackedScene).instantiate()).size() == 5)
	_check("rifle GLB: 228 tris", _part_tris("res://models/gun-rifle.glb") == 228)

	# 2. Barrels are built along Z (rotated 90 deg), not standing up.
	var sg_barrel := _find_mesh((load("res://models/gun-shotgun.glb") as PackedScene).instantiate(), "Barrel")
	_check("shotgun barrel runs along Z", sg_barrel != null and sg_barrel.get_aabb().size.z > 0.35 and sg_barrel.get_aabb().size.y < 0.10)
	var rf_barrel := _find_mesh((load("res://models/gun-rifle.glb") as PackedScene).instantiate(), "Barrel")
	_check("rifle barrel runs along Z", rf_barrel != null and rf_barrel.get_aabb().size.z > 0.40 and rf_barrel.get_aabb().size.y < 0.10)
	var rf_scope := _find_mesh((load("res://models/gun-rifle.glb") as PackedScene).instantiate(), "Scope")
	_check("rifle scope runs along Z", rf_scope != null and rf_scope.get_aabb().size.z > 0.10 and rf_scope.get_aabb().size.y < 0.10)

	# 3. A live player builds the pistol viewmodel gun by default.
	var pl := Player.new()
	root.add_child(pl)
	await process_frame
	await process_frame
	_check("viewmodel gun anchor has no primitive mesh", pl._vm_gun.mesh == null)
	_check("viewmodel gun is the pistol GLB (4 meshes)", _walk_meshes(pl._vm_gun).size() == 4)
	_check("no Kilnz camera/light in the viewmodel gun", not _has_light_or_cam(pl._vm_gun))
	_check("muzzle flash sits at the pistol muzzle", is_equal_approx(pl._muzzle_quad.position.z, -0.46))
	_check("third-person gun is the pistol GLB (4 meshes)", _walk_meshes(pl._tp_gun).size() == 4)
	_check("third-person gun is turned to face forward", is_equal_approx(pl._tp_gun_glb.rotation.y, PI))

	# 4. Switching weapon swaps the GLB and moves the flash.
	pl.weapons = [{"name": "Rifle", "damage": 120.0, "rate": 1.1, "mag_size": 5, "mag": 5, "reload": 2.0, "spread": 0.002, "range": 90.0, "auto": false}]
	pl.weapon_index = 0
	pl._update_viewmodel_gun()
	await process_frame
	_check("viewmodel gun swaps to the rifle GLB (5 meshes)", _walk_meshes(pl._vm_gun).size() == 5)
	_check("muzzle flash moves to the rifle muzzle", is_equal_approx(pl._muzzle_quad.position.z, -0.675))
	_check("third-person gun swaps to the rifle GLB (5 meshes)", _walk_meshes(pl._tp_gun).size() == 5)

	print("gun_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
