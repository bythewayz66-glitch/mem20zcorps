class_name Zombie
extends Node3D
## A shambling zombie built from boxes and capsules. Walks at the player,
## attacks the fence when it blocks the way, attacks the player up close,
## and dies with a fall + fade. No physics body — movement and hits are
## distance-based so the game works headless and on phones.

signal died(z: Zombie)

const SHIRTS: Array = [
	Color(0.35, 0.42, 0.30), Color(0.45, 0.38, 0.30), Color(0.30, 0.35, 0.45),
	Color(0.50, 0.30, 0.28), Color(0.40, 0.40, 0.38),
]
const SKINS: Array = [
	Color(0.45, 0.62, 0.35), Color(0.55, 0.65, 0.40), Color(0.38, 0.55, 0.32),
]

var game: Node = null
var hp := 50.0
var max_hp := 50.0
var speed := 1.7
var damage := 10.0
var score_value := 100
var token_min := 1
var token_max := 2
var state := "walk"
var alive := true
# Tower hiders (v1.11.0): dormant zombies stand still and silent until the
# player gets within dormant_range, then they wake and chase.
var dormant := false
var dormant_range := 8.0

var _attack_cd := 0.0
var _groan_cd := 0.0
var _walk_phase := 0.0
var _dying_t := 0.0
var _flash_t := 0.0
var _trap_cd := 0.0
var _target_segment := -1
var _rng := RandomNumberGenerator.new()

var _torso: MeshInstance3D
var _head: MeshInstance3D
var _arm_l: MeshInstance3D
var _arm_r: MeshInstance3D
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D
var _torso_mat: StandardMaterial3D
var _skin_mat: StandardMaterial3D
var _anim_model: Node3D = null
var _anim_player: AnimationPlayer = null
var _anim_kind := ""


func _ready() -> void:
	_rng.randomize()
	_walk_phase = _rng.randf() * TAU
	_groan_cd = _rng.randf_range(1.0, 6.0)
	_build_model()


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for c in n.get_children():
		var found := _find_anim(c)
		if found != null:
			return found
	return null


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


func _play_anim(kind: String) -> void:
	if _anim_player == null or not is_instance_valid(_anim_player):
		return
	var pick: Dictionary = get_meta("_anim_clips", {}) as Dictionary
	var aname := String(pick.get(kind, ""))
	if aname == "" or not _anim_player.has_animation(aname):
		return
	if _anim_player.current_animation != aname:
		_anim_player.play(aname)


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	add_child(m)
	return m


# Kilnz part: load a GLB under an animated anchor, strip the engine's
# default Camera/Sun, and apply materials by mesh name. default_mat goes
# on every mesh; overrides maps a mesh name to its material, or null to
# keep the GLB's own material. A null default_mat keeps all GLB materials.
func _kilnz_part(path: String, parent: Node, default_mat: Material, overrides: Dictionary) -> Node3D:
	var glb := load(path) as PackedScene
	if glb == null:
		push_error("Kilnz GLB missing: " + path)
		return null
	var inst := glb.instantiate() as Node3D
	for c in inst.get_children():
		if c is Camera3D or c is DirectionalLight3D or c is OmniLight3D:
			c.queue_free()
	var stack: Array = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if overrides.has(mi.name):
				var om: Material = overrides[mi.name]
				if om != null:
					mi.material_override = om
			elif default_mat != null:
				mi.material_override = default_mat
	parent.add_child(inst)
	return inst


