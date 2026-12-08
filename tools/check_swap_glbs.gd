extends SceneTree

## Headless ground-truth check for normalized swap models: loads every
## models/swap/*.glb through Godot's own importer, instances it, and
## verifies the combined AABB (rigid) or skeleton bone range (skinned)
## against models/swap/_report.json (the Python normalizer's numbers).
## Uses LOCAL transform composition (no scene-tree dependency — the
## script runs in _init, before global transforms are reliable).
## Run: godot --headless --path <proj> --script res://tools/check_swap_glbs.gd

func _init() -> void:
	var report := _load_report()
	var dir := DirAccess.open("res://models/swap")
	if dir == null:
		print("FAIL: cannot open res://models/swap")
		quit(1)
		return
	var files: Array[String] = []
	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		if f.ends_with(".glb"):
			files.append(f)
		f = dir.get_next()
	dir.list_dir_end()
	files.sort()
	var bad := 0
	for fname in files:
		var path := "res://models/swap/" + fname
		var packed: PackedScene = load(path)
		if packed == null:
			print("FAIL load: ", fname)
			bad += 1
			continue
		var inst: Node = packed.instantiate()
		var res := _check_instance(inst, report.get(fname.trim_suffix(".glb"), {}))
		if res["flag"] != "":
			bad += 1
		print("%s %s meshes=%d%s%s" % ["FAIL" if res["flag"] != "" else "OK", fname, res["meshes"], res["detail"], res["flag"]])
		inst.free()
	print("checked %d files, %d flagged" % [files.size(), bad])
	quit(1 if bad > 0 else 0)


func _load_report() -> Dictionary:
	var text := FileAccess.get_file_as_string("res://models/swap/_report.json")
	if text == "":
		return {}
	var parsed: Variant = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}


# Local transform of a node relative to the instance root, by walking up.
func _local_xform(n: Node, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


func _check_instance(inst: Node, expected: Dictionary) -> Dictionary:
	var mn := Vector3(INF, INF, INF)
	var mx := Vector3(-INF, -INF, -INF)
	var mesh_count := 0
	var skinned := false
	var skel_lo := INF
	var skel_hi := -INF
	var stack: Array[Node] = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.push_back(c)
		if n is Skeleton3D:
			var sk := n as Skeleton3D
			var slt: Transform3D = _local_xform(sk, inst)
			for bi in range(sk.get_bone_count()):
				var bp: Vector3 = slt * sk.get_bone_global_pose(bi).origin
				skel_lo = min(skel_lo, bp.y)
				skel_hi = max(skel_hi, bp.y)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			mesh_count += 1
			if mi.skin != null:
				skinned = true
				continue
			var aabb: AABB = mi.mesh.get_aabb()
			var lt: Transform3D = _local_xform(mi, inst)
			for corner in _corners(aabb):
				var p: Vector3 = lt * corner
				mn = mn.min(p)
				mx = mx.max(p)
	var flag := ""
	var detail := ""
	if mesh_count == 0:
		return {"flag": " NO MESHES", "meshes": 0, "detail": ""}
	if skinned:
		detail = " skel_y=[%.2f, %.2f]" % [skel_lo, skel_hi]
		if skel_lo > 0.05:
			flag += " SKEL_MINY=%.2f" % skel_lo
		if skel_hi < 0.5:
			flag += " SKEL_SHORT=%.2f" % skel_hi
	else:
		var size: Vector3 = mx - mn
		detail = " size=[%.2f, %.2f, %.2f] min=[%.2f, %.2f, %.2f]" % [size.x, size.y, size.z, mn.x, mn.y, mn.z]
		if abs(mn.y) > 0.05:
			flag += " MINY=%.2f" % mn.y
		if abs((mn.x + mx.x) * 0.5) > 0.05 or abs((mn.z + mx.z) * 0.5) > 0.05:
			flag += " OFFCENTRE cx=%.2f cz=%.2f" % [(mn.x + mx.x) * 0.5, (mn.z + mx.z) * 0.5]
		if not expected.is_empty():
			var es: Array = expected.get("size", [])
			if es.size() == 3:
				var diff := Vector3(abs(size.x - float(es[0])), abs(size.y - float(es[1])), abs(size.z - float(es[2])))
				if diff.x > 0.05 or diff.y > 0.05 or diff.z > 0.05:
					flag += " SIZE_MISMATCH report=[%.2f, %.2f, %.2f]" % [float(es[0]), float(es[1]), float(es[2])]
	return {"flag": flag, "meshes": mesh_count, "detail": detail}


func _corners(a: AABB) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for x in [a.position.x, a.position.x + a.size.x]:
		for y in [a.position.y, a.position.y + a.size.y]:
			for z in [a.position.z, a.position.z + a.size.z]:
				out.append(Vector3(x, y, z))
	return out
