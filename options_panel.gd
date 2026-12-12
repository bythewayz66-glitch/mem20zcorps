class_name OptionsPanel
extends Control
## Options screen: VOLUME (master), MUSIC, SFX, look sensitivity,
## vibration toggle, GFX (shadows / glow / MSAA / brightness), QUALITY presets
## (Low / Medium / High / Ultra), and Reset Save Data. Every control
## applies immediately and is saved to disk.

signal closed
signal save_reset

const COL_PANEL := Color("16210f")
const COL_PANEL2 := Color("1e2d14")
const COL_GREEN := Color("39ff6a")
const COL_GREEN_DIM := Color("7ac74f")
const COL_TEXT := Color("e8f5d8")
const COL_MUTED := Color("9db38a")
const COL_RED := Color("ff5555")

var _master: HSlider
var _music: HSlider
var _sfx: HSlider
var _sens: HSlider
var _vib: CheckButton
var _shadows: CheckButton
var _glow: CheckButton
var _msaa: OptionButton
var _bright: HSlider
var _quality_label: Label
var _quality_buttons: Dictionary = {}
var _reset_btn: Button
var _reset_armed := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(COL_PANEL, COL_GREEN_DIM, 14, 2))
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(vb)
	var header := HBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := _label("OPTIONS", 34, COL_GREEN)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := _button("BACK", 22)
	back.custom_minimum_size = Vector2(120, 44)
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.pressed.connect(func() -> void: closed.emit())
	header.add_child(back)
	vb.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	body.add_child(_section("VOLUME"))
	_master = _slider_row(body, "Master Volume", 0.0, 1.0, 0.05)
	_master.value_changed.connect(func(v: float) -> void: GameOptions.setv("master", v))
	body.add_child(_section("MUSIC"))
	_music = _slider_row(body, "Music Volume", 0.0, 1.0, 0.05)
	_music.value_changed.connect(func(v: float) -> void: GameOptions.setv("music", v))
	body.add_child(_section("SFX"))
	_sfx = _slider_row(body, "Sound Effects Volume", 0.0, 1.0, 0.05)
	_sfx.value_changed.connect(func(v: float) -> void: GameOptions.setv("sfx", v))
	body.add_child(_section("LOOK"))
	_sens = _slider_row(body, "Look Sensitivity", 0.3, 2.5, 0.05)
	_sens.value_changed.connect(func(v: float) -> void: GameOptions.setv("sensitivity", v))
	_vib = _check_row(body, "Vibration (on hit / pickup)")
	_vib.toggled.connect(func(on: bool) -> void: GameOptions.setv("vibration", on))
	body.add_child(_section("GFX"))
	_shadows = _check_row(body, "Shadows")
	_shadows.toggled.connect(func(on: bool) -> void: _set_gfx("shadows", on))
	_glow = _check_row(body, "Glow / Bloom")
	_glow.toggled.connect(func(on: bool) -> void: _set_gfx("glow", on))
	_msaa = _option_row(body, "Anti-Aliasing (MSAA)", ["Off", "2x", "4x", "8x"])
	_msaa.item_selected.connect(func(idx: int) -> void: _set_gfx("msaa", idx))
	_bright = _slider_row(body, "Brightness", 0.5, 2.0, 0.05)
	_bright.value_changed.connect(func(v: float) -> void: GameOptions.setv("brightness", v))
	body.add_child(_section("QUALITY"))
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 8)
	_quality_label = _label("", 22, COL_GREEN)
	qrow.add_child(_quality_label)
	for preset in ["Low", "Medium", "High", "Ultra"]:
		var b := _button(preset, 20)
		b.custom_minimum_size = Vector2(150, 52)
		b.pressed.connect(_apply_quality.bind(preset))
		qrow.add_child(b)
		_quality_buttons[preset] = b
	body.add_child(qrow)
	body.add_child(_label("Quality sets resolution scale, shadows, glow, anti-aliasing and particle counts all at once. Changing a GFX toggle after that makes it Custom.", 16, COL_MUTED))
	_reset_btn = _button("RESET SAVE DATA", 22)
	_reset_btn.custom_minimum_size = Vector2(300, 56)
	_reset_btn.add_theme_stylebox_override("normal", _style(Color("2a0f0f"), COL_RED))
	_reset_btn.add_theme_stylebox_override("hover", _style(Color("3d1414"), COL_RED))
	_reset_btn.pressed.connect(_on_reset_pressed)
	body.add_child(_reset_btn)
	_refresh()


func _style(bg: Color, border: Color, radius: int = 12, border_w: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _button(text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", COL_TEXT)
	b.add_theme_stylebox_override("normal", _style(COL_PANEL2, COL_GREEN_DIM))
	b.add_theme_stylebox_override("hover", _style(Color("243d18"), COL_GREEN))
	b.add_theme_stylebox_override("pressed", _style(Color("0f2a12"), COL_GREEN))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


func _section(text: String) -> Label:
	var l := _label(text, 24, COL_GREEN)
	l.add_theme_constant_override("line_spacing", 4)
	return l


func _slider_row(parent: VBoxContainer, name: String, min_v: float, max_v: float, step: float) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := _label(name, 22, COL_TEXT)
	l.custom_minimum_size = Vector2(300, 40)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(200, 40)
	row.add_child(s)
	parent.add_child(row)
	return s


func _check_row(parent: VBoxContainer, name: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = name
	c.add_theme_font_size_override("font_size", 22)
	c.add_theme_color_override("font_color", COL_TEXT)
	parent.add_child(c)
	return c


func _option_row(parent: VBoxContainer, name: String, items: Array) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := _label(name, 22, COL_TEXT)
	l.custom_minimum_size = Vector2(300, 40)
	row.add_child(l)
	var o := OptionButton.new()
	for it in items:
		o.add_item(it)
	o.add_theme_font_size_override("font_size", 22)
	o.custom_minimum_size = Vector2(220, 44)
	row.add_child(o)
	parent.add_child(row)
	return o


func _set_gfx(key: String, value: Variant) -> void:
	GameOptions.setv(key, value)
	GameOptions.setv("quality", "Custom")
	_refresh_quality_label()


func _apply_quality(preset: String) -> void:
	GameOptions.apply_quality(preset)
	_refresh()


func _refresh_quality_label() -> void:
	_quality_label.text = "Preset: %s" % String(GameOptions.getv("quality", "High"))


func _refresh() -> void:
	_master.value = float(GameOptions.getv("master", 0.8))
	_music.value = float(GameOptions.getv("music", 0.6))
	_sfx.value = float(GameOptions.getv("sfx", 0.9))
	_sens.value = float(GameOptions.getv("sensitivity", 1.0))
	_vib.button_pressed = bool(GameOptions.getv("vibration", true))
	_shadows.button_pressed = bool(GameOptions.getv("shadows", true))
	_glow.button_pressed = bool(GameOptions.getv("glow", true))
	_msaa.selected = clampi(int(GameOptions.getv("msaa", 2)), 0, 3)
	_bright.value = float(GameOptions.getv("brightness", 1.0))
	_refresh_quality_label()
	_reset_armed = false
	_reset_btn.text = "RESET SAVE DATA"


func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_btn.text = "ARE YOU SURE? TAP AGAIN TO ERASE EVERYTHING"
		return
	GameSave.reset_all()
	GameOptions.load_all()
	GameOptions.apply()
	save_reset.emit()
	_refresh()
