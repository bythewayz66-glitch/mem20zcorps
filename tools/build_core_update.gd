extends SceneTree
## Build a core A/B update .pck from a file list.
## Usage: godot --headless --path . --script res://tools/build_core_update.gd -- <out.pck> <res://file> [...]
## Packs each file at its res:// path plus res://core_update_manifest.json
## listing the files, so pack_manager reloads them with CACHE_MODE_IGNORE.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: build_core_update.gd -- <out.pck> <res://file> [...]")
		quit(1)
		return
	var out_path: String = args[0]
	var files: Array = []
	for i in range(1, args.size()):
		files.append(args[i])

	var manifest := {"files": files}
	var manifest_tmp := "user://core_update_manifest.json"
	var f := FileAccess.open(manifest_tmp, FileAccess.WRITE)
	f.store_string(JSON.stringify(manifest))
	f.close()

	var packer := PCKPacker.new()
	var err := packer.pck_start(out_path)
	if err != OK:
		push_error("pck_start failed: %d" % err)
		quit(1)
		return
	err = packer.add_file("res://core_update_manifest.json", ProjectSettings.globalize_path(manifest_tmp))
	if err != OK:
		push_error("add_file manifest failed: %d" % err)
		quit(1)
		return
	for p in files:
		err = packer.add_file(p, ProjectSettings.globalize_path(p))
		if err != OK:
			push_error("add_file %s failed: %d" % [p, err])
			quit(1)
			return
	err = packer.flush()
	if err != OK:
		push_error("flush failed: %d" % err)
		quit(1)
		return
	print("CORE UPDATE PACK BUILT: %s (%d files + manifest)" % [out_path, files.size()])
	quit(0)
