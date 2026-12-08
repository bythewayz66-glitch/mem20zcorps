class_name TownMinimap
extends Control
## Saints Row-style minimap for the roam town: streets, landmarks, the
## player dot and zombie dots. Used small on the HUD and big in the pause
## menu map. Draws from live game state; call queue_redraw() to refresh.

var game: Node = null
var big := false


func _to_map(p: Vector3) -> Vector2:
	var half: float = game.arena_half
	var scale := minf(size.x, size.y) / (half * 2.0 + 10.0)
	return size * 0.5 + Vector2(p.x, p.z) * scale


func _draw() -> void:
	if game == null:
		return
	var half: float = game.arena_half
	var scale := minf(size.x, size.y) / (half * 2.0 + 10.0)
	# Ground.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.07, 0.04))
	# Main Street (north-south) and the two cross streets (east-west).
	var road := Color(0.16, 0.16, 0.17)
	var c := size * 0.5
	draw_rect(Rect2(Vector2(c.x - 4.0 * scale, 0), Vector2(8.0 * scale, size.y)), road)
	for z in [-16.0, 16.0]:
		var zy: float = c.y + z * scale
		draw_rect(Rect2(Vector2(0, zy - 4.0 * scale), Vector2(size.x, 8.0 * scale)), road)
	# District blocks (visual filler flanking Main Street).
	var block_col := Color(0.13, 0.12, 0.14)
	for sx in [-1.0, 1.0]:
		for z in [-32.0, -6.0]:
			var bp := _to_map(Vector3(sx * 14.0, 0, z))
			draw_rect(Rect2(bp - Vector2(4.0 * scale, 5.0 * scale), Vector2(8.0 * scale, 10.0 * scale)), block_col)
	# Track lot: dirt + gold outline (southeast).
	var tp := _to_map(TownData.TRACK_POS)
	draw_rect(Rect2(tp - Vector2(12.0 * scale, 9.0 * scale), Vector2(24.0 * scale, 18.0 * scale)), Color(0.32, 0.26, 0.18))
	draw_rect(Rect2(tp - Vector2(12.0 * scale, 9.0 * scale), Vector2(24.0 * scale, 18.0 * scale)), Color(1.0, 0.78, 0.15), false, 2.0)
	# The shack (southwest).
	var sp := _to_map(TownData.SHACK_POS)
	draw_rect(Rect2(sp - Vector2(4.0 * scale, 3.0 * scale), Vector2(8.0 * scale, 6.0 * scale)), Color(0.42, 0.30, 0.18))
	# The tower (north end of Main Street).
	var twp := _to_map(TownData.TOWER_POS)
	draw_rect(Rect2(twp - Vector2(4.0 * scale, 4.75 * scale), Vector2(8.0 * scale, 9.5 * scale)), Color(0.08, 0.32, 0.33))
	# Zombies (red) then the player (green) on top.
	var zd := 3.0 if not big else 5.0
	for z in game.zombies:
		if is_instance_valid(z):
			draw_circle(_to_map(z.global_position), zd, Color(1.0, 0.25, 0.25))
	if game.player != null:
		draw_circle(_to_map(game.player.global_position), 4.0 if not big else 7.0, Color(0.22, 1.0, 0.42))
		draw_arc(_to_map(game.player.global_position), 7.0 if not big else 11.0, 0, TAU, 16, Color(0.22, 1.0, 0.42), 1.5)
