extends Control
## ZCorpse opening splash — Jesse's exact direction:
##  1. Screen fades in from black.
##  2. Glowing red blood runs down from the center, about halfway down.
##  3. The blood spells out "Z-Corps" — the letters form from the running blood.
##  4. Once the full "Z-Corps" is there, it burns and fades to soft green "mem20".
## Then into the title screen. Tap anywhere to skip.
## Everything is animated in code (tweened streaks, a reveal shader, embers,
## scripted fades) — no static image, no video file. Phone-friendly: a handful
## of ColorRects, two labels and one small CPU particle burst.

var VIEW_W := 1280.0
var VIEW_H := 720.0
var CENTER := Vector2(640.0, 360.0)

# Phase boundaries (seconds).
const T_FADE_IN := 1.0
const T_BLOOD_START := 0.7
const T_TEXT_START := 3.0
const T_TEXT_END := 5.0
const T_BURN_START := 5.2
const T_BURN_END := 6.6
const T_MEM_START := 6.6
const T_MEM_FULL := 7.6
const T_HOLD_END := 8.6
const T_FADE_OUT := 0.7

const COL_BLOOD := Color(0.85, 0.02, 0.02)
const COL_BLOOD_DARK := Color(0.45, 0.01, 0.01)
const COL_MEM_GREEN := Color(0.56, 0.90, 0.58)

var _t := 0.0
var _leaving := false
var _rng := RandomNumberGenerator.new()

var _fade_rect: ColorRect
var _glow_tex: TextureRect
var _pool_tex: TextureRect
var _streaks: Array = []
var _drips: Array = []
var _zcorps_mat: ShaderMaterial
var _zcorps_label: Label
var _zcorps_glow: Label
var _mem_label: Label
var _mem_glow: Label
var _embers: CPUParticles2D
var _skip_label: Label


func _ready() -> void:
	_rng.seed = 1337
	# Landscape layout: everything is positioned from the live viewport.
	var vs := get_viewport_rect().size
	VIEW_W = vs.x
	VIEW_H = vs.y
	CENTER = vs * 0.5
	_build_layers()
	_build_blood()
	_build_zcorps()
	_build_embers()
	_build_mem20()
	_build_fade()


func _build_layers() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Soft red ambience behind the blood.
	_glow_tex = _soft_blob(CENTER + Vector2(0, 60), Vector2(820, 620), Color(1, 0.04, 0.04, 0.0))
	add_child(_glow_tex)


func _soft_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	return gt


func _soft_blob(center: Vector2, size: Vector2, modulate: Color) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _soft_texture()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.size = size
	tr.position = center - size * 0.5
	tr.modulate = modulate
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _build_blood() -> void:
	# Central pool the blood runs out of.
	_pool_tex = _soft_blob(CENTER, Vector2(430, 260), Color(0.5, 0.01, 0.01, 0.0))
	_pool_tex.scale = Vector2(0.2, 0.2)
	_pool_tex.pivot_offset = _pool_tex.size * 0.5
	add_child(_pool_tex)

	# Drip streaks: a wide faint glow bar + a solid core + a wet tip blob.
	for i in range(14):
		var x: float = CENTER.x + _rng.randf_range(-175.0, 175.0)
		var w: float = _rng.randf_range(5.0, 16.0)
		var target: float = _rng.randf_range(140.0, 300.0)
		var delay: float = _rng.randf_range(0.0, 0.7)
		var dur: float = _rng.randf_range(1.1, 2.1)
		var shade: float = _rng.randf_range(0.55, 1.0)

		var glow := ColorRect.new()
		glow.color = Color(0.9, 0.02, 0.02, 0.16)
		glow.position = Vector2(x - w * 1.5, CENTER.y)
		glow.size = Vector2(w * 4.0, 0)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(glow)

		var core := ColorRect.new()
		core.color = Color(0.62 * shade + 0.2, 0.015, 0.015)
		core.position = Vector2(x - w * 0.5, CENTER.y)
		core.size = Vector2(w, 0)
		core.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(core)

		var tip := _soft_blob(Vector2(x, CENTER.y), Vector2(w * 2.6, w * 2.6), Color(0.75, 0.02, 0.02, 0.95))
		add_child(tip)

		_streaks.append({"x": x, "w": w, "target": target, "delay": delay, "dur": dur,
			"glow": glow, "core": core, "tip": tip, "len": 0.0})

	# Falling drips (spawned from streak tips while the blood runs).
	for i in range(10):
		var drop := _soft_blob(Vector2(0, -100), Vector2(16, 22), Color(0.8, 0.02, 0.02, 0.0))
		add_child(drop)
		_drips.append({"node": drop, "vy": 0.0, "active": false, "life": 0.0})


