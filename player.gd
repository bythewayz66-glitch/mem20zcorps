class_name Player
extends CharacterBody3D
## Jesse, the survivor. First-person by default; the game can switch the
## camera to third person or a top-down twin-stick view without changing
## anything else. Movement, weapons, health and avatar live here.

signal health_changed(hp: float, max_hp: float)
signal ammo_changed(mag: int, mag_size: int, weapon_name: String)
signal died

const GRAVITY := 22.0
const JUMP_VELOCITY := 7.5
const BASE_SPEED := 6.0
const SPRINT_MULT := 1.45
const EYE_HEIGHT := 1.62

const OUTFITS: Array = [
	{"name": "Classic Jesse", "shirt": Color(0.25, 0.48, 0.23), "pants": Color(0.16, 0.20, 0.35)},
	{"name": "Night Ops", "shirt": Color(0.10, 0.10, 0.11), "pants": Color(0.08, 0.08, 0.09)},
	{"name": "Blood Red", "shirt": Color(0.48, 0.12, 0.12), "pants": Color(0.20, 0.12, 0.12)},
	{"name": "Neon Green", "shirt": Color(0.22, 1.0, 0.42), "pants": Color(0.10, 0.25, 0.12)},
	{"name": "Saints Purple", "shirt": Color(0.45, 0.15, 0.65), "pants": Color(0.20, 0.10, 0.30)},
	{"name": "La Jara Sheriff", "shirt": Color(0.55, 0.45, 0.25), "pants": Color(0.25, 0.20, 0.12)},
]
const SKIN := Color(0.85, 0.65, 0.50)
const HATS: Array = ["None", "Cap", "Beanie", "Helmet", "Cowboy Hat"]

## First-person arms (Sketchfab, CC-BY). 0 = Rafferty animated arms
## (deploy / idle / walk / grab, one "Take 001" take, see ARMS_SECTIONS),
## 1 = DJMaesen static rigged arms.
const ARMS: Array = [
	{"name": "Rafferty Arms", "path": "res://models/arms-rafferty.glb"},
	{"name": "DJMaesen Arms", "path": "res://models/arms-djmaesen.glb"},
]
## Sections of the Rafferty "Take 001" take, measured from the animation
## itself (hand-motion analysis, Dec 8 2026): deploy raises the arms
## 0-5s, idle holds near-still 5-11s, walk bobs anti-phase 23.5-25.5s,
## grab reaches forward 26-28.33s. The 11-23s stretch is a static
## hold between poses and is not used as a clip.
const ARMS_SECTIONS: Dictionary = {
	"deploy": [0.0, 5.0], "idle": [5.0, 11.0], "walk": [23.5, 25.5], "grab": [26.0, 28.33],
}

var game: Node = null
var yaw := 0.0
var pitch := 0.0
var max_health := 100.0
var health := 100.0
var regen := 0.0
var speed_mult := 1.0
var sensitivity := 1.0
var view_mode := 0  # 0 = first person, 1 = third person, 2 = top-down 2D
var want_fire := false
var touch_move := Vector2.ZERO
var aim_dir := Vector3(0, 0, -1)
var dead := false
var glide_unlocked := false
var gliding := false

var weapons: Array = []
var weapon_index := 0
var reloading := false
var arm_set := 0  # 0 = Rafferty animated arms, 1 = DJMaesen arms

var _fire_cd := 0.0
var _reload_t := 0.0
var _flash_t := 0.0
var _walk_phase := 0.0
var _cam_smooth := Vector3.ZERO

var camera: Camera3D
var _viewmodel: Node3D
var _vm_gun: MeshInstance3D
var _vm_gun_glb: Node3D
var _tp_gun: Node3D
var _tp_gun_glb: Node3D
var _vm_arms: Node3D
var _vm_arms_glb: Node3D
var _arms_player: AnimationPlayer
var _arms_section := "idle"
var _muzzle_light: OmniLight3D
var _muzzle_quad: MeshInstance3D
var _body: Node3D
var _torso: MeshInstance3D
var _head_mesh: MeshInstance3D
var _hat_node: Node3D
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D
var _arm_l: MeshInstance3D
var _arm_r: MeshInstance3D
var _shirt_mat: StandardMaterial3D
var _pants_mat: StandardMaterial3D
var _skin_mat: StandardMaterial3D


