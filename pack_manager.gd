class_name PackManager
extends RefCounted
## Manages downloadable content packs (tower/track). Packs are .pck files
## downloaded from a manifest, verified by sha256, installed atomically into
## user://packs/, and loaded via ProjectSettings.load_resource_pack().
## Core game (levels 0-5, town roam) works without any pack.

const MANIFEST_URL := "https://mem20.com/zcorpse/packs/manifest.json"
const STATE_PATH := "user://packs.json"
const PACKS_DIR := "user://packs"

# Pack ids used by the game.
const PACK_TOWER := "tower"
const PACK_TRACK := "track"

# Required manifest fields per pack entry.
const REQUIRED_FIELDS := ["name", "version", "url", "sha256", "bytes"]


static func default_state() -> Dictionary:
	return {"packs": {}}


static func load_state() -> Dictionary:
	var d := default_state()
	if not FileAccess.file_exists(STATE_PATH):
		return d
	var f := FileAccess.open(STATE_PATH, FileAccess.READ)
	if f == null:
		return d
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		var pd: Dictionary = parsed
		if typeof(pd.get("packs", null)) == TYPE_DICTIONARY:
			d["packs"] = pd["packs"]
	return d


static func save_state(d: Dictionary) -> void:
	_ensure_packs_dir()
	var f := FileAccess.open(STATE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


static func _ensure_packs_dir() -> void:
	var abs_dir := ProjectSettings.globalize_path(PACKS_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)


static func parse_manifest(text: String) -> Dictionary:
	# Returns {"ok": bool, "packs": Dictionary, "error": String}
	var out := {"ok": false, "packs": {}, "error": ""}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		out["error"] = "manifest is not a JSON object"
		return out
	var root: Dictionary = parsed
	var packs_val: Variant = root.get("packs", null)
	if typeof(packs_val) != TYPE_DICTIONARY:
		out["error"] = "manifest.packs is missing or not an object"
		return out
	var packs: Dictionary = packs_val
	var cleaned: Dictionary = {}
	for key in packs.keys():
		var entry_val: Variant = packs[key]
		if typeof(key) != TYPE_STRING:
			out["error"] = "pack key is not a string"
			return out
		if typeof(entry_val) != TYPE_DICTIONARY:
			out["error"] = "pack entry is not an object: %s" % str(key)
			return out
		var entry: Dictionary = entry_val
		for field_name in REQUIRED_FIELDS:
			if not entry.has(field_name):
				out["error"] = "pack %s missing field: %s" % [str(key), field_name]
				return out
		var name := str(entry.get("name", ""))
		var url := str(entry.get("url", ""))
		var sha := str(entry.get("sha256", "")).to_lower()
		if name == "" or name != str(key):
			out["error"] = "pack %s has invalid name" % str(key)
			return out
		if url == "" or not (url.begins_with("https://") or url.begins_with("http://") or url.begins_with("file://")):
			out["error"] = "pack %s has invalid url" % str(key)
			return out
		if not is_valid_sha256(sha):
			out["error"] = "pack %s has invalid sha256" % str(key)
			return out
		var ver_val: Variant = entry.get("version", null)
		if typeof(ver_val) != TYPE_INT and typeof(ver_val) != TYPE_FLOAT:
			out["error"] = "pack %s has invalid version" % str(key)
			return out
		var ver := int(ver_val)
		if ver < 1:
			out["error"] = "pack %s has invalid version" % str(key)
			return out
		var bytes_val: Variant = entry.get("bytes", null)
		if typeof(bytes_val) != TYPE_INT and typeof(bytes_val) != TYPE_FLOAT:
			out["error"] = "pack %s has invalid bytes" % str(key)
			return out
		var bcount := int(bytes_val)
		if bcount < 1:
			out["error"] = "pack %s has invalid bytes" % str(key)
			return out
		cleaned[str(key)] = {
			"name": name,
			"version": ver,
			"url": url,
			"sha256": sha,
			"bytes": bcount,
		}
	out["ok"] = true
	out["packs"] = cleaned
	return out


static func is_valid_sha256(s: String) -> bool:
	if s.length() != 64:
		return false
	for i in range(s.length()):
		var c := s.substr(i, 1)
		var is_digit := c >= "0" and c <= "9"
		var is_hex := c >= "a" and c <= "f"
		if not is_digit and not is_hex:
			return false
	return true


static func is_newer_version(manifest_version: int, installed_version: int) -> bool:
	return int(manifest_version) > int(installed_version)


static func version_status(manifest_version: int, installed_version: int) -> String:
	if int(manifest_version) > int(installed_version):
		return "newer"
	if int(manifest_version) == int(installed_version):
		return "same"
	return "older"


static func sha256_file(path: String) -> String:
	var abs_path := path
	if path.begins_with("user://") or path.begins_with("res://"):
		abs_path = ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(abs_path):
		return ""
	return FileAccess.get_sha256(path).to_lower()


static func verify_sha256(path: String, expected_sha256: String) -> bool:
	var expected := str(expected_sha256).to_lower()
	if not is_valid_sha256(expected):
		return false
	var actual := sha256_file(path)
	if actual == "":
		return false
	return actual == expected


static func pack_path(pack_name: String) -> String:
	return PACKS_DIR + "/" + pack_name + ".pck"


static func installed_pack_info(pack_name: String) -> Dictionary:
	var state := load_state()
	var packs: Dictionary = state.get("packs", {})
	var info_val: Variant = packs.get(pack_name, null)
	if typeof(info_val) != TYPE_DICTIONARY:
		return {}
	return (info_val as Dictionary).duplicate(true)


static func is_pack_installed(pack_name: String, expected_sha256: String = "") -> bool:
	var info := installed_pack_info(pack_name)
	if info.is_empty():
		return false
	var path := str(info.get("path", pack_path(pack_name)))
	if not FileAccess.file_exists(path):
		return false
	var sha := str(info.get("sha256", ""))
	if expected_sha256 != "":
		return sha.to_lower() == expected_sha256.to_lower() and verify_sha256(path, expected_sha256)
	# No expected hash: trust local record but require file exists and recorded hash is valid.
	if not is_valid_sha256(sha.to_lower()):
		return false
	return verify_sha256(path, sha)


static func is_pack_current(pack_name: String, manifest_entry: Dictionary) -> bool:
	if not manifest_entry.has("version") or not manifest_entry.has("sha256"):
		return false
	var info := installed_pack_info(pack_name)
	if info.is_empty():
		return false
	var installed_version := int(info.get("version", 0))
	var manifest_version := int(manifest_entry.get("version", 0))
	if installed_version != manifest_version:
		return false
	var manifest_sha := str(manifest_entry.get("sha256", "")).to_lower()
	var installed_sha := str(info.get("sha256", "")).to_lower()
	if manifest_sha == "" or manifest_sha != installed_sha:
		return false
	return is_pack_installed(pack_name, manifest_sha)


static func needs_download(pack_name: String, manifest_entry: Dictionary) -> bool:
	return not is_pack_current(pack_name, manifest_entry)


static func install_pack_file(pack_name: String, source_path: String, version: int, expected_sha256: String) -> Dictionary:
	# Verifies sha256 of source_path, copies atomically to user://packs/<name>.pck, updates state.
	var out := {"ok": false, "error": "", "path": ""}
	if not verify_sha256(source_path, expected_sha256):
		out["error"] = "sha256 verification failed"
		return out
	_ensure_packs_dir()
	var dest := pack_path(pack_name)
	var abs_dest := ProjectSettings.globalize_path(dest)
	var abs_tmp := abs_dest + ".tmp"
	# Copy to temp file then rename atomically.
	var src_abs := source_path
	if source_path.begins_with("user://") or source_path.begins_with("res://"):
		src_abs = ProjectSettings.globalize_path(source_path)
	var in_f := FileAccess.open(source_path, FileAccess.READ)
	if in_f == null:
		out["error"] = "cannot read source pack"
		return out
	var data := in_f.get_buffer(in_f.get_length())
	in_f.close()
	var out_f := FileAccess.open(dest + ".tmp", FileAccess.WRITE)
	if out_f == null:
		out["error"] = "cannot write temp pack"
		return out
	out_f.store_buffer(data)
	out_f.close()
	# Verify the temp copy before rename.
	if not verify_sha256(dest + ".tmp", expected_sha256):
		DirAccess.remove_absolute(abs_tmp)
		out["error"] = "sha256 verification failed after copy"
		return out
	# Atomic replace: remove existing then rename temp.
	if FileAccess.file_exists(dest):
		DirAccess.remove_absolute(abs_dest)
	var err := DirAccess.rename_absolute(abs_tmp, abs_dest)
	if err != OK:
		# Fallback: try copy via DirAccess not needed; report error.
		out["error"] = "failed to install pack: %s" % str(err)
		return out
	var state := load_state()
	var packs: Dictionary = state.get("packs", {})
	packs[pack_name] = {
		"name": pack_name,
		"version": int(version),
		"sha256": str(expected_sha256).to_lower(),
		"path": dest,
	}
	state["packs"] = packs
	save_state(state)
	out["ok"] = true
	out["path"] = dest
	return out


static func load_installed_pack(pack_name: String) -> Dictionary:
	var out := {"ok": false, "error": "", "path": ""}
	var info := installed_pack_info(pack_name)
	if info.is_empty():
		out["error"] = "pack not installed: %s" % pack_name
		return out
	var path := str(info.get("path", pack_path(pack_name)))
	var sha := str(info.get("sha256", ""))
	if not FileAccess.file_exists(path):
		out["error"] = "pack file missing: %s" % pack_name
		return out
	if not verify_sha256(path, sha):
		out["error"] = "pack sha256 mismatch: %s" % pack_name
		return out
	var ok := ProjectSettings.load_resource_pack(path, true)
	if not ok:
		out["error"] = "failed to load resource pack: %s" % pack_name
		return out
	out["ok"] = true
	out["path"] = path
	return out


static func entry_gate(pack_name: String, manifest_entry: Dictionary = {}) -> Dictionary:
	# Returns {allowed:bool, reason:String, needs_download:bool}
	var out := {"allowed": false, "reason": "", "needs_download": false}
	var info := installed_pack_info(pack_name)
	if manifest_entry.is_empty():
		# No manifest: allow only if a valid installed pack exists.
		if info.is_empty():
			out["reason"] = "missing"
			return out
		var path := str(info.get("path", pack_path(pack_name)))
		var sha := str(info.get("sha256", ""))
		if FileAccess.file_exists(path) and verify_sha256(path, sha):
			out["allowed"] = true
			out["reason"] = "installed"
			return out
		out["reason"] = "missing"
		return out
	# Manifest known: require current.
	if is_pack_current(pack_name, manifest_entry):
		out["allowed"] = true
		out["reason"] = "current"
		return out
	if info.is_empty() or not is_pack_installed(pack_name):
		out["reason"] = "missing"
		out["needs_download"] = true
		return out
	out["reason"] = "stale"
	out["needs_download"] = true
	return out


static func pack_name_for_level(level_index: int) -> String:
	# Tower floors 1-5 (6-9,11) and roof (12) => tower pack. Track (10) => track pack.
	if level_index == 6 or level_index == 7 or level_index == 8 or level_index == 9 or level_index == 11 or level_index == 12:
		return PACK_TOWER
	if level_index == 10:
		return PACK_TRACK
	return ""


static func pack_display_name(pack_name: String) -> String:
	if pack_name == PACK_TOWER:
		return "Tower"
	if pack_name == PACK_TRACK:
		return "Track"
	return pack_name


# --- Core A/B update system (v1.26.0) ---
# Two slots on device: user://updates/slot_a.pck and user://updates/slot_b.pck.
# An update downloads to the inactive slot, is sha256-verified there, then the
# active pointer flips. The old working slot is kept until the new slot boots ok.
# If the new slot fails to load, roll back to the old slot automatically.

const UPDATE_STATE_PATH := "user://updates.json"
const UPDATES_DIR := "user://updates"
const CORE_PACK := "core"
const SLOT_A := "a"
const SLOT_B := "b"

static func default_update_state() -> Dictionary:
	return {
		"active_slot": "",
		"last_good_slot": "",
		"slots": {
			"a": {"version": 0, "sha256": "", "path": UPDATES_DIR + "/slot_a.pck", "boot_ok": false},
			"b": {"version": 0, "sha256": "", "path": UPDATES_DIR + "/slot_b.pck", "boot_ok": false},
		},
	}

static func ensure_updates_dir() -> void:
	var abs_dir := ProjectSettings.globalize_path(UPDATES_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)


static func _ensure_updates_dir() -> void:
	ensure_updates_dir()

static func load_update_state() -> Dictionary:
	var d := default_update_state()
	if not FileAccess.file_exists(UPDATE_STATE_PATH):
		return d
	var f := FileAccess.open(UPDATE_STATE_PATH, FileAccess.READ)
	if f == null:
		return d
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return d
	var pd: Dictionary = parsed
	var active := str(pd.get("active_slot", ""))
	if active == SLOT_A or active == SLOT_B or active == "":
		d["active_slot"] = active
	var last_good := str(pd.get("last_good_slot", ""))
	if last_good == SLOT_A or last_good == SLOT_B or last_good == "":
		d["last_good_slot"] = last_good
	var slots_val: Variant = pd.get("slots", null)
	if typeof(slots_val) == TYPE_DICTIONARY:
		var slots: Dictionary = slots_val
		for slot_name in [SLOT_A, SLOT_B]:
			var sv: Variant = slots.get(slot_name, null)
			if typeof(sv) != TYPE_DICTIONARY:
				continue
			var sd: Dictionary = sv
			var entry: Dictionary = d["slots"][slot_name]
			entry["version"] = int(sd.get("version", 0))
			entry["sha256"] = str(sd.get("sha256", "")).to_lower()
			entry["path"] = str(sd.get("path", UPDATES_DIR + "/slot_%s.pck" % slot_name))
			entry["boot_ok"] = bool(sd.get("boot_ok", false))
			d["slots"][slot_name] = entry
	return d

static func save_update_state(d: Dictionary) -> void:
	_ensure_updates_dir()
	var f := FileAccess.open(UPDATE_STATE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))

