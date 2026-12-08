extends Control
## ZCorpse cartoon preface (v1.7.0): three motion-comic panels that set up
## the story before the title screen — a Saints Row-style cold open.
## Auto-advances, tap / click / any key to skip. Shown once per app run.

static var shown := false

const PANELS: Array = [
	{
		"title": "LA JARA, COLORADO",
		"body": "The town's water has tasted wrong for years.\nNobody listened.",
		"bg": Color(0.05, 0.08, 0.16),
		"accent": Color(0.45, 0.65, 0.9),
	},
	{
		"title": "THEN THE DEAD GOT UP",
		"body": "The boil orders stopped mattering.\nThe fence stopped holding.",
		"bg": Color(0.16, 0.05, 0.04),
		"accent": Color(0.9, 0.3, 0.2),
	},
	{
		"title": "ONE MAN STAYED",
		"body": "Gabe's WaterShack. Hold the town.\nClear it, street by street.",
		"bg": Color(0.05, 0.12, 0.05),
		"accent": Color(0.22, 1.0, 0.42),
	},
]
const PANEL_TIME := 3.5

var _t := 0.0
var _idx := 0
var _leaving := false
var _bg: ColorRect
var _bar: ColorRect
var _title: Label
var _body: Label
var _count: Label


func _ready() -> void:
	if shown:
		_go_title()
		return
	shown = true
	_bg = ColorRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	_bar = ColorRect.new()
	_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_bar.position = Vector2(0, 0)
	_bar.size = Vector2(1280, 10)
	add_child(_bar)
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_CENTER)
	_title.position = Vector2(-640, -120)
	_title.size = Vector2(1280, 100)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 64)
	add_child(_title)
	_body = Label.new()
	_body.set_anchors_preset(Control.PRESET_CENTER)
	_body.position = Vector2(-640, 0)
	_body.size = Vector2(1280, 120)
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_theme_font_size_override("font_size", 28)
	_body.add_theme_color_override("font_color", Color("e8f5d8"))
	add_child(_body)
	_count = Label.new()
	_count.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_count.position = Vector2(-640, -70)
	_count.size = Vector2(1280, 30)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.add_theme_font_size_override("font_size", 20)
	_count.add_theme_color_override("font_color", Color("9db38a"))
	add_child(_count)
	var skip := Label.new()
	skip.text = "TAP TO SKIP"
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.position = Vector2(-180, -50)
	skip.size = Vector2(160, 30)
	skip.add_theme_font_size_override("font_size", 18)
	skip.add_theme_color_override("font_color", Color("9db38a"))
	add_child(skip)
	_show_panel(0)


func _show_panel(i: int) -> void:
	_idx = i
	_t = 0.0
	var p: Dictionary = PANELS[i]
	_bg.color = p["bg"]
	_bar.color = p["accent"]
	_title.text = String(p["title"])
	_title.add_theme_color_override("font_color", p["accent"])
	_body.text = String(p["body"])
	_count.text = "PANEL %d / %d" % [i + 1, PANELS.size()]


func _process(delta: float) -> void:
	if _leaving:
		return
	_t += delta
	# Fade each panel in over the first half-second.
	var a := clampf(_t / 0.5, 0.0, 1.0)
	_title.modulate.a = a
	_body.modulate.a = a
	if _t >= PANEL_TIME:
		if _idx + 1 >= PANELS.size():
			_go_title()
		else:
			_show_panel(_idx + 1)


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		_go_title()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_go_title()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_go_title()


func _go_title() -> void:
	_leaving = true
	get_tree().change_scene_to_file("res://main.tscn")