func _build_zcorps() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
uniform float burn : hint_range(0.0, 1.0) = 0.0;
uniform vec4 blood_color : source_color = vec4(0.85, 0.02, 0.02, 1.0);
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float incoming_a = COLOR.a;
	// Wobbly wet edge: letters reveal top -> bottom as blood writes them.
	float edge_y = reveal
		+ sin(UV.x * 47.0 + 1.7) * 0.02
		+ sin(UV.x * 13.0 - TIME * 0.7) * 0.012;
	float vis = 1.0 - smoothstep(edge_y - 0.015, edge_y + 0.015, UV.y);
	float edge_glow = exp(-abs(UV.y - edge_y) * 55.0) * step(UV.y, edge_y);
	vec3 col = blood_color.rgb;
	col += vec3(0.7, 0.06, 0.02) * edge_glow * 0.9;
	col += vec3(0.25, 0.0, 0.0) * (1.0 - UV.y) * 0.4;
	// Burn: char to black with ember flicker, then gone.
	float flick = 0.5 + 0.5 * sin(TIME * 43.0 + UV.x * 90.0 + UV.y * 60.0);
	col = mix(col, vec3(0.04, 0.015, 0.008), burn);
	col = mix(col, vec3(1.0, 0.32, 0.04), burn * 0.45 * flick);
	float alpha = tex.a * vis * incoming_a * (1.0 - burn * 0.92);
	COLOR = vec4(col, alpha);
}
"""
	_zcorps_mat = ShaderMaterial.new()
	_zcorps_mat.shader = shader
	_zcorps_mat.set_shader_parameter("reveal", 0.0)
	_zcorps_mat.set_shader_parameter("burn", 0.0)

	# Glow copy behind (same material, so reveal stays in sync; dimmer via modulate).
	_zcorps_glow = _make_text_label("Z-Corps", 126, Vector2(0, CENTER.y + 60), Vector2(VIEW_W, 220))
	_zcorps_glow.material = _zcorps_mat
	_zcorps_glow.modulate = Color(1, 1, 1, 0.30)
	add_child(_zcorps_glow)

	_zcorps_label = _make_text_label("Z-Corps", 118, Vector2(0, CENTER.y + 64), Vector2(VIEW_W, 220))
	_zcorps_label.material = _zcorps_mat
	add_child(_zcorps_label)


func _make_text_label(text: String, font_size: int, pos: Vector2, size: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_embers() -> void:
	_embers = CPUParticles2D.new()
	_embers.position = Vector2(CENTER.x, CENTER.y + 170)
	_embers.amount = 48
	_embers.lifetime = 1.4
	_embers.emitting = false
	_embers.direction = Vector2(0, -1)
	_embers.spread = 42.0
	_embers.initial_velocity_min = 45.0
	_embers.initial_velocity_max = 130.0
	_embers.gravity = Vector2(0, -25)
	_embers.damping_min = 15.0
	_embers.damping_max = 35.0
	_embers.scale_amount_min = 0.04
	_embers.scale_amount_max = 0.11
	_embers.texture = _soft_texture()
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.55, 0.08, 1.0))
	grad.set_color(1, Color(0.5, 0.05, 0.0, 0.0))
	_embers.color_ramp = grad
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.emission_rect_extents = Vector2(240, 55)
	add_child(_embers)


func _build_mem20() -> void:
	_mem_glow = _make_text_label("mem20", 92, Vector2(0, CENTER.y - 104), Vector2(VIEW_W, 180))
	_mem_glow.add_theme_color_override("font_color", COL_MEM_GREEN)
	_mem_glow.modulate = Color(1, 1, 1, 0.0)
	add_child(_mem_glow)
	_mem_label = _make_text_label("mem20", 84, Vector2(0, CENTER.y - 100), Vector2(VIEW_W, 180))
	_mem_label.add_theme_color_override("font_color", COL_MEM_GREEN)
	_mem_label.modulate = Color(1, 1, 1, 0.0)
	add_child(_mem_label)

	_skip_label = _make_text_label("TAP TO SKIP", 20, Vector2(0, VIEW_H - 60), Vector2(VIEW_W, 40))
	_skip_label.add_theme_color_override("font_color", Color(0.62, 0.70, 0.54))
	_skip_label.modulate = Color(1, 1, 1, 0.0)
	add_child(_skip_label)


func _build_fade() -> void:
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 1)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)


# ---------------------------------------------------------------- sequence

func _clamp01(x: float) -> float:
	return clampf(x, 0.0, 1.0)


func _smooth(x: float) -> float:
	var c := _clamp01(x)
	return c * c * (3.0 - 2.0 * c)


func _process(delta: float) -> void:
	if _leaving:
		return
	_t += delta
	var t := _t

	# 1. Fade in from black.
	_fade_rect.color.a = 1.0 - _smooth(t / T_FADE_IN)
	_skip_label.modulate.a = 0.4 * _smooth((t - 1.5) / 0.8)

	# 2. Blood runs down from the center.
	var blood_p := _smooth((t - T_BLOOD_START) / 1.6)
	_pool_tex.scale = Vector2(0.2, 0.2).lerp(Vector2.ONE, _smooth(blood_p * 1.4))
	_pool_tex.modulate.a = 0.9 * _clamp01(blood_p * 2.0)
	_glow_tex.modulate.a = (0.16 + 0.10 * sin(t * 3.0)) * _clamp01(blood_p * 2.0)
	for s in _streaks:
		var p := _smooth((t - T_BLOOD_START - s["delay"]) / s["dur"])
		var length: float = s["target"] * p
		s["len"] = length
		(s["core"] as ColorRect).size.y = length
		(s["glow"] as ColorRect).size.y = length
		var tip := s["tip"] as TextureRect
		tip.position = Vector2(s["x"] - tip.size.x * 0.5, CENTER.y + length - tip.size.y * 0.4)
		tip.modulate.a = 0.95 * _clamp01(p * 4.0)
	_update_drips(delta, t)

	# 3. Blood spells out "Z-Corps".
	var reveal := _smooth((t - T_TEXT_START) / (T_TEXT_END - T_TEXT_START))
	_zcorps_mat.set_shader_parameter("reveal", reveal)

	# 4. It burns and fades.
	var burn := _smooth((t - T_BURN_START) / (T_BURN_END - T_BURN_START))
	_zcorps_mat.set_shader_parameter("burn", burn)
	_embers.emitting = burn > 0.02 and burn < 0.98
	# Blood chars and dries out with the burn.
	var blood_fade := 1.0 - 0.85 * burn
	_pool_tex.modulate.a = 0.9 * _clamp01(blood_p * 2.0) * blood_fade
	_glow_tex.modulate.a = (0.16 + 0.10 * sin(t * 3.0)) * _clamp01(blood_p * 2.0) * blood_fade
	for s in _streaks:
		(s["core"] as ColorRect).modulate.a = blood_fade
		(s["glow"] as ColorRect).modulate.a = blood_fade
		(s["tip"] as TextureRect).modulate.a = 0.95 * blood_fade

	# 5. Fade to soft green "mem20".
	var mem_p := _smooth((t - T_MEM_START) / (T_MEM_FULL - T_MEM_START))
	_mem_label.modulate.a = mem_p
	_mem_glow.modulate.a = 0.35 * mem_p
	var pulse := 1.0 + 0.02 * sin(t * 2.2) * mem_p
	_mem_label.scale = Vector2(pulse, pulse)
	_mem_label.pivot_offset = _mem_label.size * 0.5
	_mem_glow.scale = Vector2(pulse, pulse)
	_mem_glow.pivot_offset = _mem_glow.size * 0.5

	# 6. Hold, fade to black, into the title screen.
	if t >= T_HOLD_END:
		_fade_rect.color.a = _smooth((t - T_HOLD_END) / T_FADE_OUT)
		if t >= T_HOLD_END + T_FADE_OUT:
			_finish()


func _update_drips(delta: float, t: float) -> void:
	var spawning := t > 1.6 and t < T_BURN_START
	for d in _drips:
		var node := d["node"] as TextureRect
		if not d["active"]:
			if spawning and _rng.randf() < 0.02:
				var s: Dictionary = _streaks[_rng.randi_range(0, _streaks.size() - 1)]
				node.position = Vector2(s["x"] - 8.0, CENTER.y + s["len"])
				node.modulate.a = 0.9
				d["vy"] = _rng.randf_range(30.0, 90.0)
				d["life"] = 0.0
				d["active"] = true
			continue
		d["vy"] = float(d["vy"]) + 950.0 * delta
		d["life"] = float(d["life"]) + delta
		node.position.y += float(d["vy"]) * delta
		node.modulate.a = 0.9 * _clamp01(1.2 - float(d["life"]) * 0.9)
		if node.position.y > VIEW_H - 40.0 or node.modulate.a <= 0.01:
			d["active"] = false
			node.modulate.a = 0.0


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventScreenTouch and event.pressed:
		_finish()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_finish()


func _finish() -> void:
	if _leaving:
		return
	_leaving = true
	_embers.emitting = false
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.35)
	tw.tween_callback(_change_to_title)


func _change_to_title() -> void:
	get_tree().change_scene_to_file("res://preface.tscn")