static func slot_path(slot_name: String) -> String:
	return UPDATES_DIR + "/slot_%s.pck" % slot_name

static func inactive_slot(state: Dictionary) -> String:
	var active := str(state.get("active_slot", ""))
	if active == SLOT_A:
		return SLOT_B
	return SLOT_A

static func other_slot(slot_name: String) -> String:
	return SLOT_B if slot_name == SLOT_A else SLOT_A

static func parse_core_manifest(text: String) -> Dictionary:
	# Extends manifest parsing with optional "core" entry and "min_apk_version".
	# Returns {"ok":bool,"error":String,"packs":Dictionary,"core":Dictionary,"min_apk_version":int}
	var base := parse_manifest(text)
	var out := {"ok": false, "error": "", "packs": {}, "core": {}, "min_apk_version": 0}
	if not bool(base.get("ok", false)):
		out["error"] = str(base.get("error", "invalid manifest"))
		return out
	out["packs"] = base.get("packs", {})
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		out["error"] = "manifest is not a JSON object"
		return out
	var root: Dictionary = parsed
	var min_apk_val: Variant = root.get("min_apk_version", 0)
	if typeof(min_apk_val) != TYPE_INT and typeof(min_apk_val) != TYPE_FLOAT:
		out["error"] = "min_apk_version is invalid"
		return out
	var min_apk := int(min_apk_val)
	if min_apk < 0:
		out["error"] = "min_apk_version is invalid"
		return out
	out["min_apk_version"] = min_apk
	var core_val: Variant = root.get("core", null)
	if core_val == null:
		out["ok"] = true
		return out
	if typeof(core_val) != TYPE_DICTIONARY:
		out["error"] = "core entry is not an object"
		return out
	var core: Dictionary = core_val
	for field_name in REQUIRED_FIELDS:
		if not core.has(field_name):
			out["error"] = "core missing field: %s" % field_name
			return out
	var name := str(core.get("name", ""))
	var url := str(core.get("url", ""))
	var sha := str(core.get("sha256", "")).to_lower()
	if name != CORE_PACK:
		out["error"] = "core has invalid name"
		return out
	if url == "" or not (url.begins_with("https://") or url.begins_with("http://") or url.begins_with("file://")):
		out["error"] = "core has invalid url"
		return out
	if not is_valid_sha256(sha):
		out["error"] = "core has invalid sha256"
		return out
	var ver_val: Variant = core.get("version", null)
	if typeof(ver_val) != TYPE_INT and typeof(ver_val) != TYPE_FLOAT:
		out["error"] = "core has invalid version"
		return out
	var ver := int(ver_val)
	if ver < 1:
		out["error"] = "core has invalid version"
		return out
	var bytes_val: Variant = core.get("bytes", null)
	if typeof(bytes_val) != TYPE_INT and typeof(bytes_val) != TYPE_FLOAT:
		out["error"] = "core has invalid bytes"
		return out
	var bcount := int(bytes_val)
	if bcount < 1:
		out["error"] = "core has invalid bytes"
		return out
	out["core"] = {
		"name": name,
		"version": ver,
		"url": url,
		"sha256": sha,
		"bytes": bcount,
	}
	out["ok"] = true
	return out

