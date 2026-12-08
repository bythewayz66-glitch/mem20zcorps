class_name WorldMap
extends Control
## The world map of La Jara: 5 level nodes on a stylized dark map,
## connected by a road. Levels unlock in order; each node shows its
## best wave / score / stars. Tapping an unlocked node starts it.

const COL_BG := Color("0a0f0a")
const COL_PANEL := Color("16210f")
const COL_PANEL2 := Color("1e2d14")
const COL_GREEN := Color("39ff6a")
const COL_GREEN_DIM := Color("7ac74f")
const COL_TEXT := Color("e8f5d8")
const COL_MUTED := Color("9db38a")
const COL_GOLD := Color(1.0, 0.78, 0.15)
const COL_RED := Color("ff5555")
const COL_ROAD := Color(0.25, 0.24, 0.20)

# Node positions along the road (landscape 1280x720). The last node is the
# free-roam town — always open, never locked.
const NODES: Array = [
	Vector2(180, 560), Vector2(400, 460), Vector2(620, 520),
	Vector2(840, 380), Vector2(1060, 300), Vector2(1150, 200),
]

var _save: Dictionary = {}


func _ready() -> void:
	InputSetup.ensure_actions()
	GameOptions.load_all()
	GameOptions.apply()
	_save = GameSave.load_save()
	var bg := ColorRect.new()
	bg.color = COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# Faint area labels.
	_add_area_label("LA JARA", Vector2(560, 60), 64, Color(0.16, 0.22, 0.13))
	_add_area_label("GABE'S WATERSHACK", Vector2(90, 640), 22, COL_MUTED)
	_add_area_label("MAIN STREET", Vector2(760, 250), 22, COL_MUTED)
	_add_area_label("THE ROAD", Vector2(1000, 180), 22, COL_MUTED)
	_add_area_label("FREE ROAM", Vector2(1080, 130), 22, COL_MUTED)
	# The road connecting the nodes.
	var line := Line2D.new()
	line.points = PackedVector2Array(NODES)
	line.width = 10.0
	line.default_color = COL_ROAD
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(line)
	var line2 := Line2D.new()
	line2.points = PackedVector2Array(NODES)
	line2.width = 3.0
	line2.default_color = Color(0.8, 0.7, 0.2, 0.6)
	line2.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(line2)
	# Title + back.
	var header := HBoxContainer.new()
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.position = Vector2(16, 10)
	header.add_theme_constant_override("separation", 16)
	add_child(header)
	var back := _button("‹ BACK", 22)
	back.custom_minimum_size = Vector2(150, 52)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://main.tscn"))
	header.add_child(back)
	var title := _label("WORLD MAP — LA JARA, COLORADO", 32, COL_GREEN)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var tokens := _label("TOKENS: %d" % int(_save["tokens"]), 24, COL_GOLD)
	tokens.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(tokens)
	# Level nodes. The free-roam town (last node) unlocks only after the
	# fifth level (The Road) is cleared — five levels first, then roam.
	# Tower floors are NOT on this map: they are entered from the town
	# streets, never from the world map (v1.13.0 — the level table now
	# has 8 entries but only 6 nodes).
	var unlocked: int = int(_save["unlocked"])
	for i in range(Levels.TOWN_INDEX + 1):
		_add_node(i, NODES[i], i <= unlocked)
	# "You are here" marker at the highest unlocked level.
	var here := _label("▼ YOU ARE HERE", 20, COL_GREEN)
	here.position = NODES[unlocked] + Vector2(-70, -118)
	add_child(here)


func _add_area_label(text: String, pos: Vector2, size: int, color: Color) -> void:
	var l := _label(text, size, color)
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)


func _add_node(idx: int, pos: Vector2, is_unlocked: bool) -> void:
	var lvl: Dictionary = Levels.get_level(idx)
	var vb := VBoxContainer.new()
	vb.position = pos - Vector2(90, 40)
	vb.custom_minimum_size = Vector2(180, 0)
	vb.add_theme_constant_override("separation", 4)
	add_child(vb)
	var b := _button("FREE ROAM" if idx == Levels.TOWN_INDEX else "LEVEL %d" % (idx + 1), 22)
	b.custom_minimum_size = Vector2(180, 56)
	b.disabled = not is_unlocked
	if is_unlocked:
		b.pressed.connect(_start_level.bind(idx))
	vb.add_child(b)
	var name_l := _label(String(lvl["short"]), 20, COL_TEXT)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(name_l)
	var best: Dictionary = (_save["best"] as Dictionary).get(str(idx), {})
	if not is_unlocked:
		var lock_l := _label("LOCKED — finish Level %d" % idx, 16, COL_RED)
		lock_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(lock_l)
	elif best.is_empty():
		var fresh := _label("Not played yet", 16, COL_MUTED)
		fresh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(fresh)
	else:
		var stars := ""
		for s in range(int(best.get("stars", 0))):
			stars += "*"
		var best_l := _label("Best: Wave %d   Score %d   Stars %s" % [
			int(best.get("wave", 0)), int(best.get("score", 0)), stars], 16, COL_GOLD)
		best_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		best_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(best_l)


func _start_level(idx: int) -> void:
	AudioGen.play_click(self)
	GameSave.launch_level = idx
	GameSave.launch_run = {}
	get_tree().change_scene_to_file("res://game.tscn")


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


func _button(text: String, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", COL_TEXT)
	b.add_theme_stylebox_override("normal", _style(COL_PANEL, COL_GREEN_DIM))
	b.add_theme_stylebox_override("hover", _style(COL_PANEL2, COL_GREEN))
	b.add_theme_stylebox_override("pressed", _style(Color("0f2a12"), COL_GREEN))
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
