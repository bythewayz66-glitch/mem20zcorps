class_name TownNPC
extends Node3D
## A healthy townsperson walking the La Jara sidewalks (v1.9.0).
## Walks a ping-pong sidewalk route, chats when the player gets close
## (text bubble + procedural murmur), and backs away or runs when the
## player is too noisy — Saints Row pedestrians fleeing gunfire, adapted.
## No physics body — movement is distance-based like the zombies, so it
## works headless and on phones. Never walks through a building: routes
## are clear by construction (see TownData) and fleeing slides along
## walls through game.roam_slide_step.

const SHIRTS: Array = [
	Color(0.55, 0.25, 0.25), Color(0.25, 0.45, 0.60), Color(0.60, 0.55, 0.30),
	Color(0.35, 0.55, 0.35), Color(0.50, 0.35, 0.55), Color(0.65, 0.65, 0.60),
	Color(0.20, 0.30, 0.45), Color(0.70, 0.45, 0.25),
]
const PANTS: Array = [
	Color(0.16, 0.16, 0.22), Color(0.25, 0.28, 0.35), Color(0.35, 0.30, 0.25),
	Color(0.20, 0.22, 0.20),
]
const SKINS: Array = [
	Color(0.85, 0.65, 0.50), Color(0.70, 0.52, 0.38), Color(0.92, 0.75, 0.60),
	Color(0.60, 0.45, 0.33),
]
const BARKS: Array = [
	"Water's still brown on Walnut. Again.",
	"You catch the Saints game last night?",
	"Main Street's dead till the mill opens.",
	"Heard the shack's got lights again.",
	"Tell Paula the pothole ate my tire.",
	"Cold one tonight. Wind off the mesa.",
	"You see them lights over the track lot?",
	"My cousin swears he saw something at Opencode.",
	"They say the tower's been empty for years.",
	"Gas went up again. Of course it did.",
]

const FLEE_NOISE := 30.0
const CALM_NOISE := 15.0
const FLEE_CLOSE := 2.5
const CALM_DIST := 10.0
const CHATTER_DIST := 9.0

var game: Node = null
var route: Array = []
var route_i := 1
var speed := 1.2
var state := "walk"  # walk | flee
var cop := false  # v1.12.0: police officer — GLB body, patrols, fights
var cop_model := ""  # swap model name, e.g. "cop_psx_1"
var _attack_cd := 0.0

var _rng := RandomNumberGenerator.new()
var _walk_phase := 0.0
var _chatter_t := 5.0
var _bubble_t := 0.0
var _bubble: Label3D
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D
var _arm_l: MeshInstance3D
var _arm_r: MeshInstance3D
var _body: MeshInstance3D


func _ready() -> void:
	_rng.randomize()
	_walk_phase = _rng.randf() * TAU
	_chatter_t = _rng.randf_range(3.0, 10.0)
	_build_model()


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	add_child(m)
	return m


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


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


func _build_model() -> void:
	if cop:
		# Real officer GLB (T-posed, ~1.75 m, feet at y=0, faces +Z).
		# No box body, no limb swing — the model bobs while walking.
		var glb := load("res://models/swap/%s.glb" % cop_model) as PackedScene
		if glb != null:
			var inst := glb.instantiate() as Node3D
			for c in inst.get_children():
				if c is Camera3D or c is DirectionalLight3D or c is OmniLight3D:
					c.queue_free()
			add_child(inst)
		else:
			push_error("Cop GLB missing: " + cop_model)
		_bubble = Label3D.new()
		_bubble.position = Vector3(0, 2.05, 0)
		_bubble.pixel_size = 0.045
		_bubble.modulate = Color(0.65, 0.85, 1.0)
		_bubble.outline_size = 6
		_bubble.outline_modulate = Color(0.05, 0.05, 0.08)
		_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bubble.visible = false
		add_child(_bubble)
		return
	# A4: real townsfolk models (varied). Clips: granny ArmatureAction_001,
	# mechanic mixamo_com, kim mixamo_com (per CREDITS; walk cycle not guaranteed).
	var choices := [
		{"path":"res://models/npc-granny/scene.gltf","rot":0.0,"clip":"ArmatureAction_001"},
		{"path":"res://models/npc-mechanic.glb","rot":PI,"clip":"mixamo_com"},
		{"path":"res://models/npc-kim.glb","rot":PI,"clip":"mixamo_com"},
	]
	var pick: Dictionary = choices[_rng.randi_range(0, choices.size() - 1)]
	var ps := load(String(pick["path"])) as PackedScene
	var s := _rng.randf_range(0.95, 1.08)
	scale = Vector3(s, s, s)
	if ps != null:
		var inst := ps.instantiate() as Node3D
		add_child(inst)
		var aabb := _model_aabb(inst, Transform3D.IDENTITY)
		var h := aabb.size.y
		if h > 0.001:
			var sc := 1.7 / h
			inst.scale = Vector3(sc, sc, sc)
			var a2 := _model_aabb(inst, Transform3D.IDENTITY)
			var center := a2.position + a2.size * 0.5
			inst.position.x -= center.x
			inst.position.z -= center.z
			inst.position.y -= a2.position.y
		inst.rotation.y = float(pick.get("rot", 0.0))
		var anim := _find_anim(inst)
		if anim != null:
			anim.active = true
			var aname := String(pick.get("clip", ""))
			if aname != "" and anim.has_animation(aname):
				anim.play(aname)
			elif anim.get_animation_list().size() > 0:
				anim.play(anim.get_animation_list()[0])

		_bubble = Label3D.new()
		_bubble.position = Vector3(0, 2.05, 0)
		_bubble.pixel_size = 0.045
		_bubble.modulate = Color(0.85, 0.9, 1.0)
		_bubble.outline_size = 6
		_bubble.outline_modulate = Color(0.05, 0.05, 0.08)
		_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bubble.visible = false
		add_child(_bubble)
	return


