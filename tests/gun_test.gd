extends SceneTree
## Headless checks for the gun swap (v1.5.0 Kilnz guns; v1.8.0 real
## Sketchfab guns + arms). The first-person viewmodel gun and the
## third-person gun in Jesse's hands are GLBs, swapped per weapon; the
## muzzle flash moves to each gun's muzzle. Run: timeout 120 godot
## --headless --path ~/workspace/zcorpse --script res://tests/gun_test.gd

var _passed := 0
var _failed := 0


class FakeGame extends Node:
	func upgrade_level(_id: String) -> int:
		return 1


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


## Union of every mesh AABB in world space (the instance must be in the
## tree so global transforms are live). The gun GLBs carry their
## normalisation on ancestor nodes, so mesh-local AABBs are useless here.
func _world_aabb(root: Node) -> AABB:
	var out := AABB()
	var first := true
	for m in _walk_meshes(root):
		var mi := m as MeshInstance3D
		var wa: AABB = mi.global_transform * mi.get_aabb()
		if first:
			out = wa
			first = false
		else:
			out = out.merge(wa)
	return out


func _init() -> void:
	# 1. Kilnz gun GLBs load with the expected mesh/triangle counts.
	_check("pistol GLB: 4 meshes", _walk_meshes((load("res://models/gun-pistol.glb") as PackedScene).instantiate()).size() == 4)
	_check("pistol GLB: 48 tris", _part_tris("res://models/gun-pistol.glb") == 48)
	_check("shotgun GLB: 4 meshes", _walk_meshes((load("res://models/gun-shotgun.glb") as PackedScene).instantiate()).size() == 4)
	_check("shotgun GLB: 132 tris", _part_tris("res://models/gun-shotgun.glb") == 132)
	_check("smg GLB: 4 meshes", _walk_meshes((load("res://models/gun-smg.glb") as PackedScene).instantiate()).size() == 4)
	_check("smg GLB: 132 tris", _part_tris("res://models/gun-smg.glb") == 132)
	# v1.8.0: the hunting rifle is the real Winchester (Sketchfab, mezuna).
	_check("winchester GLB: 1 mesh", _walk_meshes((load("res://models/gun-winchester.glb") as PackedScene).instantiate()).size() == 1)
	_check("winchester GLB: 7156 tris", _part_tris("res://models/gun-winchester.glb") == 7156)

	# 2. Barrels are built along Z (rotated 90 deg), not standing up.
	var sg_barrel := _find_mesh((load("res://models/gun-shotgun.glb") as PackedScene).instantiate(), "Barrel")
	_check("shotgun barrel runs along Z", sg_barrel != null and sg_barrel.get_aabb().size.z > 0.35 and sg_barrel.get_aabb().size.y < 0.10)
	var win_inst := (load("res://models/gun-winchester.glb") as PackedScene).instantiate() as Node3D
	root.add_child(win_inst)
	await process_frame
	var win_aabb := _world_aabb(win_inst)
	_check("winchester runs along Z", win_aabb.size.z > 0.9 and win_aabb.size.z > win_aabb.size.x * 5.0)
	_check("winchester muzzle at -Z", absf(win_aabb.position.z - (-0.525)) < 0.005)
	win_inst.queue_free()

	# 3. A live player builds the pistol viewmodel gun by default.
	var pl := Player.new()
	root.add_child(pl)
	await process_frame
	await process_frame
	_check("viewmodel gun anchor has no primitive mesh", pl._vm_gun.mesh == null)
	_check("viewmodel gun is the pistol GLB (staged model present)", _walk_meshes(pl._vm_gun).size() > 0)
	_check("no Kilnz camera/light in the viewmodel gun", not _has_light_or_cam(pl._vm_gun))
	_check("muzzle flash sits at the pistol muzzle", is_equal_approx(pl._muzzle_quad.position.z, -0.47))
	_check("third-person gun is the pistol GLB (staged model present)", _walk_meshes(pl._tp_gun).size() > 0)
	_check("third-person gun is turned to face forward", is_equal_approx(pl._tp_gun_glb.rotation.y, PI))

	# 4. Switching weapon swaps the GLB and moves the flash.
	# A5/A6: Rifle weapon uses staged M4 model (Winchester remains a real model asset but not the Rifle slot).
	pl.weapons = [{"name": "Rifle", "damage": 120.0, "rate": 1.1, "mag_size": 5, "mag": 5, "reload": 2.0, "spread": 0.002, "range": 90.0, "auto": false}]
	pl.weapon_index = 0
	pl._update_viewmodel_gun()
	await process_frame
	_check("viewmodel gun swaps to the rifle GLB (M4 model present)", _walk_meshes(pl._vm_gun).size() > 0)
	_check("muzzle flash moves to the rifle muzzle", is_equal_approx(pl._muzzle_quad.position.z, -0.63))
	_check("third-person gun swaps to the rifle GLB (M4 model present)", _walk_meshes(pl._tp_gun).size() > 0)

	# 5. v1.8.0 new guns: M170 sniper + AK-47.
	_check("sniper GLB: 36 meshes", _walk_meshes((load("res://models/gun-sniper.glb") as PackedScene).instantiate()).size() == 36)
	_check("sniper GLB: 35960 tris", _part_tris("res://models/gun-sniper.glb") == 35960)
	_check("ak47 GLB: 1 mesh", _walk_meshes((load("res://models/gun-ak47.glb") as PackedScene).instantiate()).size() == 1)
	_check("ak47 GLB: 199918 tris", _part_tris("res://models/gun-ak47.glb") == 199918)
	var sn_inst := (load("res://models/gun-sniper.glb") as PackedScene).instantiate() as Node3D
	root.add_child(sn_inst)
	await process_frame
	var sn_aabb := _world_aabb(sn_inst)
	_check("sniper is the longest gun (1.25m along Z)", sn_aabb.size.z > 1.2 and sn_aabb.size.z < 1.3)
	_check("sniper muzzle at -Z", absf(sn_aabb.position.z - (-0.625)) < 0.005)
	sn_inst.queue_free()
	var ak_inst := (load("res://models/gun-ak47.glb") as PackedScene).instantiate() as Node3D
	root.add_child(ak_inst)
	await process_frame
	var ak_aabb := _world_aabb(ak_inst)
	_check("ak47 is ~1m along Z", ak_aabb.size.z > 0.9 and ak_aabb.size.z < 1.1)
	_check("ak47 muzzle at -Z", absf(ak_aabb.position.z - (-0.493)) < 0.005)
	ak_inst.queue_free()
	_check("sniper has no Kilnz camera/light", not _has_light_or_cam((load("res://models/gun-sniper.glb") as PackedScene).instantiate()))
	_check("ak47 has no Kilnz camera/light", not _has_light_or_cam((load("res://models/gun-ak47.glb") as PackedScene).instantiate()))
	_check("winchester has no Kilnz camera/light", not _has_light_or_cam((load("res://models/gun-winchester.glb") as PackedScene).instantiate()))

	# 6. Switching to the new weapons swaps the GLB and moves the flash.
	pl.weapons = [
		{"name": "Pistol", "damage": 34.0, "rate": 0.32, "mag_size": 12, "mag": 12, "reload": 1.1, "spread": 0.012, "range": 60.0},
		{"name": "Shotgun", "damage": 14.0, "rate": 0.85, "mag_size": 6, "mag": 6, "reload": 2.4, "spread": 0.085, "range": 28.0},
		{"name": "SMG", "damage": 16.0, "rate": 0.09, "mag_size": 30, "mag": 30, "reload": 1.4, "spread": 0.03, "range": 45.0},
		{"name": "Rifle", "damage": 120.0, "rate": 1.1, "mag_size": 5, "mag": 5, "reload": 2.0, "spread": 0.002, "range": 90.0},
		{"name": "Sniper", "damage": 250.0, "rate": 1.6, "mag_size": 5, "mag": 5, "reload": 2.6, "spread": 0.001, "range": 120.0},
		{"name": "AK-47", "damage": 28.0, "rate": 0.11, "mag_size": 30, "mag": 30, "reload": 1.8, "spread": 0.025, "range": 60.0},
	]
	pl.weapon_index = 0
	pl.switch_weapon(4)
	await process_frame
	_check("viewmodel gun swaps to the sniper GLB (36 meshes)", _walk_meshes(pl._vm_gun).size() == 36)
	_check("muzzle flash moves to the sniper muzzle", is_equal_approx(pl._muzzle_quad.position.z, -0.675))
	pl.switch_weapon(5)
	await process_frame
	_check("viewmodel gun swaps to the ak47 GLB (1 mesh)", _walk_meshes(pl._vm_gun).size() == 1)
	_check("muzzle flash moves to the ak47 muzzle", is_equal_approx(pl._muzzle_quad.position.z, -0.543))
	pl.switch_weapon(3)
	await process_frame
	_check("switching back to the rifle shows the M4 rifle model", _walk_meshes(pl._vm_gun).size() > 0)
	_check("muzzle flash back at the rifle muzzle", is_equal_approx(pl._muzzle_quad.position.z, -0.63))

	# 7. v1.8.0 arms: Rafferty animated set is the default, DJMaesen is
	# the alternate. Both attach under the viewmodel anchor.
	_check("rafferty arms GLB: 1 mesh", _walk_meshes((load("res://models/arms-rafferty.glb") as PackedScene).instantiate()).size() == 1)
	_check("rafferty arms GLB: 8504 tris", _part_tris("res://models/arms-rafferty.glb") == 8504)
	_check("djmaesen arms GLB: 1 mesh", _walk_meshes((load("res://models/arms-djmaesen.glb") as PackedScene).instantiate()).size() == 1)
	_check("djmaesen arms GLB: 7240 tris", _part_tris("res://models/arms-djmaesen.glb") == 7240)
	var raff := (load("res://models/arms-rafferty.glb") as PackedScene).instantiate()
	var raff_ap: AnimationPlayer = raff.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_check("rafferty arms carry the Take 001 animation", raff_ap != null and raff_ap.has_animation("Take 001"))
	_check("Take 001 is 28.33s long", raff_ap != null and absf(raff_ap.get_animation("Take 001").length - 28.33) < 0.1)
	var dj := (load("res://models/arms-djmaesen.glb") as PackedScene).instantiate()
	_check("djmaesen arms are static (no AnimationPlayer)", dj.find_child("AnimationPlayer", true, false) == null)
	_check("player starts with the rafferty arms attached", _walk_meshes(pl._vm_arms).size() == 1)
	_check("player arms player is the rafferty one", pl._arms_player != null and pl._arms_player.has_animation("Take 001"))
	_check("arms anchor turns the arms to face -Z", is_equal_approx(pl._vm_arms_glb.rotation.y, PI))
	_check("arms are scaled 0.75", pl._vm_arms_glb.scale.is_equal_approx(Vector3(0.75, 0.75, 0.75)))
	pl.apply_arms(1)
	await process_frame
	await process_frame
	_check("arms swap to the djmaesen set (1 mesh)", _walk_meshes(pl._vm_arms).size() == 1)
	_check("djmaesen set has no animation player", pl._arms_player == null)
	_check("djmaesen anchor offset differs from rafferty", not pl._vm_arms_glb.position.is_equal_approx(Vector3(0, -1.25, -0.11)))
	pl.apply_arms(0)
	await process_frame
	await process_frame
	_check("arms swap back to the rafferty set", pl._arms_player != null and pl.arm_set == 0)
	pl._play_arms_section("idle")
	_check("idle section plays inside 5-11s", pl._arms_player.current_animation_position >= 5.0 and pl._arms_player.current_animation_position < 11.0)

	# 8. rebuild_weapons with every unlock owned builds all six weapons.
	pl.game = FakeGame.new()
	pl.rebuild_weapons()
	_check("six weapons with all unlocks", pl.weapons.size() == 6)
	_check("weapon order is pistol/shotgun/smg/rifle/sniper/ak", String(pl.weapons[4]["name"]) == "Sniper" and String(pl.weapons[5]["name"]) == "AK-47")
	_check("sniper mag is 6 with one mag upgrade", int(pl.weapons[4]["mag_size"]) == 6)
	_check("ak mag is 36 with one mag upgrade", int(pl.weapons[5]["mag_size"]) == 36)

	print("gun_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