static func core_update_available(core_entry: Dictionary, state: Dictionary, installed_apk_version: int = 0) -> bool:
	if core_entry.is_empty():
		return false
	var ver := int(core_entry.get("version", 0))
	# A pack at or below the installed APK version is stale, never an
	# update (1.28.1 hotfix: manifest core v33 was offered to APK 34).
	if installed_apk_version > 0 and ver <= installed_apk_version:
		return false
	var active := str(state.get("active_slot", ""))
	if active != SLOT_A and active != SLOT_B:
		return ver > 0
	var slots: Dictionary = state.get("slots", {})
	var active_info: Dictionary = slots.get(active, {})
	var installed_ver := int(active_info.get("version", 0))
	var installed_sha := str(active_info.get("sha256", "")).to_lower()
	var manifest_sha := str(core_entry.get("sha256", "")).to_lower()
	if ver != installed_ver:
		return ver > installed_ver
	# same version but different hash means different build; treat as update
	return manifest_sha != "" and manifest_sha != installed_sha

static func min_apk_version_ok(min_apk_version: int, installed_apk_version: int) -> bool:
	return int(installed_apk_version) >= int(min_apk_version)

static func install_core_update_to_inactive(source_path: String, core_entry: Dictionary, state: Dictionary) -> Dictionary:
	# Verifies sha256 of source_path, installs into inactive slot, flips pointer.
	# Does NOT load the pack. Returns {ok,error,slot,path,rolled_back}
	var out := {"ok": false, "error": "", "slot": "", "path": "", "rolled_back": false}
	var expected_sha := str(core_entry.get("sha256", "")).to_lower()
	var version := int(core_entry.get("version", 0))
	if not verify_sha256(source_path, expected_sha):
		out["error"] = "sha256 verification failed"
		return out
	_ensure_updates_dir()
	var slot := inactive_slot(state)
	var dest := slot_path(slot)
	var abs_dest := ProjectSettings.globalize_path(dest)
	var abs_tmp := abs_dest + ".tmp"
	var in_f := FileAccess.open(source_path, FileAccess.READ)
	if in_f == null:
		out["error"] = "cannot read source update"
		return out
	var data := in_f.get_buffer(in_f.get_length())
	in_f.close()
	var out_f := FileAccess.open(dest + ".tmp", FileAccess.WRITE)
	if out_f == null:
		out["error"] = "cannot write temp update"
		return out
	out_f.store_buffer(data)
	out_f.close()
	if not verify_sha256(dest + ".tmp", expected_sha):
		DirAccess.remove_absolute(abs_tmp)
		out["error"] = "sha256 verification failed after copy"
		return out
	if FileAccess.file_exists(dest):
		DirAccess.remove_absolute(abs_dest)
	var err := DirAccess.rename_absolute(abs_tmp, abs_dest)
	if err != OK:
		out["error"] = "failed to install update: %s" % str(err)
		return out
	# Flip pointer to new slot; mark boot_ok false until loaded successfully.
	var slots: Dictionary = state.get("slots", {})
	slots[slot] = {"version": version, "sha256": expected_sha, "path": dest, "boot_ok": false}
	state["slots"] = slots
	# keep last_good_slot as current active (old working slot)
	var prev_active := str(state.get("active_slot", ""))
	if prev_active == SLOT_A or prev_active == SLOT_B:
		state["last_good_slot"] = prev_active
	state["active_slot"] = slot
	save_update_state(state)
	out["ok"] = true
	out["slot"] = slot
	out["path"] = dest
	return out

