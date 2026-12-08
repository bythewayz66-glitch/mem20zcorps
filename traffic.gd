class_name TrafficVehicle
extends Node3D
## An ambient vehicle driving the La Jara roads (v1.9.0): car, truck,
## motorcycle or bicycle. Follows a road route from TownData — a closed
## loop or a ping-pong run — and yields (stops, and honks if blocked
## long) when the player is in the way. Ambient only: nothing here is
## drivable, per the locked build order (driving comes with the track).
## Cars reuse the real sedan GLBs; truck/motorcycle/bike are primitive
## builds. Each vehicle carries an invisible collision box so the player
## cannot walk through it.

const SPEEDS := {"car": 7.0, "truck": 5.5, "motorcycle": 9.0, "bike": 3.5}
const YIELD_DIST := 5.0
const HONK_AFTER := 2.5

var game: Node = null
var kind := "car"
var variant := "red"
var waypoints: Array = []
var loop := true
var wp_i := 1
var speed := 7.0
var yielding := false

var _rng := RandomNumberGenerator.new()
var _dir := 1
var _yield_t := 0.0
var _wheel_spin := 0.0
var _wheels: Array = []


func _ready() -> void:
	_rng.randomize()
	speed = float(SPEEDS.get(kind, 7.0))
	_build_model()


