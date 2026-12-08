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

var _continue_btn: Button
var _roam_btn: Button
var _footer: Label
var _options: OptionsPanel


func _ready() -> void:
	InputSetup.ensure_actions()
	GameOptions.load_all()
	GameOptions.apply()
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
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	add_child(vb)
	var logo := _label("ZCORPSE", 110, COL_GREEN)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(logo)
	var sub := _label("GABE'S WATERSHACK  •  LA JARA, COLORADO  •  TV-MA", 26, COL_GOLD)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var blurb := _label("One night at the shack. The dead are coming over the fence.\nHold the yard, spend your tokens, and don't let them take the house.", 20, COL_MUTED)
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(blurb)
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
	_options = OptionsPanel.new()
	_options.visible = false
	_options.closed.connect(func() -> void: _options.visible = false)
	_options.save_reset.connect(_refresh)
	add_child(_options)
	AudioGen.start_ambient(self)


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
