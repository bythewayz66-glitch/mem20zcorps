extends SceneTree
# Pack system test (v1.25.0): manifest parsing, version comparison, sha256,
# entry gating, and real pack build/load verification.

var _passed := 0
var _failed := 0

func _check(name: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % name)
	else:
		_failed += 1
		print("FAIL: %s" % name)

func _init() -> void:
	_test_manifest_parsing()
	_test_version_comparison()
	_test_sha256()
	_test_entry_gating()
	_test_pack_loading()
	print("pack_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)

func _test_manifest_parsing() -> void:
	var good := JSON.stringify({
		"packs": {
			"tower": {
				"name": "tower",
				"version": 1,
				"url": "https://mem20.com/zcorpse/packs/tower.pck",
				"sha256": "a" .repeat(64),
				"bytes": 12345,
			},
			"track": {
				"name": "track",
				"version": 2,
				"url": "https://mem20.com/zcorpse/packs/track.pck",
				"sha256": "b" .repeat(64),
				"bytes": 6789,
			},
		}
	})
	var parsed: Dictionary = PackManager.parse_manifest(good)
	_check("manifest valid parses ok", bool(parsed.get("ok", false)))
	var packs: Dictionary = parsed.get("packs", {})
	_check("manifest has tower", packs.has("tower"))
	_check("manifest has track", packs.has("track"))
	_check("manifest tower version", int((packs.get("tower", {}) as Dictionary).get("version", 0)) == 1)
	_check("manifest track bytes", int((packs.get("track", {}) as Dictionary).get("bytes", 0)) == 6789)

	# Malformed cases
	var bad_cases := [
		"not json",
		"[]",
		"{}",
		JSON.stringify({"packs": []}),
		JSON.stringify({"packs": {"tower": {"name": "tower"}}}), # missing fields
		JSON.stringify({"packs": {"tower": {"name": "wrong", "version": 1, "url": "https://x/y.pck", "sha256": "a".repeat(64), "bytes": 1}}}),
		JSON.stringify({"packs": {"tower": {"name": "tower", "version": 0, "url": "https://x/y.pck", "sha256": "a".repeat(64), "bytes": 1}}}),
		JSON.stringify({"packs": {"tower": {"name": "tower", "version": 1, "url": "ftp://x/y.pck", "sha256": "a".repeat(64), "bytes": 1}}}),
		JSON.stringify({"packs": {"tower": {"name": "tower", "version": 1, "url": "https://x/y.pck", "sha256": "zzz", "bytes": 1}}}),
		JSON.stringify({"packs": {"tower": {"name": "tower", "version": 1, "url": "https://x/y.pck", "sha256": "a".repeat(64), "bytes": 0}}}),
	]
	for i in range(bad_cases.size()):
		var bad: Dictionary = PackManager.parse_manifest(bad_cases[i])
		_check("manifest malformed rejected #%d" % i, not bool(bad.get("ok", true)))

func _test_version_comparison() -> void:
	_check("version newer", PackManager.is_newer_version(2, 1) == true)
	_check("version same not newer", PackManager.is_newer_version(1, 1) == false)
	_check("version older not newer", PackManager.is_newer_version(1, 2) == false)
	_check("version status newer", PackManager.version_status(3, 2) == "newer")
	_check("version status same", PackManager.version_status(2, 2) == "same")
	_check("version status older", PackManager.version_status(1, 2) == "older")

func _test_sha256() -> void:
	# Use user:// so it works in headless sandbox.
	var dir := "user://pack_test_tmp"
	var abs_dir := ProjectSettings.globalize_path(dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var good_path := dir + "/good.bin"
	var bad_path := dir + "/bad.bin"
	var f := FileAccess.open(good_path, FileAccess.WRITE)
	f.store_buffer(PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8]))
	f.close()
	var f2 := FileAccess.open(bad_path, FileAccess.WRITE)
	f2.store_buffer(PackedByteArray([1, 2, 3, 4, 5, 6, 7, 9])) # tampered
	f2.close()
	var good_sha := PackManager.sha256_file(good_path)
	_check("sha256 is 64 hex chars", PackManager.is_valid_sha256(good_sha))
	_check("sha256 verifies good file", PackManager.verify_sha256(good_path, good_sha))
	_check("sha256 rejects tampered file", not PackManager.verify_sha256(bad_path, good_sha))
	_check("sha256 rejects bad expected hash", not PackManager.verify_sha256(good_path, "not-a-hash"))