func _box(size: Vector3, pos: Vector3, mat: Material, collide := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	add_child(m)
	if collide:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		m.add_child(body)
	return m


func _cyl(r: float, h: float, pos: Vector3, mat: Material, rot_x := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	m.mesh = c
	m.position = pos
	m.rotation.x = rot_x
	m.material_override = mat
	add_child(m)
	return m


func _mat(color: Color, rough := 0.8, metallic := 0.2, emission := Color(0, 0, 0), emission_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metallic
	if emission_e > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_e
	return m


func _headlights(z: float) -> void:
	var hl := _mat(Color(1.0, 0.9, 0.6), 0.3, 0.0, Color(1.0, 0.85, 0.5), 1.2)
	_box(Vector3(0.28, 0.16, 0.08), Vector3(-0.6, 0.6, z), hl, false)
	_box(Vector3(0.28, 0.16, 0.08), Vector3(0.6, 0.6, z), hl, false)


func _wheel_pair(z_front: float, z_back: float, r: float, width: float, mat: Material, x_off: float) -> void:
	# One wheel at each corner: cylinder axle along X, spun by an
	# axle node so the roll rotation is about the X axis.
	for z in [z_front, z_back]:
		for x in [-x_off, x_off]:
			var axle := Node3D.new()
			axle.position = Vector3(x, r, z)
			add_child(axle)
			var w := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = r
			c.bottom_radius = r
			c.height = width
			w.mesh = c
			w.rotation.z = PI / 2.0
			w.material_override = mat
			axle.add_child(w)
			_wheels.append(axle)


func _build_model() -> void:
	var dark := _mat(Color(0.05, 0.05, 0.06), 0.9, 0.1)
	match kind:
		"car":
			# Real sedan GLB, same 0.3 scale as the parked cars.
			var glb := load("res://models/sedan-%s.glb" % variant) as PackedScene
			if glb != null:
				var inst := glb.instantiate() as Node3D
				for c in inst.get_children():
					if c is Camera3D or c is DirectionalLight3D or c is OmniLight3D:
						c.queue_free()
				inst.scale = Vector3(0.3, 0.3, 0.3)
				add_child(inst)
			else:
				push_error("Traffic sedan missing: " + variant)
			_box(Vector3(1.9, 0.65, 4.4), Vector3(0, 0.55, 0), _mat(Color(0.1, 0.1, 0.12)), true).mesh = null
			_headlights(2.36)
		"truck":
			var paint := _mat(Color(0.55, 0.35, 0.15), 0.6, 0.3)
			_box(Vector3(2.2, 1.6, 2.0), Vector3(0, 1.25, 2.6), paint, false)
			_box(Vector3(2.3, 2.3, 4.4), Vector3(0, 1.55, -1.2), _mat(Color(0.75, 0.72, 0.68), 0.7, 0.1), false)
			_box(Vector3(2.0, 0.7, 0.1), Vector3(0, 1.0, 3.62), _mat(Color(0.08, 0.10, 0.14), 0.3, 0.5), false)
			_wheel_pair(2.8, -2.6, 0.55, 0.30, dark, 0.95)
			_box(Vector3(2.2, 1.4, 6.4), Vector3(0, 0.9, 0), _mat(Color(0.1, 0.1, 0.12)), true).mesh = null
			_headlights(3.62)
		"motorcycle":
			var paint := _mat(Color(0.45, 0.10, 0.12), 0.5, 0.5)
			_wheel_pair(0.75, -0.75, 0.34, 0.10, dark, 0.0)
			_box(Vector3(0.22, 0.22, 1.7), Vector3(0, 0.55, 0), paint, false)
			_box(Vector3(0.3, 0.18, 0.5), Vector3(0, 0.78, -0.25), dark, false)
			# Rider: hunched capsule + helmet.
			var rider := _mat(Color(0.25, 0.28, 0.35), 0.9, 0.0)
			_cyl(0.16, 0.55, Vector3(0, 1.05, -0.15), rider)
			var helm := MeshInstance3D.new()
			var hm := SphereMesh.new()
			hm.radius = 0.15
			hm.height = 0.30
			helm.mesh = hm
			helm.position = Vector3(0, 1.45, -0.05)
			helm.material_override = _mat(Color(0.85, 0.85, 0.85), 0.4, 0.4)
			add_child(helm)
			_box(Vector3(0.8, 1.0, 2.0), Vector3(0, 0.8, 0), _mat(Color(0.1, 0.1, 0.12)), true).mesh = null
			_headlights(0.85)
		"bike":
			var paint := _mat(Color(0.25, 0.55, 0.35), 0.6, 0.3)
			_wheel_pair(0.55, -0.55, 0.30, 0.05, dark, 0.0)
			_box(Vector3(0.08, 0.08, 1.15), Vector3(0, 0.55, 0), paint, false)
			_box(Vector3(0.08, 0.55, 0.08), Vector3(0, 0.45, 0.45), paint, false)
			var rider := _mat(Color(0.55, 0.45, 0.30), 0.9, 0.0)
			_cyl(0.14, 0.5, Vector3(0, 0.95, -0.05), rider)
			var head := MeshInstance3D.new()
			var hm2 := SphereMesh.new()
			hm2.radius = 0.13
			hm2.height = 0.26
			head.mesh = hm2
			head.position = Vector3(0, 1.32, 0.05)
			head.material_override = _mat(Color(0.85, 0.65, 0.50), 0.9, 0.0)
			add_child(head)
			_box(Vector3(0.7, 0.9, 1.4), Vector3(0, 0.7, 0), _mat(Color(0.1, 0.1, 0.12)), true).mesh = null


func _facing() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))


func _process(delta: float) -> void:
	if game == null or not is_instance_valid(game):
		return
	if game.state != "roam":
		return
	if waypoints.size() < 2:
		return
	var target: Vector3 = waypoints[wp_i]
	var to_t: Vector3 = target - global_position
	to_t.y = 0.0
	if to_t.length() < 1.2:
		if loop:
			wp_i = (wp_i + 1) % waypoints.size()
		else:
			_dir = -_dir
			wp_i = clampi(wp_i + _dir, 0, waypoints.size() - 1)
		target = waypoints[wp_i]
		to_t = target - global_position
		to_t.y = 0.0
	var dir := to_t.normalized()
	# Yield: stop (and honk if blocked a while) when the player is
	# right in front of us. Never drive through the player.
	yielding = false
	var player: Node3D = game.player
	if player != null:
		var to_p: Vector3 = player.global_position - global_position
		to_p.y = 0.0
		var pd := to_p.length()
		if pd < YIELD_DIST and pd > 0.01 and to_p.normalized().dot(_facing()) > 0.6:
			yielding = true
			_yield_t += delta
			if _yield_t > HONK_AFTER:
				_yield_t = 0.0
				AudioGen.play_horn(game)
		else:
			_yield_t = 0.0
	if not yielding:
		global_position += dir * speed * delta
		_wheel_spin += delta * speed * 2.0
		for w in _wheels:
			(w as Node3D).rotation.x = _wheel_spin
	var want := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, want, clampf(delta * 4.0, 0.0, 1.0))
