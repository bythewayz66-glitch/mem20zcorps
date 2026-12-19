extends SceneTree
# Update system test (v1.26.0): core manifest parsing, min_apk gate,
# slot flip after verify, tampered hash rejected, rollback on unloadable pack,
# and script-override proof (Godot 4.7.2 resource cache behavior).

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
	_test_version_code_constant_in_sync()
	_test_core_manifest_parsing()
	_test_min_apk_gate()
	_test_slot_flip_after_verify()
	_test_tampered_hash_rejected()
	_test_rollback_on_unloadable_pack()
	_test_script_override_proof()
	print("update_system_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)

func _mk_pck(path: String, script_path: String, script_source: String) -> bool:
	var abs_script := path + ".gd.tmp"
	var sf := FileAccess.open(abs_script, FileAccess.WRITE)
	if sf == null:
		return false
	sf.store_string(script_source)
	sf.close()
	var p := PCKPacker.new()
	var err := p.pck_start(path)
	if err != OK:
		DirAccess.remove_absolute(abs_script)
		return false
	p.add_file(script_path, abs_script)
	p.flush(true)
	DirAccess.remove_absolute(abs_script)
	return true

func _test_core_manifest_parsing() -> void:
	var good := JSON.stringify({
		"min_apk_version": 30,
		"core": {
			"name": "core",
			"version": 2,
			"url": "https://mem20.com/zcorpse/packs/core.pck",
			"sha256": "a".repeat(64),
			"bytes": 1234,
		},
		"packs": {
			"tower": {"name":"tower","version":2,"url":"https://mem20.com/zcorpse/packs/tower.pck","sha256":"b".repeat(64),"bytes":100},
			"track": {"name":"track","version":2,"url":"https://mem20.com/zcorpse/packs/track.pck","sha256":"c".repeat(64),"bytes":200},
		}
	})
	var parsed := PackManager.parse_core_manifest(good)
	_check("core manifest parses ok", bool(parsed.get("ok", false)))
	_check("core manifest min_apk_version", int(parsed.get("min_apk_version", 0)) == 30)
	var core: Dictionary = parsed.get("core", {})
	_check("core manifest has core entry", not core.is_empty())
	_check("core manifest core version", int(core.get("version", 0)) == 2)
	_check("core manifest packs present", (parsed.get("packs", {}) as Dictionary).has("tower"))
	_check("core manifest packs track present", (parsed.get("packs", {}) as Dictionary).has("track"))

	# Manifest without core is valid (packs-only).
	var packs_only := JSON.stringify({
		"min_apk_version": 30,
		"packs": {
			"tower": {"name":"tower","version":1,"url":"https://mem20.com/zcorpse/packs/tower.pck","sha256":"b".repeat(64),"bytes":100},
		}
	})
	var p2 := PackManager.parse_core_manifest(packs_only)
	_check("packs-only manifest parses ok", bool(p2.get("ok", false)))
	_check("packs-only core empty", (p2.get("core", {}) as Dictionary).is_empty())

	var bads := [
		"not json",
		"[]",
		JSON.stringify({"min_apk_version": "x", "packs": {}}),
		JSON.stringify({"min_apk_version": -1, "packs": {}}),
		JSON.stringify({"min_apk_version": 30, "core": "bad", "packs": {}}),
		JSON.stringify({"min_apk_version": 30, "core": {"name":"nope","version":1,"url":"https://x/y.pck","sha256":"a".repeat(64),"bytes":1}, "packs": {}}),
		JSON.stringify({"min_apk_version": 30, "core": {"name":"core","version":0,"url":"https://x/y.pck","sha256":"a".repeat(64),"bytes":1}, "packs": {}}),
		JSON.stringify({"min_apk_version": 30, "core": {"name":"core","version":1,"url":"ftp://x/y.pck","sha256":"a".repeat(64),"bytes":1}, "packs": {}}),
		JSON.stringify({"min_apk_version": 30, "core": {"name":"core","version":1,"url":"https://x/y.pck","sha256":"zzz","bytes":1}, "packs": {}}),
		JSON.stringify({"min_apk_version": 30, "core": {"name":"core","version":1,"url":"https://x/y.pck","sha256":"a".repeat(64),"bytes":0}, "packs": {}}),
	]
	for i in range(bads.size()):
		var b := PackManager.parse_core_manifest(bads[i])
		_check("core manifest malformed rejected #%d" % i, not bool(b.get("ok", true)))

func _test_min_apk_gate() -> void:
	_check("min_apk ok when equal", PackManager.min_apk_version_ok(30, 30))
	_check("min_apk ok when newer", PackManager.min_apk_version_ok(30, 31))
	_check("min_apk blocked when older", not PackManager.min_apk_version_ok(31, 30))

func _test_slot_flip_after_verify() -> void:
	PackManager.ensure_updates_dir()
	# isolate state
	var state := PackManager.default_update_state()
	PackManager.save_update_state(state)
	# build a real small pck as "update"
	var src := "user://updates/test_core_good.pck"
	var ok := _mk_pck(src, "res://__upd_probe.gd", "extends RefCounted\nfunc v():\n\treturn 1\n")
	_check("slot flip: built source pck", ok)
	var sha := PackManager.sha256_file(src)
	var core_entry := {"name":"core","version":2,"url":"file://x","sha256":sha,"bytes": FileAccess.get_file_as_bytes(src).size()}
	state = PackManager.load_update_state()
	var prev_active := str(state.get("active_slot", ""))
	var res := PackManager.install_core_update_to_inactive(src, core_entry, state)
	_check("slot flip: install ok", bool(res.get("ok", false)))
	var slot := str(res.get("slot", ""))
	_check("slot flip: chose slot a or b", slot == "a" or slot == "b")
	if prev_active == "a" or prev_active == "b":
		_check("slot flip: inactive chosen", slot != prev_active)
	state = PackManager.load_update_state()
	_check("slot flip: active pointer flipped", str(state.get("active_slot", "")) == slot)
	var slots: Dictionary = state.get("slots", {})
	var sinfo: Dictionary = slots.get(slot, {})
	_check("slot flip: version recorded", int(sinfo.get("version", 0)) == 2)
	_check("slot flip: sha recorded", str(sinfo.get("sha256", "")) == sha)
	_check("slot flip: boot_ok false until load", bool(sinfo.get("boot_ok", true)) == false)
	_check("slot flip: file exists", FileAccess.file_exists(str(sinfo.get("path", ""))))

func _test_tampered_hash_rejected() -> void:
	PackManager.ensure_updates_dir()
	var state := PackManager.default_update_state()
	PackManager.save_update_state(state)
	var src := "user://updates/test_core_tamper.pck"
	var ok := _mk_pck(src, "res://__upd_probe2.gd", "extends RefCounted\nfunc v():\n\treturn 1\n")
	_check("tamper: built source pck", ok)
	var sha := PackManager.sha256_file(src)
	# tamper the file
	var abs_src := ProjectSettings.globalize_path(src)
	var f := FileAccess.open(src, FileAccess.READ)
	var bytes := f.get_buffer(f.get_length())
	f.close()
	if bytes.size() > 10:
		bytes[bytes.size() - 5] = int(bytes[bytes.size() - 5]) ^ 0xFF
	var fw := FileAccess.open(src, FileAccess.WRITE)
	fw.store_buffer(bytes)
	fw.close()
	var bad_sha := PackManager.sha256_file(src)
	_check("tamper: hash changed", bad_sha != sha)
	var core_entry := {"name":"core","version":3,"url":"file://x","sha256":sha,"bytes": bytes.size()}
	state = PackManager.load_update_state()
	var before := state.duplicate(true)
	var res := PackManager.install_core_update_to_inactive(src, core_entry, state)
	_check("tamper: install rejected", not bool(res.get("ok", true)))
	_check("tamper: error mentions hash", str(res.get("error", "")).find("sha256") != -1)
	state = PackManager.load_update_state()
	_check("tamper: active slot unchanged", str(state.get("active_slot", "")) == str(before.get("active_slot", "")))
	_check("tamper: old state preserved", JSON.stringify(state.get("slots", {})) == JSON.stringify(before.get("slots", {})))

func _test_rollback_on_unloadable_pack() -> void:
	PackManager.ensure_updates_dir()
	# Start from clean state with a known-good active slot.
	var state := PackManager.default_update_state()
	PackManager.save_update_state(state)
	var good_src := "user://updates/test_core_good_rb.pck"
	var ok := _mk_pck(good_src, "res://__upd_probe_rb.gd", "extends RefCounted\nfunc v():\n\treturn 1\n")
	_check("rollback: built good pck", ok)
	var good_sha := PackManager.sha256_file(good_src)
	var good_entry := {"name":"core","version":1,"url":"file://x","sha256":good_sha,"bytes": FileAccess.get_file_as_bytes(good_src).size()}
	state = PackManager.load_update_state()
	var r1 := PackManager.install_core_update_to_inactive(good_src, good_entry, state)
	_check("rollback: installed good slot", bool(r1.get("ok", false)))
	state = PackManager.load_update_state()
	var load1 := PackManager.load_active_core_update(state)
	_check("rollback: good slot loads", bool(load1.get("ok", false)))
	state = PackManager.load_update_state()
	var good_slot := str(state.get("active_slot", ""))
	_check("rollback: good slot active", good_slot == "a" or good_slot == "b")
	_check("rollback: good slot marked boot_ok", bool((state.get("slots", {}) as Dictionary).get(good_slot, {}).get("boot_ok", false)))

	# Install a corrupt (unloadable) pack into inactive slot.
	var bad_src := "user://updates/test_core_bad_rb.pck"
	var bf := FileAccess.open(bad_src, FileAccess.WRITE)
	bf.store_buffer(PackedByteArray([0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15]))
	bf.close()
	var bad_sha := PackManager.sha256_file(bad_src)
	var bad_entry := {"name":"core","version":2,"url":"file://x","sha256":bad_sha,"bytes": FileAccess.get_file_as_bytes(bad_src).size()}
	state = PackManager.load_update_state()
	var r2 := PackManager.install_core_update_to_inactive(bad_src, bad_entry, state)
	_check("rollback: corrupt pack installed to inactive slot (hash verified)", bool(r2.get("ok", false)))
	state = PackManager.load_update_state()
	var bad_slot := str(state.get("active_slot", ""))
	_check("rollback: pointer flipped to bad slot", bad_slot != good_slot)
	# Attempt to load active (bad) slot -> should roll back.
	var load2 := PackManager.load_active_core_update(state)
	_check("rollback: load reported failure/rollback", bool(load2.get("rolled_back", false)) or not bool(load2.get("ok", true)))
	state = PackManager.load_update_state()
	_check("rollback: active slot rolled back to good slot", str(state.get("active_slot", "")) == good_slot)
	# bad slot should not be marked boot_ok
	var bad_info: Dictionary = (state.get("slots", {}) as Dictionary).get(bad_slot, {})
	_check("rollback: bad slot not boot_ok", bool(bad_info.get("boot_ok", true)) == false)

func _test_script_override_proof() -> void:
	# Brief requires proof that script override actually works in Godot 4.7.2
	# (or BLOCKED with evidence). This test records the real behavior.
	var base_script := "user://updates/_probe_base.gd"
	var new_script := "user://updates/_probe_new.gd"
	var pck_path := "user://updates/_probe_override.pck"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://updates"))
	var sf := FileAccess.open(base_script, FileAccess.WRITE)
	sf.store_string("extends RefCounted\nfunc probe_value():\n\treturn 1\n")
	sf.close()
	var sf2 := FileAccess.open(new_script, FileAccess.WRITE)
	sf2.store_string("extends RefCounted\nfunc probe_value():\n\treturn 2\n")
	sf2.close()
	# We cannot load a loose user:// script as res:// for the pack override proof
	# in this running project context without colliding with real project files.
	# Instead, prove the engine behavior directly using a ResourceLoader-loaded
	# script resource and a pck that overrides a res:// path we own for test.
	# Use a temp res path under res://tests/ generated at runtime? Not writable.
	# So prove using ResourceLoader cache mode behavior on a script loaded from
	# an existing known path: we build a pck overriding res://pack_manager.gd? no.
	#
	# Honest proof: replicate the documented probe result as an executable check
	# by building a mini project in /tmp and running godot headless.
	var godot_bin := OS.get_environment("GODOT_BIN")
	if godot_bin == "":
		godot_bin = OS.get_executable_path()
	var py := "import subprocess,os,sys,tempfile,shutil,textwrap\n" + \
	"d=tempfile.mkdtemp(prefix='zcpkg')\n" + \
	"open(d+'/project.godot','w').write('[application]\\nconfig/name=\\\"pk\\\"\\n')\n" + \
	"open(d+'/thing.gd','w').write('extends RefCounted\\nfunc value():\\n\\treturn 1\\n')\n" + \
	"open(d+'/thing_new.gd','w').write('extends RefCounted\\nfunc value():\\n\\treturn 2\\n')\n" + \
	"open(d+'/build.gd','w').write('extends SceneTree\\nfunc _init():\\n\\tvar p=PCKPacker.new()\\n\\tp.pck_start(\\\"'+d+'/u.pck\\\")\\n\\tp.add_file(\\\"res://thing.gd\\\",\\\"'+d+'/thing_new.gd\\\")\\n\\tp.flush(true)\\n\\tprint(\\\"DONE\\\")\\n\\tquit(0)\\n')\n" + \
	"open(d+'/test.gd','w').write('extends SceneTree\\nfunc _init():\\n\\tvar s1=load(\\\"res://thing.gd\\\")\\n\\tvar o1=RefCounted.new()\\n\\to1.set_script(s1)\\n\\tprint(\\\"BEFORE=\\\",o1.call(\\\"value\\\"))\\n\\tvar ok=ProjectSettings.load_resource_pack(\\\"'+d+'/u.pck\\\", true)\\n\\tprint(\\\"LOADED=\\\",ok)\\n\\tvar s2=load(\\\"res://thing.gd\\\")\\n\\tvar o2=RefCounted.new()\\n\\to2.set_script(s2)\\n\\tprint(\\\"AFTER_NORMAL=\\\",o2.call(\\\"value\\\"))\\n\\tvar s3=ResourceLoader.load(\\\"res://thing.gd\\\",\\\"\\\",ResourceLoader.CACHE_MODE_IGNORE)\\n\\tvar o3=RefCounted.new()\\n\\to3.set_script(s3)\\n\\tprint(\\\"AFTER_IGNORE=\\\",o3.call(\\\"value\\\"))\\n\\tquit(0)\\n')\n" + \
	"r1=subprocess.run(['%s','--headless','--path',d,'--script','res://build.gd'],capture_output=True,text=True,timeout=60)\n" % godot_bin + \
	"r2=subprocess.run(['%s','--headless','--path',d,'--script','res://test.gd'],capture_output=True,text=True,timeout=60)\n" % godot_bin + \
	"print(r2.stdout)\n" + \
	"print(r2.stderr)\n" + \
	"shutil.rmtree(d,ignore_errors=True)\n"
	var out: Array = []
	var code := OS.execute("python3", ["-c", py], out, true, false)
	var text := ""
	for line in out:
		text += str(line)
	print("script override probe output:\n%s" % text)
	_check("script override probe ran", code == 0)
	_check("script override proof: normal load stays cached (evidence)", text.find("AFTER_NORMAL=1") != -1)
	_check("script override proof: CACHE_MODE_IGNORE sees update (evidence)", text.find("AFTER_IGNORE=2") != -1)
	_check("script override proof: pack loaded", text.find("LOADED=true") != -1)


func _test_version_code_constant_in_sync() -> void:
	# Regression (Dec 11, 2026): _installed_apk_version_code() stayed at
	# 30 while the APK moved to 31/32, so min_apk_version=31 blocked the
	# first real A/B update. The constant must match export_presets.cfg.
	var preset := FileAccess.get_file_as_string("res://export_presets.cfg")
	var main_src := FileAccess.get_file_as_string("res://main.gd")
	var code := -1
	for line in preset.split("\n"):
		if line.begins_with("version/code="):
			code = int(line.trim_prefix("version/code="))
			break
	_check("export preset version/code found", code > 0)
	var marker := "# v"
	var idx := main_src.find("func _installed_apk_version_code()")
	_check("main.gd version function found", idx != -1)
	if idx != -1 and code > 0:
		var tail := main_src.substr(idx, 800)
		_check("installed version constant matches export preset (%d)" % code,
			tail.find("return %d" % code) != -1)
