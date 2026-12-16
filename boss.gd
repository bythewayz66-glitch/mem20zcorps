class_name Boss
extends Node3D
## Gorethax, the Chainbound Devourer — the Level 1 (WaterShack Yard) boss.
## Sketchfab import by Atahan3D, CC-BY (see models/GORETHAX.md). This is NOT
## a Kilnz model: one static mesh, no animations, no skin, no camera/light
## nodes, so nothing is stripped. Walk bob/sway and the attack lunge are
## procedural, and the death fall mirrors the zombie. Movement and hits are
## distance-based like the zombie — no physics body, works headless and on
## phones. Spawns on wave 5 and every 5th wave after that, yard only.
## Also supports OpenClaw (v1.18.0, tower roof final boss) via setup_openclaw().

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

const OPENCLAW_GLB_PATH := "res://models/swap/openclaw_robot_new.glb"
const OPENCLAW_BASE_SCALE := 2.2
# Normalized robot: grounded at y=0, height ~2.12m in model space.
const OPENCLAW_MODEL_HALF_HEIGHT := 0.0
const OPENCLAW_HEAD_LOCAL := 1.8

var game: Node = null
var hp := BASE_HP
var max_hp := BASE_HP
var speed := SPEED
var damage := PLAYER_DAMAGE
var score_value := SCORE_VALUE
var token_drop := TOKEN_DROP
var state := "walk"
var alive := true
var kind := "gorethax"
var boss_name := "GORETHAX"

var _attack_cd := 0.0
var _groan_cd := 0.0
var _walk_phase := 0.0
var _dying_t := 0.0
var _lunge_t := 0.0
var _trap_cd := 0.0
var _target_segment := -1
var _rng := RandomNumberGenerator.new()

var _mesh: MeshInstance3D = null
var _anim_player: AnimationPlayer = null

# OpenClaw B1 (v1.26.0): telegraphed attacks + 2 phases.
var _phase := 1
var _charge_t := 0.0
var _windup_t := 0.0
var _recover_t := 0.0
var _charge_dir := Vector3.ZERO
var _charge_hit := false
var _low_hp_said := false
var _circle_dir := 1.0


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


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for c in n.get_children():
		var found := _find_anim(c)
		if found != null:
			return found
	return null


func _play_anim(aname: String) -> void:
	if _anim_player == null or not is_instance_valid(_anim_player):
		return
	if not _anim_player.has_animation(aname):
		return
	if _anim_player.current_animation != aname:
		_anim_player.play(aname)


func _play_openclaw_state(state_name: String) -> void:
	# B1: map AI states to staged RobotArmature clips (verified in CREDITS.md).
	# Clips: RobotArmature|Idle, RobotArmature|Dance, RobotArmature|Jump (and others if present).
	if kind != "openclaw":
		return
	var clip := "RobotArmature|Idle"
	match state_name:
		"walk":
			clip = "RobotArmature|Idle" # no confirmed walk cycle; move by code, honest in report
		"charge":
			clip = "RobotArmature|Jump" if _anim_player != null and _anim_player.has_animation("RobotArmature|Jump") else "RobotArmature|Idle"
		"windup":
			clip = "RobotArmature|Idle"
		"recover":
			clip = "RobotArmature|Idle"
		"dead":
			clip = "RobotArmature|Idle"
		_:
			clip = "RobotArmature|Idle"
	_play_anim(clip)