func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.7
	col.shape = cap
	col.position.y = 0.85
	add_child(col)
	camera = Camera3D.new()
	camera.fov = 75.0
	camera.near = 0.05
	add_child(camera)
	_build_viewmodel()
	_build_body()
	_muzzle_light = OmniLight3D.new()
	_muzzle_light.light_color = Color(1.0, 0.75, 0.3)
	_muzzle_light.light_energy = 0.0
	_muzzle_light.omni_range = 6.0
	_muzzle_light.position = Vector3(0.25, -0.18, -0.9)
	camera.add_child(_muzzle_light)


func _box(parent: Node, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	parent.add_child(m)
	return m


func _build_viewmodel() -> void:
	_viewmodel = Node3D.new()
	_viewmodel.position = Vector3(0.28, -0.24, -0.55)
	camera.add_child(_viewmodel)
	# The first-person gun is a Kilnz GLB on an anchor; the GLB is swapped
	# per weapon by _update_viewmodel_gun().
	_vm_gun = MeshInstance3D.new()
	_vm_gun.position = Vector3(0, 0, -0.1)
	_viewmodel.add_child(_vm_gun)
	# Real first-person arms: a Sketchfab GLB on an anchor, swapped by
	# apply_arms(). The old box arms are gone — Jesse wanted real arms.
	_vm_arms = Node3D.new()
	_viewmodel.add_child(_vm_arms)
	apply_arms(arm_set)
	# Muzzle flash quad.
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.8, 0.3, 0.9)
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.6, 0.15)
	fmat.emission_energy_multiplier = 3.0
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_muzzle_quad = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	_muzzle_quad.mesh = q
	_muzzle_quad.position = Vector3(0, 0.02, -0.62)
	_muzzle_quad.material_override = fmat
	_muzzle_quad.visible = false
	_viewmodel.add_child(_muzzle_quad)
	_update_viewmodel_gun()


func _node_aabb(n: Node, t: Transform3D = Transform3D.IDENTITY) -> AABB:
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
		var a2 := _node_aabb(c, nt)
		if a2.size == Vector3.ZERO:
			continue
		if first:
			out = a2
			first = false
		else:
			out = out.merge(a2)
	return out


# Kilnz gun: load a GLB under a parent, strip the engine's default
# Camera/Sun, and return the instance. Guns are fully baked (dark metal
# + wood stocks), so no material overrides are needed.
func _kilnz_gun(path: String, parent: Node) -> Node3D:
	var glb := load(path) as PackedScene
	if glb == null:
		push_error("Kilnz GLB missing: " + path)
		return null
	var inst := glb.instantiate() as Node3D
	for c in inst.get_children():
		if c is Camera3D or c is DirectionalLight3D or c is OmniLight3D:
			c.queue_free()
	parent.add_child(inst)
	return inst


func _normalize_gun(inst: Node3D, target_len: float) -> void:
	var aabb := _node_aabb(inst, Transform3D.IDENTITY)
	var max_dim: float = maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	if max_dim <= 0.001:
		return
	var s := target_len / max_dim
	inst.scale = Vector3(s, s, s)
	# Recompute after scale for centering.
	var a2 := _node_aabb(inst, Transform3D.IDENTITY)
	var center := a2.position + a2.size * 0.5
	# Center on X/Y, keep muzzle alignment around Z by centering Z too then offset is handled by gun cfg.
	inst.position -= center


