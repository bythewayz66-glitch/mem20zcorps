extends SceneTree
## Verify staged models import and report animations + bounds.
## Usage: godot --headless --path . --script res://tools/check_staged.gd -- res://path [res://path...]

func _init() -> void:
	for p in OS.get_cmdline_user_args():
		var res: Resource = load(p)
		if res == null:
			print("FAIL load ", p)
			continue
		var inst: Node = (res as PackedScene).instantiate()
		var anims: Array = []
		var meshes := 0
		var aabb := AABB()
		var first := true
		var stack: Array = [inst]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is AnimationPlayer:
				anims.append_array((n as AnimationPlayer).get_animation_list())
			if n is MeshInstance3D:
				meshes += 1
				var mi := n as MeshInstance3D
				var box: AABB = mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.get_aabb()
				if first:
					aabb = box
					first = false
				else:
					aabb = aabb.merge(box)
			for c in n.get_children():
				stack.append(c)
		print("OK ", p, " meshes=", meshes, " anims=", anims, " size=", aabb.size)
		inst.free()
	quit(0)
