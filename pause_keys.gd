class_name PauseKeys
extends Control
## Lives under the HUD (process mode ALWAYS) so Escape pauses and
## resumes even while the tree is paused. The game node itself is
## pausable, so it cannot hear the key while paused.

var game: Node = null


func _unhandled_key_input(event: InputEvent) -> void:
	if game == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			game.toggle_pause()