func _build_body() -> void:
	_body = Node3D.new()
	add_child(_body)
	_shirt_mat = StandardMaterial3D.new()
	_shirt_mat.albedo_color = (OUTFITS[0]["shirt"] as Color)
	_shirt_mat.roughness = 0.9
	_pants_mat = StandardMaterial3D.new()
	_pants_mat.albedo_color = (OUTFITS[0]["pants"] as Color)
	_pants_mat.roughness = 0.95
	_skin_mat = StandardMaterial3D.new()
	_skin_mat.albedo_color = SKIN
	_skin_mat.roughness = 0.8
	_torso = _box(_body, Vector3(0.58, 0.68, 0.32), Vector3(0, 1.08, 0), _shirt_mat)
	_head_mesh = MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.20
	hm.height = 0.40
	_head_mesh.mesh = hm
	_head_mesh.position = Vector3(0, 1.62, 0)
	_head_mesh.material_override = _skin_mat
	_body.add_child(_head_mesh)
	_hat_node = Node3D.new()
	_hat_node.position = Vector3(0, 1.62, 0)
	_body.add_child(_hat_node)
	_arm_l = _box(_body, Vector3(0.14, 0.62, 0.14), Vector3(-0.36, 1.05, 0.18), _shirt_mat)
	_arm_r = _box(_body, Vector3(0.14, 0.62, 0.14), Vector3(0.36, 1.05, 0.18), _shirt_mat)
	_arm_l.rotation.x = -1.15
	_arm_r.rotation.x = -1.15
	_leg_l = _box(_body, Vector3(0.22, 0.72, 0.24), Vector3(-0.15, 0.36, 0), _pants_mat)
	_leg_r = _box(_body, Vector3(0.22, 0.72, 0.24), Vector3(0.15, 0.36, 0), _pants_mat)
	# A7: staged survivor model (Idle clip verified). No walk/run clip - code-driven movement.
	var surv_ps := load("res://models/player-survivor.glb") as PackedScene
	if surv_ps != null:
		var surv := surv_ps.instantiate()
		surv.name = "SurvivorModel"
		_body.add_child(surv)
		var aabb := _node_aabb(surv, Transform3D.IDENTITY)
		var h := aabb.size.y
		if h > 0.001:
			var sc := 1.75 / h
			surv.scale = Vector3(sc, sc, sc)
			var a2 := _node_aabb(surv, Transform3D.IDENTITY)
			var center := a2.position + a2.size * 0.5
			surv.position.x -= center.x
			surv.position.z -= center.z
			surv.position.y -= a2.position.y
		surv.rotation.y = PI
		# Hide primitive body when real model is present.
		_torso.visible = false
		_head_mesh.visible = false
		_arm_l.visible = false
		_arm_r.visible = false
		_leg_l.visible = false
		_leg_r.visible = false
	# Blue star identity marker (keep readable).
	var star := Label3D.new()
	star.text = "★"
	star.modulate = Color(0.3, 0.6, 1.0)
	star.font_size = 64
	star.pixel_size = 0.01
	star.position = Vector3(0, 1.9, 0)
	star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_body.add_child(star)
	# A little gun in his hands so third person reads as a shooter.
	# Kilnz GLB on an anchor; swapped per weapon by _update_viewmodel_gun().
	_tp_gun = Node3D.new()
	_tp_gun.position = Vector3(0.1, 1.02, 0.46)
	_body.add_child(_tp_gun)
	_body.visible = false
	# Now that both gun anchors exist, build the gun GLBs for the
	# default weapon (rebuild_weapons re-runs this once weapons exist).
	_update_viewmodel_gun()


func apply_avatar(outfit_idx: int, hat_idx: int) -> void:
	var o: Dictionary = OUTFITS[clampi(outfit_idx, 0, OUTFITS.size() - 1)]
	_shirt_mat.albedo_color = o["shirt"]
	_pants_mat.albedo_color = o["pants"]
	for c in _hat_node.get_children():
		c.queue_free()
	match hat_idx:
		1:  # Cap.
			var cap_mat := StandardMaterial3D.new()
			cap_mat.albedo_color = Color(0.2, 0.45, 0.2)
			_box(_hat_node, Vector3(0.34, 0.10, 0.36), Vector3(0, 0.16, 0), cap_mat)
			_box(_hat_node, Vector3(0.30, 0.03, 0.18), Vector3(0, 0.12, 0.26), cap_mat)
		2:  # Beanie.
			var bn := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.21
			sm.height = 0.30
			bn.mesh = sm
			bn.position = Vector3(0, 0.14, 0)
			var bmat := StandardMaterial3D.new()
			bmat.albedo_color = Color(0.15, 0.12, 0.18)
			bn.material_override = bmat
			_hat_node.add_child(bn)
		3:  # Helmet.
			var hn := MeshInstance3D.new()
			var hm2 := SphereMesh.new()
			hm2.radius = 0.24
			hm2.height = 0.42
			hn.mesh = hm2
			hn.position = Vector3(0, 0.10, 0)
			var hmat := StandardMaterial3D.new()
			hmat.albedo_color = Color(0.35, 0.38, 0.32)
			hmat.metallic = 0.5
			hn.material_override = hmat
			_hat_node.add_child(hn)
		4:  # Cowboy hat.
			var cw_mat := StandardMaterial3D.new()
			cw_mat.albedo_color = Color(0.45, 0.32, 0.18)
			_box(_hat_node, Vector3(0.52, 0.03, 0.52), Vector3(0, 0.14, 0), cw_mat)
			_box(_hat_node, Vector3(0.30, 0.14, 0.30), Vector3(0, 0.22, 0), cw_mat)


