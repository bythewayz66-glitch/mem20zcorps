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


func _build_model() -> void:
	var shirt := SHIRTS[_rng.randi_range(0, SHIRTS.size() - 1)] as Color
	var pants := PANTS[_rng.randi_range(0, PANTS.size() - 1)] as Color
	var skin := SKINS[_rng.randi_range(0, SKINS.size() - 1)] as Color
	var s := _rng.randf_range(0.95, 1.08)
	scale = Vector3(s, s, s)
	var shirt_mat := _mat(shirt)
	var pants_mat := _mat(pants)
	var skin_mat := _mat(skin)
	_leg_l = _box(Vector3(0.16, 0.72, 0.18), Vector3(-0.11, 0.36, 0), pants_mat)
	_leg_r = _box(Vector3(0.16, 0.72, 0.18), Vector3(0.11, 0.36, 0), pants_mat)
	_body = _box(Vector3(0.52, 0.62, 0.30), Vector3(0, 1.03, 0), shirt_mat)
	_arm_l = _box(Vector3(0.12, 0.55, 0.14), Vector3(-0.33, 1.05, 0), shirt_mat)
	_arm_r = _box(Vector3(0.12, 0.55, 0.14), Vector3(0.33, 1.05, 0), shirt_mat)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.16
	hm.height = 0.32
	head.mesh = hm
	head.position = Vector3(0, 1.52, 0)
	head.material_override = skin_mat
	add_child(head)
	# Chatter bubble: billboarded text, hidden until the NPC speaks.
	_bubble = Label3D.new()
	_bubble.position = Vector3(0, 2.05, 0)
	_bubble.pixel_size = 0.045
	_bubble.modulate = Color(1.0, 0.95, 0.80)
	_bubble.outline_size = 6
	_bubble.outline_modulate = Color(0.05, 0.05, 0.08)
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.visible = false
	add_child(_bubble)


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
		_walk_phase += delta * speed * 3.2
	var swing := sin(_walk_phase) * 0.4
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
