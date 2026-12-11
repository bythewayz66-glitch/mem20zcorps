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