func apply_stats(p_max_health: float, p_regen: float, p_speed_mult: float) -> void:
	var frac := health / max_health if max_health > 0.0 else 1.0
	max_health = p_max_health
	health = max_health * frac
	regen = p_regen
	speed_mult = p_speed_mult
	health_changed.emit(health, max_health)


func rebuild_weapons() -> void:
	weapons.clear()
	var u := func(key: String) -> int:
		return game.upgrade_level(key)
	var pd: float = 34.0 * (1.0 + 0.15 * u.call("pistol_damage"))
	var pr := 0.32 * pow(0.92, u.call("pistol_rate"))
	var pm: int = 12 + 4 * u.call("pistol_mag")
	var pl := 1.1 * pow(0.88, u.call("pistol_reload"))
	weapons.append({"name": "Pistol", "damage": pd, "rate": pr, "mag_size": pm,
		"reload": pl, "pellets": 1, "spread": 0.012, "range": 60.0, "mag": pm})
	if u.call("shotgun_unlock") > 0:
		var sd: float = 14.0 * (1.0 + 0.12 * u.call("shotgun_damage"))
		var sr := 0.85 * pow(0.92, u.call("shotgun_rate"))
		var sm: int = 6 + 2 * u.call("shotgun_mag")
		var sl := 2.4 * pow(0.88, u.call("shotgun_reload"))
		weapons.append({"name": "Shotgun", "damage": sd, "rate": sr, "mag_size": sm,
			"reload": sl, "pellets": 6, "spread": 0.085, "range": 28.0, "mag": sm})
	if u.call("smg_unlock") > 0:
		var md: float = 16.0 * (1.0 + 0.12 * u.call("smg_damage"))
		var mr := 0.09 * pow(0.92, u.call("smg_rate"))
		var mm: int = 30 + 6 * u.call("smg_mag")
		var ml := 1.4 * pow(0.88, u.call("smg_reload"))
		weapons.append({"name": "SMG", "damage": md, "rate": mr, "mag_size": mm,
			"reload": ml, "pellets": 1, "spread": 0.03, "range": 45.0, "mag": mm})
	if u.call("rifle_unlock") > 0:
		var rd: float = 120.0 * (1.0 + 0.15 * u.call("rifle_damage"))
		var rr := 1.1 * pow(0.92, u.call("rifle_rate"))
		var rm: int = 5 + 1 * u.call("rifle_mag")
		var rl := 2.0 * pow(0.88, u.call("rifle_reload"))
		weapons.append({"name": "Rifle", "damage": rd, "rate": rr, "mag_size": rm,
			"reload": rl, "pellets": 1, "spread": 0.002, "range": 90.0, "mag": rm})
	if u.call("sniper_unlock") > 0:
		var nd: float = 250.0 * (1.0 + 0.15 * u.call("sniper_damage"))
		var nr := 1.6 * pow(0.92, u.call("sniper_rate"))
		var nm: int = 5 + 1 * u.call("sniper_mag")
		var nl := 2.6 * pow(0.88, u.call("sniper_reload"))
		weapons.append({"name": "Sniper", "damage": nd, "rate": nr, "mag_size": nm,
			"reload": nl, "pellets": 1, "spread": 0.001, "range": 120.0, "mag": nm})
	if u.call("ak_unlock") > 0:
		var ad: float = 28.0 * (1.0 + 0.12 * u.call("ak_damage"))
		var ar := 0.11 * pow(0.92, u.call("ak_rate"))
		var am: int = 30 + 6 * u.call("ak_mag")
		var al := 1.8 * pow(0.88, u.call("ak_reload"))
		weapons.append({"name": "AK-47", "damage": ad, "rate": ar, "mag_size": am,
			"reload": al, "pellets": 1, "spread": 0.025, "range": 60.0, "mag": am})
	weapon_index = clampi(weapon_index, 0, weapons.size() - 1)
	_update_viewmodel_gun()
	_emit_ammo()


