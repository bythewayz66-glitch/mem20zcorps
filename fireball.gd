class_name Fireball
extends Node3D
## Combat superpower projectile (v1.7.0): flies where the player looks and
## explodes on proximity or timeout, hurting every zombie in the blast.
## Earned by clearing the tower (floor 5); the game gates the throw, so a
## Fireball node only ever exists when the power is unlocked.

var game: Node = null
var dir := Vector3(0, 0, -1)
var speed := 18.0
var life := 2.5
var damage := 80.0
var radius := 4.5
var _dead := false


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.45, 0.1)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.4, 0.05)
	m.emission_energy_multiplier = 2.0
	mi.material_override = m
	add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.15)
	l.light_energy = 2.0
	l.omni_range = 8.0
	add_child(l)


func _process(delta: float) -> void:
	if _dead:
		return
	position += dir * speed * delta
	life -= delta
	if life <= 0.0:
		_explode()
		return
	if game != null:
		for z in game.zombies:
			if is_instance_valid(z) and global_position.distance_to(z.global_position) < 1.6:
				_explode()
				return


func _explode() -> void:
	if _dead:
		return
	_dead = true
	if game != null:
		for z in game.zombies.duplicate():
			if is_instance_valid(z) and global_position.distance_to(z.global_position) <= radius:
				z.take_damage(damage, false)
		# OpenClaw is not in game.zombies; fireball must be able to hit it.
		var b = game.get("boss")
		if b != null and is_instance_valid(b) and b.has_method("is_alive") and b.is_alive() and global_position.distance_to(b.global_position) <= radius + 1.0:
			b.take_damage(damage, false)
			if String(b.get("kind")) == "openclaw" and game.has_method("_say_dialogue"):
				game._say_dialogue("oc-2-05")
		AudioGen.play_shotgun(game)
	queue_free()
