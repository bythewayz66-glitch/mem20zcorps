class_name TitleScreen
extends Control
## ZCorpse title screen: NEW GAME / CONTINUE / WORLD MAP / OPTIONS.
## Continue resumes the autosaved run (disabled when no save exists).

const COL_BG := Color("0a0f0a")
const COL_PANEL := Color("16210f")
const COL_PANEL2 := Color("1e2d14")
const COL_GREEN := Color("39ff6a")
const COL_GREEN_DIM := Color("7ac74f")
const COL_TEXT := Color("e8f5d8")
const COL_MUTED := Color("9db38a")
const COL_GOLD := Color(1.0, 0.78, 0.15)
const BASE_VERSION := "1.27.0"

var _continue_btn: Button
var _roam_btn: Button
var _footer: Label
var _version_label: Label
var _update_status: Label
var _update_btn: Button
var _apply_btn: Button
var _options: OptionsPanel
var _update_http: HTTPRequest = null
var _manifest: Dictionary = {}
var _manifest_loaded := false
var _core_entry: Dictionary = {}
var _min_apk_version := 0
var _downloaded_update_path := ""
var _downloaded_update_entry: Dictionary = {}
var _update_downloading := false
var _update_ready_to_apply := false


func _ready() -> void:
	InputSetup.ensure_actions()
	GameOptions.load_all()
	GameOptions.apply()
	# Load active core update slot at startup (safe point). Rolls back on failure.
	var update_state := PackManager.load_update_state()
	var load_result := PackManager.load_active_core_update(update_state)
	update_state = PackManager.load_update_state()
	if bool(load_result.get("rolled_back", false)):
		# Show after UI is built; store message.
		pass

	var bg := ColorRect.new()
	bg.color = COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# Faint blood-red glow behind the logo.
	var glow := ColorRect.new()
	glow.color = Color(0.5, 0.02, 0.02, 0.25)
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	# Scrollable: the menu outgrew phone screens and pushed CHECK FOR
	# UPDATES off the bottom edge (Jesse's phone, Dec 11, 2026).
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)
	var logo := _label("ZCORPSE", 110, COL_GREEN)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(logo)
	var sub := _label("GABE'S WATERSHACK  •  LA JARA, COLORADO  •  TV-MA", 26, COL_GOLD)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var blurb := _label("One night at the shack. The dead are coming over the fence.\nHold the yard, spend your tokens, and don't let them take the house.", 20, COL_MUTED)
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(blurb)
	_version_label = _label("", 18, COL_MUTED)
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_version_label)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 18)
	vb.add_child(spacer)
	var new_btn := _button("NEW GAME", 32)
	new_btn.pressed.connect(_new_game)
	vb.add_child(new_btn)
	_continue_btn = _button("CONTINUE", 32)
	_continue_btn.pressed.connect(_continue_game)
	vb.add_child(_continue_btn)
	var map_btn := _button("WORLD MAP", 32)
	map_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://world_map.tscn"))
	vb.add_child(map_btn)
	_roam_btn = _button("FREE ROAM — LA JARA", 32)
	_roam_btn.pressed.connect(func() -> void:
		# Town is index 5 — the tower floor (index 6) is entered from
		# the streets, never from the title screen.
		GameSave.launch_level = Levels.TOWN_INDEX
		GameSave.launch_run = {}
		get_tree().change_scene_to_file("res://game.tscn")
	)
	vb.add_child(_roam_btn)
	var opt_btn := _button("OPTIONS", 32)
	opt_btn.pressed.connect(func() -> void: _options.visible = true)
	vb.add_child(opt_btn)
	_update_btn = _button("CHECK FOR UPDATES", 24)
	_update_btn.pressed.connect(_check_for_updates)
	vb.add_child(_update_btn)
	_apply_btn = _button("APPLY UPDATE", 24)
	_apply_btn.visible = false
	_apply_btn.pressed.connect(_confirm_apply_downloaded_update)
	vb.add_child(_apply_btn)
	_update_status = _label("", 18, COL_MUTED)
	_update_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_update_status)
	_footer = _label("", 20, COL_MUTED)
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_footer)
	var credit := _label("Gorethax boss model by Atahan3D (CC-BY)", 16, COL_MUTED)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(credit)
	var credit2 := _label("Winchester rifle by mezuna (CC-BY)  •  M170 Sniper Rifle by Bl4ckGh0st (CC-BY)  •  AK-47 by azoz@toji (CC-BY)", 16, COL_MUTED)
	credit2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(credit2)
	var credit3 := _label("Animated FPS Arms by Matt Rafferty (CC-BY)  •  First Person Arms by DJMaesen (CC-BY)", 16, COL_MUTED)
	credit3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(credit3)
	_refresh()
	_update_version_label()
	if bool(load_result.get("rolled_back", false)):
		_update_status.text = "Update rolled back: %s" % str(load_result.get("error", "previous update failed"))
	_options = OptionsPanel.new()
	_options.visible = false
	_options.closed.connect(func() -> void: _options.visible = false)
	_options.save_reset.connect(_refresh)
	add_child(_options)
	AudioGen.start_ambient(self)
	# Check for updates on launch (non-blocking).
	call_deferred("_check_for_updates")