## Per-weapon viewmodel config (A5+A6). Staged guns used for pistol/shotgun/SMG/rifle(M4).
## Winchester/M170/AK-47 remain existing real models. Arms rig stays the same; gun/arms offsets
## are per-weapon so hands sit on grip/forend (no floating gun). Pistol staged model may include
## a hand mesh; we use existing arms rig and position gun to grip (no doubled-hand setup in code).
func _gun_cfg(wname: String) -> Dictionary:
	match wname:
		"Shotgun":
			return {"path":"res://models/guns128/gun-shotgun-new/scene.gltf","muzzle_z":-0.52,"pos":Vector3(0.0,-0.06,-0.10),"rot":Vector3(0,PI,0),"target_len":0.75,"arms_pos":Vector3(0,-1.20,-0.10),"arms_rot":Vector3(0,PI,0)}
		"SMG":
			return {"path":"res://models/guns128/gun-smg-uzi/scene.gltf","muzzle_z":-0.40,"pos":Vector3(0.0,-0.04,-0.08),"rot":Vector3(0,PI,0),"target_len":0.45,"arms_pos":Vector3(0,-1.18,-0.10),"arms_rot":Vector3(0,PI,0)}
		"Rifle":
			return {"path":"res://models/guns128/gun-rifle-m4/scene.gltf","muzzle_z":-0.58,"pos":Vector3(0.0,-0.05,-0.12),"rot":Vector3(0,PI,0),"target_len":0.85,"arms_pos":Vector3(0,-1.22,-0.12),"arms_rot":Vector3(0,PI,0)}
		"Sniper":
			return {"path":"res://models/gun-sniper.glb","muzzle_z":-0.625,"pos":Vector3(0,0,0),"rot":Vector3.ZERO,"target_len":0.0,"arms_pos":Vector3(0,-1.25,-0.11),"arms_rot":Vector3(0,PI,0)}
		"AK-47":
			return {"path":"res://models/gun-ak47.glb","muzzle_z":-0.493,"pos":Vector3(0,0,0),"rot":Vector3.ZERO,"target_len":0.0,"arms_pos":Vector3(0,-1.25,-0.11),"arms_rot":Vector3(0,PI,0)}
		_:
			# Pistol (default) uses staged pistol model.
			return {"path":"res://models/guns128/gun-pistol-new.glb","muzzle_z":-0.42,"pos":Vector3(0.0,-0.04,-0.06),"rot":Vector3(0,PI,0),"target_len":0.32,"arms_pos":Vector3(0,-1.18,-0.08),"arms_rot":Vector3(0,PI,0)}


