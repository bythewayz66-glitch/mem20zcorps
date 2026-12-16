class_name PlaytoCompanion
extends CharacterBody3D
## Playto companion (A8, v1.27.0). Memorial companion: follows the player,
## barks, attacks zombies, retrieves tokens. Never killed.

const FOLLOW_DIST := 3.0
const CATCHUP_DIST := 7.0
const TELEPORT_DIST := 28.0
const ATTACK_RANGE := 2.2
const ATTACK_DAMAGE := 18.0
const ATTACK_CD := 0.8
const TOKEN_RANGE := 10.0
const SPEED := 4.2
const CATCHUP_SPEED := 7.0

var game: Node = null
var _attack_cd := 0.0
var _bark_cd := 0.0
var _target_zombie: Node3D = null
var _carried_token: Node3D = null
var _model: Node3D = null
var _bark_label: Label3D = null

func _ready() -> void:
	name = "PlaytoCompanion"
	collision_layer = 0
	collision_mask = 1
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 0.8
	col.shape = shape
	col.position = Vector3(0, 0.4, 0)
	add_child(col)
	var glb := load("res://models/swap/dog_playto.glb") as PackedScene
	if glb != null:
		_model = glb.instantiate()
		_model.name = "Model"
		add_child(_model)
	else:
		# Fallback visible marker (should not happen; model exists in repo).
		var mi := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(0.5, 0.3, 0.8)
		mi.mesh = m
		mi.position = Vector3(0, 0.25, 0)
		add_child(mi)
		_model = mi
	_bark_label = Label3D.new()
	_bark_label.text = "WOOF!"
	_bark_label.visible = false
	_bark_label.pixel_size = 0.01
	_bark_label.modulate = Color(1.0, 0.95, 0.7)
	_bark_label.position = Vector3(0, 1.0, 0)
	add_child(_bark_label)

func _physics_process(delta: float) -> void:
	if game == null or not is_instance_valid(game) or game.player == null:
		return
	# Not present in car.
	if bool(game.get("_driving")):
		visible = false
		return
	visible = true
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_bark_cd = maxf(0.0, _bark_cd - delta)
	if _bark_label != null and _bark_cd < 0.6:
		_bark_label.visible = false

	var player: Node3D = game.player
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist_player := to_player.length()

	# If carried token got freed/collected, drop reference.
	if _carried_token != null and not is_instance_valid(_carried_token):
		_carried_token = null

	# Deliver carried token.
	if _carried_token != null and is_instance_valid(_carried_token):
		if dist_player < 1.6:
			_deliver_token()
		else:
			_move_toward(player.global_position, CATCHUP_SPEED, delta)
		return

	# Retrieve nearest token.
	var token := _nearest_token()
	if token != null:
		var to_token := token.global_position - global_position
		to_token.y = 0.0
		if to_token.length() < 1.2:
			_pickup_token(token)
		else:
			_move_toward(token.global_position, SPEED, delta)
			_maybe_bark(false)
		return

	# Attack nearest zombie.
	var z := _nearest_zombie()
	if z != null:
		var to_z := z.global_position - global_position
		to_z.y = 0.0
		var dz := to_z.length()
		if dz < ATTACK_RANGE:
			_face(z.global_position)
			_maybe_bark(true)
			if _attack_cd <= 0.0:
				_attack_cd = ATTACK_CD
				if z.has_method("take_damage"):
					z.call("take_damage", ATTACK_DAMAGE, false)
					if game.has_method("_say_dialogue"):
						game._say_dialogue("pl-2-05")
		else:
			_move_toward(z.global_position, SPEED, delta)
			_maybe_bark(true)
		return

	# Follow player.
	if dist_player > TELEPORT_DIST:
		global_position = player.global_position - to_player.normalized() * FOLLOW_DIST
		velocity = Vector3.ZERO
	elif dist_player > FOLLOW_DIST:
		var spd := CATCHUP_SPEED if dist_player > CATCHUP_DIST else SPEED
		_move_toward(player.global_position, spd, delta)
	else:
		velocity = Vector3.ZERO
		move_and_slide()
		_face(player.global_position - to_player.normalized())


func _move_toward(target: Vector3, spd: float, _delta: float) -> void:
	var to := target - global_position
	to.y = 0.0
	if to.length() < 0.1:
		velocity = Vector3.ZERO
		move_and_slide()
		return
	var dir := to.normalized()
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd
	velocity.y = 0.0
	move_and_slide()
	_face(target)


func _face(target: Vector3) -> void:
	var to := target - global_position
	to.y = 0.0
	if to.length() > 0.01:
		rotation.y = atan2(to.x, to.z)


func _nearest_zombie() -> Node3D:
	var best: Node3D = null
	var best_d := 12.0
	for z in game.zombies:
		if not is_instance_valid(z):
			continue
		var n := z as Node3D
		var d := global_position.distance_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


func _nearest_token() -> Node3D:
	var best: Node3D = null
	var best_d := TOKEN_RANGE
	for t in get_tree().get_nodes_in_group("tokens"):
		if not is_instance_valid(t):
			continue
		var n := t as Node3D
		if n.has_method("is_claimed") and bool(n.call("is_claimed")):
			continue
		var d := global_position.distance_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


func _pickup_token(token: Node3D) -> void:
	if token == null or not is_instance_valid(token):
		return
	if token.has_method("claim_by"):
		var ok := bool(token.call("claim_by", self))
		if not ok:
			return
	_carried_token = token
	# hide while carried
	token.visible = false
	token.set_process(false)


func _deliver_token() -> void:
	if _carried_token == null or not is_instance_valid(_carried_token):
		_carried_token = null
		return
	var t := _carried_token
	_carried_token = null
	if t.has_method("deliver_to_player"):
		t.call("deliver_to_player")
	else:
		# fallback: let it collect normally
		t.visible = true
		t.set_process(true)
		if t.has_method("_collect"):
			t.call("_collect")
	if game != null and is_instance_valid(game) and game.has_method("_say_dialogue"):
		game._say_dialogue("pl-2-04")


func _maybe_bark(loud: bool) -> void:
	if _bark_cd > 0.0:
		return
	_bark_cd = 1.2 if loud else 2.5
	if _bark_label != null:
		_bark_label.visible = true
	# audible bark cue
	AudioGen.play_bark(game)