func _build_model() -> void:
	var shirt := SHIRTS[_rng.randi_range(0, SHIRTS.size() - 1)] as Color
	var skin := SKINS[_rng.randi_range(0, SKINS.size() - 1)] as Color
	_torso_mat = StandardMaterial3D.new()
	_torso_mat.albedo_color = shirt
	_torso_mat.roughness = 0.95
	_skin_mat = StandardMaterial3D.new()
	_skin_mat.albedo_color = skin
	_skin_mat.roughness = 0.85
	var pants_mat := StandardMaterial3D.new()
	pants_mat.albedo_color = Color(0.16, 0.16, 0.20)
	pants_mat.roughness = 0.95
	var s := _rng.randf_range(0.95, 1.10)
	scale = Vector3(s, s, s)
	_torso = _box(Vector3(0.62, 0.72, 0.34), Vector3(0, 1.05, 0), _torso_mat)
	_torso.mesh = null
	_kilnz_part("res://models/zombie-torso.glb", _torso, _torso_mat, {"Belt": null})
	_head = MeshInstance3D.new()
	_head.position = Vector3(0, 1.62, 0)
	add_child(_head)
	_kilnz_part("res://models/zombie-head.glb", _head, _skin_mat, {})
	# Eyes: two small dark spheres.
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.02, 0.02, 0.02)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.6, 0.05, 0.02)
	eye_mat.emission_energy_multiplier = 0.8
	for ex in [-0.08, 0.08]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.035
		em.height = 0.07
		eye.mesh = em
		eye.position = Vector3(ex, 1.65, 0.18)
		eye.material_override = eye_mat
		add_child(eye)
	# Arms reach forward, zombie-style.
	_arm_l = _box(Vector3(0.14, 0.14, 0.62), Vector3(-0.38, 1.28, 0.28), _skin_mat)
	_arm_l.mesh = null
	_kilnz_part("res://models/zombie-arm.glb", _arm_l, _skin_mat, {"Sleeve": _torso_mat})
	_arm_r = _box(Vector3(0.14, 0.14, 0.62), Vector3(0.38, 1.24, 0.28), _skin_mat)
	_arm_r.mesh = null
	_kilnz_part("res://models/zombie-arm.glb", _arm_r, _skin_mat, {"Sleeve": _torso_mat})
	_arm_l.rotation.x = -0.25
	_arm_r.rotation.x = -0.35
	_leg_l = _box(Vector3(0.22, 0.68, 0.24), Vector3(-0.16, 0.34, 0), pants_mat)
	_leg_l.mesh = null
	_kilnz_part("res://models/zombie-leg.glb", _leg_l, null, {})
	_leg_r = _box(Vector3(0.22, 0.68, 0.24), Vector3(0.16, 0.34, 0), pants_mat)
	_leg_r.mesh = null
	_kilnz_part("res://models/zombie-leg.glb", _leg_r, null, {})
	# A12: animated early-content zombie models (visual only; logic unchanged).
	# zombie-animated.glb: Idle/Walk/Attack/Death. zombie-melee: idle/move/melee attack/lunge.
	var choices := [
		{"path":"res://models/zombie-animated.glb","target_h":1.8,"rot":PI,"kind":"animated","idle":"Idle","walk":"Walk","attack":"Attack","death":"Death"},
		{"path":"res://models/zombie-melee/scene.gltf","target_h":1.8,"rot":PI,"kind":"melee","idle":"idle","walk":"move","attack":"melee attack","death":"idle"},
	]
	var pick: Dictionary = choices[_rng.randi_range(0, choices.size() - 1)]
	var ps := load(String(pick["path"])) as PackedScene
	if ps != null:
		_anim_kind = String(pick.get("kind",""))
		_anim_model = ps.instantiate() as Node3D
		add_child(_anim_model)
		var aabb := _model_aabb(_anim_model, Transform3D.IDENTITY)
		var h := aabb.size.y
		if h > 0.001:
			var sc := float(pick.get("target_h", 1.8)) / h
			_anim_model.scale = Vector3(sc, sc, sc)
			var a2 := _model_aabb(_anim_model, Transform3D.IDENTITY)
			var center := a2.position + a2.size * 0.5
			# keep feet on ground, center XZ
			_anim_model.position.x -= center.x
			_anim_model.position.z -= center.z
			_anim_model.position.y -= a2.position.y
		_anim_model.rotation.y = float(pick.get("rot", PI))
		_anim_player = _find_anim(_anim_model)
		if _anim_player != null:
			var idle := String(pick.get("idle",""))
			if idle != "" and _anim_player.has_animation(idle):
				_anim_player.play(idle)
			elif _anim_player.get_animation_list().size() > 0:
				_anim_player.play(_anim_player.get_animation_list()[0])
		# Hide primitive parts when animated model is present.
		_torso.visible = false
		_head.visible = false
		_arm_l.visible = false
		_arm_r.visible = false
		_leg_l.visible = false
		_leg_r.visible = false
		# Hide old red-eye spheres too (they were added as direct children).
		for c in get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).mesh is SphereMesh:
				(c as MeshInstance3D).visible = false
		set_meta("_anim_clips", pick)