## The gun in Jesse's hands changes shape per weapon, so the viewmodel
## reads as a different gun the moment you switch.
func _update_viewmodel_gun() -> void:
	if _vm_gun == null:
		return
	if _vm_gun_glb != null:
		_vm_gun_glb.queue_free()
		_vm_gun_glb = null
	if _tp_gun_glb != null:
		_tp_gun_glb.queue_free()
		_tp_gun_glb = null
	var wname := String(current_weapon().get("name", "Pistol"))
	var cfg := _gun_cfg(wname)
	var path := String(cfg.get("path", "res://models/gun-pistol.glb"))
	var muzzle_z := float(cfg.get("muzzle_z", -0.41))
	_vm_gun_glb = _kilnz_gun(path, _vm_gun)
	if _vm_gun_glb != null:
		var target_len := float(cfg.get("target_len", 0.0))
		if target_len > 0.0:
			_normalize_gun(_vm_gun_glb, target_len)
		var base_pos: Vector3 = cfg.get("pos", Vector3.ZERO)
		_vm_gun_glb.position += base_pos
		var rot: Vector3 = cfg.get("rot", Vector3.ZERO)
		_vm_gun_glb.rotation = rot
	if _muzzle_quad != null:
		_muzzle_quad.position.z = muzzle_z - 0.05
	# Arms grip/offset per weapon (A6).
	if _vm_arms_glb != null:
		_vm_arms_glb.position = cfg.get("arms_pos", _vm_arms_glb.position)
		var arot: Vector3 = cfg.get("arms_rot", Vector3(0, PI, 0))
		_vm_arms_glb.rotation = arot
	# Third-person gun: same model, turned around so the muzzle
	# points the way the body faces (+z), slightly scaled down.
	if _tp_gun != null:
		_tp_gun_glb = _kilnz_gun(path, _tp_gun)
		if _tp_gun_glb != null:
			var target_len2 := float(cfg.get("target_len", 0.0))
			if target_len2 > 0.0:
				_normalize_gun(_tp_gun_glb, target_len2 * 0.85)
			_tp_gun_glb.rotation.y = PI
			_tp_gun_glb.position += cfg.get("pos", Vector3.ZERO) * 0.6


## Swap the first-person arms GLB. Both arm sets face +Z in model space,
## so the anchor turns them to face -Z (the gun's direction) and scales
## them 0.75 so the forearms frame the gun instead of swallowing the
## screen. Offsets come from measured hand positions at the ready pose:
## Rafferty idle hands sit at (+/-0.30, 1.51, 0.39), DJMaesen wrists at
## (+/-0.20, -0.04, 0.24) — different roots, so each set gets its own.
func apply_arms(idx: int) -> void:
	arm_set = clampi(idx, 0, ARMS.size() - 1)
	if _vm_arms == null:
		return
	if _vm_arms_glb != null:
		_vm_arms_glb.queue_free()
		_vm_arms_glb = null
	_arms_player = null
	var path := String((ARMS[arm_set] as Dictionary)["path"])
	var glb := load(path) as PackedScene
	if glb == null:
		push_error("Arms GLB missing: " + path)
		return
	_vm_arms_glb = glb.instantiate() as Node3D
	for c in _vm_arms_glb.get_children():
		if c is Camera3D or c is DirectionalLight3D or c is OmniLight3D:
			c.queue_free()
	_vm_arms.add_child(_vm_arms_glb)
	_vm_arms_glb.rotation.y = PI
	_vm_arms_glb.scale = Vector3(0.75, 0.75, 0.75)
	if arm_set == 0:
		_vm_arms_glb.position = Vector3(0, -1.25, -0.11)
	else:
		_vm_arms_glb.position = Vector3(0, -0.09, -0.22)
	# A6: per-weapon grip offset overrides base arm position.
	var cfg := _gun_cfg(String(current_weapon().get("name", "Pistol")))
	if cfg.has("arms_pos"):
		_vm_arms_glb.position = cfg.get("arms_pos")
	if cfg.has("arms_rot"):
		_vm_arms_glb.rotation = cfg.get("arms_rot")
	_arms_player = _vm_arms_glb.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_play_arms_section("deploy")


## Play one section of the Rafferty "Take 001" take (ARMS_SECTIONS).
## Static arm sets have no AnimationPlayer, so this is a no-op for them.
func _play_arms_section(section: String) -> void:
	if _arms_player == null:
		return
	_arms_section = section
	var bounds: Array = ARMS_SECTIONS.get(section, ARMS_SECTIONS["idle"])
	_arms_player.play("Take 001")
	_arms_player.seek(float(bounds[0]), true)


## Keep the arms animation inside its section: idle/walk loop, one-shots
## (deploy/grab) fall through to idle.
func _advance_arms() -> void:
	if _arms_player == null or not _arms_player.is_playing():
		return
	var bounds: Array = ARMS_SECTIONS.get(_arms_section, ARMS_SECTIONS["idle"])
	if _arms_player.current_animation_position >= float(bounds[1]):
		match _arms_section:
			"idle", "walk":
				_arms_player.seek(float(bounds[0]), true)
			_:
				_play_arms_section("idle")


