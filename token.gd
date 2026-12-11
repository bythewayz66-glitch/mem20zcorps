class_name Token
extends Node3D
## A token dropped by a dead zombie. Spins and bobs, gets magnet-pulled
## to the player inside the magnet radius (10 m), and pays out on contact.

signal collected(t: Token)

const MAGNET_RADIUS := 10.0

var value := 1
var game: Node = null
var _t := 0.0
var _collected := false
var _claimed_by: Node = null
var _mesh: MeshInstance3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	add_to_group("tokens")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.78, 0.15)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.62, 0.05)
	mat.emission_energy_multiplier = 1.6
	mat.metallic = 0.7
	mat.roughness = 0.3
	_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	_mesh.mesh = sm
	_mesh.material_override = mat
	add_child(_mesh)
	# A small glow halo so tokens read at night.
	var halo := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.34
	hm.height = 0.68
	halo.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(1.0, 0.75, 0.2, 0.25)
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.emission_enabled = true
	hmat.emission = Color(1.0, 0.6, 0.1)
	hmat.emission_energy_multiplier = 0.6
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.material_override = hmat
	add_child(halo)


func is_claimed() -> bool:
	return _claimed_by != null and is_instance_valid(_claimed_by)


func claim_by(node: Node) -> bool:
	if _collected or is_claimed():
		return false
	_claimed_by = node
	return true


func deliver_to_player() -> void:
	if _collected:
		return
	_collected = true
	collected.emit(self)
	AudioGen.play_pickup(game)
	queue_free()


func _process(delta: float) -> void:
	if _collected:
		return
	_t += delta
	_mesh.rotation.y += delta * 3.0
	_mesh.position.y = 0.55 + sin(_t * 3.0) * 0.12
	# If claimed by companion, let companion handle it.
	if is_claimed():
		return
	if game == null or game.player == null:
		return
	var to_player: Vector3 = game.player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	if dist < MAGNET_RADIUS:
		# Magnet pull: stronger up close, still felt at the edge of range.
		var pull := (1.0 - dist / MAGNET_RADIUS) * 14.0 + 6.0
		global_position += to_player.normalized() * pull * delta
		global_position.y = lerpf(global_position.y, 1.0, delta * 6.0)
		if dist < 1.1:
			_collect()


func _collect() -> void:
	if _collected:
		return
	_collected = true
	collected.emit(self)
	AudioGen.play_pickup(game)
	# Pop effect, then free.
	var tw := create_tween()
	tw.tween_property(_mesh, "scale", Vector3(1.8, 1.8, 1.8), 0.12)
	tw.tween_property(_mesh, "scale", Vector3(0.01, 0.01, 0.01), 0.12)
	tw.tween_callback(queue_free)