func setup(p_hp: float, p_speed: float, p_damage: float, p_score: int, p_tokens: int) -> void:
	max_hp = p_hp
	hp = p_hp
	speed = p_speed
	damage = p_damage
	score_value = p_score
	token_min = p_tokens
	token_max = p_tokens + 1


# Execs (tower floor 2, v1.13.0): dark suits, ties, slightly bigger.
# Call after _ready (after add_child) — it recolors the built model.
func make_exec() -> void:
	_torso_mat.albedo_color = Color(0.12, 0.12, 0.16)
	scale = Vector3(1.08, 1.08, 1.08)
	var tie_mat := StandardMaterial3D.new()
	tie_mat.albedo_color = Color(0.45, 0.05, 0.08)
	tie_mat.roughness = 0.9
	var tie := _box(Vector3(0.1, 0.42, 0.04), Vector3(0, 1.18, 0.19), tie_mat)
	tie.name = "ExecTie"


# Security guards (tower floor 3, v1.14.0): dark navy uniform, badge/vest
# accent. Captain is larger with a gold accent. Call after _ready.
func make_security(is_captain: bool) -> void:
	_torso_mat.albedo_color = Color(0.10, 0.12, 0.20)
	var accent := StandardMaterial3D.new()
	accent.albedo_color = Color(0.85, 0.75, 0.20) if is_captain else Color(0.70, 0.70, 0.75)
	accent.roughness = 0.5
	accent.metallic = 0.3
	# Vest stripe / badge on chest.
	var badge := _box(Vector3(0.18, 0.10, 0.04), Vector3(0.0, 1.28, 0.20), accent)
	badge.name = "SecurityBadge"
	if is_captain:
		scale = Vector3(1.12, 1.12, 1.12)
		# Shoulder bars mark the captain.
		var bar_l := _box(Vector3(0.18, 0.04, 0.12), Vector3(-0.28, 1.50, 0.06), accent)
		bar_l.name = "CaptainBarL"
		var bar_r := _box(Vector3(0.18, 0.04, 0.12), Vector3(0.28, 1.50, 0.06), accent)
		bar_r.name = "CaptainBarR"
	else:
		scale = Vector3(1.04, 1.04, 1.04)


# Board members (tower floor 4, v1.15.0): old-money executives, heavier
# and slower than execs. Call after _ready.
func make_board() -> void:
	_torso_mat.albedo_color = Color(0.10, 0.09, 0.12)
	scale = Vector3(1.12, 1.12, 1.12)
	var tie_mat := StandardMaterial3D.new()
	tie_mat.albedo_color = Color(0.72, 0.58, 0.18)
	tie_mat.roughness = 0.6
	tie_mat.metallic = 0.2
	var tie := _box(Vector3(0.12, 0.44, 0.04), Vector3(0, 1.18, 0.19), tie_mat)
	tie.name = "BoardTie"


# Monsters (tower floor 5, v1.17.0): lab-made skeleton monsters.
# Uses the normalized skeleton_zombie GLB as the visual base (Jesse-picked).
# Call after _ready.
func make_monster() -> void:
	# Hide default humanoid box parts; keep logic/node alive.
	for n in [_torso, _head, _arm_l, _arm_r, _leg_l, _leg_r]:
		if n != null:
			n.visible = false
	if _anim_model != null:
		_anim_model.visible = false
	# Hide eye spheres (direct children added in _build_model).
	for c in get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is SphereMesh:
			(c as MeshInstance3D).visible = false
	var skel := _kilnz_part("res://models/swap/monster_skeleton.glb", self, null, {})
	if skel != null:
		skel.name = "MonsterSkeleton"
		skel.scale = Vector3(1.0, 1.0, 1.0)
		skel.rotation.y = PI
	scale = Vector3(1.0, 1.0, 1.0)
	# Green lab glow marker on the monster (emissive chest tint).
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(0.2, 0.8, 0.25)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(0.2, 1.0, 0.3)
	glow_mat.emission_energy_multiplier = 1.5
	var glow := _box(Vector3(0.18, 0.18, 0.18), Vector3(0, 1.0, 0.25), glow_mat)
	glow.name = "MonsterGlow"


func is_alive() -> bool:
	return alive and state != "dying"