func current_weapon() -> Dictionary:
	if weapons.is_empty():
		return {}
	return weapons[weapon_index]


func _emit_ammo() -> void:
	var w := current_weapon()
	if w.is_empty():
		return
	ammo_changed.emit(int(w["mag"]), int(w["mag_size"]), String(w["name"]))


func set_view_mode(mode: int) -> void:
	view_mode = mode
	match mode:
		0:
			camera.projection = Camera3D.PROJECTION_PERSPECTIVE
			camera.fov = 75.0
			_viewmodel.visible = true
			_body.visible = false
		1:
			camera.projection = Camera3D.PROJECTION_PERSPECTIVE
			camera.fov = 70.0
			_viewmodel.visible = false
			_body.visible = true
		2:
			camera.projection = Camera3D.PROJECTION_ORTHOGONAL
			camera.size = 26.0
			_viewmodel.visible = false
			_body.visible = true
	_cam_smooth = Vector3.ZERO


func apply_look(dx: float, dy: float) -> void:
	if dead:
		return
	if view_mode == 2:
		return
	var s := 0.0022 * sensitivity
	yaw -= dx * s
	pitch = clampf(pitch - dy * s, -1.45, 1.45)


func set_aim_world(point: Vector3) -> void:
	var d: Vector3 = point - global_position
	d.y = 0.0
	if d.length() > 0.05:
		aim_dir = d.normalized()
		yaw = atan2(aim_dir.x, aim_dir.z)


func _physics_process(delta: float) -> void:
	if dead:
		return
	_fire_cd = maxf(0.0, _fire_cd - delta)
	_flash_t = maxf(0.0, _flash_t - delta)
	if _flash_t <= 0.0:
		_muzzle_light.light_energy = 0.0
		_muzzle_quad.visible = false
	if regen > 0.0 and health < max_health:
		health = minf(max_health, health + regen * delta)
		health_changed.emit(health, max_health)
	if reloading:
		_reload_t -= delta
		if _reload_t <= 0.0:
			reloading = false
			var w := current_weapon()
			if not w.is_empty():
				w["mag"] = int(w["mag_size"])
				_emit_ammo()
	# Movement input.
	var input_vec := Vector2.ZERO
	if touch_move.length() > 0.05:
		input_vec = touch_move
	else:
		input_vec = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var sprinting := Input.is_action_pressed("sprint") or touch_move.length() > 0.92
	var speed := BASE_SPEED * speed_mult * (SPRINT_MULT if sprinting else 1.0)
	var dir := Vector3.ZERO
	if view_mode == 2:
		dir = Vector3(input_vec.x, 0, input_vec.y)
	else:
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		dir = (right * input_vec.x - fwd * input_vec.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if is_on_floor():
		gliding = false
		if Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_VELOCITY
	else:
		var g := GRAVITY
		# Glide: skillful falling only (no lift, no altitude gain).
		if glide_unlocked and velocity.y < 0.0 and Input.is_action_pressed("glide"):
			gliding = true
			g = GRAVITY * 0.18
			velocity.y -= g * delta
			velocity.y = maxf(velocity.y, -3.5)
		else:
			gliding = false
			velocity.y -= g * delta
	move_and_slide()
	# Keep the player inside the arena.
	if game != null:
		var half: float = game.arena_half - 0.8
		global_position.x = clampf(global_position.x, -half, half)
		global_position.z = clampf(global_position.z, -half, half)
	# Walk animation.
	var h_speed := Vector2(velocity.x, velocity.z).length()
	if h_speed > 0.5 and is_on_floor():
		_walk_phase += delta * h_speed * 1.6
		var swing := sin(_walk_phase) * 0.55
		_leg_l.rotation.x = swing
		_leg_r.rotation.x = -swing
		_arm_l.rotation.x = -1.15 + swing * 0.25
		_arm_r.rotation.x = -1.15 - swing * 0.25
		if _arms_section != "walk" and _arms_section != "deploy" and _arms_section != "grab":
			_play_arms_section("walk")
	else:
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, delta * 10.0)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, delta * 10.0)
		if _arms_section == "walk":
			_play_arms_section("idle")
	# Firing.
	if want_fire and not reloading and _fire_cd <= 0.0:
		_try_shoot()