static func mark_slot_boot_ok(state: Dictionary, slot_name: String) -> Dictionary:
	var slots: Dictionary = state.get("slots", {})
	if typeof(slots.get(slot_name, null)) == TYPE_DICTIONARY:
		var sd: Dictionary = slots[slot_name]
		sd["boot_ok"] = true
		slots[slot_name] = sd
		state["slots"] = slots
	state["last_good_slot"] = slot_name
	state["active_slot"] = slot_name
	save_update_state(state)
	return state

static func read_update_resource_list() -> Array:
	# Optional file shipped inside a core update pack listing resources to
	# reload with CACHE_MODE_IGNORE after the pack is mounted. This makes
	# script/scene overrides take effect without an app restart (Godot 4.7.2
	# caches scripts by path; normal load() keeps the cached version).
	var out: Array = []
	const MANIFEST_PATH := "res://core_update_manifest.json"
	if not FileAccess.file_exists(MANIFEST_PATH):
		return out
	var f := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if f == null:
		return out
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = parsed
	var files_val: Variant = d.get("files", null)
	if typeof(files_val) != TYPE_ARRAY:
		return out
	for item in (files_val as Array):
		if typeof(item) == TYPE_STRING:
			var p := str(item)
			if p.begins_with("res://"):
				out.append(p)
	return out


