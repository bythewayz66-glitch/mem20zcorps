class_name Boss
extends Node3D
## Gorethax, the Chainbound Devourer — the Level 1 (WaterShack Yard) boss.
## Sketchfab import by Atahan3D, CC-BY (see models/GORETHAX.md). This is NOT
## a Kilnz model: one static mesh, no animations, no skin, no camera/light
## nodes, so nothing is stripped. Walk bob/sway and the attack lunge are
## procedural, and the death fall mirrors the zombie. Movement and hits are
## distance-based like the zombie — no physics body, works headless and on
## phones. Spawns on wave 5 and every 5th wave after that, yard only.

signal died(b: Boss)

const GLB_PATH := "res://models/gorethax.glb"
const BASE_SCALE := 2.5
# Model space: feet at y -0.89, crown at y +0.88 (AABB from the GLB).
const MODEL_HALF_HEIGHT := 0.89
const HEAD_LOCAL := 0.78
# Wave-1 zombie HP is 50; the boss starts at ~40x that and grows.
const BASE_HP := 2000.0
const TOKEN_DROP := 50
const SCORE_VALUE := 1000
const FENCE_DAMAGE := 40.0
const PLAYER_DAMAGE := 35.0
const SPEED := 1.0

var game: Node = null
var hp := BASE_HP
var max_hp := BASE_HP
var speed := SPEED
var damage := PLAYER_DAMAGE
var score_value := SCORE_VALUE
var token_drop := TOKEN_DROP
var state := "walk"
var alive := true

var _attack_cd := 0.0
var _groan_cd := 0.0
var _walk_phase := 0.0
var _dying_t := 0.0
var _lunge_t := 0.0
var _trap_cd := 0.0
var _target_segment := -1
var _rng := RandomNumberGenerator.new()

var _mesh: MeshInstance3D = null


static func is_boss_wave(wave: int, layout: String) -> bool:
	return layout == "yard" and wave >= 5 and wave % 5 == 0


static func appearance_for(wave: int) -> int:
	return wave / 5


static func hp_for(appearance: int) -> float:
	return BASE_HP * (1.0 + 0.5 * float(maxi(appearance, 1) - 1))


func _ready() -> void:
	_rng.randomize()
	_walk_phase = _rng.randf() * TAU
	_groan_cd = _rng.randf_range(2.0, 5.0)
	_build_model()


func _build_model() -> void:
	scale = Vector3(BASE_SCALE, BASE_SCALE, BASE_SCALE)
	var glb := load(GLB_PATH) as PackedScene
	if glb == null:
		push_error("Boss GLB missing: " + GLB_PATH)
		return
	var inst := glb.instantiate() as Node3D
	# The GLB is one node ("output_unwrapped") holding one mesh. Lift the
	# whole instance so the model's feet (y -0.89) sit on the ground.
	inst.position = Vector3(0, MODEL_HALF_HEIGHT, 0)
	add_child(inst)
	var stack: Array = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			_mesh = n
			break


func setup(appearance: int) -> void:
	max_hp = hp_for(appearance)
	hp = max_hp
	speed = SPEED
	damage = PLAYER_DAMAGE
	score_value = SCORE_VALUE
	token_drop = TOKEN_DROP


func is_alive() -> bool:
	return alive and state != "dying"


func head_height() -> float:
	return global_position.y + HEAD_LOCAL * scale.y


func take_damage(amount: float, headshot: bool) -> bool:
	if not is_alive():
		return false
	var total := amount * (2.0 if headshot else 1.0)
	hp -= total
	if hp <= 0.0:
		die()
		return true
	return false


func die() -> void:
	if state == "dying":
		return
	state = "dying"
	alive = false
	_dying_t = 0.0
	died.emit(self)


func _process(delta: float) -> void:
	if state == "dying":
		_dying_t += delta
		var p := clampf(_dying_t / 0.6, 0.0, 1.0)
		rotation.x = -PI * 0.5 * p
		position.y = -0.25 * p
		if _dying_t > 1.8:
			queue_free()
		return
	if game == null or not is_instance_valid(game):
		return
	_trap_cd = maxf(0.0, _trap_cd - delta)
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_lunge_t = maxf(0.0, _lunge_t - delta)
	_groan_cd -= delta
	# Base pose + lunge shake, applied every frame; walk/fence add sway on top.
	var lunge := 0.0
	if _lunge_t > 0.0:
		lunge = _lunge_t / 0.3
	rotation.x = 0.08 + 0.35 * lunge
	rotation.z = sin(_lunge_t * 90.0) * 0.02 if _lunge_t > 0.0 else 0.0
	var player: Node3D = game.player
	if player == null:
		return
	var to_player: Vector3 = player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	if _groan_cd <= 0.0:
		_groan_cd = _rng.randf_range(5.0, 10.0)
		if dist < 30.0:
			AudioGen.play_groan(game, dist)
	if state == "attack_fence":
		_attack_fence(delta)
		return
	# Heavy reach: Gorethax swings from further out than a zombie.
	if dist < 2.4 and game.player_alive():
		if _attack_cd <= 0.0:
			_attack_cd = 1.2
			_lunge_t = 0.3
			game.player.take_damage(damage)
			AudioGen.play_hit(game)
		return
	# Walk toward the player; the fence may block the way.
	var dir := to_player.normalized()
	var step: Vector3 = dir * speed * delta
	var next: Vector3 = global_position + step
	var seg: int = game.fence_segment_at_crossing(global_position, next)
	if seg >= 0:
		state = "attack_fence"
		_target_segment = seg
		_attack_cd = 0.3
		return
	# Spike traps hurt the boss as it crosses them.
	if game.trap_damage_at(next) > 0.0 and _trap_cd <= 0.0:
		_trap_cd = 1.0
		take_damage(game.trap_damage_at(next), false)
		if not is_alive():
			return
	global_position = next
	rotation.y = atan2(dir.x, dir.z)
	# Procedural menace: slow bob and sway, no baked animation to play.
	_walk_phase += delta * speed * 2.0
	position.y = 0.06 * absf(sin(_walk_phase))
	rotation.z += sin(_walk_phase * 0.7) * 0.06
	rotation.x += sin(_walk_phase * 0.5) * 0.03


func _attack_fence(delta: float) -> void:
	if _target_segment < 0 or not game.fence_segment_alive(_target_segment):
		state = "walk"
		_target_segment = -1
		return
	# Barbed wire bites back while Gorethax chews the fence.
	var barbed: int = game.upgrade_level("barbed")
	if barbed > 0:
		take_damage(3.0 * barbed * delta, false)
		if not is_alive():
			return
	# The electric fence bites harder.
	var elec: int = game.upgrade_level("electric")
	if elec > 0:
		take_damage(8.0 * elec * delta, false)
		if not is_alive():
			return
	# Face the fence and chew, shaking the whole bulk with each bite.
	var seg_pos: Vector3 = game.fence_segment_pos(_target_segment)
	var dir: Vector3 = seg_pos - global_position
	dir.y = 0.0
	if dir.length() > 0.01:
		rotation.y = atan2(dir.x, dir.z)
	_walk_phase += delta * 5.0
	rotation.z += sin(_walk_phase) * 0.12
	rotation.x += sin(_walk_phase * 0.5) * 0.15
	if _attack_cd <= 0.0:
		_attack_cd = 0.8
		game.damage_fence_segment(_target_segment, FENCE_DAMAGE)