func _face(dir: Vector3) -> void:
	if dir.length() > 0.01:
		rotation.y = atan2(dir.x, dir.z)


func _process(delta: float) -> void:
	if game == null or not is_instance_valid(game):
		return
	if game.state != "roam":
		return
	var player: Node3D = game.player
	if player == null:
		return
	var to_player: Vector3 = player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	var noise: float = game._noise
	if cop:
		_cop_tick(delta, player, to_player, dist, noise)
		# Bob only — the GLB is T-posed, there are no limbs to swing.
		_walk_phase += delta * speed * 3.2
		position.y = 0.04 * absf(sin(_walk_phase))
	else:
		# Flee when the player is loud or right on top of us; calm down
		# once the noise has decayed and the player is well away.
		if state == "walk" and (noise > FLEE_NOISE or dist < FLEE_CLOSE):
			state = "flee"
		elif state == "flee" and noise < CALM_NOISE and dist > CALM_DIST:
			state = "walk"
		if state == "flee":
			var away := -to_player.normalized() if dist > 0.01 else Vector3(1, 0, 0)
			var step: Vector3 = away * 3.4 * delta
			global_position = game.roam_slide_step(global_position, step)
			_face(away)
			_walk_phase += delta * 3.4 * 3.2
		else:
			_patrol_tick(delta)
			_walk_phase += delta * speed * 3.2
		var swing := sin(_walk_phase) * 0.4
		if _leg_l != null:
			_leg_l.rotation.x = swing
			_leg_r.rotation.x = -swing
			_arm_l.rotation.x = -swing * 0.6
			_arm_r.rotation.x = swing * 0.6
		position.y = 0.04 * absf(sin(_walk_phase))
	# Proximity chatter: speak when the player is near, then go quiet.
	_chatter_t -= delta
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble.visible = false
	if _chatter_t <= 0.0:
		_chatter_t = _rng.randf_range(8.0, 16.0)
		if dist < CHATTER_DIST and state == "walk":
			_bubble.text = BARKS[_rng.randi_range(0, BARKS.size() - 1)]
			_bubble.visible = true
			_bubble_t = 3.5
			AudioGen.play_chatter(game, dist)


# Walk the ping-pong route (shared by civilians and off-duty cops).
func _patrol_tick(delta: float) -> void:
	if route.size() >= 2:
		var target: Vector3 = route[route_i]
		var to_t: Vector3 = target - global_position
		to_t.y = 0.0
		if to_t.length() < 0.6:
			route_i = 1 - route_i
			target = route[route_i]
			to_t = target - global_position
			to_t.y = 0.0
		var dir := to_t.normalized()
		var step: Vector3 = dir * speed * delta
		global_position = game.roam_slide_step(global_position, step)
		_face(dir)


# Cop behaviour (v1.12.0): patrol near the station; while Noise < 50 the
# cop is friendly and hunts the nearest roam zombie; at Noise >= 50 the
# cop turns on the player. Attacks use the same calls as the zombies.
func _cop_tick(delta: float, player: Node3D, to_player: Vector3, dist: float, noise: float) -> void:
	_attack_cd = maxf(0.0, _attack_cd - delta)
	if noise >= 50.0:
		# Hostile: close on the player and swing.
		if dist > 1.8:
			var dir := to_player.normalized()
			global_position = game.roam_slide_step(global_position, dir * speed * 1.4 * delta)
			_face(dir)
		elif _attack_cd <= 0.0:
			_attack_cd = 0.9
			player.take_damage(6.0)
		return
	# Friendly: hunt the nearest live roam zombie, else patrol.
	var best: Node3D = null
	var best_d := 14.0
	for z in game.zombies:
		var zb: Node3D = z
		if zb == null or not zb.is_alive():
			continue
		var d := (zb.global_position - global_position).length()
		if d < best_d:
			best_d = d
			best = zb
	if best != null:
		var to_z: Vector3 = best.global_position - global_position
		to_z.y = 0.0
		if best_d > 1.8:
			global_position = game.roam_slide_step(global_position, to_z.normalized() * speed * 1.4 * delta)
			_face(to_z)
		elif _attack_cd <= 0.0:
			_attack_cd = 0.9
			best.take_damage(8.0, false)
	else:
		_patrol_tick(delta)