func _test_entry_gating() -> void:
	# Isolate state.
	var orig_state_path := PackManager.STATE_PATH
	# Use a temp state by writing directly to the real state path only in a temp project context.
	# Instead, test the logic via a clean state.
	var state_dir := "user://pack_test_state"
	var abs_dir := ProjectSettings.globalize_path(state_dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	# Clean any prior pack state for deterministic test.
	var clean_state := {"packs": {}}
	PackManager.save_state(clean_state)

	var manifest_entry := {
		"name": "tower",
		"version": 1,
		"url": "https://mem20.com/zcorpse/packs/tower.pck",
		"sha256": "a".repeat(64),
		"bytes": 100,
	}
	# Without pack installed, entry should be blocked.
	var gate_missing := PackManager.entry_gate(PackManager.PACK_TOWER, manifest_entry)
	_check("tower entry blocked without pack", bool(gate_missing.get("allowed", false)) == false)
	_check("tower missing needs download", bool(gate_missing.get("needs_download", false)) == true)
	_check("tower missing reason", str(gate_missing.get("reason", "")) == "missing")

	var gate_track_missing := PackManager.entry_gate(PackManager.PACK_TRACK, {
		"name": "track", "version": 1, "url": "https://example.com/track.pck",
		"sha256": "b".repeat(64), "bytes": 100
	})
	_check("track entry blocked without pack", bool(gate_track_missing.get("allowed", false)) == false)

	# Install a fake-but-valid pack file and verify gating allows it.
	var pack_path := PackManager.PACKS_DIR + "/tower.pck"
	PackManager._ensure_packs_dir()
	var f := FileAccess.open(pack_path, FileAccess.WRITE)
	f.store_buffer(PackedByteArray([9, 8, 7, 6, 5, 4, 3, 2, 1]))
	f.close()
	var sha := PackManager.sha256_file(pack_path)
	var good_entry := {
		"name": "tower",
		"version": 1,
		"url": "https://mem20.com/zcorpse/packs/tower.pck",
		"sha256": sha,
		"bytes": 9,
	}
	var state := PackManager.load_state()
	var packs: Dictionary = state.get("packs", {})
	packs["tower"] = {"name": "tower", "version": 1, "sha256": sha, "path": pack_path}
	state["packs"] = packs
	PackManager.save_state(state)

	var gate_ok := PackManager.entry_gate(PackManager.PACK_TOWER, good_entry)
	_check("tower entry allowed once pack loaded/installed current", bool(gate_ok.get("allowed", false)) == true)

	# Stale version should be blocked for update.
	var stale_entry := good_entry.duplicate(true)
	stale_entry["version"] = 2
	stale_entry["sha256"] = "c".repeat(64)
	var gate_stale := PackManager.entry_gate(PackManager.PACK_TOWER, stale_entry)
	_check("tower entry blocked when stale", bool(gate_stale.get("allowed", false)) == false)
	_check("tower stale needs download", bool(gate_stale.get("needs_download", false)) == true)
	_check("tower stale reason", str(gate_stale.get("reason", "")) == "stale")

	# Same version but bad hash should be blocked.
	var bad_hash_entry := good_entry.duplicate(true)
	bad_hash_entry["sha256"] = "d".repeat(64)
	var gate_bad_hash := PackManager.entry_gate(PackManager.PACK_TOWER, bad_hash_entry)
	_check("tower entry blocked on hash mismatch", bool(gate_bad_hash.get("allowed", false)) == false)

	# Track: installed current allows.
	var track_pack_path := PackManager.PACKS_DIR + "/track.pck"
	var ft := FileAccess.open(track_pack_path, FileAccess.WRITE)
	ft.store_buffer(PackedByteArray([1, 1, 2, 3, 5, 8]))
	ft.close()
	var track_sha := PackManager.sha256_file(track_pack_path)
	var track_entry := {"name":"track","version":1,"url":"https://mem20.com/zcorpse/packs/track.pck","sha256":track_sha,"bytes":6}
	state = PackManager.load_state()
	packs = state.get("packs", {})
	packs["track"] = {"name":"track","version":1,"sha256":track_sha,"path":track_pack_path}
	state["packs"] = packs
	PackManager.save_state(state)
	var gate_track_ok := PackManager.entry_gate(PackManager.PACK_TRACK, track_entry)
	_check("track entry allowed once pack installed current", bool(gate_track_ok.get("allowed", false)) == true)

func _test_pack_loading() -> void:
	# Build real packs with the repo build script, then load them and instantiate
	# one tower resource and one track resource from their res:// paths.
	var out_dir := "/tmp/zcorpse-packtest-packs"
	# Clean output dir
	var abs_out := out_dir
	DirAccess.make_dir_recursive_absolute(abs_out)
	var godot_bin := OS.get_environment("GODOT_BIN")
	if godot_bin == "":
		godot_bin = OS.get_executable_path()
	var project_path := ProjectSettings.globalize_path("res://")
	# Run build script
	var args := PackedStringArray(["tools/build_packs.py", "--out", out_dir, "--godot", godot_bin])
	var output: Array = []
	var exit_code := OS.execute("python3", args, output, true, false)
	var out_text := ""
	for line in output:
		out_text += str(line)
	_check("pack build script exits 0", exit_code == 0)
	if exit_code != 0:
		print("pack build output: %s" % out_text)
		return

	var tower_pck := out_dir + "/tower.pck"
	var track_pck := out_dir + "/track.pck"
	_check("tower.pck exists", FileAccess.file_exists(tower_pck))
	_check("track.pck exists", FileAccess.file_exists(track_pck))

	# Load and instantiate in a clean resource context by using ProjectSettings.load_resource_pack.
	# The resources may already exist in the project; loading pack is still a valid load path.
	# To prove the pack contains the resources, we also verify via a subprocess against a temp project.
	var tower_loaded := ProjectSettings.load_resource_pack(tower_pck, true)
	_check("tower pack loads", tower_loaded)
	var tower_res: PackedScene = load("res://models/swap/openclaw_robot.glb") as PackedScene
	_check("tower resource loads (openclaw_robot.glb)", tower_res != null)
	if tower_res != null:
		var inst = tower_res.instantiate()
		_check("tower resource instantiates", inst != null)
		if inst != null:
			inst.free()

	var track_loaded := ProjectSettings.load_resource_pack(track_pck, true)
	_check("track pack loads", track_loaded)
	var track_res: PackedScene = load("res://models/swap/track_straight.glb") as PackedScene
	_check("track resource loads (track_straight.glb)", track_res != null)
	if track_res != null:
		var inst2 = track_res.instantiate()
		_check("track resource instantiates", inst2 != null)
		if inst2 != null:
			inst2.free()

	# Stronger proof: load pack in a temp project with no assets.
	var verify_script := """extends SceneTree
func _init() -> void:
\tvar ok_t = ProjectSettings.load_resource_pack(\"%s\", true)
\tprint(\"TOWER_LOADED=\", ok_t)
\tvar tr = load(\"res://models/swap/openclaw_robot.glb\")
\tprint(\"TOWER_RES=\", tr != null)
\tif tr != null:
\t\tvar i = tr.instantiate()
\t\tprint(\"TOWER_INST=\", i != null)
\t\tif i != null: i.free()
\tvar ok_r = ProjectSettings.load_resource_pack(\"%s\", true)
\tprint(\"TRACK_LOADED=\", ok_r)
\tvar rr = load(\"res://models/swap/track_straight.glb\")
\tprint(\"TRACK_RES=\", rr != null)
\tif rr != null:
\t\tvar j = rr.instantiate()
\t\tprint(\"TRACK_INST=\", j != null)
\t\tif j != null: j.free()
\tquit(0)
""" % [tower_pck, track_pck]
	var tmp_proj := "/tmp/zcorpse-pack-verify"
	DirAccess.make_dir_recursive_absolute(tmp_proj)
	# copy project.godot only
	var src_proj := FileAccess.open("res://project.godot", FileAccess.READ)
	var dst_proj := FileAccess.open("user://_tmp_project.godot", FileAccess.WRITE)
	# easier: use OS.execute to copy
	var cp_out: Array = []
	OS.execute("cp", PackedStringArray([ProjectSettings.globalize_path("res://project.godot"), tmp_proj + "/project.godot"]), cp_out, true, false)
	var script_path := tmp_proj + "/pack_verify.gd"
	var sf := FileAccess.open("user://_pack_verify.gd", FileAccess.WRITE)
	if sf != null:
		sf.store_string(verify_script)
		sf.close()
		var cp2: Array = []
		OS.execute("cp", PackedStringArray([ProjectSettings.globalize_path("user://_pack_verify.gd"), script_path]), cp2, true, false)
	var vout: Array = []
	var vcode := OS.execute(godot_bin, PackedStringArray(["--headless", "--path", tmp_proj, "--script", script_path]), vout, true, false)
	var vtext := ""
	for line in vout:
		vtext += str(line) + "\n"
	_check("temp-project pack verify exits 0", vcode == 0)
	_check("temp-project tower pack loaded", vtext.find("TOWER_LOADED=true") != -1)
	_check("temp-project tower resource loaded", vtext.find("TOWER_RES=true") != -1)
	_check("temp-project tower instantiated", vtext.find("TOWER_INST=true") != -1)
	_check("temp-project track pack loaded", vtext.find("TRACK_LOADED=true") != -1)
	_check("temp-project track resource loaded", vtext.find("TRACK_RES=true") != -1)
	_check("temp-project track instantiated", vtext.find("TRACK_INST=true") != -1)
	if vcode != 0 or vtext.find("TOWER_INST=true") == -1 or vtext.find("TRACK_INST=true") == -1:
		print("verify output:\n%s" % vtext)
