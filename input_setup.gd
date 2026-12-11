class_name InputSetup
extends RefCounted
## Keyboard actions registered in code (so project.godot needs no fragile
## serialized InputEventKey objects). Safe to call repeatedly.

static var _done := false


static func ensure_actions() -> void:
	if _done:
		return
	_done = true
	_add("move_forward", [KEY_W])
	_add("move_back", [KEY_S])
	_add("move_left", [KEY_A])
	_add("move_right", [KEY_D])
	_add("sprint", [KEY_SHIFT])
	_add("jump", [KEY_SPACE])
	_add("reload", [KEY_R])
	_add("pause_game", [KEY_ESCAPE])
	_add("view_toggle", [KEY_V])
	_add("weapon_1", [KEY_1])
	_add("weapon_2", [KEY_2])
	_add("weapon_3", [KEY_3])
	_add("weapon_4", [KEY_4])
	_add("weapon_5", [KEY_5])
	_add("weapon_6", [KEY_6])
	_add("fireball", [KEY_F])
	_add("glide", [KEY_G])
	_add("heal", [KEY_H])
	_add("interact", [KEY_E])


static func _add(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