func head_height() -> float:
	return global_position.y + 1.62 * scale.y


func take_damage(amount: float, headshot: bool) -> bool:
	if not is_alive():
		return false
	var total := amount * (2.0 if headshot else 1.0)
	hp -= total
	_flash_t = 0.12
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
	_play_anim("death")
	died.emit(self)


func _process(delta: float) -> void:
	if state == "dying":
		_dying_t += delta
		var p := clampf(_dying_t / 0.6, 0.0, 1.0)
		rotation.x = -PI * 0.5 * p
		position.y = -0.25 * p
		var a := 1.0 - clampf((_dying_t - 0.9) / 0.8, 0.0, 1.0)
		_set_fade(a)
		if _dying_t > 1.8:
			queue_free()
		return
	if game == null or not is_instance_valid(game):
		return
	if _flash_t > 0.0:
		_flash_t -= delta
		_torso_mat.emission_enabled = true
		_torso_mat.emission = Color(0.8, 0.1, 0.05)
		_torso_mat.emission_energy_multiplier = 1.2
		if _flash_t <= 0.0:
			_torso_mat.emission_enabled = false
	_trap_cd = maxf(0.0, _trap_cd - delta)
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_groan_cd -= delta
	var player: Node3D = game.player
	if player == null:
		return
	var to_player: Vector3 = player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	# Dormant hiders wait silently until the player is close, then wake.
	if dormant:
		if dist <= dormant_range:
			dormant = false
		else:
			return
	if _groan_cd <= 0.0:
		_groan_cd = _rng.randf_range(4.0, 9.0)
		if dist < 26.0:
			AudioGen.play_groan(game, dist)
	if state == "attack_fence":
		_attack_fence(delta)
		return
	if dist < 1.7 and game.player_alive():
		if _attack_cd <= 0.0:
			_attack_cd = 0.9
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
	# Spike traps hurt zombies that cross them.
	if game.trap_damage_at(next) > 0.0 and _trap_cd <= 0.0:
		_trap_cd = 1.0
		take_damage(game.trap_damage_at(next), false)
		if not is_alive():
			return
	# Land mines blow up under zombies that step on them.
	if game.mine_hit_at(next):
		if not is_alive():
			return
	# Collision avoidance in the free-roam town (v1.9.0) and the tower
	# interior (v1.11.0): zombies slide along walls instead of walking
	# through them. Wave levels have no footprints, so this only engages
	# in roam and tower states.
	var final_pos: Vector3 = next
	if (game.state == "roam" or game.state == "tower") and game.has_method("slide_step"):
		final_pos = game.slide_step(global_position, step)
	global_position = final_pos
	rotation.y = atan2(dir.x, dir.z)
	_walk_phase += delta * speed * 3.2
	_play_anim("walk")
	var swing := sin(_walk_phase) * 0.45
	if _anim_model == null:
		_leg_l.rotation.x = swing
		_leg_r.rotation.x = -swing * 0.8
		_arm_l.rotation.x = -0.25 + sin(_walk_phase * 0.5) * 0.08
		_arm_r.rotation.x = -0.35 + cos(_walk_phase * 0.5) * 0.08
		position.y = 0.03 * absf(sin(_walk_phase))


func _attack_fence(delta: float) -> void:
	if _target_segment < 0 or not game.fence_segment_alive(_target_segment):
		state = "walk"
		_target_segment = -1
		return
	# Barbed wire bites back while the zombie chews the fence.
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
	# Face the fence and chew.
	var seg_pos: Vector3 = game.fence_segment_pos(_target_segment)
	var dir: Vector3 = seg_pos - global_position
	dir.y = 0.0
	if dir.length() > 0.01:
		rotation.y = atan2(dir.x, dir.z)
	_walk_phase += delta * 6.0
	_play_anim("attack")
	if _anim_model == null:
		_arm_l.rotation.x = -0.25 + sin(_walk_phase) * 0.35
		_arm_r.rotation.x = -0.35 + cos(_walk_phase) * 0.35
	if _attack_cd <= 0.0:
		_attack_cd = 0.8
		game.damage_fence_segment(_target_segment, 12.0)


func _set_fade(a: float) -> void:
	for mat in [_torso_mat, _skin_mat]:
		if mat.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var c: Color = mat.albedo_color
		c.a = a
		mat.albedo_color = c