static func reload_resources_from_list(paths: Array) -> Dictionary:
	var out := {"ok": true, "reloaded": [], "missing": []}
	for item in paths:
		if typeof(item) != TYPE_STRING:
			continue
		var p := str(item)
		if p == "" or not p.begins_with("res://"):
			continue
		# Never reload the executing title script (1.28.1 hotfix: reloading
		# source main.gd over the compiled one crashed the title screen).
		# The scene reload after apply picks the pack version up safely.
		if p == "res://main.gd":
			continue
		if not ResourceLoader.exists(p):
			out["missing"].append(p)
			continue
		var r := ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
		if r == null:
			out["missing"].append(p)
			out["ok"] = false
		else:
			out["reloaded"].append(p)
	return out


static func load_active_core_update(state: Dictionary, installed_apk_version: int = 0) -> Dictionary:
	# Loads the active slot pack. If it fails, rolls back to last_good_slot.
	# Returns {ok,error,slot,rolled_back,version,reloaded}
	var out := {"ok": false, "error": "", "slot": "", "rolled_back": false, "version": 0, "reloaded": []}
	var active := str(state.get("active_slot", ""))
	if active != SLOT_A and active != SLOT_B:
		out["ok"] = true
		out["error"] = "no active update slot"
		return out
	var slots: Dictionary = state.get("slots", {})
	var active_info: Dictionary = slots.get(active, {})
	var path := str(active_info.get("path", slot_path(active)))
	var sha := str(active_info.get("sha256", ""))
	var version := int(active_info.get("version", 0))
	# Stale pack guard (1.28.1 hotfix): a pack at or below the installed
	# APK version must never mount over the newer APK. Clear the slot
	# pointer and run the base game.
	if installed_apk_version > 0 and version <= installed_apk_version:
		state["active_slot"] = ""
		save_update_state(state)
		out["ok"] = true
		out["error"] = "stale core pack ignored (pack v%d <= apk %d)" % [version, installed_apk_version]
		out["version"] = version
		return out
	if not FileAccess.file_exists(path):
		return _rollback_core_update(state, "active update file missing")
	if not verify_sha256(path, sha):
		return _rollback_core_update(state, "active update sha256 mismatch")
	var loaded := ProjectSettings.load_resource_pack(path, true)
	if not loaded:
		return _rollback_core_update(state, "active update failed to load")
	# Reload changed resources so script/scene overrides take effect without
	# an app restart (see Godot 4.7.2 cache probe in v126 report).
	var reload_paths := read_update_resource_list()
	if not reload_paths.is_empty():
		var rr := reload_resources_from_list(reload_paths)
		out["reloaded"] = rr.get("reloaded", [])
	state = mark_slot_boot_ok(state, active)
	out["ok"] = true
	out["slot"] = active
	out["version"] = version
	return out