func _refresh() -> void:
	var save := GameSave.load_save()
	var run: Variant = save.get("run")
	_continue_btn.disabled = run == null
	if run != null:
		var lvl: Dictionary = Levels.get_level(int((run as Dictionary).get("level", 0)))
		_continue_btn.text = "CONTINUE — %s, WAVE %d" % [String(lvl["short"]), int((run as Dictionary).get("wave", 1))]
	else:
		_continue_btn.text = "CONTINUE — NO SAVE YET"
	# Free roam unlocks only after the fifth level (The Road) is cleared.
	# (TOWN_INDEX, not count-1: tower floors live in the level table too
	# but are entered from the streets, and clearing The Road sets
	# unlocked to TOWN_INDEX — v1.13.0.)
	var roam_open: bool = int(save["unlocked"]) >= Levels.TOWN_INDEX
	_roam_btn.disabled = not roam_open
	_roam_btn.text = "FREE ROAM — LA JARA" if roam_open else "FREE ROAM — LOCKED (CLEAR THE ROAD)"
	_footer.text = "TOKENS: %d      LEVELS UNLOCKED: %d / %d" % [
		int(save["tokens"]), int(save["unlocked"]) + 1, Levels.count()]


func _update_version_label() -> void:
	var state := PackManager.load_update_state()
	var slot_label := PackManager.active_update_label(state)
	_version_label.text = "%s · %s" % [BASE_VERSION, slot_label]


func _new_game() -> void:
	AudioGen.play_click(self)
	GameSave.launch_level = 0
	GameSave.launch_run = {}
	get_tree().change_scene_to_file("res://game.tscn")


func _continue_game() -> void:
	var save := GameSave.load_save()
	var run: Variant = save.get("run")
	if run == null:
		return
	AudioGen.play_click(self)
	GameSave.launch_level = int((run as Dictionary).get("level", 0))
	GameSave.launch_run = run as Dictionary
	get_tree().change_scene_to_file("res://game.tscn")


func _check_for_updates() -> void:
	if _update_downloading:
		# acts as cancel
		_cancel_update_download()
		return
	_update_status.text = "Checking for updates..."
	if _update_http != null and is_instance_valid(_update_http):
		_update_http.queue_free()
	_update_http = HTTPRequest.new()
	_update_http.timeout = 10.0
	add_child(_update_http)
	_update_http.request_completed.connect(_on_manifest_completed.bind(_update_http))
	var err := _update_http.request(PackManager.MANIFEST_URL)
	if err != OK:
		_update_status.text = "Update check unavailable."
		_update_http.queue_free()
		_update_http = null


func _on_manifest_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, http: HTTPRequest) -> void:
	if is_instance_valid(http):
		http.queue_free()
	if http == _update_http:
		_update_http = null
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_update_status.text = "Update check unavailable (offline)."
		return
	var text := body.get_string_from_utf8()
	var parsed := PackManager.parse_core_manifest(text)
	if not bool(parsed.get("ok", false)):
		_update_status.text = "Update check failed: invalid manifest."
		return
	_manifest = parsed
	_manifest_loaded = true
	_core_entry = parsed.get("core", {})
	_min_apk_version = int(parsed.get("min_apk_version", 0))
	# If no core entry, nothing to do.
	if _core_entry.is_empty():
		_update_status.text = "Game is up to date."
		return
	var state := PackManager.load_update_state()
	if not PackManager.min_apk_version_ok(_min_apk_version, _installed_apk_version_code()):
		_update_status.text = "This update needs the new app install."
		return
	if not PackManager.core_update_available(_core_entry, state):
		_update_status.text = "Game is up to date."
		return
	# Download to inactive slot in background.
	_start_core_download()


func _installed_apk_version_code() -> int:
	# ProjectSettings has no direct APK version code getter in all Godot 4 builds;
	# use a constant that MUST match export_presets.cfg version/code.
	# BUMP THIS EVERY RELEASE. It was left at 30 (v1.26.0) through
	# 1.26.1/1.27.0, so the min_apk gate silently blocked the first
	# real A/B update on Jesse's phone (Dec 11, 2026).
	# update_system_test asserts this matches export_presets.cfg.
	# v1.27.0 = 32.
	return 32


func _start_core_download() -> void:
	if _update_downloading or _core_entry.is_empty():
		return
	_update_downloading = true
	_update_btn.text = "CANCEL DOWNLOAD"
	_update_status.text = "Downloading update... 0%"
	if _update_http != null and is_instance_valid(_update_http):
		_update_http.queue_free()
	_update_http = HTTPRequest.new()
	_update_http.timeout = 120.0
	add_child(_update_http)
	_update_http.request_completed.connect(_on_core_download_completed.bind(_update_http))
	var url := str(_core_entry.get("url", ""))
	var err := _update_http.request(url)
	if err != OK:
		_update_downloading = false
		_update_btn.text = "CHECK FOR UPDATES"
		_update_status.text = "Update download failed."
		_update_http.queue_free()
		_update_http = null