func _model_aabb(n: Node, t: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var nt := t
	if n is Node3D:
		nt = t * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var a: AABB = nt * (n as MeshInstance3D).get_aabb()
		out = a
		first = false
	for c in n.get_children():
		var a2 := _model_aabb(c, nt)
		if a2.size == Vector3.ZERO:
			continue
		if first:
			out = a2
			first = false
		else:
			out = out.merge(a2)
	return out


func _build_model() -> void:
	# Clear any previous model (supports setup_openclaw() after default _ready build).
	for c in get_children():
		if c is Node3D and c.name != "":
			# keep nothing from previous model builds; boss has no other Node3D children
			c.queue_free()
	_mesh = null
	_anim_player = null
	var path := GLB_PATH
	var base_scale := BASE_SCALE
	var lift := MODEL_HALF_HEIGHT
	if kind == "openclaw":
		path = OPENCLAW_GLB_PATH
		base_scale = OPENCLAW_BASE_SCALE
		lift = OPENCLAW_MODEL_HALF_HEIGHT
	scale = Vector3(base_scale, base_scale, base_scale)
	var glb := load(path) as PackedScene
	if glb == null:
		push_error("Boss GLB missing: " + path)
		return
	var inst := glb.instantiate() as Node3D
	add_child(inst)
	if kind == "openclaw":
		# Normalize staged robot to boss size (model is in cm-scale units).
		var aabb := _model_aabb(inst, Transform3D.IDENTITY)
		var h := aabb.size.y
		if h > 0.001:
			var sc := 2.5 / h
			inst.scale = Vector3(sc, sc, sc)
			var a2 := _model_aabb(inst, Transform3D.IDENTITY)
			var center := a2.position + a2.size * 0.5
			inst.position.x -= center.x
			inst.position.z -= center.z
			inst.position.y -= a2.position.y
		_play_openclaw_state("idle")
	else:
		# Lift so the model's feet sit on the ground (Gorethax needs lift; OpenClaw is grounded).
		inst.position = Vector3(0, lift, 0)
	_anim_player = _find_anim(inst)
	if kind == "openclaw":
		_play_openclaw_state("idle")
	var stack: Array = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			_mesh = n
			if kind != "openclaw":
				break


func setup(appearance: int) -> void:
	max_hp = hp_for(appearance)
	hp = max_hp
	speed = SPEED
	damage = PLAYER_DAMAGE
	score_value = SCORE_VALUE
	token_drop = TOKEN_DROP
	kind = "gorethax"
	boss_name = "GORETHAX"


func setup_openclaw() -> void:
	kind = "openclaw"
	boss_name = "OPENCLAW"
	max_hp = TowerData.OPENCLAW_HP
	hp = max_hp
	speed = TowerData.OPENCLAW_SPEED
	damage = TowerData.OPENCLAW_DAMAGE
	score_value = TowerData.OPENCLAW_SCORE
	token_drop = TowerData.OPENCLAW_TOKENS
	_phase = 1
	_charge_t = 0.0
	_windup_t = 0.0
	_recover_t = 0.0
	_charge_dir = Vector3.ZERO
	_circle_dir = 1.0 if _rng.randf() > 0.5 else -1.0
	# Always ensure the OpenClaw model is loaded (ready() may have built default).
	_build_model()


func is_alive() -> bool:
	return alive and state != "dying"


func head_height() -> float:
	var hl := HEAD_LOCAL
	if kind == "openclaw":
		hl = OPENCLAW_HEAD_LOCAL
	return global_position.y + hl * scale.y


func take_damage(amount: float, headshot: bool) -> bool:
	if not is_alive():
		return false
	var total := amount * (2.0 if headshot else 1.0)
	hp -= total
	if kind == "openclaw" and not _low_hp_said and hp > 0.0 and hp <= max_hp * 0.25:
		_low_hp_said = true
		if game != null and is_instance_valid(game) and game.has_method("_say_dialogue"):
			game._say_dialogue("oc-2-06", true)
	if hp <= 0.0:
		die()
		return true
	return false


func die() -> void:
	if state == "dying":
		return
	state = "dying"
	alive = false
	if kind == "openclaw" and game != null and is_instance_valid(game) and game.has_method("_say_dialogue"):
		game._say_dialogue("oc-2-07", true)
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
	# B1: OpenClaw gets telegraphed attacks and 2 phases.
	if kind == "openclaw":
		_tick_openclaw(delta, player, to_player, dist)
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


func _tick_openclaw(delta: float, player: Node3D, to_player: Vector3, dist: float) -> void:
	# Phase 2 at 50% HP: faster, more aggressive.
	var phase2 := hp <= max_hp * 0.5
	if phase2 and _phase == 1:
		_phase = 2
		speed = TowerData.OPENCLAW_SPEED * 1.25
		damage = TowerData.OPENCLAW_DAMAGE * 1.1
		_show_phase_banner()
		if game != null and is_instance_valid(game) and game.has_method("_say_dialogue"):
			game._say_dialogue("oc-2-04", true)
	var phase_speed_mul := 1.35 if _phase >= 2 else 1.0

	# Recover after charge
	if _recover_t > 0.0:
		_play_openclaw_state("recover")
		_recover_t -= delta
		_walk_phase += delta * 2.0
		position.y = 0.04 * absf(sin(_walk_phase))
		rotation.x = lerpf(rotation.x, 0.0, delta * 4.0)
		rotation.z = sin(_walk_phase * 0.8) * 0.05
		return

	# Windup telegraph before charge
	if _windup_t > 0.0:
		_play_openclaw_state("windup")
		_windup_t -= delta
		_walk_phase += delta * 10.0
		# Telegraph: shake/crouch and face player
		if dist > 0.01:
			var dir := to_player.normalized()
			rotation.y = atan2(dir.x, dir.z)
		position.y = -0.08 + 0.03 * absf(sin(_walk_phase * 2.0))
		rotation.z = sin(_walk_phase * 2.0) * 0.12
		rotation.x = -0.15 + sin(_walk_phase) * 0.05
		if _windup_t <= 0.0:
			# Start charge
			_charge_t = 0.45 if _phase == 1 else 0.55
			_charge_dir = to_player.normalized() if dist > 0.01 else Vector3(0, 0, 1)
			_charge_hit = false
		return

	# Charge attack
	if _charge_t > 0.0:
		_play_openclaw_state("charge")
		_charge_t -= delta
		var charge_speed := speed * (3.2 if _phase >= 2 else 2.6)
		var next := global_position + _charge_dir * charge_speed * delta
		# keep on roof arena bounds
		next.x = clampf(next.x, -18.0, 18.0)
		next.z = clampf(next.z, -18.0, 18.0)
		global_position = next
		rotation.y = atan2(_charge_dir.x, _charge_dir.z)
		_walk_phase += delta * 12.0
		position.y = 0.05 * absf(sin(_walk_phase))
		rotation.x = 0.25
		rotation.z = sin(_walk_phase) * 0.08
		# Hit player during charge
		if dist < 2.2 and game.player_alive() and _attack_cd <= 0.0:
			_charge_hit = true
			_attack_cd = 0.8
			_lunge_t = 0.25
			game.player.take_damage(damage)
			AudioGen.play_hit(game)
		if _charge_t <= 0.0:
			if not _charge_hit and game != null and is_instance_valid(game) and game.has_method("_say_dialogue"):
				game._say_dialogue("oc-2-03")
			_recover_t = 0.7 if _phase == 1 else 0.45
			_attack_cd = maxf(_attack_cd, 0.6)
		return

	# Normal movement: circle/pressure player, then occasional telegraphed charge.
	_play_openclaw_state("walk")
	if dist < 2.2 and game.player_alive():
		if _attack_cd <= 0.0:
			_attack_cd = 0.9 if _phase == 1 else 0.65
			_lunge_t = 0.3
			game.player.take_damage(damage)
			AudioGen.play_hit(game)
		return

	# Decide to start a telegraphed charge.
	if _attack_cd <= 0.0 and dist > 4.0 and dist < 18.0:
		_windup_t = 0.75 if _phase == 1 else 0.5
		if game != null and is_instance_valid(game) and game.has_method("_say_dialogue"):
			game._say_dialogue("oc-2-02")
		_attack_cd = 2.2 if _phase == 1 else 1.4
		return

	# Circle/approach movement
	var dir := to_player.normalized() if dist > 0.01 else Vector3.FORWARD
	var side := Vector3(-dir.z, 0, dir.x) * _circle_dir
	var move_dir := (dir * 0.8 + side * 0.6).normalized()
	if dist < 4.5:
		move_dir = (side * 0.9 - dir * 0.2).normalized()
	elif dist > 10.0:
		move_dir = dir
	var step := move_dir * speed * phase_speed_mul * delta
	var next := global_position + step
	next.x = clampf(next.x, -18.0, 18.0)
	next.z = clampf(next.z, -18.0, 18.0)
	global_position = next
	rotation.y = atan2(dir.x, dir.z)
	_walk_phase += delta * speed * 2.4 * phase_speed_mul
	position.y = 0.06 * absf(sin(_walk_phase))
	rotation.z += sin(_walk_phase * 0.8) * 0.08
	rotation.x += sin(_walk_phase * 0.5) * 0.04
	# occasional direction flip
	if _rng.randf() < delta * 0.15:
		_circle_dir *= -1.0


func _show_phase_banner() -> void:
	if game != null and is_instance_valid(game) and game.has_method("_show_banner"):
		game._show_banner("OPENCLAW PHASE 2 — IT'S ANGRY!")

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