static func _rollback_core_update(state: Dictionary, reason: String) -> Dictionary:
	var out := {"ok": false, "error": reason, "slot": "", "rolled_back": false, "version": 0}
	var last_good := str(state.get("last_good_slot", ""))
	var active := str(state.get("active_slot", ""))
	# mark failed active as not boot_ok
	var slots: Dictionary = state.get("slots", {})
	if active == SLOT_A or active == SLOT_B:
		if typeof(slots.get(active, null)) == TYPE_DICTIONARY:
			var sd: Dictionary = slots[active]
			sd["boot_ok"] = false
			slots[active] = sd
			state["slots"] = slots
	if last_good == SLOT_A or last_good == SLOT_B:
		var good_info: Dictionary = slots.get(last_good, {})
		var path := str(good_info.get("path", slot_path(last_good)))
		var sha := str(good_info.get("sha256", ""))
		var version := int(good_info.get("version", 0))
		if FileAccess.file_exists(path) and verify_sha256(path, sha):
			var loaded := ProjectSettings.load_resource_pack(path, true)
			if loaded:
				state["active_slot"] = last_good
				state["slots"] = slots
				save_update_state(state)
				out["rolled_back"] = true
				out["slot"] = last_good
				out["version"] = version
				out["error"] = reason + "; rolled back to previous slot"
				return out
	# No good slot to roll back to; clear active slot so base APK runs.
	state["active_slot"] = ""
	state["slots"] = slots
	save_update_state(state)
	out["rolled_back"] = true
	out["error"] = reason + "; rolled back to base game"
	return out

static func active_update_label(state: Dictionary) -> String:
	var active := str(state.get("active_slot", ""))
	if active != SLOT_A and active != SLOT_B:
		return "base"
	var slots: Dictionary = state.get("slots", {})
	var info: Dictionary = slots.get(active, {})
	var ver := int(info.get("version", 0))
	if ver <= 0:
		return "slot %s" % active.to_upper()
	return "v%s · slot %s" % [str(ver), active.to_upper()]
