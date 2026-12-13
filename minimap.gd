class_name TownMinimap
extends Control
## Saints Row-style minimap for the roam town (v2.0.0): the real La Jara
## streets and buildings from TownReal, the player dot and zombie dots.
## Used small on the HUD and big in the pause menu map. The big map
## labels streets and named buildings right on the map (Jesse, Dec 8);
## the small one stays clean — the current street name lives in the HUD
## label underneath it instead. Draws from live game state; call
## queue_redraw() to refresh.

var game: Node = null
var big := false


func _gui_input(event: InputEvent) -> void:
	if game == null:
		return
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	# Convert minimap click to world XZ.
	var local: Vector2 = mb.position
	var half: float = float(game.arena_half)
	var scale := minf(size.x, size.y) / (half * 2.0 + 10.0)
	var world_xz := (local - size * 0.5) / scale
	if game.has_method("set_waypoint_from_map"):
		game.call("set_waypoint_from_map", Vector3(world_xz.x, 0.0, world_xz.y))
	accept_event()


func _to_map(p: Vector3) -> Vector2:
	var half: float = game.arena_half
	var scale := minf(size.x, size.y) / (half * 2.0 + 10.0)
	return size * 0.5 + Vector2(p.x, p.z) * scale


func _street_mid(name: String) -> Vector2:
	for s in TownReal.STREETS:
		var st: Dictionary = s
		if String(st["name"]) == name:
			var pts: Array = st["points"]
			var mid: Vector3 = pts[pts.size() / 2]
			return _to_map(mid)
	return Vector2(-100, -100)


func _draw() -> void:
	if game == null:
		return
	var half: float = game.arena_half
	var scale := minf(size.x, size.y) / (half * 2.0 + 10.0)
	# Ground.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.07, 0.04))
	# Real streets as lines.
	var road := Color(0.16, 0.16, 0.17)
	for s in TownReal.STREETS:
		var st: Dictionary = s
		var pts: Array = st["points"]
		for i in range(pts.size() - 1):
			draw_line(_to_map(pts[i]), _to_map(pts[i + 1]), road,
				maxf(2.0, float(st["width"]) * scale))
	# Real buildings.
	var block_col := Color(0.13, 0.12, 0.14)
	for b in TownReal.BUILDINGS:
		var bd: Dictionary = b
		var bp := _to_map(Vector3(float(bd["x"]), 0, float(bd["z"])))
		draw_rect(Rect2(bp - Vector2(float(bd["w"]) * scale / 2.0, float(bd["d"]) * scale / 2.0),
			Vector2(float(bd["w"]) * scale, float(bd["d"]) * scale)), block_col)
	# Track lot: dirt + gold outline (southeast).
	var tp := _to_map(TownReal.TRACK_POS)
	draw_rect(Rect2(tp - Vector2(12.0 * scale, 9.0 * scale), Vector2(24.0 * scale, 18.0 * scale)), Color(0.32, 0.26, 0.18))
	draw_rect(Rect2(tp - Vector2(12.0 * scale, 9.0 * scale), Vector2(24.0 * scale, 18.0 * scale)), Color(1.0, 0.78, 0.15), false, 2.0)
	# The shack at 407 Walnut.
	var sp := _to_map(TownReal.SHACK_POS)
	draw_rect(Rect2(sp - Vector2(4.0 * scale, 3.0 * scale), Vector2(8.0 * scale, 6.0 * scale)), Color(0.42, 0.30, 0.18))
	# The tower past the west end of Main Street.
	var twp := _to_map(TownReal.TOWER_POS)
	draw_rect(Rect2(twp - Vector2(4.0 * scale, 4.75 * scale), Vector2(8.0 * scale, 9.5 * scale)), Color(0.08, 0.32, 0.33))
	# Labels on the big pause map, right on the map.
	if big:
		var font := ThemeDB.fallback_font
		var ink := Color(0.85, 0.92, 0.75)
		var gold := Color(1.0, 0.85, 0.4)
		draw_string(font, _street_mid("East Main Street") + Vector2(-30, -8), "MAIN ST", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
		draw_string(font, _street_mid("Walnut Street") + Vector2(8, 0), "WALNUT ST", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
		draw_string(font, _street_mid("3rd Street") + Vector2(-20, 18), "3RD ST", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
		draw_string(font, _street_mid("4th Street") + Vector2(-20, 18), "4TH ST", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
		draw_string(font, _street_mid("Broadway Avenue") + Vector2(8, 0), "BROADWAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
		draw_string(font, twp + Vector2(-28, -14), "OPENCODE INC", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.66, 0.96, 0.85))
		draw_string(font, sp + Vector2(-24, -10), "WATERSHACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		draw_string(font, tp + Vector2(-26, 26), "TRACK LOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		for b in TownReal.BUILDINGS:
			var bd: Dictionary = b
			var nm := String(bd["name"])
			if nm != "":
				var bp := _to_map(Vector3(float(bd["x"]), 0, float(bd["z"])))
				draw_string(font, bp + Vector2(-24, -8), nm.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, gold)
	# Waypoint marker (1.29.0).
	if game.has_method("get_waypoint_world") and bool(game.call("get_waypoint_world_active")):
		var wp: Vector3 = game.call("get_waypoint_world")
		var wpp := _to_map(wp)
		draw_circle(wpp, 5.0 if not big else 8.0, Color(1.0, 0.9, 0.2, 0.95))
		draw_arc(wpp, 9.0 if not big else 14.0, 0, TAU, 20, Color(1.0, 0.9, 0.2, 0.95), 2.0)
		if game.player != null:
			draw_line(_to_map(game.player.global_position), wpp, Color(1.0, 0.9, 0.2, 0.35), 1.5)
	# Zombies (red) then the player (green) on top.
	var zd := 3.0 if not big else 5.0
	for z in game.zombies:
		if is_instance_valid(z):
			draw_circle(_to_map(z.global_position), zd, Color(1.0, 0.25, 0.25))
	if game.player != null:
		draw_circle(_to_map(game.player.global_position), 4.0 if not big else 7.0, Color(0.22, 1.0, 0.42))
		draw_arc(_to_map(game.player.global_position), 7.0 if not big else 11.0, 0, TAU, 16, Color(0.22, 1.0, 0.42), 1.5)
