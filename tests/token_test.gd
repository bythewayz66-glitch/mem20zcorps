extends SceneTree
## Headless checks for the token magnet (v1.5.0).
## Tokens are magnetic within 10 m of the player and stay put beyond it.
## Run: timeout 120 godot --headless --path ~/workspace/zcorpse
##        --script res://tests/token_test.gd

class MockGame extends Node:
	var player: Node3D

var _passed := 0
var _failed := 0


func _check(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


func _init() -> void:
	var g := MockGame.new()
	var p := Node3D.new()
	p.position = Vector3(8, 0, 0)
	g.add_child(p)
	g.player = p
	root.add_child(g)
	var t := Token.new()
	t.position = Vector3(0, 0, 0)
	root.add_child(t)
	await process_frame
	await process_frame
	t.game = g

	# Inside the 10 m magnet radius: 8 m away gets pulled toward the player.
	var x0 := t.global_position.x
	t._process(0.5)
	_check("token 8 m away is pulled toward the player", t.global_position.x > x0 + 0.5)

	# Outside the radius: 12 m away stays put.
	p.position = Vector3(12, 0, 0)
	t.global_position = Vector3(0, 0, 0)
	var x1 := t.global_position.x
	t._process(0.5)
	_check("token 12 m away is not pulled", is_equal_approx(t.global_position.x, x1))

	# Just inside the edge: 9.5 m away still moves.
	p.position = Vector3(9.5, 0, 0)
	t.global_position = Vector3(0, 0, 0)
	var x2 := t.global_position.x
	t._process(0.5)
	_check("token 9.5 m away is pulled", t.global_position.x > x2)

	# Magnet radius constant is 10 m.
	_check("magnet radius is 10 m", is_equal_approx(Token.MAGNET_RADIUS, 10.0))

	print("token_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