func _process(delta: float) -> void:
	_update_camera(delta)
	_advance_arms()


func _update_camera(delta: float) -> void:
	if view_mode == 0:
		camera.global_position = global_position + Vector3(0, EYE_HEIGHT, 0)
		camera.global_rotation = Vector3(pitch, yaw, 0)
		_body.rotation.y = yaw
	elif view_mode == 1:
		var back := Vector3(sin(yaw), 0, cos(yaw))
		var target: Vector3 = global_position + Vector3(0, 2.4, 0) + back * 4.8
		if _cam_smooth == Vector3.ZERO:
			_cam_smooth = target
		_cam_smooth = _cam_smooth.lerp(target, minf(1.0, delta * 10.0))
		camera.global_position = _cam_smooth
		var look: Vector3 = global_position + Vector3(0, 1.4, 0) - back * 3.0
		camera.look_at(look, Vector3.UP)
		_body.rotation.y = yaw
	else:
		var target2: Vector3 = global_position + Vector3(0, 42, 0.6)
		if _cam_smooth == Vector3.ZERO:
			_cam_smooth = target2
		_cam_smooth = _cam_smooth.lerp(target2, minf(1.0, delta * 12.0))
		camera.global_position = _cam_smooth
		camera.global_rotation = Vector3(-PI * 0.5, 0, 0)
		_body.rotation.y = yaw


func _try_shoot() -> void:
	var w := current_weapon()
	if w.is_empty():
		return
	if int(w["mag"]) <= 0:
		AudioGen.play_click(game)
		start_reload()
		return
	w["mag"] = int(w["mag"]) - 1
	_fire_cd = float(w["rate"])
	var origin: Vector3
	var dir: Vector3
	if view_mode == 2:
		origin = global_position + Vector3(0, 1.3, 0)
		dir = aim_dir
	else:
		origin = camera.global_position
		dir = -camera.global_transform.basis.z
	game.fire_shot(self, origin, dir, w)
	# Muzzle flash + kick.
	_flash_t = 0.05
	_muzzle_light.light_energy = 3.0
	_muzzle_quad.visible = true
	_muzzle_quad.rotation.z = randf() * TAU
	if view_mode == 0:
		pitch = clampf(pitch + 0.012, -1.45, 1.45)
	if String(w["name"]) == "Shotgun" or String(w["name"]) == "Rifle" or String(w["name"]) == "Sniper":
		AudioGen.play_shotgun(game)
	else:
		AudioGen.play_shot(game)
	_emit_ammo()
	if int(w["mag"]) <= 0:
		start_reload()


func start_reload() -> void:
	var w := current_weapon()
	if w.is_empty() or reloading:
		return
	if int(w["mag"]) >= int(w["mag_size"]):
		return
	reloading = true
	_reload_t = float(w["reload"])
	_play_arms_section("grab")
	AudioGen.play_reload(game)


func switch_weapon(idx: int) -> void:
	if idx < 0 or idx >= weapons.size() or idx == weapon_index:
		return
	weapon_index = idx
	reloading = false
	_fire_cd = 0.15
	_update_viewmodel_gun()
	_play_arms_section("deploy")
	_emit_ammo()


func take_damage(amount: float) -> void:
	if dead:
		return
	# A13: special armor track reduces incoming damage (max 3).
	var armor := 0
	if game != null and game.save_data != null:
		var su: Dictionary = game.save_data.get("special_upgrades", {}) as Dictionary
		armor = int(su.get("armor", 0))
	amount *= maxf(0.55, 1.0 - 0.12 * float(armor))
	health -= amount
	health_changed.emit(health, max_health)
	if game != null:
		game.on_player_damaged()
	if health <= 0.0:
		health = 0.0
		dead = true
		died.emit()


func heal_to_full() -> void:
	health = max_health
	health_changed.emit(health, max_health)