func _on_core_download_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, http: HTTPRequest) -> void:
	if is_instance_valid(http):
		http.queue_free()
	if http == _update_http:
		_update_http = null
	_update_downloading = false
	_update_btn.text = "CHECK FOR UPDATES"
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_update_status.text = "Update download failed (offline)."
		return
	PackManager.ensure_updates_dir()
	var tmp_path := PackManager.UPDATES_DIR + "/core_download.tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		_update_status.text = "Update download failed (disk)."
		return
	f.store_buffer(body)
	f.close()
	var expected_sha := str(_core_entry.get("sha256", ""))
	if not PackManager.verify_sha256(tmp_path, expected_sha):
		var abs_tmp := ProjectSettings.globalize_path(tmp_path)
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(abs_tmp)
		_update_status.text = "Update verification failed (hash mismatch). Old version kept."
		return
	_downloaded_update_path = tmp_path
	_downloaded_update_entry = _core_entry.duplicate(true)
	_update_ready_to_apply = true
	_apply_btn.visible = true
	_update_status.text = "Update downloaded and verified. Apply when ready (no restart)."


func _apply_downloaded_update() -> void:
	if not _update_ready_to_apply or _downloaded_update_entry.is_empty():
		return
	if not PackManager.min_apk_version_ok(_min_apk_version, _installed_apk_version_code()):
		_update_status.text = "This update needs the new app install."
		return
	var state := PackManager.load_update_state()
	var result := PackManager.install_core_update_to_inactive(_downloaded_update_path, _downloaded_update_entry, state)
	# cleanup temp
	var abs_tmp := ProjectSettings.globalize_path(_downloaded_update_path)
	if FileAccess.file_exists(_downloaded_update_path):
		DirAccess.remove_absolute(abs_tmp)
	_downloaded_update_path = ""
	_update_ready_to_apply = false
	_apply_btn.visible = false
	if not bool(result.get("ok", false)):
		_update_status.text = "Update install failed: %s" % str(result.get("error", "unknown"))
		return
	# Apply at safe point: load pack then reload title scene (no app restart).
	state = PackManager.load_update_state()
	var load_result := PackManager.load_active_core_update(state)
	if not bool(load_result.get("ok", false)) and str(load_result.get("error", "")) != "no active update slot":
		_update_status.text = "Update rolled back: %s" % str(load_result.get("error", "load failed"))
		_update_version_label()
		return
	_update_status.text = "Update applied."
	_update_version_label()
	# Fade/reload scene to apply updated scripts/resources.
	get_tree().change_scene_to_file("res://main.tscn")



func _process(_delta: float) -> void:
	if _update_downloading and _update_http != null and is_instance_valid(_update_http):
		var got := _update_http.get_downloaded_bytes()
		var total := _update_http.get_body_size()
		if total > 0:
			var pct := int((float(got) * 100.0) / float(total))
			_update_status.text = "Downloading update... %d%% (%d/%d bytes)" % [pct, got, total]
		else:
			_update_status.text = "Downloading update... %d bytes" % got


func _cancel_update_download() -> void:
	if _update_http != null and is_instance_valid(_update_http):
		_update_http.cancel_request()
		_update_http.queue_free()
		_update_http = null
	_update_downloading = false
	_update_btn.text = "CHECK FOR UPDATES"
	_update_status.text = "Update download cancelled."


func _confirm_apply_downloaded_update() -> void:
	if not _update_ready_to_apply or _downloaded_update_entry.is_empty():
		return
	# Confirmation: first press arms, second press applies.
	if not _apply_btn.has_meta("confirm_armed"):
		_apply_btn.set_meta("confirm_armed", true)
		_apply_btn.text = "CONFIRM APPLY UPDATE"
		_update_status.text = "Press CONFIRM APPLY UPDATE to install (no restart)."
		return
	_apply_btn.remove_meta("confirm_armed")
	_apply_btn.text = "APPLY UPDATE"
	_apply_downloaded_update()

func _style(bg: Color, border: Color, radius: int = 12, border_w: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


func _button(text: String, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(480, 72)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", COL_TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _style(COL_PANEL, COL_GREEN_DIM))
	b.add_theme_stylebox_override("hover", _style(COL_PANEL2, COL_GREEN))
	b.add_theme_stylebox_override("pressed", _style(Color("0f2a12"), COL_GREEN))
	b.add_theme_stylebox_override("focus", _style(COL_PANEL, COL_GREEN, 12, 3))
	b.add_theme_stylebox_override("disabled", _style(Color("101408"), Color("3a4a33")))
	b.add_theme_color_override("font_disabled_color", COL_MUTED)
	return b


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
