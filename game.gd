class_name Game
extends Node3D
## ZCorpse — 3D zombie survival at Gabe's WaterShack.
## Waves of zombies, tokens, upgrades, 5 levels, 3 view modes.
## The arena, HUD and input are all built in code (no external assets).

const ZombieScene := preload("res://zombie.gd")
const BossScene := preload("res://boss.gd")
const TokenScene := preload("res://token.gd")

# Real La Jara landmarks (v2.0.0). Values live in TownReal, generated
# from OpenStreetMap by town-map/gen_town.py.
const TOWN_TOWER_POS := TownReal.TOWER_POS
const TOWN_SHACK_POS := TownReal.SHACK_POS
const TOWN_TRACK_POS := TownReal.TRACK_POS
const TOWN_ROAM_CAP := TownData.ROAM_CAP
const TOWN_DISTRICTS := TownData.DISTRICTS

var level_index := 0
var level: Dictionary = {}
var arena_half := 20.0
var save_data: Dictionary = {}
var player: Player = null
var state := "breather"  # breather | wave | over | complete
var wave := 1
var score := 0
var kills := 0
var spawn_queue := 0
var spawn_interval := 1.0
var _spawn_t := 0.0
var _breather_t := 5.0
var zombies: Array = []
var boss: Boss = null
var fence_segments: Array = []
var trap_zones: Array = []
var mines: Array = []
var _turrets: Array = []
var _electric_built := false
var _turret_built := 0
var _spikes_built := false
var _porch_lights: Array = []
var _env: Environment = null
var _moon: DirectionalLight3D = null
var _last_brightness := -1.0
var _rng := RandomNumberGenerator.new()

# Free-roam town state (v1.7.0): Noise (Saints Row notoriety), roam spawns,
# ambient flicker/groans, fireball cooldown, boss cutscenes, pause map.
# v1.9.0 adds the ambient population: NPCs and traffic live in _npcs /
# _traffic and tick themselves in _process while state == "roam".
var _noise := 0.0
var _roam_t := 0.0
var _roam_exit_t := 0.0
var _roam_exit_armed := false
var _groan_t := 5.0
var _flicker_lights: Array = []
var _npcs: Array = []
var _cops: Array = []  # v1.12.0: police officers (separate from the 10 NPCs)
var _traffic: Array = []
var _clouds: Array = []  # v1.12.0: drifting cloud puffs, town only
var _sun_energy := 1.2  # v1.12.0: MST day/night overrides this
var _ambient_energy := 1.0
var _asphalt_tex: Texture2D = null
var _concrete_tex: Texture2D = null
var _power_cds := {}
# A17 heal skill: hold to slowly heal. 8 HP/sec (documented in v126 report).
const HEAL_HP_PER_SEC := 8.0
var _heal_hold := false
var _cutscene_t := 0.0

# Tower side quest state (v1.11.0): Opencode Inc, entered from the town
# streets through the tower door. _tower_solids are the interior
# furniture footprints (desks, cubicles, pillars) zombies slide around.
# _tower_hider_anchors are optional spawn anchors for hiders (floor 3 uses
# locker/break-room spots so hiders hide there, not at random desks).
var _tower_solids: Array = []
var _tower_hider_anchors: Array = []
var _tower_captain_anchor: Vector3 = Vector3.ZERO
var _tower_cleared := false
var _roof_cleared := false
var _tower_def: Dictionary = {}
var _tower_floor := 1
var _prompt_action := ""

# Drivable car (v1.21.0, track only)
var _track_car: CharacterBody3D = null
var _town_car_node: CharacterBody3D = null
var _driving := false
var _playto = null
var _event_cache_remaining := 0
var _car_speed := 0.0
# Content pack state (v1.25.0)
var _pack_manifest: Dictionary = {}
var _pack_manifest_loaded := false
var _pack_manifest_error := ""
var _pack_manifest_retry_action := ""
var _pack_manifest_retry_pack := ""
# 1.29.0 police station (A10 staged integration)
var _police_building_pos := Vector3.ZERO
var _police_building_size := Vector3.ZERO
var _police_interior_node: Node3D = null
var _police_interior_spawn := Vector3.ZERO
var _in_police_interior := false
var _police_return_pos := Vector3.ZERO
# 1.29.0 waypoint helper (minimap tap)
var _waypoint_active := false
var _waypoint_pos := Vector3.ZERO
var _waypoint_marker: Node3D = null
var _waypoint_label: Label = null
var _pack_download_http: HTTPRequest = null
var _pack_download_name := ""
var _pack_download_entry: Dictionary = {}
var _pack_pending_action := ""
var _pack_downloading := false
var _pack_download_bytes := 0
var _pack_status_label: Label = null
var _pack_cancel_btn: Button = null
var _car_yaw := 0.0
const CAR_MAX_SPEED := 18.0
const CAR_ACCEL := 10.0
const CAR_BRAKE := 14.0
const CAR_FRICTION := 4.0
const CAR_TURN_RATE := 1.8
var _interact_pressed := false

# HUD / input state.
var hud: CanvasLayer
var touch_mode := false
var _joy_id := -1
var _joy_origin := Vector2.ZERO
var _joy_vec := Vector2.ZERO
var _look_id := -1
var _look_last := Vector2.ZERO
var _aim_dragging := false
var _fire_held := false
var _mouse_fire := false
var _shop_open := false
var _options_open := false

var _wave_label: Label
var _left_label: Label
var _score_label: Label
var _tokens_label: Label
var _health_bar: ProgressBar
var _health_text: Label
var _ammo_label: Label
var _weapon_label: Label
var _banner: Label
var _banner_t := 0.0
# v1.28.0 KZED 104.7 radio + Dialogue Batch 2
var _radio_on := true
var _radio_idx := 0
var _radio_t := 0.0
var _radio_label: Label = null
var _radio_toggle_btn: Button = null
var _dialogue_seen: Dictionary = {}
var _dialogue_cooldowns: Dictionary = {}
var _dialogue_queue: Array = []
var _idle_t := 0.0
var _idle_pos := Vector3.ZERO
var _pl_bark_flip := false
var _track_lap_armed := false
var _radio_key_down := false
var _boss_box: VBoxContainer
var _boss_label: Label
var _boss_bar: ProgressBar
var _flash: ColorRect
var _crosshair: Control
var _view_btn: Button
var _pause_btn: Button
var _fire_btn: Button
var _reload_btn: Button
var _jump_btn: Button
var _weapon_btn: Button
var _interact_btn: Button
var _fireball_btn: Button # legacy name; now dynamic active-skill button (A16)
var _glide_btn: Button
var _skill_btn_down := false
var _skill_set_btn: Button = null
var _prompt_label: Label
var _fade_rect: ColorRect
var _joy_base: Panel
var _joy_knob: Panel
var _breather_panel: PanelContainer
var _breather_text: Label
var _pause_panel: PanelContainer
var _over_panel: PanelContainer
var _over_stats: Label
var _complete_panel: PanelContainer
var _complete_stats: Label
var _next_btn: Button
var _shop: ShopPanel
var _options: OptionsPanel
var _town_label: Label
var _noise_label: Label
var _noise_bar: ProgressBar
var _power_slots: VBoxContainer
var _power_slot_labels := {}
var _minimap: TownMinimap
var _street_label: Label
var _cutscene_top: ColorRect
var _cutscene_bottom: ColorRect
var _cutscene_caption: Label
var _map_overlay: PanelContainer
var _map_view: TownMinimap


func _ready() -> void:
	_rng.randomize()
	InputSetup.ensure_actions()
	GameOptions.load_all()
	GameOptions.apply()
	touch_mode = DisplayServer.is_touchscreen_available()
	save_data = GameSave.load_save()
	_normalize_save()
	level_index = clampi(GameSave.launch_level, 0, Levels.count() - 1)
	level = Levels.get_level(level_index)
	arena_half = float(level["half"])
	# Tower floor must be known BEFORE _build_arena: the builder picks
	# the floor layout from it (v1.13.0 floor-2 ordering bug).
	if String(level["layout"]) == "tower":
		if level_index == Levels.TOWER_F5_INDEX:
			_tower_floor = 5
		elif level_index == Levels.TOWER_F4_INDEX:
			_tower_floor = 4
		elif level_index == Levels.TOWER_F3_INDEX:
			_tower_floor = 3
		elif level_index == Levels.TOWER_F2_INDEX:
			_tower_floor = 2
		else:
			_tower_floor = 1
		_tower_def = TowerData.floor_def(_tower_floor)
	_build_environment()
	_build_arena()
	_build_player()
	_build_hud()
	_init_pack_ui()
	AudioGen.start_ambient(self)
	_spawn_playto_companion()
	# Fetch pack manifest on launch (non-blocking). Needed for update checks.
	call_deferred("_fetch_pack_manifest")
	_maybe_show_level_tutorial()
	_setup_event_if_needed()
	_apply_event_return_if_needed()
	_spawn_special_pickups()
	if String(level["layout"]) == "town":
		# Free roam: no waves, no breather, no autosaved run. The town is
		# open from the first minute; zombies trickle in and Noise governs
		# how many show up. Home defenses are yard defenses — not here.
		state = "roam"
		score = 0
		kills = 0
		wave = 1
		_show_banner("FREE ROAM — LA JARA")
	elif String(level["layout"]) == "tower":
		# Tower side quest (v1.11.0, v1.13.0): a clear-out floor, not a
		# wave level. All zombies are on the floor from the start — some
		# chase, some hide till the player is close. Clear them all, then
		# the stairwell opens and the player leaves back to the streets.
		state = "tower"
		score = 0
		kills = 0
		wave = 1
		_spawn_tower_floor()
		_show_banner("OPENCODE INC — FLOOR %d" % _tower_floor)
		_say_dialogue("tw-2-0%d" % clampi(_tower_floor,1,5), true)
		if _tower_floor >= 3 and _tower_floor <= 5:
			_say_dialogue("tw-2-%d" % (9 + _tower_floor), true)  # PA recording tw-2-12/13/14
	elif String(level["layout"]) == "track":
		# Race track course (v1.16.0 base, v1.21.0 drivable car).
		# Driving is on the track course only (no town driving, no carjacking).
		state = "track"
		score = 0
		kills = 0
		wave = 1
		_show_banner("RACE TRACK — DRIVE THE SANREMO")
		_say_dialogue("tr-2-01", true)
		_say_dialogue("tr-2-03", true)
	elif String(level["layout"]) == "roof":
		# Roof boss arena (v1.18.0): OpenClaw final fight.
		state = "roof"
		score = 0
		kills = 0
		wave = 1
		_roof_cleared = bool(save_data.get("roof_cleared", false))
		if not _roof_cleared:
			_spawn_openclaw_boss()
			_show_banner("OPENCLAW — ROOF BOSS")
			_say_dialogue("tw-2-06", true)
			_say_dialogue("oc-2-01", true)
			_show_cutscene("OPENCLAW — THE TOWER'S FINAL BOSS")
		else:
			_show_banner("ROOF — OPENCLAW DEFEATED")
	else:
		_apply_home_upgrades()
		# Resume a saved run, or start fresh.
		var run: Dictionary = GameSave.launch_run
		if run.is_empty():
			score = 0
			kills = 0
			wave = 1
			_start_breather(5.0, "WAVE 1 INCOMING")
		else:
			score = int(run.get("score", 0))
			kills = int(run.get("kills", 0))
			wave = int(run.get("wave", 1))
			if player != null:
				player.health = float(run.get("health", player.max_health))
				player.weapon_index = clampi(int(run.get("weapon_index", 0)), 0, 5)
			_start_breather(5.0, "WAVE %d INCOMING" % wave)
	_update_hud_all()
	_set_mouse_captured(true)


func upgrade_level(id: String) -> int:
	return int((save_data["upgrades"] as Dictionary).get(id, 0))


func player_alive() -> bool:
	return player != null and not player.dead


# ---------------------------------------------------------------- environment

func _fog_density() -> float:
	var base := float(level.get("fog_density", 0.01)) * 0.6 * pow(0.75, upgrade_level("porch"))
	# A3: town/free-roam needs visible sky and sun; keep fog light.
	if String(level.get("layout", "")) == "town":
		return minf(base, 0.002)
	return base


## Applies the brightness slider (and the brighter 1.2.0 defaults) to every
## light in the scene: sky ambient, red moon, tonemap exposure, fog, and
## all porch / yard lights. Called on build, on porch upgrades, and live
## from _process whenever the slider moves.
# v1.12.0: the town runs on real Mountain Standard Time (UTC-7;
# December is MST, no DST). Pure functions so headless tests can pin them.
static func mst_hour(unix: int) -> int:
	var h := int(unix / 3600) % 24 - 7
	return (h + 24) % 24


static func daylight(hour: int) -> String:
	# Day 06:00-18:00, dusk/dawn 05:00-06:00 and 18:00-20:00, else night.
	if hour >= 6 and hour < 18:
		return "day"
	if hour == 5 or hour == 18 or hour == 19:
		return "dusk"
	return "night"


func _apply_brightness() -> void:
	if _env == null:
		return
	var b := GameOptions.brightness()
	_env.ambient_light_energy = _ambient_energy * b
	_env.tonemap_exposure = 0.85 + 0.3 * b
	_env.fog_density = _fog_density()
	if String(level.get("layout", "")) == "town":
		_env.fog_aerial_perspective = 0.15
		_env.fog_sky_affect = 0.2
	if _moon != null:
		_moon.light_energy = _sun_energy * b
	_apply_porch()


func _build_environment() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	# v1.12.0: town day/night follows real MST. The level palette is the
	# night palette; day/dusk override it from the system clock.
	var sky_top: Color = level["sky_top"]
	var sky_horizon: Color = level["sky_horizon"]
	var moon_col: Color = level["moon"]
	var fog_col: Color = level["fog"]
	_sun_energy = 1.2
	_ambient_energy = 1.0
	var is_town := String(level["layout"]) == "town"
	if is_town:
		var mode := daylight(mst_hour(int(Time.get_unix_time_from_system())))
		if mode == "day":
			sky_top = Color(0.35, 0.55, 0.85)
			sky_horizon = Color(0.75, 0.85, 0.95)
			moon_col = Color(1.0, 0.96, 0.86)
			fog_col = Color(0.70, 0.80, 0.92)
			_sun_energy = 2.0
			_ambient_energy = 1.8
		elif mode == "dusk":
			sky_top = Color(0.20, 0.18, 0.35)
			sky_horizon = Color(0.98, 0.55, 0.25)
			moon_col = Color(1.0, 0.72, 0.45)
			fog_col = Color(0.45, 0.32, 0.28)
			_sun_energy = 1.5
			_ambient_energy = 1.3
		else:
			# Night but keep sky readable (A3): visible moonlit sky, not pitch black.
			sky_top = Color(0.12, 0.20, 0.36)
			sky_horizon = Color(0.34, 0.42, 0.56)
			moon_col = Color(0.90, 0.95, 1.0)
			fog_col = Color(0.22, 0.26, 0.34)
			_sun_energy = 2.0
			_ambient_energy = 1.8
	# A3 (v1.26.0): make sky/sun plainly visible. ProceduralSkyMaterial sun disc
	# settings + lower fog density in town were the main visibility issue.
	sm.sky_top_color = sky_top
	sm.sky_horizon_color = sky_horizon
	sm.ground_bottom_color = Color(0.10, 0.12, 0.08)
	sm.ground_horizon_color = sky_horizon.lerp(Color(0.35, 0.45, 0.30), 0.35)
	sm.sun_angle_max = 1.5
	sm.sun_curve = 0.15
	sky.sky_material = sm
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.fog_enabled = true
	_env.fog_light_color = fog_col
	# Town fog was too dense to see sky/sun; keep it light.
	if is_town:
		_env.fog_density = 0.0015
		_env.fog_aerial_perspective = 0.15
		_env.fog_sky_affect = 0.2
	_env.glow_enabled = GameOptions.glow_on()
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_moon = DirectionalLight3D.new()
	_moon.rotation_degrees = Vector3(-45, 35, 0)
	_moon.light_color = moon_col
	_moon.shadow_enabled = GameOptions.shadows_on()
	_moon.light_energy = _sun_energy
	add_child(_moon)
	_apply_brightness()


# ---------------------------------------------------------------- materials / helpers

func _mat(color: Color, rough := 0.9, metallic := 0.0, emission := Color(0, 0, 0), emission_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metallic
	if emission_e > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_e
	return m


# v1.12.0: street asphalt (ambientCG asphalt_0004, CC0) and sidewalk
# concrete (PolyHaven concrete_pavement, CC0), both 1K albedo only.
# The texture tiles every 4 m along the strip (uv1_scale in metres).
func _asphalt_mat(w: float, length: float) -> StandardMaterial3D:
	if _asphalt_tex == null:
		_asphalt_tex = load("res://models/asphalt_1k.jpg")
	var m := StandardMaterial3D.new()
	if _asphalt_tex != null:
		m.albedo_texture = _asphalt_tex
		m.uv1_scale = Vector3(w / 4.0, length / 4.0, 1.0)
	else:
		m.albedo_color = Color(0.16, 0.16, 0.17)
	m.roughness = 0.95
	return m


func _concrete_mat(w: float, length: float) -> StandardMaterial3D:
	if _concrete_tex == null:
		_concrete_tex = load("res://models/concrete_pavement_1k.jpg")
	var m := StandardMaterial3D.new()
	if _concrete_tex != null:
		m.albedo_texture = _concrete_tex
		m.uv1_scale = Vector3(w / 4.0, length / 4.0, 1.0)
	else:
		m.albedo_color = Color(0.55, 0.55, 0.53)
	m.roughness = 0.95
	return m


func _box(parent: Node, size: Vector3, pos: Vector3, mat: Material, collide := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		mi.add_child(body)
	return mi


func _cyl(parent: Node, r_top: float, r_bottom: float, height: float, pos: Vector3, mat: Material, collide := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bottom
	c.height = height
	mi.mesh = c
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(r_top, r_bottom)
		shape.height = height
		col.shape = shape
		body.add_child(col)
		mi.add_child(body)
	return mi


func _light(parent: Node, pos: Vector3, color: Color, energy: float, range_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.shadow_enabled = false
	parent.add_child(l)
	return l


# ---------------------------------------------------------------- arena

func _ground_mat_for_level() -> Material:
	# A2 (v1.26.0): grass in free roam. Reuse existing small grass texture.
	if String(level.get("layout", "")) == "town":
		var tex_path := "res://models/swap/track_straight_grass.jpg"
		if ResourceLoader.exists(tex_path):
			var tex := load(tex_path) as Texture2D
			if tex != null:
				var m := StandardMaterial3D.new()
				m.albedo_texture = tex
				m.uv1_scale = Vector3(18.0, 18.0, 1.0)
				m.uv1_triplanar = false
				m.roughness = 1.0
				m.albedo_color = Color(0.85, 0.95, 0.80)
				return m
	return _mat(level["ground"])


func _build_arena() -> void:
	var layout: String = level["layout"]
	var ground_mat := _ground_mat_for_level()
	var ground_size := arena_half * 2 + 30
	if layout == "town":
		ground_size = arena_half * 2 + 260
	var ground := _box(self, Vector3(ground_size, 1, ground_size), Vector3(0, -0.5, 0), ground_mat, true)
	ground.name = "Ground"
	if bool(level["fence"]):
		_build_fence()
	match layout:
		"yard":
			_build_shack(Vector3(0, 0, -arena_half + 6))
			_build_car(Vector3(9, 0, 4), 0.5, false, "blue")
			_build_tire_pile(Vector3(-11, 0, -6))
			_build_tire_pile(Vector3(-13, 0, 8))
			_build_streetlamp(Vector3(-6, 0, -arena_half + 11))
			_build_streetlamp(Vector3(7, 0, -arena_half + 11))
		"front":
			_build_shack(Vector3(0, 0, -arena_half + 6))
			_build_car(Vector3(-10, 0, 2), -0.4, false, "purple")
			_build_car(Vector3(11, 0, -3), 0.9, false, "red")
			_build_streetlamp(Vector3(-8, 0, 2))
			_build_streetlamp(Vector3(8, 0, 6))
			_build_tire_pile(Vector3(13, 0, 10))
		"interior":
			_build_interior()
		"street":
			_build_street()
		"road":
			_build_road()
		"town":
			_build_town()
		"tower":
			_build_tower_floor()
		"track":
			_build_track_course()
		"roof":
			_build_roof_arena()


func _build_fence() -> void:
	var seg_w := (arena_half * 2.0) / 4.0
	var hp := 100.0 + 60.0 * upgrade_level("fence")
	var wood := _mat(Color(0.32, 0.22, 0.13))
	var concrete := _mat(Color(0.35, 0.35, 0.38))
	var mat: Material = concrete if String(level["layout"]) == "street" else wood
	for side in range(4):
		for i in range(4):
			var pos := Vector3.ZERO
			var size := Vector3(seg_w - 0.15, 2.2, 0.3)
			match side:
				0:  # North.
					pos = Vector3(-arena_half + seg_w * (i + 0.5), 1.1, -arena_half)
				1:  # South.
					pos = Vector3(-arena_half + seg_w * (i + 0.5), 1.1, arena_half)
				2:  # West.
					pos = Vector3(-arena_half, 1.1, -arena_half + seg_w * (i + 0.5))
					size = Vector3(0.3, 2.2, seg_w - 0.15)
				_:  # East.
					pos = Vector3(arena_half, 1.1, -arena_half + seg_w * (i + 0.5))
					size = Vector3(0.3, 2.2, seg_w - 0.15)
			var seg_mat := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			var mi := _box(self, size, pos, seg_mat, true)
			mi.name = "FenceSeg_%d_%d" % [side, i]
			# Kilnz fence GLB: the anchor box stays as invisible collision +
			# the typed MeshInstance3D the damage/repair code expects; the
			# GLB rides as its child so break/repair tweens move it too.
			# The per-segment material is overridden onto every GLB mesh so
			# damage tinting and repair color reset stay visible. Street
			# layout keeps the solid concrete box (no wooden GLB).
			if String(level["layout"]) != "street":
				mi.mesh = null
				var fence_inst := _kilnz_instance("res://models/fence-segment.glb", mi, Vector3(0, -1.1, 0))
				if fence_inst != null:
					if side >= 2:
						fence_inst.rotation.y = PI / 2.0
					fence_inst.scale = Vector3((seg_w - 0.15) / 9.85, 1.0, 1.0)
					var stack: Array = [fence_inst]
					while not stack.is_empty():
						var n: Node = stack.pop_back()
						for c in n.get_children():
							stack.append(c)
						if n is MeshInstance3D:
							(n as MeshInstance3D).material_override = seg_mat
			fence_segments.append({
				"mesh": mi, "mat": seg_mat, "hp": hp, "max_hp": hp,
				"alive": true, "pos": pos, "side": side, "idx": i,
			})


func _build_shack(pos: Vector3) -> Node3D:
	var shack := Node3D.new()
	shack.name = "Shack"
	shack.position = pos
	add_child(shack)
	var wall_mat := _mat(Color(0.42, 0.30, 0.18))
	# Back wall, side walls, front wall with a door gap (door faces +Z, the yard).
	# The wall boxes stay as invisible collision; the Kilnz shack GLB
	# carries the visible shell, roof and porch. Windows, porch light,
	# counter and bongs stay in code below.
	var bw1 := _box(shack, Vector3(8, 4.2, 0.3), Vector3(0, 2.1, -3), wall_mat, true)
	bw1.mesh = null
	var bw2 := _box(shack, Vector3(0.3, 4.2, 6), Vector3(-4, 2.1, 0), wall_mat, true)
	bw2.mesh = null
	var bw3 := _box(shack, Vector3(0.3, 4.2, 6), Vector3(4, 2.1, 0), wall_mat, true)
	bw3.mesh = null
	var bw4 := _box(shack, Vector3(2.6, 4.2, 0.3), Vector3(-2.7, 2.1, 3), wall_mat, true)
	bw4.mesh = null
	var bw5 := _box(shack, Vector3(2.6, 4.2, 0.3), Vector3(2.7, 2.1, 3), wall_mat, true)
	bw5.mesh = null
	var bw6 := _box(shack, Vector3(2.8, 1.6, 0.3), Vector3(0, 3.4, 3), wall_mat, true)
	bw6.mesh = null
	# A12: staged cabin shack swap (visual). Collision boxes remain.
	var cabin := _kilnz_instance("res://models/shack-cabin.glb", shack, Vector3.ZERO)
	if cabin != null:
		_normalize_instance(cabin, 8.0)
	var furn := _kilnz_instance("res://models/shack-furniture.glb", shack, Vector3(0, 0, 0))
	if furn != null:
		_normalize_instance(furn, 3.5)
	# Warm windows.
	var win_mat := _mat(Color(1.0, 0.75, 0.35), 0.4, 0.0, Color(1.0, 0.65, 0.25), 1.6)
	_box(shack, Vector3(1.4, 1.2, 0.1), Vector3(-2.7, 2.4, 3.16), win_mat, false)
	_box(shack, Vector3(1.4, 1.2, 0.1), Vector3(2.7, 2.4, 3.16), win_mat, false)
	# Porch: warm light (floor and posts come from the GLB).
	var porch := _light(shack, Vector3(0, 3.0, 4.6), Color(1.0, 0.72, 0.35), 1.6, 14.0)
	_porch_lights.append(porch)
	# Counter with the bongs — the shack ritual, as an easter egg.
	_box(shack, Vector3(3.2, 1.0, 0.8), Vector3(-1.6, 0.5, -2.2), _mat(Color(0.25, 0.18, 0.12)), true)
	var bong_mat := _mat(Color(0.15, 0.55, 0.25), 0.2, 0.3, Color(0.1, 0.5, 0.2), 0.7)
	for bx in [-2.6, -1.6, -0.6]:
		_cyl(shack, 0.09, 0.13, 0.55, Vector3(bx, 1.28, -2.2), bong_mat, false)
	return shack


func _build_interior() -> void:
	var h := arena_half
	var wall_mat := _mat(Color(0.38, 0.28, 0.17))
	var floor_mat := _mat(Color(0.30, 0.20, 0.12))
	_box(self, Vector3(h * 2, 0.2, h * 2), Vector3(0, 0.05, 0), floor_mat, false)
	# Walls with a door gap on the south wall (zombies come through the door).
	_box(self, Vector3(h * 2, 4.0, 0.4), Vector3(0, 2.0, -h), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(-h, 2.0, 0), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(h, 2.0, 0), wall_mat, true)
	_box(self, Vector3(h - 1.2, 4.0, 0.4), Vector3(-(h + 1.2) / 2.0, 2.0, h), wall_mat, true)
	_box(self, Vector3(h - 1.2, 4.0, 0.4), Vector3((h + 1.2) / 2.0, 2.0, h), wall_mat, true)
	_box(self, Vector3(2.4, 1.4, 0.4), Vector3(0, 3.3, h), wall_mat, true)
	# A12: staged interior furniture visual.
	var furn := _kilnz_instance("res://models/shack-furniture.glb", self, Vector3(0, 0, 0))
	if furn != null:
		_normalize_instance(furn, 3.5)
	# Furniture: couch, table, counter with bongs, rug, lamps.
	var couch_mat := _mat(Color(0.25, 0.30, 0.22))
	_box(self, Vector3(3.4, 0.9, 1.2), Vector3(-6, 0.45, -6), couch_mat, true)
	_box(self, Vector3(3.4, 1.0, 0.4), Vector3(-6, 1.0, -6.6), couch_mat, true)
	_box(self, Vector3(2.2, 0.7, 1.2), Vector3(5, 0.35, -4), _mat(Color(0.30, 0.20, 0.12)), true)
	_box(self, Vector3(3.2, 1.0, 0.8), Vector3(6, 0.5, 6), _mat(Color(0.25, 0.18, 0.12)), true)
	var bong_mat := _mat(Color(0.15, 0.55, 0.25), 0.2, 0.3, Color(0.1, 0.5, 0.2), 0.7)
	for bx in [5.2, 6.0, 6.8]:
		_cyl(self, 0.09, 0.13, 0.55, Vector3(bx, 1.28, 6), bong_mat, false)
	_box(self, Vector3(6, 0.05, 4), Vector3(0, 0.08, 0), _mat(Color(0.45, 0.12, 0.10)), false)
	_porch_lights.append(_light(self, Vector3(-6, 3.0, -6), Color(1.0, 0.7, 0.35), 1.4, 12.0))
	_porch_lights.append(_light(self, Vector3(6, 3.0, 6), Color(1.0, 0.7, 0.35), 1.4, 12.0))


func _build_tower_floor() -> void:
	if _tower_floor == 5:
		_build_tower_floor5()
		return
	if _tower_floor == 4:
		_build_tower_floor4()
		return
	if _tower_floor == 3:
		_build_tower_floor3()
		return
	if _tower_floor == 2:
		_build_tower_floor2()
		return
	_build_tower_floor1()


func _build_tower_floor1() -> void:
	# Opencode Inc, Floor 1 (v1.11.0): a 26x26 m office floor. The player
	# comes in the south door (sealed behind them — no way back but the
	# stairwell) and leaves through the north stairwell once the floor
	# is clear. Interiors are their own space, bigger than the tower's
	# street footprint — the classic way to fit 45 zombies in a building
	# whose outside is 8x9.5 m.
	var h := arena_half
	var wall_mat := _mat(Color(0.16, 0.19, 0.22))
	var floor_mat := _mat(Color(0.13, 0.13, 0.16))
	_box(self, Vector3(h * 2, 0.2, h * 2), Vector3(0, 0.05, 0), floor_mat, false)
	_box(self, Vector3(h * 2, 4.0, 0.4), Vector3(0, 2.0, -h), wall_mat, true)
	_box(self, Vector3(h * 2, 4.0, 0.4), Vector3(0, 2.0, h), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(-h, 2.0, 0), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(h, 2.0, 0), wall_mat, true)
	# Entry door (south, sealed) and stairwell door (north, the way out).
	var door_mat := _mat(Color(0.09, 0.31, 0.23))
	_box(self, Vector3(2.4, 3.0, 0.25), Vector3(0, 1.5, h - 0.25), door_mat, false)
	var stair_mat := _mat(Color(0.55, 0.55, 0.58), 0.4, 0.7)
	_box(self, Vector3(2.4, 3.0, 0.25), Vector3(0, 1.5, -h + 0.25), stair_mat, false)
	var stair_sign := Label3D.new()
	stair_sign.text = "STAIRWELL"
	stair_sign.font_size = 96
	stair_sign.pixel_size = 0.008
	stair_sign.position = Vector3(0, 3.4, -h + 0.35)
	stair_sign.modulate = Color(1.0, 0.8, 0.3)
	add_child(stair_sign)
	var floor_sign := Label3D.new()
	floor_sign.text = "OPENCODE INC — FLOOR 1"
	floor_sign.font_size = 96
	floor_sign.pixel_size = 0.008
	floor_sign.position = Vector3(0, 3.4, h - 0.35)
	floor_sign.rotation.y = PI
	floor_sign.modulate = Color(0.6, 0.95, 0.85)
	add_child(floor_sign)
	# Office furniture. Every piece registers in _tower_solids so the
	# zombies slide around it instead of walking through the desks.
	var desk_mat := _mat(Color(0.30, 0.24, 0.16))
	var screen_mat := _mat(Color(0.10, 0.25, 0.30), 0.3, 0.0, Color(0.15, 0.45, 0.55), 1.2)
	var part_mat := _mat(Color(0.35, 0.38, 0.42))
	var pillar_mat := _mat(Color(0.22, 0.24, 0.28))
	for dx in [-6.0, 6.0]:
		for dz in [-7.0, -1.0, 5.0]:
			_box(self, Vector3(2.2, 0.75, 1.2), Vector3(dx, 0.375, dz), desk_mat, true)
			_box(self, Vector3(0.9, 0.6, 0.08), Vector3(dx, 1.05, dz - 0.45), screen_mat, false)
			_tower_solids.append({"x": dx, "z": dz, "w": 2.2, "d": 1.2})
	for px in [-3.0, 3.0]:
		for pz in [-1.0, 5.0]:
			_box(self, Vector3(0.15, 1.5, 3.0), Vector3(px, 0.75, pz), part_mat, true)
			_tower_solids.append({"x": px, "z": pz, "w": 0.15, "d": 3.0})
	for px in [-9.0, 9.0]:
		for pz in [-9.0, 9.0]:
			_box(self, Vector3(0.6, 4.0, 0.6), Vector3(px, 2.0, pz), pillar_mat, true)
			_tower_solids.append({"x": px, "z": pz, "w": 0.6, "d": 0.6})
	_box(self, Vector3(3.0, 1.0, 0.8), Vector3(0, 0.5, 8.0), _mat(Color(0.25, 0.28, 0.32)), true)
	_tower_solids.append({"x": 0.0, "z": 8.0, "w": 3.0, "d": 0.8})
	# Elevator doors on the east wall (decor — they don't open yet).
	for ez in [-3.0, 3.0]:
		_box(self, Vector3(0.2, 2.6, 1.6), Vector3(h - 0.2, 1.3, ez), stair_mat, false)
	# Plants in the corners (decor, no collision).
	var plant_mat := _mat(Color(0.12, 0.35, 0.14))
	for px in [-11.0, 11.0]:
		_cyl(self, 0.35, 0.3, 0.5, Vector3(px, 0.25, -11.0), _mat(Color(0.30, 0.22, 0.14)), false)
		_cyl(self, 0.25, 0.45, 1.1, Vector3(px, 1.0, -11.0), plant_mat, false)
	# Warm ceiling lights.
	for lp in [Vector3(-6, 3.2, -4), Vector3(6, 3.2, -4), Vector3(0, 3.2, 6)]:
		_porch_lights.append(_light(self, lp, Color(1.0, 0.95, 0.8), 1.6, 14.0))


# Tower floor 2 (v1.13.0): a 30x30 m exec floor. The boardroom table
# (polyfork GLB, scaled up) is the centerpiece; desks and leather chairs
# line the sides, a bookshelf wall unit runs along the west wall, and the
# Floor 3 stairwell door on the east wall stays locked until Floor 3
# ships. Same entry/exit pattern as floor 1: south door in, north
# stairwell out once the floor is clear.
func _build_tower_floor2() -> void:
	var h := arena_half
	var wall_mat := _mat(Color(0.14, 0.16, 0.20))
	var floor_mat := _mat(Color(0.12, 0.12, 0.16))
	_box(self, Vector3(h * 2, 0.2, h * 2), Vector3(0, 0.05, 0), floor_mat, false)
	_box(self, Vector3(h * 2, 4.0, 0.4), Vector3(0, 2.0, -h), wall_mat, true)
	_box(self, Vector3(h * 2, 4.0, 0.4), Vector3(0, 2.0, h), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(-h, 2.0, 0), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(h, 2.0, 0), wall_mat, true)
	# Entry door (south, sealed) and stairwell door (north, the way out).
	var door_mat := _mat(Color(0.09, 0.31, 0.23))
	_box(self, Vector3(2.4, 3.0, 0.25), Vector3(0, 1.5, h - 0.25), door_mat, false)
	var stair_mat := _mat(Color(0.55, 0.55, 0.58), 0.4, 0.7)
	_box(self, Vector3(2.4, 3.0, 0.25), Vector3(0, 1.5, -h + 0.25), stair_mat, false)
	var stair_sign := Label3D.new()
	stair_sign.text = "STAIRWELL"
	stair_sign.font_size = 96
	stair_sign.pixel_size = 0.008
	stair_sign.position = Vector3(0, 3.4, -h + 0.35)
	stair_sign.modulate = Color(1.0, 0.8, 0.3)
	add_child(stair_sign)
	var floor_sign := Label3D.new()
	floor_sign.text = "OPENCODE INC — FLOOR 2"
	floor_sign.font_size = 96
	floor_sign.pixel_size = 0.008
	floor_sign.position = Vector3(0, 3.4, h - 0.35)
	floor_sign.rotation.y = PI
	floor_sign.modulate = Color(0.6, 0.95, 0.85)
	add_child(floor_sign)
	# Floor 3 stairwell door (east wall): locked until floor 3 ships.
	_box(self, Vector3(0.25, 3.0, 2.4), Vector3(h - 0.25, 1.5, 0), stair_mat, false)
	var f3_sign := Label3D.new()
	f3_sign.text = "FLOOR 3 — LOCKED"
	f3_sign.font_size = 96
	f3_sign.pixel_size = 0.008
	f3_sign.position = Vector3(h - 0.35, 3.4, 0)
	f3_sign.rotation.y = -PI / 2.0
	f3_sign.modulate = Color(1.0, 0.5, 0.3)
	add_child(f3_sign)
	# Boardroom table centerpiece (GLB) + chairs around it.
	var table := _kilnz_instance("res://models/swap/boardroom_table.glb", self, Vector3(0, 0, -2))
	if table != null:
		table.name = "BoardroomTable"
	_tower_solids.append({"x": 0.0, "z": -2.0, "w": 3.6, "d": 1.8})
	for cx in [-2.5, 2.5]:
		for cz in [-3.4, -0.6]:
			var chair := _kilnz_instance("res://models/swap/office_chair.glb", self, Vector3(cx, 0, cz))
			if chair != null:
				chair.rotation.y = PI if cz < -2.0 else 0.0
			_tower_solids.append({"x": cx, "z": cz, "w": 0.9, "d": 0.9})
	# Desks + chairs along both sides (GLBs).
	for dx in [-9.0, 9.0]:
		for dz in [-8.0, -2.0, 4.0]:
			var desk := _kilnz_instance("res://models/swap/office_desk.glb", self, Vector3(dx, 0, dz))
			if desk != null:
				desk.name = "ExecDesk"
			_tower_solids.append({"x": dx, "z": dz, "w": 1.31, "d": 1.31})
			var dchair := _kilnz_instance("res://models/swap/office_chair.glb", self, Vector3(dx + (1.7 if dx < 0 else -1.7), 0, dz))
			if dchair != null:
				dchair.rotation.y = PI / 2.0 if dx < 0 else -PI / 2.0
			_tower_solids.append({"x": dx + (1.7 if dx < 0 else -1.7), "z": dz, "w": 0.9, "d": 0.9})
	# Bookshelf wall unit (GLB) along the west wall, long axis north-south.
	var shelf := _kilnz_instance("res://models/swap/office_bookshelf.glb", self, Vector3(-13.2, 0, 6))
	if shelf != null:
		shelf.rotation.y = PI / 2.0
		shelf.name = "BookshelfWall"
	_tower_solids.append({"x": -13.2, "z": 6.0, "w": 1.46, "d": 4.88})
	# Side-office partitions, pillars, coat stands, reception desk.
	var part_mat := _mat(Color(0.35, 0.38, 0.42))
	for px in [-5.0, 5.0]:
		for pz in [-9.0, 3.0]:
			_box(self, Vector3(0.15, 1.5, 3.0), Vector3(px, 0.75, pz), part_mat, true)
			_tower_solids.append({"x": px, "z": pz, "w": 0.15, "d": 3.0})
	var pillar_mat := _mat(Color(0.22, 0.24, 0.28))
	for px in [-12.0, 12.0]:
		for pz in [-12.0, 12.0]:
			_box(self, Vector3(0.6, 4.0, 0.6), Vector3(px, 2.0, pz), pillar_mat, true)
			_tower_solids.append({"x": px, "z": pz, "w": 0.6, "d": 0.6})
	for sx in [-12.0, 12.0]:
		var stand := _kilnz_instance("res://models/swap/office_coatstand.glb", self, Vector3(sx, 0, 0))
		if stand != null:
			stand.name = "CoatStand"
		_tower_solids.append({"x": sx, "z": 0.0, "w": 0.44, "d": 0.44})
	_box(self, Vector3(3.0, 1.0, 0.8), Vector3(0, 0.5, 8.0), _mat(Color(0.25, 0.28, 0.32)), true)
	_tower_solids.append({"x": 0.0, "z": 8.0, "w": 3.0, "d": 0.8})
	# Plants in the corners (decor, no collision).
	var plant_mat := _mat(Color(0.12, 0.35, 0.14))
	for px in [-13.5, 13.5]:
		_cyl(self, 0.35, 0.3, 0.5, Vector3(px, 0.25, -13.5), _mat(Color(0.30, 0.22, 0.14)), false)
		_cyl(self, 0.25, 0.45, 1.1, Vector3(px, 1.0, -13.5), plant_mat, false)
	# Cool ceiling lights.
	for lp in [Vector3(-7, 3.2, -6), Vector3(7, 3.2, -6), Vector3(-7, 3.2, 6), Vector3(7, 3.2, 6)]:
		_porch_lights.append(_light(self, lp, Color(0.9, 0.95, 1.0), 1.6, 14.0))


# Tower floor 5 (v1.17.0): 30x30 m monster lair. Lab-made monsters,
# cages, chains, lab equipment, broken containment, bones, green glow.
# 8 caged monsters sit dormant in cage props until player approaches.
# Roof door is locked until the roof ships.
func _build_tower_floor5() -> void:
	var h := arena_half
	var wall_mat := _mat(Color(0.10, 0.12, 0.10))
	var floor_mat := _mat(Color(0.10, 0.12, 0.10))
	_box(self, Vector3(h * 2, 0.2, h * 2), Vector3(0, 0.05, 0), floor_mat, false)
	_box(self, Vector3(h * 2, 4.0, 0.4), Vector3(0, 2.0, -h), wall_mat, true)
	_box(self, Vector3(h * 2, 4.0, 0.4), Vector3(0, 2.0, h), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(-h, 2.0, 0), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(h, 2.0, 0), wall_mat, true)
	# Entry door (south, sealed) and stairwell door (north, the way out).
	var door_mat := _mat(Color(0.09, 0.31, 0.23))
	_box(self, Vector3(2.4, 3.0, 0.25), Vector3(0, 1.5, h - 0.25), door_mat, false)
	var stair_mat := _mat(Color(0.55, 0.55, 0.58), 0.4, 0.7)
	_box(self, Vector3(2.4, 3.0, 0.25), Vector3(0, 1.5, -h + 0.25), stair_mat, false)
	var stair_sign := Label3D.new()
	stair_sign.text = "STAIRWELL"
	stair_sign.font_size = 96
	stair_sign.pixel_size = 0.008
	stair_sign.position = Vector3(0, 3.4, -h + 0.35)
	stair_sign.modulate = Color(1.0, 0.8, 0.3)
	add_child(stair_sign)
	var floor_sign := Label3D.new()
	floor_sign.text = "OPENCODE INC — FLOOR 5"
	floor_sign.font_size = 96
	floor_sign.pixel_size = 0.008
	floor_sign.position = Vector3(0, 3.4, h - 0.35)
	floor_sign.rotation.y = PI
	floor_sign.modulate = Color(0.6, 0.95, 0.85)
	add_child(floor_sign)
	# Roof door (east wall): locked until roof ships.
	_box(self, Vector3(0.25, 3.0, 2.4), Vector3(h - 0.25, 1.5, 0), stair_mat, false)
	var roof_sign := Label3D.new()
	roof_sign.text = "ROOF ACCESS"
	roof_sign.font_size = 96
	roof_sign.pixel_size = 0.008
	roof_sign.position = Vector3(h - 0.35, 3.4, 0)
	roof_sign.rotation.y = -PI / 2.0
	roof_sign.modulate = Color(0.6, 0.95, 0.85)
	add_child(roof_sign)

	# --- Green glow (code): emissive panels + green point lights. ---
	var glow_panel_mat := _mat(Color(0.1, 0.35, 0.12), 0.4, 0.0, Color(0.2, 1.0, 0.3), 2.5)
	for gx in [-10.0, 0.0, 10.0]:
		_box(self, Vector3(2.5, 0.8, 0.08), Vector3(gx, 2.8, -h + 0.25), glow_panel_mat, false)
		_box(self, Vector3(2.5, 0.8, 0.08), Vector3(gx, 2.8, h - 0.25), glow_panel_mat, false)
	for lp in [Vector3(-9, 3.2, -8), Vector3(9, 3.2, -8), Vector3(-9, 3.2, 8), Vector3(9, 3.2, 8), Vector3(0, 3.2, 0)]:
		_porch_lights.append(_light(self, lp, Color(0.35, 1.0, 0.40), 1.8, 16.0))
	_porch_lights.append(_light(self, Vector3(0, 2.2, -10), Color(0.25, 0.95, 0.35), 2.2, 10.0))

	# --- Chains (code primitives): hanging chains from ceiling/walls. ---
	var chain_mat := _mat(Color(0.35, 0.35, 0.38), 0.35, 0.8)
	for cx in [-11.0, -5.0, 5.0, 11.0]:
		for cz in [-6.0, 6.0]:
			# Vertical chain drop
			for i in range(6):
				var ly := 3.8 - float(i) * 0.45
				var link := _box(self, Vector3(0.08, 0.28, 0.03), Vector3(float(cx), ly, float(cz)), chain_mat, false)
				link.name = "ChainLink"
				link.rotation.z = 0.35 if i % 2 == 0 else -0.35
			# Ceiling anchor
			_box(self, Vector3(0.3, 0.06, 0.3), Vector3(cx, 3.95, cz), chain_mat, false)
	# Wall chains (draped)
	for cz in [-10.0, 0.0, 10.0]:
		for i in range(5):
			var lx := -h + 0.35
			var ly := 3.5 - float(i) * 0.4
			var lz := float(cz) + float(i) * 0.18
			var link := _box(self, Vector3(0.03, 0.25, 0.08), Vector3(lx, ly, lz), chain_mat, false)
			link.name = "ChainLink"
			link.rotation.x = 0.3

	# --- Cages with caged monsters (8) — hider anchors near cages. ---
	var cage_positions := [
		Vector3(-10.5, 0, -9.0), Vector3(-6.0, 0, -9.0), Vector3(6.0, 0, -9.0), Vector3(10.5, 0, -9.0),
		Vector3(-10.5, 0, 7.0), Vector3(-6.0, 0, 7.0), Vector3(6.0, 0, 7.0), Vector3(10.5, 0, 7.0),
	]
	for i in range(cage_positions.size()):
		var cp: Vector3 = cage_positions[i]
		var cage := _kilnz_instance("res://models/swap/monster_cage_skeleton.glb", self, cp)
		if cage != null:
			cage.name = "MonsterCage"
			cage.rotation.y = PI if cp.z > 0 else 0.0
		# Solid collision for cage footprint.
		_tower_solids.append({"x": cp.x, "z": cp.z, "w": 1.2, "d": 1.2})
		# Hider anchor just outside cage front so monster "breaks out" on approach.
		var az := cp.z + (1.4 if cp.z < 0 else -1.4)
		_tower_hider_anchors.append(Vector3(cp.x, 0, az))

	# --- Lab equipment / containment / broken containment. ---
	var cell1 := _kilnz_instance("res://models/swap/monster_containment_cell.glb", self, Vector3(-12.5, 0, 0.0))
	if cell1 != null:
		cell1.name = "ContainmentCell"
		cell1.rotation.y = PI / 2.0
	_tower_solids.append({"x": -12.5, "z": 0.0, "w": 2.5, "d": 2.75})
	var cell2 := _kilnz_instance("res://models/swap/monster_containment_cell.glb", self, Vector3(12.5, 0, 0.0))
	if cell2 != null:
		cell2.name = "ContainmentCellBroken"
		cell2.rotation.y = -PI / 2.0
		cell2.rotation.z = 0.12
	_tower_solids.append({"x": 12.5, "z": 0.0, "w": 2.5, "d": 2.75})
	# Broken containment debris (code)
	var debris_mat := _mat(Color(0.25, 0.28, 0.26))
	_box(self, Vector3(1.2, 0.2, 0.8), Vector3(11.0, 0.1, -1.2), debris_mat, true)
	_box(self, Vector3(0.8, 0.3, 1.0), Vector3(11.6, 0.15, 1.4), debris_mat, true)
	_tower_solids.append({"x": 11.0, "z": -1.2, "w": 1.2, "d": 0.8})
	_tower_solids.append({"x": 11.6, "z": 1.4, "w": 0.8, "d": 1.0})

	# Stasis tubes / specimen tanks / specimen racks.
	for sx in [-3.5, 3.5]:
		var tube := _kilnz_instance("res://models/swap/monster_stasis_tube.glb", self, Vector3(sx, 0, -3.0))
		if tube != null:
			tube.name = "StasisTube"
		_tower_solids.append({"x": sx, "z": -3.0, "w": 1.24, "d": 1.29})
	for tx in [-3.5, 3.5]:
		var tank := _kilnz_instance("res://models/swap/monster_specimen_tank.glb", self, Vector3(tx, 0, 2.5))
		if tank != null:
			tank.name = "SpecimenTank"
		_tower_solids.append({"x": tx, "z": 2.5, "w": 0.9, "d": 1.04})
	for rx in [-8.0, 8.0]:
		var rack := _kilnz_instance("res://models/swap/monster_specimen_rack.glb", self, Vector3(rx, 0, 0.0))
		if rack != null:
			rack.name = "SpecimenRack"
		_tower_solids.append({"x": rx, "z": 0.0, "w": 1.28, "d": 0.52})

	# --- Bones / bone warrior statue. ---
	for bp in [Vector3(-2.0, 0, -12.0), Vector3(2.5, 0, -11.5), Vector3(-9.0, 0, 11.0), Vector3(9.5, 0, 10.5), Vector3(0.0, 0, 11.5)]:
		var bones := _kilnz_instance("res://models/swap/monster_bones_set.glb", self, bp)
		if bones != null:
			bones.name = "MonsterBones"
	# Bone warrior as lair statue/decor (not a separate enemy kind).
	var warrior := _kilnz_instance("res://models/swap/monster_bone_warrior.glb", self, Vector3(0, 0, -5.5))
	if warrior != null:
		warrior.name = "BoneWarriorStatue"
		warrior.rotation.y = PI
	_tower_solids.append({"x": 0.0, "z": -5.5, "w": 1.2, "d": 1.0})

	# Central lab table (code) for lair feel.
	_box(self, Vector3(3.0, 0.9, 1.4), Vector3(0, 0.45, 0.0), _mat(Color(0.22, 0.24, 0.22)), true)
	_tower_solids.append({"x": 0.0, "z": 0.0, "w": 3.0, "d": 1.4})
	# Green spill on table
	_box(self, Vector3(0.8, 0.05, 0.5), Vector3(0.4, 0.93, 0.0), _mat(Color(0.2, 0.9, 0.3), 0.3, 0.0, Color(0.2, 1.0, 0.3), 1.5), false)


# Tower floor 4 (v1.15.0): a 30x30 m executive board floor. No boardroom
# table GLB reused (Floor 2 owns it) and no leather-chair/portrait models
# exist on disk — the boardroom is built from office furniture set pieces
# (desks joined into a long table, chairs around it, bookshelf wall unit,
# coatstands) plus in-code architecture (big windows, framed panels).
func _build_tower_floor4() -> void:
	var h := arena_half
	var wall_mat := _mat(Color(0.16, 0.13, 0.12))
	var floor_mat := _mat(Color(0.18, 0.13, 0.10))
	_box(self, Vector3(h * 2, 0.2, h * 2), Vector3(0, 0.05, 0), floor_mat, false)
	_box(self, Vector3(h * 2, 4.0, 0.4), Vector3(0, 2.0, -h), wall_mat, true)
	_box(self, Vector3(h * 2, 4.0, 0.4), Vector3(0, 2.0, h), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(-h, 2.0, 0), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(h, 2.0, 0), wall_mat, true)
	# Entry door (south, sealed) and stairwell door (north, the way out).
	var door_mat := _mat(Color(0.09, 0.31, 0.23))
	_box(self, Vector3(2.4, 3.0, 0.25), Vector3(0, 1.5, h - 0.25), door_mat, false)
	var stair_mat := _mat(Color(0.55, 0.55, 0.58), 0.4, 0.7)
	_box(self, Vector3(2.4, 3.0, 0.25), Vector3(0, 1.5, -h + 0.25), stair_mat, false)
	var stair_sign := Label3D.new()
	stair_sign.text = "STAIRWELL"
	stair_sign.font_size = 96
	stair_sign.pixel_size = 0.008
	stair_sign.position = Vector3(0, 3.4, -h + 0.35)
	stair_sign.modulate = Color(1.0, 0.8, 0.3)
	add_child(stair_sign)
	var floor_sign := Label3D.new()
	floor_sign.text = "OPENCODE INC — FLOOR 4"
	floor_sign.font_size = 96
	floor_sign.pixel_size = 0.008
	floor_sign.position = Vector3(0, 3.4, h - 0.35)
	floor_sign.rotation.y = PI
	floor_sign.modulate = Color(0.6, 0.95, 0.85)
	add_child(floor_sign)
	# Floor 5 stairwell door (east wall): locked until floor 5 ships.
	_box(self, Vector3(0.25, 3.0, 2.4), Vector3(h - 0.25, 1.5, 0), stair_mat, false)
	var f5_sign := Label3D.new()
	f5_sign.text = "FLOOR 5 — LOCKED"
	f5_sign.font_size = 96
	f5_sign.pixel_size = 0.008
	f5_sign.position = Vector3(h - 0.35, 3.4, 0)
	f5_sign.rotation.y = -PI / 2.0
	f5_sign.modulate = Color(1.0, 0.5, 0.3)
	add_child(f5_sign)

	# --- Big windows over the town (architecture, west wall). ---
	var frame_mat := _mat(Color(0.22, 0.16, 0.10))
	var glass_mat := _mat(Color(0.35, 0.55, 0.75), 0.1, 0.0, Color(0.25, 0.45, 0.70), 0.6)
	for wz in [-9.0, -3.0, 3.0, 9.0]:
		# Window opening frame
		_box(self, Vector3(0.12, 2.4, 3.2), Vector3(-h + 0.2, 2.0, wz), frame_mat, false)
		# Glass pane
		_box(self, Vector3(0.06, 2.0, 2.8), Vector3(-h + 0.15, 2.0, wz), glass_mat, false)
		# Mullions
		_box(self, Vector3(0.14, 0.08, 3.2), Vector3(-h + 0.2, 2.0, wz), frame_mat, false)
		_box(self, Vector3(0.14, 2.4, 0.08), Vector3(-h + 0.2, 2.0, wz), frame_mat, false)

	# --- Boardroom table (desks joined into one long formation). ---
	# Floor 2 uses boardroom_table.glb; Floor 4 must not. We form a long
	# table from office_desk.glb pieces.
	var table_zs := [-4.8, -3.2, -1.6, 0.0, 1.6, 3.2]
	for tz in table_zs:
		for tx in [-0.8, 0.8]:
			var desk := _kilnz_instance("res://models/swap/office_desk.glb", self, Vector3(tx, 0, tz))
			if desk != null:
				desk.name = "BoardTableDesk"
			_tower_solids.append({"x": tx, "z": tz, "w": 1.31, "d": 1.31})
	# Chairs around the long table — real leather executive chairs (Renend).
	for cz in table_zs:
		var left_chair := _kilnz_instance("res://models/swap/floor4_leather_chair.glb", self, Vector3(-2.8, 0, cz))
		if left_chair != null:
			left_chair.rotation.y = PI / 2.0
			left_chair.name = "BoardChair"
		_tower_solids.append({"x": -2.8, "z": cz, "w": 0.9, "d": 0.9})
		var right_chair := _kilnz_instance("res://models/swap/floor4_leather_chair.glb", self, Vector3(2.8, 0, cz))
		if right_chair != null:
			right_chair.rotation.y = -PI / 2.0
			right_chair.name = "BoardChair"
		_tower_solids.append({"x": 2.8, "z": cz, "w": 0.9, "d": 0.9})
	# Head/foot chairs — leather as well.
	for ez in [-6.2, 4.8]:
		var end_chair := _kilnz_instance("res://models/swap/floor4_leather_chair.glb", self, Vector3(0, 0, ez))
		if end_chair != null:
			end_chair.rotation.y = 0.0 if ez > 0 else PI
			end_chair.name = "BoardChair"
		_tower_solids.append({"x": 0.0, "z": ez, "w": 0.9, "d": 0.9})

	# --- Bookshelf wall unit (west side, back) + coatstands. ---
	var shelf := _kilnz_instance("res://models/swap/office_bookshelf.glb", self, Vector3(-10.5, 0, -12.5))
	if shelf != null:
		shelf.name = "BoardBookshelf"
	_tower_solids.append({"x": -10.5, "z": -12.5, "w": 1.46, "d": 4.88})
	var shelf2 := _kilnz_instance("res://models/swap/office_bookshelf.glb", self, Vector3(10.5, 0, -12.5))
	if shelf2 != null:
		shelf2.name = "BoardBookshelf"
	_tower_solids.append({"x": 10.5, "z": -12.5, "w": 1.46, "d": 4.88})
	for sx in [-12.5, 12.5]:
		var stand := _kilnz_instance("res://models/swap/office_coatstand.glb", self, Vector3(sx, 0, -6.0))
		if stand != null:
			stand.name = "BoardCoatStand"
		_tower_solids.append({"x": sx, "z": -6.0, "w": 0.44, "d": 0.44})

	# --- Side credenzas (desks) and aide stations. ---
	for dx in [-9.0, 9.0]:
		for dz in [6.0, 10.0]:
			var side_desk := _kilnz_instance("res://models/swap/office_desk.glb", self, Vector3(dx, 0, dz))
			if side_desk != null:
				side_desk.name = "BoardSideDesk"
			_tower_solids.append({"x": dx, "z": dz, "w": 1.31, "d": 1.31})
			var side_chair := _kilnz_instance("res://models/swap/office_chair.glb", self, Vector3(dx + (1.6 if dx < 0 else -1.6), 0, dz))
			if side_chair != null:
				side_chair.rotation.y = PI / 2.0 if dx < 0 else -PI / 2.0
				side_chair.name = "BoardSideChair"
			_tower_solids.append({"x": dx + (1.6 if dx < 0 else -1.6), "z": dz, "w": 0.9, "d": 0.9})

	# --- Victorian framed paintings (Collings) on the east wall. ---
	# Replaces the old code-built panels — the portrait model exists now.
	# Painting front faces +Z; rotate -90 deg so it faces into the room (-X).
	for pz in [-8.0, 0.0, 8.0]:
		var painting := _kilnz_instance("res://models/swap/floor4_victorian_painting.glb", self, Vector3(h - 0.28, 2.2, pz))
		if painting != null:
			painting.rotation.y = -PI / 2.0
			painting.name = "BoardPainting"

	# --- Pillars / warm lights. ---
	var pillar_mat := _mat(Color(0.22, 0.18, 0.14))
	for px in [-12.0, 12.0]:
		for pz in [-12.0, 12.0]:
			_box(self, Vector3(0.6, 4.0, 0.6), Vector3(px, 2.0, pz), pillar_mat, true)
			_tower_solids.append({"x": px, "z": pz, "w": 0.6, "d": 0.6})
	_box(self, Vector3(3.0, 1.0, 0.8), Vector3(0, 0.5, 12.0), _mat(Color(0.25, 0.20, 0.16)), true)
	_tower_solids.append({"x": 0.0, "z": 12.0, "w": 3.0, "d": 0.8})
	for lp in [Vector3(-6, 3.2, -6), Vector3(6, 3.2, -6), Vector3(-6, 3.2, 6), Vector3(6, 3.2, 6), Vector3(0, 3.2, 0)]:
		_porch_lights.append(_light(self, lp, Color(1.0, 0.90, 0.72), 1.7, 15.0))


# Tower floor 3 (v1.14.0): a 30x30 m security floor. CCTV monitor wall,
# desks with monitors, lockers, metal-detector body scanner checkpoint,
# turnstile, break room, and a security office for the guard captain.
# Hiders hide in the lockers and break room. Same entry/exit pattern as
# floors 1-2: south door in, north stairwell out once clear. East-wall
# stairwell to Floor 4 stays locked until Floor 4 ships.
func _build_tower_floor3() -> void:
	var h := arena_half
	var wall_mat := _mat(Color(0.13, 0.15, 0.19))
	var floor_mat := _mat(Color(0.11, 0.12, 0.15))
	_box(self, Vector3(h * 2, 0.2, h * 2), Vector3(0, 0.05, 0), floor_mat, false)
	_box(self, Vector3(h * 2, 4.0, 0.4), Vector3(0, 2.0, -h), wall_mat, true)
	_box(self, Vector3(h * 2, 4.0, 0.4), Vector3(0, 2.0, h), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(-h, 2.0, 0), wall_mat, true)
	_box(self, Vector3(0.4, 4.0, h * 2), Vector3(h, 2.0, 0), wall_mat, true)
	# Entry door (south, sealed) and stairwell door (north, the way out).
	var door_mat := _mat(Color(0.09, 0.31, 0.23))
	_box(self, Vector3(2.4, 3.0, 0.25), Vector3(0, 1.5, h - 0.25), door_mat, false)
	var stair_mat := _mat(Color(0.55, 0.55, 0.58), 0.4, 0.7)
	_box(self, Vector3(2.4, 3.0, 0.25), Vector3(0, 1.5, -h + 0.25), stair_mat, false)
	var stair_sign := Label3D.new()
	stair_sign.text = "STAIRWELL"
	stair_sign.font_size = 96
	stair_sign.pixel_size = 0.008
	stair_sign.position = Vector3(0, 3.4, -h + 0.35)
	stair_sign.modulate = Color(1.0, 0.8, 0.3)
	add_child(stair_sign)
	var floor_sign := Label3D.new()
	floor_sign.text = "OPENCODE INC — FLOOR 3"
	floor_sign.font_size = 96
	floor_sign.pixel_size = 0.008
	floor_sign.position = Vector3(0, 3.4, h - 0.35)
	floor_sign.rotation.y = PI
	floor_sign.modulate = Color(0.6, 0.95, 0.85)
	add_child(floor_sign)
	# Floor 4 stairwell door (east wall): locked until floor 4 ships.
	_box(self, Vector3(0.25, 3.0, 2.4), Vector3(h - 0.25, 1.5, 0), stair_mat, false)
	var f4_sign := Label3D.new()
	f4_sign.text = "FLOOR 4 — LOCKED"
	f4_sign.font_size = 96
	f4_sign.pixel_size = 0.008
	f4_sign.position = Vector3(h - 0.35, 3.4, 0)
	f4_sign.rotation.y = -PI / 2.0
	f4_sign.modulate = Color(1.0, 0.5, 0.3)
	add_child(f4_sign)

	# --- Security office (NW) — captain's room. ---
	var part_mat := _mat(Color(0.28, 0.30, 0.36))
	# Office walls: south partition and east partition with a doorway gap.
	_box(self, Vector3(7.0, 2.2, 0.15), Vector3(-10.5, 1.1, -5.5), part_mat, true)
	_tower_solids.append({"x": -10.5, "z": -5.5, "w": 7.0, "d": 0.15})
	_box(self, Vector3(0.15, 2.2, 5.5), Vector3(-7.0, 1.1, -8.75), part_mat, true)
	_tower_solids.append({"x": -7.0, "z": -8.75, "w": 0.15, "d": 5.5})
	# Plain office door (no keycard reader model exists — plain door only).
	_box(self, Vector3(1.4, 2.6, 0.12), Vector3(-7.8, 1.3, -5.5), _mat(Color(0.20, 0.22, 0.26)), false)
	var office_sign := Label3D.new()
	office_sign.text = "SECURITY OFFICE"
	office_sign.font_size = 80
	office_sign.pixel_size = 0.008
	office_sign.position = Vector3(-10.5, 2.8, -5.3)
	office_sign.modulate = Color(0.9, 0.85, 0.4)
	add_child(office_sign)
	# Office desk + monitor + chair for the captain.
	var odesk := _kilnz_instance("res://models/swap/office_desk.glb", self, Vector3(-10.5, 0, -10.5))
	if odesk != null:
		odesk.name = "SecurityOfficeDesk"
	_tower_solids.append({"x": -10.5, "z": -10.5, "w": 1.31, "d": 1.31})
	var ochair := _kilnz_instance("res://models/swap/office_chair.glb", self, Vector3(-10.5, 0, -9.0))
	if ochair != null:
		ochair.rotation.y = PI
	_tower_solids.append({"x": -10.5, "z": -9.0, "w": 0.9, "d": 0.9})
	var omon := _kilnz_instance("res://models/swap/security_monitor_bank.glb", self, Vector3(-10.5, 0.9, -11.0))
	if omon != null:
		omon.name = "SecurityOfficeMonitor"
	_tower_captain_anchor = Vector3(-10.5, 0, -8.0)

	# --- CCTV monitor wall (north wall, east of stairwell). ---
	for mx in [-8.5, -6.0, -3.5, 3.5, 6.0, 8.5]:
		var mb := _kilnz_instance("res://models/swap/security_monitor_bank.glb", self, Vector3(mx, 1.2, -h + 0.45))
		if mb != null:
			mb.name = "CCTVMonitorBank"
	# CCTV cameras mounted above monitor wall.
	for cx in [-7.0, 0.0, 7.0]:
		var cam := _kilnz_instance("res://models/swap/security_cctv_camera.glb", self, Vector3(cx, 3.2, -h + 0.7))
		if cam != null:
			cam.name = "CCTVCamera"
			cam.rotation.y = PI

	# --- Security desks with monitors (main floor). ---
	var desk_positions := [Vector3(-2.5, 0, -1.0), Vector3(2.5, 0, -1.0), Vector3(-2.5, 0, 4.0), Vector3(2.5, 0, 4.0)]
	for dp in desk_positions:
		var desk := _kilnz_instance("res://models/swap/office_desk.glb", self, dp)
		if desk != null:
			desk.name = "SecurityDesk"
		_tower_solids.append({"x": dp.x, "z": dp.z, "w": 1.31, "d": 1.31})
		var mon := _kilnz_instance("res://models/swap/security_monitor_bank.glb", self, dp + Vector3(0, 0.9, -0.35))
		if mon != null:
			mon.name = "DeskMonitor"
		var chair := _kilnz_instance("res://models/swap/office_chair.glb", self, dp + Vector3(0, 0, 1.3))
		if chair != null:
			chair.rotation.y = PI
		_tower_solids.append({"x": dp.x, "z": dp.z + 1.3, "w": 0.9, "d": 0.9})

	# --- Checkpoint: body scanner (metal detector arch) + turnstile. ---
	# No keycard-door model exists; the body-scanner arch is the checkpoint.
	var scanner := _kilnz_instance("res://models/swap/security_body_scanner.glb", self, Vector3(0, 0, 10.0))
	if scanner != null:
		scanner.name = "BodyScannerCheckpoint"
	# Do not register as a solid: it is a walk-through arch.
	var turnstile := _kilnz_instance("res://models/swap/security_turnstile.glb", self, Vector3(2.2, 0, 10.0))
	if turnstile != null:
		turnstile.name = "SecurityTurnstile"
	_tower_solids.append({"x": 2.2, "z": 10.0, "w": 1.0, "d": 1.15})
	# Plain door beside checkpoint (no keycard reader).
	_box(self, Vector3(1.4, 2.6, 0.15), Vector3(-2.2, 1.3, 10.0), _mat(Color(0.20, 0.22, 0.26)), false)

	# --- Lockers row (west wall) — hiders hide here. ---
	for i in range(6):
		var lz := 4.0 + i * 1.6
		var locker := _kilnz_instance("res://models/swap/security_locker.glb", self, Vector3(-13.6, 0, lz))
		if locker != null:
			locker.name = "SecurityLocker"
			locker.rotation.y = PI / 2.0
		_tower_solids.append({"x": -13.6, "z": lz, "w": 0.48, "d": 0.32})
		_tower_hider_anchors.append(Vector3(-12.2, 0, lz))

	# --- Break room (SE corner) — hiders hide here. ---
	var br_desk := _kilnz_instance("res://models/swap/office_desk.glb", self, Vector3(10.5, 0, 9.0))
	if br_desk != null:
		br_desk.name = "BreakRoomDesk"
	_tower_solids.append({"x": 10.5, "z": 9.0, "w": 1.31, "d": 1.31})
	for cp in [Vector3(9.0, 0, 9.0), Vector3(12.0, 0, 9.0), Vector3(10.5, 0, 7.6), Vector3(10.5, 0, 10.4)]:
		var br_chair := _kilnz_instance("res://models/swap/office_chair.glb", self, cp)
		if br_chair != null:
			br_chair.name = "BreakRoomChair"
			if cp.x < 10.0:
				br_chair.rotation.y = PI / 2.0
			elif cp.x > 11.0:
				br_chair.rotation.y = -PI / 2.0
			elif cp.z < 9.0:
				br_chair.rotation.y = 0.0
			else:
				br_chair.rotation.y = PI
		_tower_solids.append({"x": cp.x, "z": cp.z, "w": 0.9, "d": 0.9})
	var br_shelf := _kilnz_instance("res://models/swap/office_bookshelf.glb", self, Vector3(13.3, 0, 11.5))
	if br_shelf != null:
		br_shelf.rotation.y = -PI / 2.0
		br_shelf.name = "BreakRoomShelf"
	_tower_solids.append({"x": 13.3, "z": 11.5, "w": 1.46, "d": 4.88})
	var br_stand := _kilnz_instance("res://models/swap/office_coatstand.glb", self, Vector3(8.2, 0, 12.5))
	if br_stand != null:
		br_stand.name = "BreakRoomCoatStand"
	_tower_solids.append({"x": 8.2, "z": 12.5, "w": 0.44, "d": 0.44})
	# Break room hider anchors (around lockers room furniture).
	for ap in [Vector3(9.0, 0, 10.5), Vector3(12.0, 0, 10.5), Vector3(9.0, 0, 7.6), Vector3(12.0, 0, 7.6)]:
		_tower_hider_anchors.append(ap)

	# --- Security cameras and lights (decor). ---
	var sec_cam := _kilnz_instance("res://models/swap/security_camera.glb", self, Vector3(0, 3.1, 13.8))
	if sec_cam != null:
		sec_cam.name = "SecurityCameraEntry"
		sec_cam.rotation.y = PI
	var sec_cam2 := _kilnz_instance("res://models/swap/security_camera.glb", self, Vector3(-13.8, 3.1, 0))
	if sec_cam2 != null:
		sec_cam2.name = "SecurityCameraWest"
		sec_cam2.rotation.y = PI / 2.0
	for slx in [-8.0, 8.0]:
		for slz in [-8.0, 6.0]:
			var sl := _kilnz_instance("res://models/swap/security_light.glb", self, Vector3(slx, 3.2, slz))
			if sl != null:
				sl.name = "SecurityLight"

	# --- Pillars and reception desk. ---
	var pillar_mat := _mat(Color(0.20, 0.22, 0.26))
	for px in [-12.0, 12.0]:
		for pz in [-12.0, 12.0]:
			_box(self, Vector3(0.6, 4.0, 0.6), Vector3(px, 2.0, pz), pillar_mat, true)
			_tower_solids.append({"x": px, "z": pz, "w": 0.6, "d": 0.6})
	_box(self, Vector3(3.0, 1.0, 0.8), Vector3(0, 0.5, 12.5), _mat(Color(0.22, 0.24, 0.30)), true)
	_tower_solids.append({"x": 0.0, "z": 12.5, "w": 3.0, "d": 0.8})

	# Cool security lighting.
	for lp in [Vector3(-7, 3.2, -5), Vector3(7, 3.2, -5), Vector3(-7, 3.2, 7), Vector3(7, 3.2, 7), Vector3(0, 3.2, 0)]:
		_porch_lights.append(_light(self, lp, Color(0.85, 0.92, 1.0), 1.7, 15.0))


# Tower floor spawn (v1.11.0-v1.14.0): all zombies on the floor at once,
# in open floor space — never inside a desk, never on top of the player.
# The first `hiders` zombies are dormant: they stand still until the
# player gets within HIDER_RANGE. Floor 2 hiders crouch by furniture
# (desks, boardroom table, side offices). Floor 3 hiders hide in the
# lockers and break room. Floor 1 hiders stand anywhere open.
# Execs (floor 2) get exec tuning; security guards (floor 3) get security
# tuning and a single guard captain spawns separately in the security office.
func _spawn_tower_floor() -> void:
	var count := int(_tower_def.get("count", 45))
	var hiders := int(_tower_def.get("hiders", 15))
	var kind := String(_tower_def.get("kind", "employee"))
	var placed: Array = []
	for i in range(count):
		var pos: Vector3
		if i < hiders and (_tower_floor == 2 or _tower_floor == 4):
			pos = _tower_hider_point(placed)
		elif i < hiders and (_tower_floor == 3 or _tower_floor == 5):
			pos = _tower_hider_anchor_point(placed)
		else:
			pos = _tower_spawn_point(placed)
		var z := spawn_zombie_at(pos)
		if kind == "exec":
			z.max_hp = z.hp * TowerData.EXEC_HP_MUL
			z.hp = z.max_hp
			z.speed *= TowerData.EXEC_SPEED_MUL
			z.damage *= TowerData.EXEC_DMG_MUL
			z.score_value = TowerData.EXEC_SCORE
			z.token_min = 2
			z.token_max = 3
			z.make_exec()
		elif kind == "security":
			z.max_hp = z.hp * TowerData.SECURITY_HP_MUL
			z.hp = z.max_hp
			z.speed *= TowerData.SECURITY_SPEED_MUL
			z.damage *= TowerData.SECURITY_DMG_MUL
			z.score_value = TowerData.SECURITY_SCORE
			z.token_min = 2
			z.token_max = 3
			z.make_security(false)
		elif kind == "board":
			z.max_hp = z.hp * TowerData.BOARD_HP_MUL
			z.hp = z.max_hp
			z.speed *= TowerData.BOARD_SPEED_MUL
			z.damage *= TowerData.BOARD_DMG_MUL
			z.score_value = TowerData.BOARD_SCORE
			z.token_min = 3
			z.token_max = 4
			z.make_board()
		elif kind == "monster":
			z.max_hp = z.hp * TowerData.MONSTER_HP_MUL
			z.hp = z.max_hp
			z.speed *= TowerData.MONSTER_SPEED_MUL
			z.damage *= TowerData.MONSTER_DMG_MUL
			z.score_value = TowerData.MONSTER_SCORE
			z.token_min = 3
			z.token_max = 5
			z.make_monster()
		if i < hiders:
			z.dormant = true
			z.dormant_range = TowerData.HIDER_RANGE
			# Hiders face a random way, so they read as people standing
			# at their desks — not a crowd staring at the door.
			z.rotation.y = _rng.randf() * TAU
		placed.append(pos)
	# Floor 3: one guard captain in the security office (not part of the 25).
	if kind == "security" and _tower_floor == 3:
		var cap_pos := _tower_captain_anchor
		if tower_blocked(cap_pos) or (player != null and cap_pos.distance_to(player.global_position) < 4.0):
			cap_pos = _tower_spawn_point(placed)
		var captain := spawn_zombie_at(cap_pos)
		captain.max_hp = captain.hp * TowerData.CAPTAIN_HP_MUL
		captain.hp = captain.max_hp
		captain.speed *= TowerData.CAPTAIN_SPEED_MUL
		captain.damage *= TowerData.CAPTAIN_DMG_MUL
		captain.score_value = TowerData.CAPTAIN_SCORE
		captain.token_min = 3
		captain.token_max = 4
		captain.make_security(true)
		placed.append(cap_pos)


# Hider spot (floor 2): just outside a furniture footprint — behind a
# desk, beside the boardroom table, in a side office. Falls back to an
# open-floor point if no furniture spot is free after 40 tries.
func _tower_hider_point(placed: Array) -> Vector3:
	for attempt in range(40):
		if _tower_solids.is_empty():
			break
		var s: Dictionary = _tower_solids[_rng.randi_range(0, _tower_solids.size() - 1)]
		var dir := [_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)]
		var p := Vector3(
			float(s["x"]) + dir[0] * (float(s["w"]) / 2.0 + 1.0),
			0,
			float(s["z"]) + dir[1] * (float(s["d"]) / 2.0 + 1.0))
		if tower_blocked(p):
			continue
		if player != null and p.distance_to(player.global_position) < 4.0:
			continue
		var ok := true
		for q in placed:
			if p.distance_to(q as Vector3) < 1.2:
				ok = false
				break
		if not ok:
			continue
		return p
	return _tower_spawn_point(placed)


# Hider spot (floor 3): near locker/break-room anchors so hiders read as
# hiding in the lockers and the break room (per brief).
func _tower_hider_anchor_point(placed: Array) -> Vector3:
	for attempt in range(40):
		if _tower_hider_anchors.is_empty():
			break
		var a: Vector3 = _tower_hider_anchors[_rng.randi_range(0, _tower_hider_anchors.size() - 1)]
		var p := Vector3(
			a.x + _rng.randf_range(-0.9, 0.9),
			0,
			a.z + _rng.randf_range(-0.9, 0.9))
		if tower_blocked(p):
			continue
		if player != null and p.distance_to(player.global_position) < 4.0:
			continue
		var ok := true
		for q in placed:
			if p.distance_to(q as Vector3) < 1.2:
				ok = false
				break
		if not ok:
			continue
		return p
	return _tower_spawn_point(placed)


func _tower_spawn_point(placed: Array) -> Vector3:
	var lim := arena_half - 1.5
	for attempt in range(60):
		var p := Vector3(_rng.randf_range(-lim, lim), 0, _rng.randf_range(-lim, lim))
		if tower_blocked(p):
			continue
		if player != null and p.distance_to(player.global_position) < 4.0:
			continue
		var ok := true
		for q in placed:
			if p.distance_to(q as Vector3) < 1.2:
				ok = false
				break
		if not ok:
			continue
		return p
	# All 60 tries crowded out: fall back to open floor near the north
	# end (verified clear of furniture in _build_tower_floor).
	return Vector3(0, 0, -8.0)


func _build_street() -> void:
	var h := arena_half
	# Buildings on both sides with lit windows.
	var bmat := _mat(Color(0.22, 0.20, 0.24))
	var win_mat := _mat(Color(1.0, 0.8, 0.4), 0.4, 0.0, Color(1.0, 0.7, 0.3), 1.4)
	for sx in [-1, 1]:
		for i in range(4):
			var z := -h + 7 + i * 13.0
			_box(self, Vector3(6, 7 + (i % 2) * 2, 10), Vector3(sx * (h + 3), 3.5, z), bmat, true)
			for wy in [2.5, 4.5]:
				_box(self, Vector3(0.15, 1.2, 1.4), Vector3(sx * (h + 0.1), wy, z - 2.5), win_mat, false)
				_box(self, Vector3(0.15, 1.2, 1.4), Vector3(sx * (h + 0.1), wy, z + 2.5), win_mat, false)
	# Street center line.
	_box(self, Vector3(0.3, 0.02, h * 2), Vector3(0, 0.02, 0), _mat(Color(0.8, 0.7, 0.2)), false)
	_build_car(Vector3(-4, 0, -8), 0.1, false, "blue")
	_build_car(Vector3(5, 0, 10), 3.2, false, "purple")
	for z in [-14, 0, 14]:
		_build_streetlamp(Vector3(-h + 2, 0, z))
		_build_streetlamp(Vector3(h - 2, 0, z + 4))


func _build_road() -> void:
	var h := arena_half
	_build_car(Vector3(2, 0.4, -3), 0.7, true, "red")
	_build_car(Vector3(-8, 0, 8), 2.2, true, "blue")
	_build_car(Vector3(10, 0, 12), 1.4, true, "purple")
	# Telephone poles down one side.
	for i in range(4):
		var z := -h + 6 + i * 12.0
		_cyl(self, 0.14, 0.18, 7.0, Vector3(-h + 2, 3.5, z), _mat(Color(0.25, 0.18, 0.12)), false)
		_box(self, Vector3(0.2, 0.2, 2.4), Vector3(-h + 2, 6.4, z), _mat(Color(0.25, 0.18, 0.12)), false)
	# Debris.
	for p in [Vector3(-4, 0.3, 6), Vector3(7, 0.25, -9), Vector3(-12, 0.3, -2), Vector3(4, 0.2, 14)]:
		_box(self, Vector3(1.2, 0.6, 0.8), p, _mat(Color(0.20, 0.18, 0.16)), true)
	_build_tire_pile(Vector3(-6, 0, -12))
	_porch_lights.append(_light(self, Vector3(2, 3.0, -3), Color(1.0, 0.4, 0.25), 1.2, 10.0))


# Free-roam town (v1.7.0): the bigger new La Jara. Main Street runs
# north-south with two cross streets; the tower stands at the north end,
# the shack sits in The Yards (southwest), and the track lot waits empty
# in the southeast. Whole map open from the start.
func _build_town() -> void:
	# Real La Jara (v2.0.0): streets + buildings from OpenStreetMap via
	# town_real.gd (generated by town-map/gen_town.py). Centre is 410 Main
	# St, the free-roam spawn; 0.5 scale, ~300 m across — 10x the v1.7.0
	# town's area, as Jesse asked. Main Street runs east-west here, as it
	# does in real La Jara: the tower stands past its west end, the track
	# lot sits southeast, the shack is at 407 Walnut.
	for s in TownReal.STREETS:
		var st: Dictionary = s
		var pts: Array = st["points"]
		var w: float = float(st["width"])
		for i in range(pts.size() - 1):
			_road_seg(pts[i], pts[i + 1], w)
	var win_mat := _mat(Color(1.0, 0.8, 0.4), 0.4, 0.0, Color(1.0, 0.7, 0.3), 1.4)
	for bi in range(TownReal.BUILDINGS.size()):
		_build_real_building(TownReal.BUILDINGS[bi], win_mat, bi)
	# The tower stands past the west end of Main Street.
	var tower_inst := _kilnz_instance("res://models/tower.glb", self, TOWN_TOWER_POS)
	if tower_inst != null:
		tower_inst.name = "Tower"
	# Invisible collision so the player cannot walk through the tower.
	# (Entering it comes with the floor-by-floor quest.)
	var tower_col := _box(self, Vector3(8, 19, 9.5), TOWN_TOWER_POS + Vector3(0, 9.5, 0), _mat(Color(0.22, 0.20, 0.24)), true)
	tower_col.mesh = null
	var tower_sign := Label3D.new()
	tower_sign.text = "OPENCODE INC"
	tower_sign.position = TOWN_TOWER_POS + Vector3(0, 12.0, 5.2)
	tower_sign.pixel_size = 0.08
	tower_sign.modulate = Color(0.66, 0.96, 0.85)
	add_child(tower_sign)
	# The shack at 407 Walnut.
	var shack_node := _build_shack(TOWN_SHACK_POS)
	shack_node.name = "TownShack"
	# The track lot: big empty dirt, southeast, reserved for the race track.
	var lot := _box(self, Vector3(24, 0.12, 18), TOWN_TRACK_POS + Vector3(0, 0.03, 0), _mat(Color(0.32, 0.26, 0.18)), false)
	lot.name = "TrackLot"
	for cx in [-12.0, 12.0]:
		for cz in [-9.0, 9.0]:
			_box(self, Vector3(0.3, 1.2, 0.3), TOWN_TRACK_POS + Vector3(cx, 0.6, cz), _mat(Color(0.8, 0.7, 0.2)), false)
	var lot_sign := Label3D.new()
	lot_sign.text = "TRACK LOT"
	lot_sign.position = TOWN_TRACK_POS + Vector3(0, 2.2, -9.0)
	lot_sign.rotation.y = PI
	lot_sign.pixel_size = 0.06
	lot_sign.modulate = Color(1.0, 0.78, 0.15)
	add_child(lot_sign)
	# Streetlamps along Main Street from the generated positions; the
	# first two flicker (ambient town). v1.12.0: the vinish lamp GLB
	# carries the pole + arm (arm across Main Street, rot 90 deg).
	for i in range(TownReal.LAMP_POSITIONS.size()):
		var lp: Vector3 = TownReal.LAMP_POSITIONS[i]
		if i < 2:
			_build_flicker_lamp(lp)
		else:
			_build_streetlamp(lp, PI / 2.0)
	# Parked cars on Main.
	for pc in TownReal.PARKED_CARS:
		var pcd: Dictionary = pc
		_build_car(pcd["pos"], float(pcd["rot"]), false, String(pcd["variant"]))
	# Ambient population: sidewalk NPCs + road traffic (v1.9.0).
	_build_ambient()
	# Sidewalk concrete + the v1.12.0 model swap (standalone, cops, clouds).
	_build_sidewalks()
	_build_swap()
	_build_grass()


# One road segment as a flat rotated strip between two map points,
# surfaced with the 1K asphalt texture (v1.12.0).
func _road_seg(p0: Vector3, p1: Vector3, width: float) -> void:
	var dir: Vector3 = p1 - p0
	dir.y = 0.0
	var length := dir.length()
	if length < 0.5:
		return
	var mid := (p0 + p1) * 0.5
	var mi := _box(self, Vector3(width, 0.1, length), Vector3(mid.x, 0.02, mid.z), _asphalt_mat(width, length), false)
	mi.rotation.y = atan2(dir.x, dir.z)


# One real building: a primitive box on its OSM footprint + lit windows
# on one long side + a floating sign if it has a real name. v1.12.0: when
# a swap exists for this lot, the GLB carries the visible building — the
# prim box stays (mesh hidden) as collision + the sign stays. No building
# becomes enterable here: the two-gate rule still applies.
func _build_real_building(b: Dictionary, win_mat: Material, idx: int) -> void:
	var x := float(b["x"])
	var z := float(b["z"])
	var w := float(b["w"])
	var d := float(b["d"])
	var h := float(b["h"])
	var shade := 0.20 + 0.06 * absf(sin(x * 12.9898 + z * 78.233))
	var bmat := _mat(Color(shade, shade * 0.92, shade * 1.05))
	var swap: Dictionary = {}
	for s in TownSwap.BUILDING_SWAPS:
		if int(s["idx"]) == idx:
			swap = s
			break
	var prim := _box(self, Vector3(w, h, d), Vector3(x, h / 2.0, z), bmat, true)
	prim.name = "Building_%d" % idx
	if not swap.is_empty():
		prim.mesh = null
		var model_name := String(swap["model"])
		var model_path := "res://models/swap/%s.glb" % model_name
		# v1.29.0: replace old police placeholders with staged CC0/CC-BY exterior.
		var is_police := model_name.begins_with("police_station")
		if is_police:
			if model_name == "police_station_vinish":
				model_path = "res://models/buildings/police_station_exterior.glb"
			else:
				# Keep only one police station model on the map; hide duplicate placeholders.
				model_path = ""
		if model_path != "":
			var glb := _kilnz_instance(model_path, self, Vector3(x, 0, z))
			if glb != null:
				glb.rotation.y = float(swap["rot"])
				glb.name = "Swap_" + model_name
				# Ground and fit to lot to prevent floating/oversized swapped buildings (1.29 playtest).
				_fit_building_model(glb, w, d, h, is_police)
				if is_police:
					_police_building_pos = Vector3(x, 0, z)
					_police_building_size = Vector3(w, h, d)
	elif w >= 4.0 and h >= 4.0:
		var floors := mini(int(h / 3.0), 2)
		var n := clampi(int(w / 4.0), 1, 4)
		for wy in range(floors):
			var y := 2.2 + wy * 3.0
			if y > h - 0.8:
				break
			for k in range(n):
				var wx := x - w / 2.0 + (k + 0.5) * (w / n)
				_box(self, Vector3(0.9, 1.1, 0.15), Vector3(wx, y, z + d / 2.0 + 0.05), win_mat, false)
	var nm := String(b["name"])
	if nm != "":
		var sign := Label3D.new()
		sign.text = nm.to_upper()
		sign.position = Vector3(x, h + 1.4, z)
		sign.pixel_size = 0.09
		sign.modulate = Color(1.0, 0.85, 0.4)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(sign)


# v1.12.0: sidewalk concrete strips along the NPC routes — the routes
# ARE the sidewalk centrelines (generator offsets them ±6.5 m from the
# street centrelines), so the strip follows the real sidewalks.
func _build_sidewalks() -> void:
	# A1 (v1.26.0): render sidewalks aligned to real road segments.
	# Generator emits SIDEWALK_SEGS; NPC_ROUTES remain the walking routes.
	for r in TownReal.SIDEWALK_SEGS:
		var route: Array = r
		var a: Vector3 = route[0]
		var b: Vector3 = route[1]
		var dir: Vector3 = b - a
		dir.y = 0.0
		var length := dir.length()
		if length < 0.5:
			continue
		var mid := (a + b) * 0.5
		var mi := _box(self, Vector3(2.0, 0.06, length), Vector3(mid.x, 0.03, mid.z), _concrete_mat(2.0, length), false)
		mi.rotation.y = atan2(dir.x, dir.z)
		mi.name = "Sidewalk"


# v1.12.0: swap standalone models into the real map (TownSwap, validated
# by tools/plan_swap.py), spawn the 3 patrol cops, and raise the clouds.
# No new building becomes enterable here (two-gate rule).
func _build_swap() -> void:
	for s in TownSwap.STANDALONE:
		var sd: Dictionary = s
		var pos: Vector3 = sd["pos"]
		var kind := String(sd["kind"])
		var model := String(sd["model"])
		# P1: rail is rebuilt from TownReal.RAILWAYS for continuous alignment.
		if kind == "rail":
			continue
		if kind == "face":
			# Wall-mounted sign (Subway logo): hang it 2.5 m up.
			pos = Vector3(pos.x, 2.5, pos.z)
		var inst := _kilnz_instance("res://models/swap/%s.glb" % model, self, pos)
		if inst == null:
			continue
		inst.rotation.y = float(sd["rot"])
		inst.name = "Swap_" + model
		# 1.29.0: ground standalone swaps (keep intended placement; avoid floating props).
		var aabb := _model_aabb(inst, Transform3D.IDENTITY)
		if aabb.size != Vector3.ZERO:
			# Ground only; preserve XZ anchor.
			inst.position.y -= aabb.position.y
			# Cap absurdly huge standalones (playtest: giant pieces blocking areas).
			var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
			var declared_max := maxf(float(sd.get("w", max_dim)), maxf(float(sd.get("d", max_dim)), float(sd.get("h", max_dim))))
			if max_dim > 0.001 and declared_max > 0.001 and max_dim > declared_max * 3.0:
				var sc := (declared_max * 1.5) / max_dim
				inst.scale = Vector3(sc, sc, sc)
				var a2 := _model_aabb(inst, Transform3D.IDENTITY)
				inst.position.y -= a2.position.y
		if sd.has("hide"):
			# This GLB owns that lot (e.g. Vidonis on the Alta lot):
			# hide the lot's prim box so it doesn't poke through the
			# model. Collision stays (same as a building swap).
			var prim := find_child("Building_%d" % int(sd["hide"]), true, false) as MeshInstance3D
			if prim != null:
				prim.mesh = null
		if kind == "ground" or kind == "parked":
			# Invisible collision, sized to the rotated footprint. Flat
			# pieces (court, h <= 0.5 m) get none — you walk onto them.
			var h := float(sd["h"])
			if h > 0.5:
				var col := _box(self, Vector3(float(sd["w"]), 3.0, float(sd["d"])), pos + Vector3(0, 1.5, 0), _mat(Color(0.1, 0.1, 0.12)), true)
				col.mesh = null
	_build_railways()
	# Cops patrol near their stations. They live in _cops, NOT _npcs, so
	# the 10-NPC ambient count is untouched. Friendly (hunt zombies)
	# while Noise < 50; hostile (hunt the player) at Noise >= 50.
	for c in TownSwap.COP_ROUTES:
		var cd: Dictionary = c
		var cop := TownNPC.new()
		cop.game = self
		cop.cop = true
		cop.cop_model = String(cd["model"])
		cop.route = [cd["a"], cd["b"]]
		cop.route_i = 1
		cop.speed = 1.3
		cop.position = cd["a"]
		add_child(cop)
		_cops.append(cop)
	_build_clouds()


func _build_grass() -> void:
	# P8: instanced grass tufts on town ground (not roads/sidewalks/buildings).
	var count := 2200
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var blade := QuadMesh.new()
	blade.size = Vector2(0.18, 0.35)
	mm.mesh = blade
	mm.instance_count = count
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.55, 0.18)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	blade.material = mat
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261211
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 8:
		tries += 1
		var x := rng.randf_range(-arena_half - 20, arena_half + 20)
		var z := rng.randf_range(-arena_half - 20, arena_half + 20)
		var p := Vector3(x, 0.0, z)
		if roam_blocked(p):
			continue
		# skip roads (approx: near any road segment)
		var on_road := false
		for s in TownReal.STREETS:
			var st: Dictionary = s
			var pts: Array = st["points"]
			var w: float = float(st.get("width", 10.0)) * 0.55
			for i in range(pts.size() - 1):
				if _seg_dist(p, pts[i], pts[i+1]) < w:
					on_road = true
					break
			if on_road:
				break
		if on_road:
			continue
		var t := Transform3D()
		t = t.rotated(Vector3.UP, rng.randf_range(0.0, TAU))
		var sc := rng.randf_range(0.7, 1.4)
		t = t.scaled(Vector3(sc, rng.randf_range(0.8, 1.6), sc))
		t.origin = Vector3(x, 0.18 * t.basis.get_scale().y, z)
		mm.set_instance_transform(placed, t)
		placed += 1
	mm.instance_count = placed
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.name = "TownGrass"
	add_child(inst)


func _build_railways() -> void:
	# P1: place rail segments continuously along real OSM railway polylines.
	var seg_len := 4.0
	for rw in TownReal.RAILWAYS:
		var pts: Array = (rw as Dictionary).get("points", [])
		for i in range(pts.size() - 1):
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var dir := b - a
			dir.y = 0.0
			var length := dir.length()
			if length < 0.5:
				continue
			var steps := maxi(1, int(round(length / seg_len)))
			for k in range(steps):
				var t0 := float(k) / float(steps)
				var t1 := float(k + 1) / float(steps)
				var p0 := a.lerp(b, t0)
				var p1 := a.lerp(b, t1)
				var mid := (p0 + p1) * 0.5
				var d := p1 - p0
				d.y = 0.0
				if d.length() < 0.1:
					continue
				var inst := _kilnz_instance("res://models/swap/rail_pbr_straight.glb", self, Vector3(mid.x, 0.0, mid.z))
				if inst == null:
					continue
				inst.rotation.y = atan2(d.x, d.z)
				inst.name = "Swap_rail_pbr_straight"


# v1.12.0: cloud puffs over the town, drifting east in _process. Town only.
func _build_clouds() -> void:
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.62, 0.90, 0.58, 0.38)  # 1.29: green-hued clouds (Jesse art direction)
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.roughness = 1.0
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var crng := RandomNumberGenerator.new()
	crng.seed = 20261208
	for i in range(6):
		var puff := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		puff.mesh = sm
		puff.material_override = cm
		var sc := crng.randf_range(6.0, 12.0)
		puff.scale = Vector3(sc, sc * 0.18, sc * 0.55)
		puff.position = Vector3(crng.randf_range(-140.0, 140.0), crng.randf_range(55.0, 75.0), crng.randf_range(-140.0, 140.0))
		puff.name = "Cloud"
		add_child(puff)
		_clouds.append({"node": puff, "speed": crng.randf_range(0.8, 2.0)})


# Ambient town (v1.9.0, routes real in v2.0.0): healthy NPCs on the
# sidewalks, traffic on the roads. Routes come from TownReal so the
# real-map data owns them.
func _build_ambient() -> void:
	# 10 walkers, dealt round-robin across the 4 routes and spread
	# along each one so they don't bunch up at the same end.
	for i in range(10):
		var route: Array = TownReal.NPC_ROUTES[i % TownReal.NPC_ROUTES.size()]
		var npc := TownNPC.new()
		npc.game = self
		npc.route = route
		npc.route_i = 1 if (i / 4) % 2 == 0 else 0
		npc.speed = _rng.randf_range(1.0, 1.5)
		var a: Vector3 = route[0]
		var b: Vector3 = route[1]
		npc.position = a.lerp(b, float(i / 4) * 0.45)
		add_child(npc)
		_npcs.append(npc)
	for s in TownReal.TRAFFIC_SPAWNS:
		var spec: Dictionary = s
		var loop_def: Dictionary = TownReal.TRAFFIC_LOOPS[int(spec["loop"])]
		var v := TrafficVehicle.new()
		v.game = self
		v.kind = String(spec["kind"])
		v.variant = String(spec["variant"])
		v.waypoints = loop_def["points"]
		v.loop = bool(loop_def["loop"])
		v.wp_i = 1 if int(spec["at"]) == 0 else 0
		var start: Vector3 = (loop_def["points"] as Array)[int(spec["at"])]
		v.position = start
		add_child(v)
		_traffic.append(v)


# Collision avoidance (v1.9.0, real footprints in v2.0.0): is this ground
# point inside a town building footprint? Real footprints are tilted
# ~12 deg, so their AABBs overstate them — the 1.5 m inset is the
# honest footprint, matching the generator's clearance model. Tower and
# shack are axis-aligned game objects, so they keep the 0.5 m margin.
func roam_blocked(p: Vector3) -> bool:
	for b in TownReal.BUILDINGS:
		var bd: Dictionary = b
		if absf(p.x - float(bd["x"])) <= float(bd["w"]) / 2.0 - 1.5 and absf(p.z - float(bd["z"])) <= float(bd["d"]) / 2.0 - 1.5:
			return true
	if absf(p.x - TOWN_TOWER_POS.x) <= 4.5 and absf(p.z - TOWN_TOWER_POS.z) <= 5.25:
		return true
	if absf(p.x - TOWN_SHACK_POS.x) <= 4.5 and absf(p.z - TOWN_SHACK_POS.z) <= 3.5:
		return true
	return false


# Distance from a ground point to a road segment (x/z plane).
func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var vx := b.x - a.x
	var vz := b.z - a.z
	var l2 := vx * vx + vz * vz
	if l2 < 0.001:
		return Vector2(p.x - a.x, p.z - a.z).length()
	var t := clampf(((p.x - a.x) * vx + (p.z - a.z) * vz) / l2, 0.0, 1.0)
	return Vector2(p.x - (a.x + t * vx), p.z - (a.z + t * vz)).length()


# The street the player is standing on (v2.0.0), for the label under
# the minimap. East/West Main read as plain Main Street.
func _nearest_town_car_pos(max_dist: float) -> Vector3:
	if player == null:
		return Vector3.INF
	var best := Vector3.INF
	var best_d := max_dist
	# parked cars
	for pc in TownReal.PARKED_CARS:
		var p: Vector3 = (pc as Dictionary)["pos"]
		var d := player.global_position.distance_to(p)
		if d < best_d:
			best_d = d
			best = p
	# traffic cars
	for v in _traffic:
		if not is_instance_valid(v):
			continue
		var d2 := player.global_position.distance_to((v as Node3D).global_position)
		if d2 < best_d:
			best_d = d2
			best = (v as Node3D).global_position
	return best


func _nearest_traffic_vehicle(max_dist: float) -> TrafficVehicle:
	if player == null:
		return null
	var best: TrafficVehicle = null
	var best_d := max_dist
	for v in _traffic:
		if not is_instance_valid(v):
			continue
		var tv := v as TrafficVehicle
		if tv == null:
			continue
		var d := tv.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = tv
	return best


func current_street() -> String:
	var best := ""
	var best_d := 12.0
	var pp := player.global_position
	for s in TownReal.STREETS:
		var st: Dictionary = s
		var pts: Array = st["points"]
		for i in range(pts.size() - 1):
			var d := _seg_dist(pp, pts[i], pts[i + 1])
			if d < best_d:
				best_d = d
				best = String(st["name"])
	if best == "East Main Street" or best == "West Main Street":
		return "Main Street"
	return best


# Step toward a point without entering a building: full step if clear,
# else slide along one axis, else stay put. Used by roam zombies and
# fleeing NPCs — nobody in the town walks through walls anymore.
func roam_slide_step(from: Vector3, step: Vector3) -> Vector3:
	var target := from + step
	if not roam_blocked(target):
		return target
	var sx := from + Vector3(step.x, 0, 0)
	if not roam_blocked(sx):
		return sx
	var sz := from + Vector3(0, 0, step.z)
	if not roam_blocked(sz):
		return sz
	return from


# Tower interior collision (v1.11.0): walls plus every furniture footprint
# in _tower_solids, with a 0.4 m margin so zombies don't clip desk edges.
func tower_blocked(p: Vector3) -> bool:
	if absf(p.x) >= arena_half - 0.5 or absf(p.z) >= arena_half - 0.5:
		return true
	for s in _tower_solids:
		var sd: Dictionary = s
		if absf(p.x - float(sd["x"])) <= float(sd["w"]) / 2.0 + 0.4 and absf(p.z - float(sd["z"])) <= float(sd["d"]) / 2.0 + 0.4:
			return true
	return false


func tower_slide_step(from: Vector3, step: Vector3) -> Vector3:
	var target := from + step
	if not tower_blocked(target):
		return target
	var sx := from + Vector3(step.x, 0, 0)
	if not tower_blocked(sx):
		return sx
	var sz := from + Vector3(0, 0, step.z)
	if not tower_blocked(sz):
		return sz
	return from


# One slide entry point for zombies: roam town, tower interior, or plain
# step everywhere else (wave levels have no footprints).
func slide_step(from: Vector3, step: Vector3) -> Vector3:
	if state == "roam":
		return roam_slide_step(from, step)
	if state == "tower":
		return tower_slide_step(from, step)
	return from + step


func _build_flicker_lamp(pos: Vector3) -> void:
	# v1.12.0: vinish lamp GLB (7.98 m, arm across Main St) carries the
	# pole + arm; the OmniLight stays in code (flicker list unchanged).
	var lamp := _kilnz_instance("res://models/swap/lamp_vinish.glb", self, pos)
	if lamp != null:
		lamp.rotation.y = PI / 2.0
		lamp.name = "FlickerLamp"
	var light := _light(self, pos + Vector3(0, 7.4, 0), Color(0.85, 0.9, 1.0), 1.1, 12.0)
	_porch_lights.append(light)
	_flicker_lights.append(light)


# Roam zombies appear in a ring around the player (18-25 m), never inside
# a wall: up to 8 angles are tried, then a due-north fallback.
func _roam_spawn_point() -> Vector3:
	for attempt in range(8):
		var ang := _rng.randf() * TAU
		var r := _rng.randf_range(18.0, 25.0)
		var p := player.global_position + Vector3(cos(ang) * r, 0, sin(ang) * r)
		if absf(p.x) <= arena_half - 2.0 and absf(p.z) <= arena_half - 2.0:
			return Vector3(p.x, 0, p.z)
	var fb := player.global_position + Vector3(0, 0, -18.0)
	fb.x = clampf(fb.x, -arena_half + 2.0, arena_half - 2.0)
	fb.z = clampf(fb.z, -arena_half + 2.0, arena_half - 2.0)
	return Vector3(fb.x, 0, fb.z)


func _build_car(pos: Vector3, rot_y: float, wrecked: bool, variant := "") -> void:
	var car := Node3D.new()
	car.position = pos
	car.rotation.y = rot_y
	if wrecked:
		car.rotation.z = 0.28
	add_child(car)
	if variant == "":
		variant = "red" if wrecked else "blue"
	# Body and cabin stay as invisible collision; the sedan GLB carries the
	# visible body, cabin and wheels. Headlights stay in code.
	# The sedan is a real sedan model (~3.3x life size in its file), so it
	# is scaled 0.3 to a ~4.8 m car; its front (+Z) sits at 2.38 m.
	var paint: Color = Color(0.15, 0.30, 0.45)
	match variant:
		"red":
			paint = Color(0.45, 0.10, 0.10)
		"purple":
			paint = Color(0.35, 0.15, 0.50)
	var cbody := _box(car, Vector3(1.9, 0.65, 4.4), Vector3(0, 0.55, 0), _mat(paint, 0.5, 0.4), true)
	cbody.mesh = null
	var ccabin := _box(car, Vector3(1.7, 0.6, 2.2), Vector3(0, 1.15, -0.3), _mat(Color(0.08, 0.10, 0.14), 0.3, 0.5), true)
	ccabin.mesh = null
	var sedan := _kilnz_instance("res://models/sedan-%s.glb" % variant, car, Vector3.ZERO)
	if sedan != null:
		(sedan as Node3D).scale = Vector3(0.3, 0.3, 0.3)
	car.set_meta("sedan_variant", variant)
	if not wrecked:
		var hl := _mat(Color(1.0, 0.9, 0.6), 0.3, 0.0, Color(1.0, 0.85, 0.5), 1.2)
		_box(car, Vector3(0.3, 0.18, 0.1), Vector3(-0.6, 0.6, 2.36), hl, false)
		_box(car, Vector3(0.3, 0.18, 0.1), Vector3(0.6, 0.6, 2.36), hl, false)


# Kilnz GLBs carry the engine's default scene camera + sun as extra nodes.
# They are inert in-game but do not belong in a prop, so strip them here.
# TODO (Kilnz): the exporter should not emit the default Camera/Sun at all.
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


func _normalize_instance(inst: Node3D, target_max: float) -> void:
	var aabb := _model_aabb(inst, Transform3D.IDENTITY)
	var max_dim: float = maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	if max_dim <= 0.001:
		return
	var sc := target_max / max_dim
	inst.scale = Vector3(sc, sc, sc)
	var a2 := _model_aabb(inst, Transform3D.IDENTITY)
	var center := a2.position + a2.size * 0.5
	inst.position.x -= center.x
	inst.position.z -= center.z
	inst.position.y -= a2.position.y


func _fit_building_model(inst: Node3D, lot_w: float, lot_d: float, lot_h: float, is_police: bool, center_xz: bool = true) -> void:
	# Ground and fit swapped building models to their lot to prevent floating/oversized
	# geometry (1.29 playtest items 5/6/7/8). Keeps collision prim as authority.
	var aabb := _model_aabb(inst, Transform3D.IDENTITY)
	if aabb.size == Vector3.ZERO:
		return
	# Some authored models have huge plot extents (e.g. police exterior 44x40 incl lawn/cars).
	# Fit footprint to lot with a small margin; cap height to lot height with a sane max.
	var margin := 0.9
	var target_w: float = maxf(2.0, lot_w * margin)
	var target_d: float = maxf(2.0, lot_d * margin)
	var target_h: float = clampf(lot_h, 3.0, 10.0)
	if is_police:
		# Prefer building mass over lawn: allow slight over-lot width but keep controlled.
		target_w = maxf(6.0, lot_w * 0.95)
		target_d = maxf(6.0, lot_d * 0.95)
		target_h = 6.5
	var sx: float = target_w / maxf(0.01, aabb.size.x)
	var sz: float = target_d / maxf(0.01, aabb.size.z)
	var sy: float = target_h / maxf(0.01, aabb.size.y)
	# Uniform scale based on dominant footprint fit, then clamp height.
	var s: float = minf(sx, sz)
	s = minf(s, sy * 1.2)
	# Avoid absurd upscaling/downscaling from broken bounds.
	s = clampf(s, 0.02, 4.0)
	inst.scale = Vector3(s, s, s)
	var a2 := _model_aabb(inst, Transform3D.IDENTITY)
	var center := a2.position + a2.size * 0.5
	if center_xz:
		inst.position.x -= center.x
		inst.position.z -= center.z
	inst.position.y -= a2.position.y


func _merge_static_meshes(root: Node3D) -> int:
	# Merge MeshInstance3D geometry into one MeshInstance3D per material to reduce draw calls.
	# Used for 1.29 police interior (877 meshes). Keeps transforms/materials.
	var buckets: Dictionary = {} # Material -> SurfaceTool
	var count := 0
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is MeshInstance3D):
			continue
		var mi := n as MeshInstance3D
		var mesh := mi.mesh
		if mesh == null:
			continue
		count += 1
		var xf: Transform3D = root.global_transform.affine_inverse() * mi.global_transform
		for si in range(mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(si)
			var key := mat.get_instance_id() if mat != null else 0
			if not buckets.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				buckets[key] = {"st": st, "mat": mat}
			var entry: Dictionary = buckets[key]
			var st: SurfaceTool = entry["st"]
			st.set_material(mat)
			st.append_from(mesh, si, xf)
		mi.visible = false
	for k in buckets.keys():
		var entry: Dictionary = buckets[k]
		var st: SurfaceTool = entry["st"]
		st.index()
		var merged := st.commit()
		if merged == null:
			continue
		var out := MeshInstance3D.new()
		out.name = "Merged_%s" % str(k)
		out.mesh = merged
		out.material_override = entry["mat"]
		root.add_child(out)
	return count


func _kilnz_instance(path: String, parent: Node, pos: Vector3) -> Node3D:
	var glb := load(path) as PackedScene
	if glb == null:
		push_error("Kilnz GLB missing: " + path)
		return null
	var inst := glb.instantiate() as Node3D
	for c in inst.get_children():
		if c is Camera3D or c is DirectionalLight3D or c is OmniLight3D:
			c.queue_free()
	inst.position = pos
	parent.add_child(inst)
	return inst

func _build_tire_pile(pos: Vector3) -> void:
	# Kilnz GLB (real torus tires) with the original bottom cylinder kept as
	# invisible collision, so gameplay is unchanged. No fallback cylinders:
	# if the GLB fails to load, that is a Kilnz failure and must stay visible.
	var anchor := _cyl(self, 0.38, 0.38, 0.26, pos + Vector3(0, 0.14, 0), _mat(Color(0.06, 0.06, 0.06)), true)
	anchor.mesh = null
	_kilnz_instance("res://models/tire-pile.glb", self, pos)


func _build_streetlamp(pos: Vector3, arm_rot := 0.0) -> void:
	# v1.12.0: vinish lamp GLB carries the pole + arm; the OmniLight
	# stays in code. arm_rot turns the arm across the road (Main St
	# lamps pass PI/2; the wave-level street keeps 0).
	var lamp := _kilnz_instance("res://models/swap/lamp_vinish.glb", self, pos)
	if lamp != null:
		lamp.rotation.y = arm_rot
		lamp.name = "StreetLamp"
	var light := _light(self, pos + Vector3(0, 7.4, 0), Color(0.85, 0.9, 1.0), 1.1, 12.0)
	_porch_lights.append(light)


# ---------------------------------------------------------------- player

func _build_player() -> void:
	player = Player.new()
	player.game = self
	player.position = Vector3(0, 0.2, arena_half - 6)
	if String(level["layout"]) == "town":
		# Free roam starts at 410 Main St, the real address (v2.0.0).
		player.position = TownReal.PLAYER_START + Vector3(0, 0.2, 0)
	if String(level["layout"]) == "tower":
		# Tower floor: in through the south door, stairwell to the north.
		player.position = Vector3(0, 0.2, arena_half - 2)
	if String(level["layout"]) == "roof":
		# Roof: arrive from the stairhouse.
		player.position = Vector3(0, 0.2, -3.5)
	add_child(player)
	player.sensitivity = float(GameOptions.getv("sensitivity", 1.0))
	player.died.connect(_on_player_died)
	player.health_changed.connect(_on_health_changed)
	player.ammo_changed.connect(_on_ammo_changed)
	_apply_player_stats()
	player.rebuild_weapons()
	var av: Dictionary = save_data["avatar"]
	player.apply_avatar(int(av.get("outfit", 0)), int(av.get("hat", 0)))
	player.apply_arms(int(av.get("arms", 0)))
	player.glide_unlocked = has_power("glide")
	player.set_view_mode(0)


func _apply_player_stats() -> void:
	var mh := 100.0 + 25.0 * upgrade_level("health")
	var rg := 0.6 * upgrade_level("regen")
	var sm := 1.0 + 0.08 * upgrade_level("speed")
	player.apply_stats(mh, rg, sm)


func _apply_home_upgrades() -> void:
	_apply_porch()
	if upgrade_level("spikes") > 0:
		_build_spikes()
	if upgrade_level("turret") > 0:
		_build_turret()
	if upgrade_level("electric") > 0:
		_build_electric()
	if upgrade_level("mines") > 0:
		_build_mines()


func _apply_porch() -> void:
	var lvl := upgrade_level("porch")
	var b := GameOptions.brightness()
	for l in _porch_lights:
		(l as OmniLight3D).light_energy = (2.2 + 0.8 * lvl) * b
		(l as OmniLight3D).omni_range = 14.0 + 2.0 * lvl
	if _env != null:
		_env.fog_density = _fog_density()


func _build_spikes() -> void:
	if _spikes_built:
		return
	_spikes_built = true
	var h := arena_half
	var base_mat := _mat(Color(0.18, 0.18, 0.20), 0.6, 0.5)
	var spike_mat := _mat(Color(0.55, 0.55, 0.58), 0.4, 0.7)
	var sides: Array = [
		{"pos": Vector3(0, 0.08, -(h - 1.6)), "size": Vector3(h * 2 - 2, 0.16, 0.9), "horizontal": true},
		{"pos": Vector3(0, 0.08, h - 1.6), "size": Vector3(h * 2 - 2, 0.16, 0.9), "horizontal": true},
		{"pos": Vector3(-(h - 1.6), 0.08, 0), "size": Vector3(0.9, 0.16, h * 2 - 2), "horizontal": false},
		{"pos": Vector3(h - 1.6, 0.08, 0), "size": Vector3(0.9, 0.16, h * 2 - 2), "horizontal": false},
	]
	for s in sides:
		_box(self, s["size"], s["pos"], base_mat, false)
		var n := int((s["size"].x if bool(s["horizontal"]) else s["size"].z) / 0.55)
		for i in range(n):
			var t := -((n - 1) * 0.55) / 2.0 + i * 0.55
			var p: Vector3 = s["pos"]
			if bool(s["horizontal"]):
				p.x += t
			else:
				p.z += t
			_cyl(self, 0.0, 0.09, 0.4, p + Vector3(0, 0.25, 0), spike_mat, false)
		var half_len: float = (s["size"].x if bool(s["horizontal"]) else s["size"].z) / 2.0
		var p2: Vector3 = s["pos"]
		if bool(s["horizontal"]):
			trap_zones.append({"min": Vector3(p2.x - half_len, 0, p2.z - 0.6), "max": Vector3(p2.x + half_len, 2, p2.z + 0.6)})
		else:
			trap_zones.append({"min": Vector3(p2.x - 0.6, 0, p2.z - half_len), "max": Vector3(p2.x + 0.6, 2, p2.z + half_len)})


# ---------------------------------------------------------------- defense (1.3.0)

## Auto-turret: Lv 1 builds one by the shack, Lv 3 builds a second on the
## other side. Each level raises damage and fire rate. Built once per level
## step; buying the upgrade mid-game adds the turret immediately.
func _build_turret() -> void:
	var lvl := upgrade_level("turret")
	if lvl <= 0:
		return
	var want := 1 if lvl < 3 else 2
	while _turret_built < want:
		var side := -1.0 if _turret_built == 0 else 1.0
		var base := Vector3(side * 5.0, 0, 7.0)
		var post_mat := _mat(Color(0.25, 0.25, 0.28), 0.6, 0.4)
		var post := _box(self, Vector3(0.5, 1.6, 0.5), base + Vector3(0, 0.8, 0), post_mat, false)
		post.name = "TurretPost_%d" % _turret_built
		var head := Node3D.new()
		head.position = base + Vector3(0, 1.75, 0)
		add_child(head)
		var head_mat := _mat(Color(0.15, 0.15, 0.17), 0.5, 0.6)
		_box(head, Vector3(0.5, 0.3, 0.5), Vector3.ZERO, head_mat, false)
		var barrel_mat := _mat(Color(0.1, 0.1, 0.11), 0.4, 0.7)
		var barrel := _cyl(head, 0.05, 0.05, 0.9, Vector3(0, 0.05, -0.55), barrel_mat, false)
		barrel.rotation.x = PI * 0.5
		var lamp_mat := _mat(Color(0.1, 0.02, 0.02), 0.4, 0.0, Color(1.0, 0.1, 0.1), 2.0)
		_box(head, Vector3(0.12, 0.12, 0.12), Vector3(0, 0.22, 0), lamp_mat, false)
		_turrets.append({"node": head, "pos": base + Vector3(0, 1.75, 0), "cd": 0.0})
		_turret_built += 1


## Electric fence: a crackling cyan wire along the top of every fence side.
## The damage itself lives in Zombie._attack_fence (8/s per level).
func _build_electric() -> void:
	if _electric_built or fence_segments.is_empty():
		return
	_electric_built = true
	var h := arena_half
	var wire_mat := _mat(Color(0.1, 0.4, 0.5), 0.4, 0.0, Color(0.2, 0.8, 1.0), 2.5)
	for side in range(4):
		var size := Vector3(h * 2.0, 0.08, 0.08)
		var pos := Vector3(0, 2.35, -h)
		match side:
			1:
				pos = Vector3(0, 2.35, h)
			2:
				pos = Vector3(-h, 2.35, 0)
				size = Vector3(0.08, 0.08, h * 2.0)
			3:
				pos = Vector3(h, 2.35, 0)
				size = Vector3(0.08, 0.08, h * 2.0)
		_box(self, size, pos, wire_mat, false)
	# Small blue glow posts at the corners so it reads at night.
	var post_mat := _mat(Color(0.1, 0.3, 0.45), 0.4, 0.0, Color(0.2, 0.7, 1.0), 1.5)
	for cx in [-h, h]:
		for cz in [-h, h]:
			_box(self, Vector3(0.16, 0.5, 0.16), Vector3(cx, 2.5, cz), post_mat, false)


## Land mines: 3 per level, refilled at the start of every wave. A zombie
## that steps within 1.3 m sets one off; it hurts everything in 3.5 m.
func _build_mines() -> void:
	var lvl := upgrade_level("mines")
	for m in mines:
		var mesh: MeshInstance3D = m["mesh"]
		if is_instance_valid(mesh):
			mesh.queue_free()
	mines.clear()
	if lvl <= 0:
		return
	var want := 3 * lvl
	var h := arena_half - 2.0
	for i in range(want):
		var ang := _rng.randf() * TAU
		var r := _rng.randf_range(4.0, h)
		var pos := Vector3(cos(ang) * r, 0, sin(ang) * r)
		var disc_mat := _mat(Color(0.12, 0.12, 0.13), 0.5, 0.5)
		var disc := _cyl(self, 0.35, 0.4, 0.14, pos + Vector3(0, 0.07, 0), disc_mat, false)
		disc.name = "Mine_%d" % i
		var blink_mat := _mat(Color(0.2, 0.02, 0.02), 0.4, 0.0, Color(1.0, 0.1, 0.1), 3.0)
		_box(disc, Vector3(0.1, 0.06, 0.1), Vector3(0, 0.1, 0), blink_mat, false)
		mines.append({"pos": pos, "mesh": disc, "alive": true})


## Called by a zombie that just stepped somewhere: if a live mine is close,
## blow it up and hurt every zombie in the blast. Returns true if one blew.
func mine_hit_at(pos: Vector3) -> bool:
	var lvl := upgrade_level("mines")
	if lvl <= 0:
		return false
	for m in mines:
		if not bool(m["alive"]):
			continue
		var mp: Vector3 = m["pos"]
		if Vector2(pos.x - mp.x, pos.z - mp.z).length() <= 1.3:
			m["alive"] = false
			var mesh: MeshInstance3D = m["mesh"]
			if is_instance_valid(mesh):
				mesh.queue_free()
			_spawn_hit_spark(mp + Vector3(0, 0.5, 0))
			AudioGen.play_shotgun(self)
			var dmg := 60.0 + 40.0 * lvl
			for z in zombies:
				if (z as Zombie).is_alive():
					var zp: Vector3 = (z as Zombie).global_position
					if Vector2(zp.x - mp.x, zp.z - mp.z).length() <= 3.5:
						(z as Zombie).take_damage(dmg, false)
			return true
	return false


## Each turret shoots the nearest zombie in range on its own cooldown.
func _fire_turrets(delta: float) -> void:
	var lvl := upgrade_level("turret")
	if lvl <= 0 or _turrets.is_empty():
		return
	var dmg := 12.0 + 6.0 * lvl
	var interval := maxf(0.25, 0.55 - 0.08 * lvl)
	for t in _turrets:
		t["cd"] = float(t["cd"]) - delta
		if float(t["cd"]) > 0.0:
			continue
		var tp: Vector3 = t["pos"]
		var best: Zombie = null
		var best_d := 18.0
		for z in zombies:
			if not (z as Zombie).is_alive():
				continue
			var d: float = (z as Zombie).global_position.distance_to(tp)
			if d < best_d:
				best_d = d
				best = z
		# Turrets will also take on the boss when he is the nearer threat.
		var best_boss: Boss = null
		var best_boss_d := 18.0
		if boss != null and boss.is_alive():
			var db: float = boss.global_position.distance_to(tp)
			if db < best_boss_d:
				best_boss_d = db
				best_boss = boss
		if best_boss != null and (best == null or best_boss_d < best_d):
			t["cd"] = interval
			var head_b: Node3D = t["node"]
			var look_b: Vector3 = best_boss.global_position - tp
			look_b.y = 0.0
			if look_b.length() > 0.01:
				head_b.rotation.y = atan2(look_b.x, look_b.z) + PI
			best_boss.take_damage(dmg, false)
			_spawn_hit_spark(best_boss.global_position + Vector3(0, 1.0, 0))
			AudioGen.play_shot(self)
			continue
		if best == null:
			continue
		t["cd"] = interval
		var head: Node3D = t["node"]
		var look: Vector3 = best.global_position - tp
		look.y = 0.0
		if look.length() > 0.01:
			head.rotation.y = atan2(look.x, look.z) + PI
		best.take_damage(dmg, false)
		_spawn_hit_spark(best.global_position + Vector3(0, 1.0, 0))
		AudioGen.play_shot(self)


## Fence Repair: every segment — even a broken one — stands back up at
## full HP, and every segment gains +20 max HP.
func _repair_fence() -> void:
	for seg in fence_segments:
		var s: Dictionary = seg
		s["max_hp"] = float(s["max_hp"]) + 20.0
		s["hp"] = float(s["max_hp"])
		var mat: StandardMaterial3D = s["mat"]
		mat.albedo_color = Color(0.32, 0.22, 0.13)
		if not bool(s["alive"]):
			s["alive"] = true
			var mesh: MeshInstance3D = s["mesh"]
			mesh.rotation.x = 0.0
			mesh.position = s["pos"]
			for c in mesh.get_children():
				if c is StaticBody3D:
					# Godot 4.7 removed CollisionObject3D.disabled; a
					# zeroed layer/mask is how a body leaves physics now.
					(c as StaticBody3D).set_deferred("collision_layer", 1)
					(c as StaticBody3D).set_deferred("collision_mask", 1)


func trap_damage_at(pos: Vector3) -> float:
	var lvl := upgrade_level("spikes")
	if lvl <= 0:
		return 0.0
	for z in trap_zones:
		var mn: Vector3 = z["min"]
		var mx: Vector3 = z["max"]
		if pos.x >= mn.x and pos.x <= mx.x and pos.z >= mn.z and pos.z <= mx.z:
			return 5.0 + 15.0 * lvl
	return 0.0


# ---------------------------------------------------------------- fence

func fence_segment_at_crossing(from: Vector3, to: Vector3) -> int:
	if fence_segments.is_empty():
		return -1
	var h := arena_half
	var from_out := absf(from.x) > h or absf(from.z) > h
	var to_in := absf(to.x) <= h and absf(to.z) <= h
	if not from_out or not to_in:
		return -1
	var seg_w := (h * 2.0) / 4.0
	var side := -1
	var coord := 0.0
	if from.x > h and to.x <= h:
		side = 3
		coord = to.z
	elif from.x < -h and to.x >= -h:
		side = 2
		coord = to.z
	elif from.z > h and to.z <= h:
		side = 1
		coord = to.x
	elif from.z < -h and to.z >= -h:
		side = 0
		coord = to.x
	if side < 0:
		return -1
	var idx := clampi(int((coord + h) / seg_w), 0, 3)
	var gi := side * 4 + idx
	var seg: Dictionary = fence_segments[gi]
	if bool(seg["alive"]):
		return gi
	return -1


func fence_segment_alive(i: int) -> bool:
	if i < 0 or i >= fence_segments.size():
		return false
	return bool((fence_segments[i] as Dictionary)["alive"])


func fence_segment_pos(i: int) -> Vector3:
	return (fence_segments[i] as Dictionary)["pos"]


func damage_fence_segment(i: int, dmg: float) -> void:
	var seg: Dictionary = fence_segments[i]
	seg["hp"] = float(seg["hp"]) - dmg
	var frac := clampf(float(seg["hp"]) / float(seg["max_hp"]), 0.0, 1.0)
	var mat: StandardMaterial3D = seg["mat"]
	mat.albedo_color = Color(0.32 * frac + 0.05, 0.22 * frac + 0.03, 0.13 * frac + 0.02)
	if float(seg["hp"]) <= 0.0 and bool(seg["alive"]):
		seg["alive"] = false
		var mesh: MeshInstance3D = seg["mesh"]
		for c in mesh.get_children():
			if c is StaticBody3D:
				# Godot 4.7 removed CollisionObject3D.disabled; a zeroed
				# layer/mask is how a body leaves physics now.
				(c as StaticBody3D).set_deferred("collision_layer", 0)
				(c as StaticBody3D).set_deferred("collision_mask", 0)
		var tw := create_tween()
		tw.tween_property(mesh, "rotation:x", -1.1, 0.5)
		tw.parallel().tween_property(mesh, "position:y", 0.3, 0.5)
		AudioGen.play_fence_break(self)
		_show_banner("THE FENCE IS BREAKING!")


# ---------------------------------------------------------------- waves

func _start_breather(seconds: float, banner_text: String) -> void:
	state = "breather"
	_breather_t = seconds
	_show_banner(banner_text)
	_show_panel(_breather_panel)
	_update_breather_text()
	_autosave_run()


func _update_breather_text() -> void:
	_breather_text.text = "WAVE %d INCOMING IN %d..." % [wave, int(ceil(_breather_t))]


func start_wave(n: int) -> void:
	wave = n
	state = "wave"
	_hide_panel(_breather_panel)
	spawn_queue = int((4 + n * 2) * float(level["count_mul"]))
	spawn_interval = maxf(0.4, 1.2 - n * 0.05)
	_spawn_t = 0.5
	if upgrade_level("mines") > 0:
		_build_mines()
	_show_banner("WAVE %d" % n)
	if Boss.is_boss_wave(n, String(level["layout"])):
		_spawn_boss()
	AudioGen.play_horn(self)
	_autosave_run()
	_update_hud_all()


func _spawn_boss() -> void:
	if boss != null and boss.is_alive():
		return
	var b := Boss.new()
	b.game = self
	b.position = _spawn_point()
	b.setup(Boss.appearance_for(wave))
	add_child(b)
	b.died.connect(_on_boss_died)
	boss = b
	_boss_label.text = b.boss_name
	_show_banner("GORETHAX HAS RISEN")
	_show_cutscene("GORETHAX HAS RISEN — THE CHAINBOUND DEVOURER")
	_boss_box.visible = true
	_update_hud_all()


func _on_boss_died(b: Boss) -> void:
	if boss == b:
		boss = null
	kills += 1
	score += b.score_value
	if b.kind == "gorethax":
		score += 100 * wave  # Wave-clear-style bonus for felling the boss.
	for i in range(b.token_drop):
		var off := Vector3(_rng.randf_range(-1.5, 1.5), 0, _rng.randf_range(-1.5, 1.5))
		spawn_token(b.global_position + off, 1)
	_boss_box.visible = false
	if b.kind == "openclaw":
		_roof_openclaw_defeated()
	else:
		_show_banner("GORETHAX SLAIN!  +50 TOKENS")
		_show_cutscene("GORETHAX SLAIN — THE YARD IS YOURS")
	_update_hud_all()


func _spawn_point() -> Vector3:
	var layout: String = level["layout"]
	if layout == "interior":
		return Vector3(_rng.randf_range(-1.5, 1.5), 0, arena_half - 0.6)
	var ang := _rng.randf() * TAU
	var r := arena_half + _rng.randf_range(6.0, 10.0)
	return Vector3(cos(ang) * r, 0, sin(ang) * r)


func spawn_zombie_at(pos: Vector3) -> Zombie:
	var z := Zombie.new()
	z.game = self
	z.position = pos
	var hp := (50.0 + (wave - 1) * 12.0) * float(level["hp_mul"])
	var sp := minf(1.7 + (wave - 1) * 0.12, 3.4) * float(level["speed_mul"])
	var dmg := 8.0 + wave
	var tokens := 1 + (1 if wave >= 4 else 0)
	z.setup(hp, sp, dmg, 100, tokens)
	add_child(z)
	z.died.connect(_on_zombie_died)
	zombies.append(z)
	return z


func _wave_cleared() -> void:
	score += 100 * wave
	if wave >= int(level["target_waves"]):
		_level_complete()
		return
	wave += 1
	AudioGen.play_pickup(self)
	_start_breather(10.0, "WAVE %d CLEARED!" % (wave - 1))


func _level_complete() -> void:
	# A11: event levels return to town with reward.
	if String(level.get("layout","")).begins_with("event_"):
		_event_complete()
		return
	state = "complete"
	var stars := Levels.stars_for(player.health / player.max_health)
	var key := str(level_index)
	var best: Dictionary = save_data["best"]
	var prev: Dictionary = best.get(key, {"wave": 0, "score": 0, "stars": 0})
	best[key] = {
		"wave": int(level["target_waves"]),
		"score": maxi(int(prev.get("score", 0)), score),
		"stars": maxi(int(prev.get("stars", 0)), stars),
	}
	save_data["unlocked"] = maxi(int(save_data["unlocked"]), mini(level_index + 1, Levels.story_count() - 1))
	save_data["run"] = null
	GameSave.write_save(save_data)
	_complete_stats.text = "LEVEL COMPLETE!\n%s\n\nStars: %d / 3\nScore: %d   Kills: %d\n\nNext level unlocked!" % [
		String(level["name"]), stars, score, kills]
	_next_btn.text = "REPLAY LEVEL" if level_index >= Levels.story_count() - 1 else "NEXT LEVEL"
	_show_panel(_complete_panel)


# ---------------------------------------------------------------- free roam (v1.7.0)

func _roam_tick(delta: float) -> void:
	# A9: town driving mode.
	if _driving:
		_drive_car(delta)
		_show_prompt("EXIT CAR  [E]", "exit_car")
		# noise from driving
		_noise = minf(100.0, _noise + 8.0 * delta)
		return
	# Noise decays; kills feed it (see _on_zombie_died).
	_noise = maxf(0.0, _noise - 1.5 * delta)
	# Roam zombies trickle in around the player; high Noise draws more.
	_roam_t -= delta
	var cap := TOWN_ROAM_CAP + int(_noise / 25.0)
	if _roam_t <= 0.0 and zombies.size() < cap:
		_roam_t = 2.5
		spawn_zombie_at(_roam_spawn_point())
	# Distant groans keep the town alive (ambient town sound).
	_groan_t -= delta
	if _groan_t <= 0.0:
		_groan_t = _rng.randf_range(7.0, 14.0)
		AudioGen.play_groan(self, _rng.randf_range(15.0, 40.0))
	# Flickering streetlamps.
	for l in _flicker_lights:
		if is_instance_valid(l):
			(l as OmniLight3D).light_energy = 1.1 if _rng.randf() > 0.12 else 0.15
	# Leaving town: stand at the south gate (spawn point) to leave.
	var spawn := Vector3(0, 0.2, arena_half - 6)
	if player.global_position.distance_to(spawn) < 3.0:
		if not _roam_exit_armed:
			_roam_exit_armed = true
			_roam_exit_t = 1.5
			_show_banner("LEAVE TOWN?")
		_roam_exit_t -= delta
		if _roam_exit_t <= 0.0:
			_quit_to_title()
	else:
		_roam_exit_armed = false
	_waypoint_tick()
	_playto_dialogue_tick(delta)
	if _minimap != null:
		_minimap.queue_redraw()
	if _street_label != null and player != null:
		var sn := current_street()
		_street_label.text = sn.to_upper() if sn != "" else "LA JARA"
	if _map_view != null and _map_overlay.visible:
		_map_view.queue_redraw()
	# Tower door: walk up to Opencode Inc to enter the next floor.
	var door := TOWN_TOWER_POS + Vector3(0, 0, 5.6)
	var next_floor := TowerData.next_enterable_floor(int(save_data.get("tower_floor", 0)))
	if player != null and player.global_position.distance_to(door) < TowerData.DOOR_RANGE:
		_show_prompt("ENTER OPENCODE INC — FLOOR %d  [E]" % next_floor, "enter_tower")
	elif _prompt_action == "enter_tower":
		_hide_prompt()
	# Race track entry (v1.16.0/1.21.0): course entry; Sanremo is drivable on track.
	var track_entry := TOWN_TRACK_POS + Vector3(0, 0, -10.0)
	if player != null and player.global_position.distance_to(track_entry) < TowerData.DOOR_RANGE:
		_show_prompt("RACE TRACK — ENTER  [E]  (DRIVE THE SANREMO)", "enter_track")
	elif _prompt_action == "enter_track":
		_hide_prompt()
	# A9/C2: town carjacking/driving gated behind car skill from track tutorial.
	if not _driving:
		var tv := _nearest_traffic_vehicle(4.0)
		var car_near := _nearest_town_car_pos(3.5)
		if bool(save_data.get("car_skill", false)):
			if tv != null:
				_show_prompt("CARJACK %s  [E]" % String(tv.kind).to_upper(), "enter_town_car")
			elif car_near != Vector3.INF:
				_show_prompt("DRIVE CAR  [E]", "enter_town_car")
			elif _prompt_action == "enter_town_car":
				_hide_prompt()
		else:
			if tv != null or car_near != Vector3.INF:
				# show lock hint only once on proximity edge? keep simple: no constant banner
				pass
			if _prompt_action == "enter_town_car":
				_hide_prompt()
	# 1.29.0: police station interior (A10 staged).
	if _police_building_pos != Vector3.ZERO and not _in_police_interior:
		var door_pos := _police_building_pos + Vector3(0, 0, maxf(2.5, _police_building_size.z * 0.35))
		if player != null and player.global_position.distance_to(door_pos) < 4.0:
			_show_prompt("LA JARA POLICE STATION — ENTER  [E]", "enter_police")
		elif _prompt_action == "enter_police":
			_hide_prompt()
	elif _in_police_interior:
		if player != null and player.global_position.distance_to(_police_interior_spawn) < 2.5:
			_show_prompt("EXIT POLICE STATION  [E]", "exit_police")
		elif _prompt_action == "exit_police":
			_hide_prompt()

	# A11: random event triggers in town.
	_event_tick()


# ---------------------------------------------------------------- tower side quest (v1.11.0)

func _tower_tick(delta: float) -> void:
	# Floor clear fires once, the moment the last zombie dies.
	if not _tower_cleared and zombies.is_empty():
		_tower_floor_cleared()
	# Next-floor/roof door (east wall): clearing the floor unlocks it
	# in the same visit — no leaving and re-entering the tower.
	if player != null and _tower_floor >= 1 and _tower_floor <= 5:
		var next_door := Vector3(arena_half - 1.5, 0, 0)
		if player.global_position.distance_to(next_door) < TowerData.DOOR_RANGE:
			if _tower_floor == 5:
				if _tower_cleared:
					_show_prompt("ENTER ROOF  [USE]" if touch_mode else "ENTER ROOF  [E]", "enter_roof")
				else:
					_show_prompt("ROOF — CLEAR FLOOR 5 FIRST", "")
			elif _tower_cleared:
				_show_prompt(("ENTER FLOOR %d  [USE]" % (_tower_floor + 1)) if touch_mode else ("ENTER FLOOR %d  [E]" % (_tower_floor + 1)), "enter_next_floor")
			else:
				_show_prompt("FLOOR %d — CLEAR FLOOR %d FIRST" % [_tower_floor + 1, _tower_floor], "")
			return
	# Stairwell prompt: leave once the floor is clear, otherwise the
	# door tells the player what is left to do.
	var stair := Vector3(0, 0, -arena_half + 1.5)
	if player != null and player.global_position.distance_to(stair) < TowerData.DOOR_RANGE:
		if _tower_cleared:
			_show_prompt("LEAVE THE TOWER  [E]", "exit_tower")
		else:
			_show_prompt("STAIRWELL — CLEAR FLOOR %d FIRST" % _tower_floor, "")
	elif _prompt_action == "exit_tower" or (_prompt_action == "" and _prompt_label != null and _prompt_label.visible):
		_hide_prompt()


func _tower_floor_cleared() -> void:
	_tower_cleared = true
	var first := int(save_data.get("tower_floor", 0)) < _tower_floor
	if first:
		save_data["tower_floor"] = _tower_floor
		save_data["tokens"] = int(save_data["tokens"]) + TowerData.CLEAR_BONUS
		# Floor 5 first clear unlocks fireball permanently (v1.17.0).
		var unlocked_fireball := false
		if _tower_floor == 5:
			var powers := save_data.get("powers", []) as Array
			if not ("fireball" in powers):
				powers.append("fireball")
				save_data["powers"] = powers
				unlocked_fireball = true
		GameSave.write_save(save_data)
		if unlocked_fireball:
			_show_banner("FLOOR 5 CLEAR!  +%d TOKENS  FIREBALL UNLOCKED!" % TowerData.CLEAR_BONUS)
			_maybe_show_power_tutorial("fireball") # B2: fires once on first unlock
		else:
			_show_banner("FLOOR %d CLEAR!  +%d TOKENS" % [_tower_floor, TowerData.CLEAR_BONUS])
	else:
		_show_banner("FLOOR %d CLEAR!" % _tower_floor)
	AudioGen.play_pickup(self)
	_update_hud_all()


# Door transitions use a fade to black, per Jesse's rule (Dec 8, 2026):
# entering a door fades to black and fades in in the new scene. The
# scene reloads with the other level — the fade rect starts black in
# _build_hud and fades in on every load.
func _enter_tower() -> void:
	if state != "roam":
		return
	_request_pack_and_enter(PackManager.PACK_TOWER, "enter_tower")


func _exit_tower() -> void:
	if state != "tower" or not _tower_cleared:
		return
	GameSave.launch_level = Levels.TOWN_INDEX
	GameSave.launch_run = {}
	_fade_out_and_change_scene()


func _enter_roof() -> void:
	if state != "tower" or not _tower_cleared:
		return
	GameSave.launch_level = Levels.ROOF_INDEX
	GameSave.launch_run = {}
	_fade_out_and_change_scene()


func _enter_next_floor() -> void:
	if state != "tower" or not _tower_cleared or _tower_floor < 1 or _tower_floor > 4:
		return
	# Explicit mapping: level indices are F1=6 F2=7 F3=8 F4=9 TRACK=10
	# F5=11 ROOF=12, so 6 + floor would land on the track from Floor 4.
	var next_levels := [Levels.TOWER_F2_INDEX, Levels.TOWER_F3_INDEX, Levels.TOWER_F4_INDEX, Levels.TOWER_F5_INDEX]
	GameSave.launch_level = int(next_levels[_tower_floor - 1])
	GameSave.launch_run = {}
	_fade_out_and_change_scene()


func _exit_roof_stairs() -> void:
	if state != "roof":
		return
	GameSave.launch_level = Levels.TOWER_F5_INDEX
	GameSave.launch_run = {}
	_fade_out_and_change_scene()


func _roof_jump_off() -> void:
	if state != "roof":
		return
	# Jump-off: glide to the street. If glide is unlocked, the player
	# has it; we return to town at street level.
	GameSave.launch_level = Levels.TOWN_INDEX
	GameSave.launch_run = {}
	_fade_out_and_change_scene()


func _enter_track() -> void:
	if state != "roam":
		return
	_request_pack_and_enter(PackManager.PACK_TRACK, "enter_track")


func _exit_track() -> void:
	if state != "track":
		return
	if _driving:
		_exit_car()
	GameSave.launch_level = Levels.TOWN_INDEX
	GameSave.launch_run = {}
	_fade_out_and_change_scene()


func _spawn_playto_companion() -> void:
	# A8: Playto companion present in every on-foot state.
	var layout := String(level.get("layout", ""))
	# Present in all layouts (track is on-foot until driving; driving hides her).
	var script := load("res://playto_companion.gd")
	if script == null:
		return
	_playto = script.new()
	_playto.game = self
	var spawn := Vector3(2.0, 0.2, 2.0)
	if player != null:
		spawn = player.global_position + Vector3(1.5, 0.0, 1.5)
	_playto.global_position = spawn
	add_child(_playto)

func _build_track_car(pos: Vector3) -> void:
	var car := CharacterBody3D.new()
	car.name = "TrackCar"
	car.position = pos + Vector3(0, 0.05, 0)
	car.rotation.y = 0.0
	add_child(car)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.2, 4.3)
	col.shape = shape
	col.position = Vector3(0, 0.6, 0)
	car.add_child(col)
	var visual := Node3D.new()
	visual.name = "Visual"
	car.add_child(visual)
	var glb := _kilnz_instance("res://models/swap/sanremo_70.glb", visual, Vector3.ZERO)
	if glb != null:
		glb.name = "Sanremo"
		# Model length is along X (real-world). Rotate so front faces car local -Z.
		glb.rotation.y = PI / 2.0
	_track_car = car
	_car_yaw = car.rotation.y
	_car_speed = 0.0
	_driving = false


func _ensure_police_interior() -> void:
	if _police_interior_node != null and is_instance_valid(_police_interior_node):
		return
	var root := Node3D.new()
	root.name = "PoliceInterior"
	root.position = Vector3(0, -500, 0)
	add_child(root)
	_police_interior_node = root
	var ps := load("res://models/buildings/police_station_interior.glb") as PackedScene
	if ps == null:
		push_error("Police interior missing: res://models/buildings/police_station_interior.glb")
		return
	var inst := ps.instantiate() as Node3D
	root.add_child(inst)
	# Normalize to real size (14.7 x 3.05 x 11.0m per credits) and ground.
	var aabb := _model_aabb(inst, Transform3D.IDENTITY)
	if aabb.size != Vector3.ZERO:
		# Keep authored meters scale; just ground and center XZ.
		var center := aabb.position + aabb.size * 0.5
		inst.position.x -= center.x
		inst.position.z -= center.z
		inst.position.y -= aabb.position.y
	# Merge static meshes for mobile draw-call cost (877 meshes in source).
	var before := 0
	var after_merge := _merge_static_meshes(inst)
	print("Police interior merge: merged source mesh instances=%d" % after_merge)
	# Simple floor collision / bounds.
	var a2 := _model_aabb(inst, Transform3D.IDENTITY)
	var size := a2.size
	if size == Vector3.ZERO:
		size = Vector3(15, 3, 11)
	var floor := _box(root, Vector3(maxf(4.0, size.x + 1.0), 0.2, maxf(4.0, size.z + 1.0)), Vector3(0, -0.1, 0), _mat(Color(0.2,0.2,0.22)), true)
	floor.name = "PoliceFloor"
	# Ceiling/walls light
	var l := _light(root, Vector3(0, 2.6, 0), Color(0.95, 0.95, 1.0), 2.5, 18.0)
	l.name = "PoliceLight"
	_police_interior_spawn = root.global_position + Vector3(0, 0.2, maxf(1.0, size.z * 0.35))


func _enter_police_interior() -> void:
	if state != "roam" or _driving or player == null:
		return
	_ensure_police_interior()
	_police_return_pos = player.global_position + Vector3(0, 0, 2.0)
	_in_police_interior = true
	player.global_position = _police_interior_spawn
	player.velocity = Vector3.ZERO
	_show_banner("LA JARA POLICE STATION")
	_hide_prompt()


func _exit_police_interior() -> void:
	if not _in_police_interior or player == null:
		return
	_in_police_interior = false
	player.global_position = _police_return_pos
	player.velocity = Vector3.ZERO
	_show_banner("BACK TO TOWN")
	_hide_prompt()


func _enter_town_car() -> void:
	if state != "roam" or _driving or player == null:
		return
	if not bool(save_data.get("car_skill", false)):
		_show_banner("CAR LOCKED — Complete Race Track tutorial to unlock driving/carjacking")
		return
	# Prefer occupied traffic vehicle for A9 carjacking.
	var tv := _nearest_traffic_vehicle(4.0)
	if tv != null:
		var pos := tv.global_position
		var yaw := tv.rotation.y
		var kind := String(tv.kind)
		var variant := String(tv.variant)
		# Driver flees (simple fleeing NPC).
		var runner := TownNPC.new()
		runner.game = self
		runner.route = [pos + Vector3(2, 0, 2), pos + Vector3(18, 0, 18)]
		runner.route_i = 1
		runner.speed = 3.2
		runner.position = pos + Vector3(1.2, 0, 0)
		add_child(runner)
		_npcs.append(runner)
		# Remove occupied vehicle.
		_traffic.erase(tv)
		tv.queue_free()
		# Noise consequence (cop rule uses Noise threshold).
		_noise = minf(100.0, _noise + 35.0)
		_show_banner("DRIVER FLEES! CARJACKED")
		if _town_car_node != null and is_instance_valid(_town_car_node):
			_town_car_node.queue_free()
		_town_car_node = _spawn_drivable_car(pos + Vector3(0, 0.05, 0), "TownCar", kind, variant)
		_town_car_node.rotation.y = yaw
		_track_car = _town_car_node
		_enter_car()
		return
	var pos2 := _nearest_town_car_pos(3.5)
	if pos2 == Vector3.INF:
		return
	# Spawn or reuse a drivable town car.
	if _town_car_node == null or not is_instance_valid(_town_car_node):
		_town_car_node = _spawn_drivable_car(pos2 + Vector3(0, 0.05, 0), "TownCar")
	else:
		# move to nearest car position if far
		if _town_car_node.global_position.distance_to(pos2) > 6.0:
			_town_car_node.global_position = pos2 + Vector3(0, 0.05, 0)
	_track_car = _town_car_node
	_enter_car()


func _spawn_drivable_car(pos: Vector3, nm: String, kind: String = "car", variant: String = "") -> CharacterBody3D:
	var car := CharacterBody3D.new()
	car.name = nm
	car.position = pos
	car.rotation.y = 0.0
	add_child(car)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.2, 4.3)
	if kind == "truck":
		shape.size = Vector3(2.0, 1.6, 5.7)
	elif kind == "motorcycle" or kind == "bike":
		shape.size = Vector3(0.9, 1.2, 2.2)
	col.shape = shape
	col.position = Vector3(0, shape.size.y * 0.5, 0)
	car.add_child(col)
	var visual := Node3D.new()
	visual.name = "Visual"
	car.add_child(visual)
	var glb: Node3D = null
	match kind:
		"truck":
			glb = _kilnz_instance("res://models/swap/truck_tow.glb", visual, Vector3.ZERO)
		"motorcycle":
			glb = _kilnz_instance("res://models/swap/motorcycle_suzuki.glb", visual, Vector3.ZERO)
		"bike":
			glb = _kilnz_instance("res://models/swap/bicycle.glb", visual, Vector3.ZERO)
		_:
			if variant != "":
				glb = _kilnz_instance("res://models/sedan-%s.glb" % variant, visual, Vector3.ZERO)
				if glb != null:
					glb.scale = Vector3(0.3, 0.3, 0.3)
			else:
				glb = _kilnz_instance("res://models/swap/sanremo_70.glb", visual, Vector3.ZERO)
				if glb != null:
					glb.rotation.y = PI / 2.0
	if glb != null:
		glb.name = "VehicleVisual"
	return car

func _enter_car() -> void:
	if (state != "track" and state != "roam") or _driving or _track_car == null or player == null:
		return
	if state == "roam" and not bool(save_data.get("car_skill", false)):
		_show_banner("CAR LOCKED — Complete Race Track tutorial")
		return
	_driving = true
	_car_speed = 0.0
	_car_yaw = _track_car.rotation.y
	player.visible = false
	player.velocity = Vector3.ZERO
	player.want_fire = false
	player.touch_move = Vector2.ZERO
	player.set_physics_process(false)
	player.set_process(false)
	player.collision_layer = 0
	player.collision_mask = 0
	player.global_position = Vector3(0, -100, 0)
	_hide_prompt()
	if touch_mode:
		_show_banner("DRIVING — STICK TO DRIVE  USE TO EXIT")
	else:
		_show_banner("DRIVING — WASD DRIVE  E EXIT")


func _exit_car() -> void:
	if not _driving or player == null:
		return
	_driving = false
	_car_speed = 0.0
	var exit_pos := Vector3(2.5, 0.2, 0.0)
	if _track_car != null:
		exit_pos = _track_car.global_position + _track_car.global_transform.basis.x * 2.5
		exit_pos.y = 0.2
		# in town, keep the car where it was left (carjacked car stays)
		if state == "roam" and _town_car_node != null and _track_car == _town_car_node:
			pass
		elif state == "roam" and _track_car != null:
			pass
	player.global_position = exit_pos
	player.velocity = Vector3.ZERO
	player.collision_layer = 1
	player.collision_mask = 1
	player.visible = true
	player.set_physics_process(true)
	player.set_process(true)
	_hide_prompt()


func _drive_car(delta: float) -> void:
	if not _driving or _track_car == null:
		return
	var accel_input := 0.0
	var steer_input := 0.0
	if touch_mode:
		var joy := player.touch_move
		if joy.length() >= 0.05:
			accel_input = -joy.y
			steer_input = -joy.x
	else:
		if Input.is_action_pressed("move_forward"):
			accel_input += 1.0
		if Input.is_action_pressed("move_back"):
			accel_input -= 1.0
		if Input.is_action_pressed("move_left"):
			steer_input += 1.0
		if Input.is_action_pressed("move_right"):
			steer_input -= 1.0

	if accel_input > 0.0:
		_car_speed = move_toward(_car_speed, CAR_MAX_SPEED, CAR_ACCEL * delta)
	elif accel_input < 0.0:
		if _car_speed > 0.5:
			_car_speed = move_toward(_car_speed, 0.0, CAR_BRAKE * delta)
		else:
			_car_speed = move_toward(_car_speed, -CAR_MAX_SPEED * 0.45, CAR_ACCEL * 0.7 * delta)
	else:
		_car_speed = move_toward(_car_speed, 0.0, CAR_FRICTION * delta)

	if absf(_car_speed) > 0.2:
		var turn_factor := clampf(absf(_car_speed) / CAR_MAX_SPEED, 0.25, 1.0)
		var dir_sign := 1.0 if _car_speed >= 0.0 else -1.0
		_car_yaw += steer_input * CAR_TURN_RATE * turn_factor * dir_sign * delta

	_track_car.rotation.y = _car_yaw
	var forward := Vector3(-sin(_car_yaw), 0, -cos(_car_yaw))
	var motion := forward * _car_speed * delta
	var pre_speed := _car_speed
	var col := _track_car.move_and_collide(motion)
	if col != null:
		# Arcade collision: stop dead on impact.
		_car_speed = 0.0
		if state == "track" and absf(pre_speed) > 6.0:
			_say_dialogue("tr-2-04")
	# Lap: arm on the far side of the course, finish crossing start/finish (z=20).
	if state == "track":
		if _track_car.global_position.z < -10.0:
			_track_lap_armed = true
		elif _track_lap_armed and _track_car.global_position.z > 18.0 and absf(_track_car.global_position.x) < 8.0:
			_track_lap_armed = false
			_say_dialogue("tr-2-05")
	# Keep car inside track bounds.
	var h: float = arena_half - 2.0
	_track_car.global_position.x = clampf(_track_car.global_position.x, -h, h)
	_track_car.global_position.z = clampf(_track_car.global_position.z, -h, h)
	_track_car.global_position.y = 0.05

	# Keep player out of the way (collision disabled) while driving.
	player.velocity = Vector3.ZERO

	# Camera follow behind car.
	var cam := player.camera
	var cam_target := _track_car.global_position + Vector3(0, 3.2, 0) + forward * -7.5
	cam.global_position = cam.global_position.lerp(cam_target, minf(1.0, delta * 5.0))
	var look_at := _track_car.global_position + Vector3(0, 1.0, 0) + forward * 6.0
	cam.look_at(look_at, Vector3.UP)
	# Keep player yaw aligned for clean exit/camera.
	player.yaw = _car_yaw


func _track_tick(delta: float) -> void:
	if player == null:
		return
	if _driving:
		_drive_car(delta)
		if touch_mode:
			_show_prompt("EXIT CAR  [USE]", "exit_car")
		else:
			_show_prompt("EXIT CAR  [E]", "exit_car")
		return
	var exit_pos := Vector3(0, 0, arena_half - 2.0)
	# Enter car prompt takes priority when near car.
	if _track_car != null and player.global_position.distance_to(_track_car.global_position) < 3.0:
		if touch_mode:
			_show_prompt("DRIVE SANREMO  [USE]  (stick to drive, USE to exit)", "enter_car")
		else:
			_show_prompt("DRIVE SANREMO  [E]  (WASD drive, E exit)", "enter_car")
		return
	if player.global_position.distance_to(exit_pos) < TowerData.DOOR_RANGE:
		_show_prompt("LEAVE TRACK  [E]", "exit_track")
	elif _prompt_action == "exit_track" or _prompt_action == "enter_car":
		_hide_prompt()


func _build_roof_arena() -> void:
	var h := arena_half
	var roof_mat := _mat(Color(0.20, 0.20, 0.22))
	var wall_mat := _mat(Color(0.28, 0.28, 0.30), 0.6, 0.1)
	var block_mat := _mat(Color(0.24, 0.24, 0.27))
	# Roof floor
	_box(self, Vector3(h * 2, 0.4, h * 2), Vector3(0, -0.1, 0), roof_mat, true)
	# Parapet walls (leave a jump-off gap on the south side, center).
	var gap := 3.0
	# North parapet
	_box(self, Vector3(h * 2, 1.4, 0.5), Vector3(0, 0.7, -h), wall_mat, true)
	# South parapet with gap
	var seg := (h * 2 - gap) / 2.0
	_box(self, Vector3(seg, 1.4, 0.5), Vector3(-(gap / 2.0 + seg / 2.0), 0.7, h), wall_mat, true)
	_box(self, Vector3(seg, 1.4, 0.5), Vector3((gap / 2.0 + seg / 2.0), 0.7, h), wall_mat, true)
	# East/West parapets
	_box(self, Vector3(0.5, 1.4, h * 2), Vector3(-h, 0.7, 0), wall_mat, true)
	_box(self, Vector3(0.5, 1.4, h * 2), Vector3(h, 0.7, 0), wall_mat, true)

	# Rooftop block / stairhouse (center-north)
	_box(self, Vector3(8.0, 4.0, 6.0), Vector3(0, 2.0, -8.0), block_mat, true)
	# Door on south face of stairhouse (stairs down)
	var door_mat := _mat(Color(0.35, 0.55, 0.45), 0.4, 0.2)
	_box(self, Vector3(2.0, 2.6, 0.2), Vector3(0, 1.3, -5.0), door_mat, false)
	var stair_sign := Label3D.new()
	stair_sign.text = "STAIRS DOWN"
	stair_sign.font_size = 96
	stair_sign.pixel_size = 0.008
	stair_sign.position = Vector3(0, 3.1, -4.8)
	stair_sign.modulate = Color(0.6, 1.0, 0.8)
	add_child(stair_sign)

	# Jump-off marker at south gap (outside edge)
	var jump_sign := Label3D.new()
	jump_sign.text = "JUMP OFF (GLIDE)"
	jump_sign.font_size = 96
	jump_sign.pixel_size = 0.008
	jump_sign.position = Vector3(0, 2.0, h - 0.6)
	jump_sign.rotation.y = PI
	jump_sign.modulate = Color(1.0, 0.85, 0.3)
	add_child(jump_sign)

	# Cover blocks (code props)
	_box(self, Vector3(2.0, 1.2, 1.2), Vector3(-8, 0.6, 4), _mat(Color(0.30, 0.28, 0.26)), true)
	_box(self, Vector3(2.0, 1.2, 1.2), Vector3(8, 0.6, 4), _mat(Color(0.30, 0.28, 0.26)), true)
	_box(self, Vector3(1.4, 1.0, 2.2), Vector3(-6, 0.5, -1), _mat(Color(0.26, 0.30, 0.28)), true)
	_box(self, Vector3(1.4, 1.0, 2.2), Vector3(6, 0.5, -1), _mat(Color(0.26, 0.30, 0.28)), true)

	# Roof lights
	for lp in [Vector3(-10, 6.0, -10), Vector3(10, 6.0, -10), Vector3(-10, 6.0, 10), Vector3(10, 6.0, 10), Vector3(0, 8.0, 0)]:
		_porch_lights.append(_light(self, lp, Color(0.85, 0.9, 1.0), 2.0, 24.0))
	# Red warning glow near jump-off
	_porch_lights.append(_light(self, Vector3(0, 3.0, h - 2.0), Color(1.0, 0.45, 0.25), 1.4, 10.0))

	# Markers for prompts / logic
	var stairs_marker := Node3D.new()
	stairs_marker.name = "RoofStairs"
	stairs_marker.position = Vector3(0, 0, -4.5)
	add_child(stairs_marker)
	var jump_marker := Node3D.new()
	jump_marker.name = "RoofJumpOff"
	jump_marker.position = Vector3(0, 0, h - 1.0)
	add_child(jump_marker)


func _spawn_openclaw_boss() -> void:
	if boss != null and boss.is_alive():
		return
	var b := Boss.new()
	b.game = self
	b.position = Vector3(0, 0, 2.0)
	b.kind = "openclaw"
	b.boss_name = "OPENCLAW"
	add_child(b)
	b.setup_openclaw()
	b.died.connect(_on_boss_died)
	boss = b
	_boss_label.text = b.boss_name
	_boss_box.visible = true
	_update_hud_all()


func _roof_openclaw_defeated() -> void:
	_roof_cleared = true
	_show_banner("OPENCLAW SLAIN!  GLIDE UNLOCKED")
	_show_cutscene("OPENCLAW SLAIN — THE ROOF IS YOURS")
	unlock_power("glide")
	_say_dialogue("oc-2-08", true)
	save_data["roof_cleared"] = true
	GameSave.write_save(save_data)
	_update_hud_all()


func _roof_tick(_delta: float) -> void:
	if player == null:
		return
	var stairs := get_node_or_null("RoofStairs") as Node3D
	var jump := get_node_or_null("RoofJumpOff") as Node3D
	var boss_alive := boss != null and boss.is_alive()

	# Physical fall off the roof: if cleared, glide/jump to street; if not, respawn on roof.
	if player.global_position.y < -6.0:
		if _roof_cleared or bool(save_data.get("roof_cleared", false)):
			_roof_jump_off()
		else:
			player.global_position = Vector3(0, 1.0, -2.0)
			player.velocity = Vector3.ZERO
		return

	if boss_alive:
		# During fight: stairs available as an exit route.
		if stairs != null and player.global_position.distance_to(stairs.global_position) < TowerData.DOOR_RANGE:
			_show_prompt("STAIRS DOWN  [E]", "roof_stairs")
			return
		if _prompt_action == "roof_stairs":
			_hide_prompt()
		return

	# After defeat: offer jump-off or stairs.
	if jump != null and player.global_position.distance_to(jump.global_position) < TowerData.DOOR_RANGE:
		_show_prompt("JUMP OFF TO STREET (HOLD G TO GLIDE)  [E]", "roof_jump")
		return
	if stairs != null and player.global_position.distance_to(stairs.global_position) < TowerData.DOOR_RANGE:
		_show_prompt("STAIRS DOWN TO TOWER  [E]", "roof_stairs")
		return
	if _prompt_action == "roof_jump" or _prompt_action == "roof_stairs":
		_hide_prompt()


func _build_track_course() -> void:
	# Drivable course (v1.16.0 base, v1.21.0 drivable car, v1.26.0 C1/C2):
	# coherent rectangular loop course + track tutorial grants car skill.
	var h := arena_half
	var ground_mat := _mat(Color(0.16, 0.18, 0.14))
	_box(self, Vector3(h * 2, 0.2, h * 2), Vector3(0, 0.05, 0), ground_mat, false)
	# Boundary walls
	var wall_mat := _mat(Color(0.20, 0.22, 0.24))
	_box(self, Vector3(h * 2, 2.0, 0.4), Vector3(0, 1.0, -h), wall_mat, true)
	_box(self, Vector3(h * 2, 2.0, 0.4), Vector3(0, 1.0, h), wall_mat, true)
	_box(self, Vector3(0.4, 2.0, h * 2), Vector3(-h, 1.0, 0), wall_mat, true)
	_box(self, Vector3(0.4, 2.0, h * 2), Vector3(h, 1.0, 0), wall_mat, true)

	var sign := Label3D.new()
	sign.text = "RACE TRACK\nDRIVE THE SANREMO\n(TUTORIAL: DRIVE ONE LAP)"
	sign.font_size = 80
	sign.pixel_size = 0.01
	sign.position = Vector3(0, 4.0, -10)
	sign.modulate = Color(1.0, 0.85, 0.2)
	add_child(sign)

	# C1: coherent loop. Straight north-south legs on east/west, curves at corners.
	var start_finish := _kilnz_instance("res://models/swap/track_start_finish.glb", self, Vector3(0, 0, 20))
	if start_finish != null:
		start_finish.name = "TrackStartFinish"
	var gantry := _kilnz_instance("res://models/swap/track_gokart_gantry.glb", self, Vector3(0, 0, 20))
	if gantry != null:
		gantry.name = "TrackGantry"
	var arch := _kilnz_instance("res://models/swap/track_checkpoint_arch.glb", self, Vector3(0, 0, 8))
	if arch != null:
		arch.name = "TrackCheckpointArch"
	# East straight leg (northbound)
	for i in range(2):
		var z := 4.0 - 24.0 * i
		var e := _kilnz_instance("res://models/swap/track_straight.glb", self, Vector3(20, 0, z))
		if e != null:
			e.name = "TrackEast%d" % i if i > 0 else "TrackStraight"
			e.rotation.y = PI / 2.0
	# West straight leg (southbound)
	for i in range(2):
		var z := 4.0 - 24.0 * i
		var w := _kilnz_instance("res://models/swap/track_straight.glb", self, Vector3(-20, 0, z))
		if w != null:
			w.name = "TrackWest%d" % i
			w.rotation.y = PI / 2.0
	# North connectors
	var n_curve_e := _kilnz_instance("res://models/swap/track_curve.glb", self, Vector3(20, 0, -36))
	if n_curve_e != null:
		n_curve_e.name = "TrackCurve"
		n_curve_e.rotation.y = PI / 2.0
	var n_curve_w := _kilnz_instance("res://models/swap/track_curve.glb", self, Vector3(-20, 0, -36))
	if n_curve_w != null:
		n_curve_w.name = "TrackNorthCurveW"
		n_curve_w.rotation.y = 0.0
	var n_mid := _kilnz_instance("res://models/swap/track_straight.glb", self, Vector3(0, 0, -36))
	if n_mid != null:
		n_mid.name = "TrackNorthMid"
	# South connectors
	var s_curve_e := _kilnz_instance("res://models/swap/track_curve.glb", self, Vector3(20, 0, 28))
	if s_curve_e != null:
		s_curve_e.name = "TrackSouthCurveE"
		s_curve_e.rotation.y = PI
	var s_curve_w := _kilnz_instance("res://models/swap/track_curve.glb", self, Vector3(-20, 0, 28))
	if s_curve_w != null:
		s_curve_w.name = "TrackSouthCurveW"
		s_curve_w.rotation.y = -PI / 2.0
	# Center features on the infield / middle
	var bridge := _kilnz_instance("res://models/swap/track_bridge.glb", self, Vector3(0, 0, -20))
	if bridge != null:
		bridge.name = "TrackBridge"
	var slope := _kilnz_instance("res://models/swap/track_slope.glb", self, Vector3(0, 0, -4))
	if slope != null:
		slope.name = "TrackSlope"
	var chicane := _kilnz_instance("res://models/swap/track_chicane.glb", self, Vector3(-20, 0, -8))
	if chicane != null:
		chicane.name = "TrackChicane"
		chicane.rotation.y = PI / 2.0
	# Props
	var tyre1 := _kilnz_instance("res://models/swap/track_tyre_stack.glb", self, Vector3(3.5, 0, 20))
	if tyre1 != null:
		tyre1.name = "TrackTyreStack"
	var tyre2 := _kilnz_instance("res://models/swap/track_tyre_stack.glb", self, Vector3(-3.5, 0, 20))
	if tyre2 != null:
		tyre2.name = "TrackTyreStack2"
	var cone1 := _kilnz_instance("res://models/swap/track_bollard_cone.glb", self, Vector3(2.0, 0, 14))
	if cone1 != null:
		cone1.name = "TrackCone"
	var cone2 := _kilnz_instance("res://models/swap/track_bollard_cone.glb", self, Vector3(-2.0, 0, 14))
	if cone2 != null:
		cone2.name = "TrackCone2"
	# Entry marker near south end.
	var entry_sign := Label3D.new()
	entry_sign.text = "COURSE ENTRY — WALK IN, DRIVE THE SANREMO"
	entry_sign.font_size = 64
	entry_sign.pixel_size = 0.01
	entry_sign.position = Vector3(0, 2.5, h - 3.0)
	entry_sign.modulate = Color(0.7, 1.0, 0.8)
	add_child(entry_sign)
	# Lights
	for lp in [Vector3(-20, 6, -20), Vector3(20, 6, -20), Vector3(-20, 6, 20), Vector3(20, 6, 20), Vector3(0, 6, 0)]:
		_porch_lights.append(_light(self, lp, Color(1.0, 0.95, 0.85), 2.0, 30.0))
	# Simple collision for placed track props.
	for pc in [
		{"pos": Vector3(0, 0, 8), "size": Vector3(3.0, 2.0, 1.0)},
		{"pos": Vector3(0, 0, 20), "size": Vector3(2.0, 2.5, 1.2)},
		{"pos": Vector3(3.5, 0, 20), "size": Vector3(1.0, 1.0, 1.0)},
		{"pos": Vector3(-3.5, 0, 20), "size": Vector3(1.0, 1.0, 1.0)},
		{"pos": Vector3(2.0, 0, 14), "size": Vector3(0.5, 0.8, 0.5)},
		{"pos": Vector3(-2.0, 0, 14), "size": Vector3(0.5, 0.8, 0.5)},
	]:
		var pd: Dictionary = pc
		var ppos: Vector3 = pd["pos"]
		var psz: Vector3 = pd["size"]
		var pcol := _box(self, psz, ppos + Vector3(0, psz.y / 2.0, 0), _mat(Color(0.2, 0.2, 0.2)), true)
		pcol.mesh = null
	# exit marker
	var exit_sign := Label3D.new()
	exit_sign.text = "EXIT TRACK  [E]"
	exit_sign.font_size = 72
	exit_sign.pixel_size = 0.01
	exit_sign.position = Vector3(0, 2.2, 28)
	exit_sign.modulate = Color(0.6, 1.0, 0.8)
	add_child(exit_sign)
	var exit_marker := Node3D.new()
	exit_marker.name = "TrackExit"
	exit_marker.position = Vector3(0, 0, 28)
	add_child(exit_marker)

	# C2: entering the track tutorial grants car skill permanently.
	if not bool(save_data.get("car_skill", false)):
		save_data["car_skill"] = true
		var seen := save_data.get("tutorials_seen", []) as Array
		if not ("car_skill" in seen):
			seen.append("car_skill")
			save_data["tutorials_seen"] = seen
		GameSave.write_save(save_data)
		_show_banner("CAR SKILL LEARNED! Town driving/carjacking unlocked.")
		_say_dialogue("tr-2-02", true)
	else:
		GameSave.write_save(save_data)

	# Drivable Sanremo (track course).
	_build_track_car(Vector3(3.0, 0.0, 24.0))

func _fade_out_and_change_scene() -> void:
	_fade_to(1.0, 0.4)
	await get_tree().create_timer(0.45).timeout
	get_tree().change_scene_to_file("res://game.tscn")


func _fade_to(a: float, dur: float) -> void:
	if _fade_rect == null:
		return
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", a, dur)


# Interact prompt (E key / USE button): one label, one pending action.
func _show_prompt(text: String, action: String) -> void:
	if _prompt_label == null:
		return
	_prompt_label.text = text
	_prompt_label.visible = true
	_prompt_action = action
	if _interact_btn != null:
		_interact_btn.visible = touch_mode


func _hide_prompt() -> void:
	if _prompt_label != null:
		_prompt_label.visible = false
	_prompt_action = ""
	if _interact_btn != null:
		_interact_btn.visible = false


func _do_prompt_action() -> void:
	match _prompt_action:
		"enter_tower":
			_enter_tower()
		"exit_tower":
			_exit_tower()
		"enter_track":
			_enter_track()
		"exit_track":
			_exit_track()
		"enter_car":
			_enter_car()
		"enter_town_car":
			_enter_town_car()
		"exit_car":
			_exit_car()
		"enter_police":
			_enter_police_interior()
		"exit_police":
			_exit_police_interior()
		"event_supply":
			_start_event(Levels.EVENT_SUPPLY_INDEX)
		"event_cache":
			_start_event(Levels.EVENT_CACHE_INDEX)
		"enter_roof":
			_enter_roof()
		"enter_next_floor":
			_enter_next_floor()
		"roof_stairs":
			_exit_roof_stairs()
		"roof_jump":
			_roof_jump_off()


func _normalize_save() -> void:
	# v1.26.0: heal is built in; active skill defaults to heal.
	var powers := save_data.get("powers", []) as Array
	if not ("heal" in powers):
		powers.append("heal")
		save_data["powers"] = powers
	if not save_data.has("active_skill"):
		save_data["active_skill"] = "heal"
	if str(save_data.get("active_skill", "")) == "glide":
		save_data["active_skill"] = "heal"
	if not save_data.has("special_currency"):
		save_data["special_currency"] = 0
	if not save_data.has("special_currency_collected"):
		save_data["special_currency_collected"] = []
	if not save_data.has("tutorials_seen"):
		save_data["tutorials_seen"] = []
	if not save_data.has("car_skill"):
		save_data["car_skill"] = false
	# Ensure active skill is valid/unlocked.
	var active := str(save_data.get("active_skill", "heal"))
	if active != "heal" and not has_power(active):
		save_data["active_skill"] = "heal"


func has_power(id: String) -> bool:
	# Heal is built in from the start for all saves (v1.26.0 A17).
	if id == "heal":
		return true
	return id in (save_data.get("powers", []) as Array)


func unlock_power(id: String) -> void:
	var powers := save_data.get("powers", []) as Array
	if id in powers:
		return
	powers.append(id)
	save_data["powers"] = powers
	GameSave.write_save(save_data)
	if id == "glide" and player != null:
		player.glide_unlocked = true
	_show_banner("POWER UNLOCKED: " + id.to_upper())
	# A14/B2: first-unlock tutorial trigger (once).
	_maybe_show_power_tutorial(id)
	_update_hud_all()


func active_skill_id() -> String:
	var id := str(save_data.get("active_skill", "heal"))
	if id == "glide":
		id = "heal" # glide is separate, never the dynamic slot
	if not has_power(id):
		id = "heal"
	return id


func set_active_skill(id: String) -> void:
	if id == "glide":
		return
	if not has_power(id):
		_show_banner(String((Powers.DEFS.get(id, {}) as Dictionary).get("name", id)).to_upper() + " LOCKED")
		return
	save_data["active_skill"] = id
	GameSave.write_save(save_data)
	_update_skill_ui()


func _available_active_skills() -> Array:
	# Dynamic slot skills (glide excluded; it has its own button).
	var out: Array = []
	for id in ["heal", "fireball"]:
		if has_power(id):
			out.append(id)
	return out


func _cycle_active_skill() -> void:
	var skills := _available_active_skills()
	if skills.is_empty():
		return
	var cur := active_skill_id()
	var idx := skills.find(cur)
	var next_idx := (idx + 1) % skills.size()
	set_active_skill(str(skills[next_idx]))


func _spawn_special_pickups() -> void:
	# A13/B3: hidden one-time special currency.
	# Max special_upgrades: armor 0-3, power 0-3, luck 0-3 = 9 levels * 1 cost = 9 total.
	# Placements total exactly 9: town 5 + tower floor 1 2 (B3) + track 2 = 9. No more.
	var defs := []
	var layout := String(level.get("layout",""))
	if layout == "town":
		defs = [
			{"id":"sp_town_1","pos":Vector3(18,0.8,68)},
			{"id":"sp_town_2","pos":Vector3(-70,0.8,-18)},
			{"id":"sp_town_3","pos":Vector3(95,0.8,10)},
			{"id":"sp_town_4","pos":Vector3(10,0.8,-90)},
			{"id":"sp_town_5","pos":Vector3(-30,0.8,95)},
		]
	elif layout == "tower":
		# B3: only 2 total across tower (placed on floor 1). Exactly counted in total.
		if _tower_floor == 1:
			defs = [
				{"id":"sp_tower_1","pos":Vector3(-8,0.8,-8)},
				{"id":"sp_tower_2","pos":Vector3(8,0.8,8)},
			]
		else:
			defs = []
	elif layout == "track":
		defs = [
			{"id":"sp_track_1","pos":Vector3(-15,0.8,-30)},
			{"id":"sp_track_2","pos":Vector3(15,0.8,30)},
		]
	else:
		defs = []
	var collected: Array = save_data.get("special_currency_collected", []) as Array
	for d in defs:
		var id := str((d as Dictionary)["id"])
		if id in collected:
			continue
		var pos: Vector3 = (d as Dictionary)["pos"]
		var a := Area3D.new()
		a.name = "SpecialPickup_%s" % id
		var col := CollisionShape3D.new()
		var sh := SphereShape3D.new(); sh.radius = 0.9
		col.shape = sh
		a.add_child(col)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.25; sm.height = 0.5
		mi.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.9, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.2, 0.9, 1.0)
		mat.emission_energy_multiplier = 2.0
		mi.material_override = mat
		a.add_child(mi)
		a.position = pos
		add_child(a)
		a.body_entered.connect(func(body: Node) -> void:
			if body != player or not is_instance_valid(a):
				return
			var c: Array = save_data.get("special_currency_collected", []) as Array
			if id in c:
				a.queue_free()
				return
			c.append(id)
			save_data["special_currency_collected"] = c
			save_data["special_currency"] = int(save_data.get("special_currency", 0)) + 1
			GameSave.write_save(save_data)
			_show_banner("SPECIAL CURRENCY +1 (%d/%d)" % [int(save_data.get("special_currency",0)), 9])
			AudioGen.play_pickup(self)
			a.queue_free()
		)

func _setup_event_if_needed() -> void:
	var layout := String(level.get("layout",""))
	if layout == "event_cache":
		_event_cache_remaining = 3
		for i in range(3):
			var m := Area3D.new()
			m.name = "EventCache_%d" % i
			var col := CollisionShape3D.new()
			var sh := SphereShape3D.new()
			sh.radius = 1.2
			col.shape = sh
			m.add_child(col)
			var mesh := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.6,0.6,0.6)
			mesh.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1.0,0.85,0.2)
			mat.emission_enabled = true
			mat.emission = Color(1.0,0.8,0.2)
			mat.emission_energy_multiplier = 1.5
			mesh.material_override = mat
			m.add_child(mesh)
			var pos := Vector3(-8 + i * 8, 0.5, -6 + (i % 2) * 10)
			m.position = pos
			add_child(m)
			m.body_entered.connect(func(body: Node) -> void:
				if body == player and is_instance_valid(m):
					_event_cache_remaining -= 1
					_say_dialogue("ev-2-%02d" % (11 - _event_cache_remaining), true)  # ev-2-09/10/11 per cache
					AudioGen.play_pickup(self)
					m.queue_free()
					if _event_cache_remaining <= 0:
						_event_complete()
			)
		_show_banner("LOST CACHE: Find 3 markers")
		_say_dialogue("ev-2-07", true)
		_say_dialogue("ev-2-08", true)
	elif layout == "event_supply":
		_show_banner("SUPPLY RUN: Clear the zombies")
		_say_dialogue("ev-2-01", true)
		_say_dialogue("ev-2-02", true)
		_say_dialogue("ev-2-03", true)
		_say_dialogue("ev-2-04", true)


func _apply_event_return_if_needed() -> void:
	if String(level.get("layout","")) != "town":
		return
	var run := GameSave.launch_run
	if typeof(run) == TYPE_DICTIONARY and bool((run as Dictionary).get("event_return", false)):
		var x := float((run as Dictionary).get("spawn_x", 0.0))
		var y := float((run as Dictionary).get("spawn_y", 0.2))
		var z := float((run as Dictionary).get("spawn_z", 0.0))
		if player != null:
			player.global_position = Vector3(x, y, z)
		GameSave.launch_run = {}

func _event_tick() -> void:
	if state != "roam" or player == null:
		return
	# Event 1: talk to a person on the street (fixed trigger point)
	var e1 := Vector3(10, 0, 8)
	if player.global_position.distance_to(e1) < 3.0:
		_show_prompt("TALK TO LOCAL  [E]  (Supply Run event)", "event_supply")
		return
	elif _prompt_action == "event_supply":
		_hide_prompt()
	# Event 2: complete an action (inspect a marked cache crate)
	var e2 := Vector3(-20, 0, 20)
	if player.global_position.distance_to(e2) < 3.0:
		_show_prompt("INSPECT CACHE  [E]  (Lost Cache event)", "event_cache")
		return
	elif _prompt_action == "event_cache":
		_hide_prompt()


func _start_event(level_index: int) -> void:
	save_data["event_return_pos"] = {"x": player.global_position.x, "y": player.global_position.y, "z": player.global_position.z, "level": Levels.TOWN_INDEX}
	GameSave.write_save(save_data)
	GameSave.launch_level = level_index
	GameSave.launch_run = {}
	_fade_out_and_change_scene()


func _event_complete() -> void:
	if state == "complete":
		return
	state = "complete"
	# Reward and return to town where player left it.
	var reward := 25
	save_data["tokens"] = int(save_data.get("tokens", 0)) + reward
	save_data["special_currency"] = int(save_data.get("special_currency", 0)) + 1
	GameSave.write_save(save_data)
	var ret = save_data.get("event_return_pos", null)
	GameSave.launch_level = Levels.TOWN_INDEX
	var run := {}
	if typeof(ret) == TYPE_DICTIONARY:
		run["spawn_x"] = float((ret as Dictionary).get("x", 0.0))
		run["spawn_y"] = float((ret as Dictionary).get("y", 0.2))
		run["spawn_z"] = float((ret as Dictionary).get("z", 0.0))
		run["event_return"] = true
	GameSave.launch_run = run
	_show_banner("EVENT COMPLETE! +%d TOKENS +1 SPECIAL" % reward)
	if String(level.get("layout","")) == "event_supply":
		_say_dialogue("ev-2-05", true)
		_say_dialogue("ev-2-06", true)
	elif String(level.get("layout","")) == "event_cache":
		_say_dialogue("ev-2-12", true)
	_fade_out_and_change_scene()

func _maybe_show_level_tutorial() -> void:
	var seen := save_data.get("tutorials_seen", []) as Array
	var key := "level_%d" % level_index
	if key in seen:
		return
	var msg := ""
	match level_index:
		0:
			msg = "TUTORIAL: Move WASD/stick. FIRE shoots. Hold H/SKILL to HEAL. SET SKILL picks active skill."
		1:
			msg = "TUTORIAL: Reload with R/RELOAD. Watch your ammo."
		2:
			msg = "TUTORIAL: Use cover. Pick up tokens after kills."
		3:
			msg = "TUTORIAL: Stronger zombies ahead. Keep moving."
		4:
			msg = "TUTORIAL: Clear the road. After this, free roam unlocks."
		_:
			if String(level.get("layout","")) == "tower":
				key = "tower_intro"
				if key in seen:
					return
				msg = "TUTORIAL: Clear the floor, then use the next-floor door."
			elif String(level.get("layout","")) == "track":
				key = "track_intro"
				if key in seen:
					return
				msg = "TUTORIAL: Drive the Sanremo. WASD/stick to drive, E/USE to exit."
			elif String(level.get("layout","")) == "town":
				key = "town_intro"
				if key in seen:
					return
				msg = "TUTORIAL: Explore La Jara. Move with stick/WASD. FIRE shoots. USE/E interacts. Tap minimap to set waypoint. Tower/Track may download packs."
			else:
				return
	seen.append(key)
	save_data["tutorials_seen"] = seen
	GameSave.write_save(save_data)
	_show_banner(msg)

func _maybe_show_power_tutorial(id: String) -> void:
	# B2/A14: fire once on first unlock.
	var seen := save_data.get("tutorials_seen", []) as Array
	var key := "power_%s" % id
	if key in seen:
		return
	seen.append(key)
	save_data["tutorials_seen"] = seen
	GameSave.write_save(save_data)
	match id:
		"fireball":
			_show_banner("FIREBALL UNLOCKED! Set it as active skill, then tap/hold SKILL (F).")
		"glide":
			_show_banner("GLIDE UNLOCKED! Hold GLIDE (G / button) while falling.")
		"heal":
			_show_banner("HEAL READY. Hold SKILL (H) to slowly heal.")


# The superpowers system (v1.7.0): one entry point for every power.
# A power only fires when it is unlocked (earned by clearing content)
# and off cooldown. Each power id is also its input action name.
func _use_power(id: String) -> void:
	if state != "wave" and state != "roam" and state != "tower" and state != "roof":
		return
	if id == "heal":
		# Heal is a hold skill; handled by _tick_heal/_heal_hold.
		_heal_hold = true
		return
	if float(_power_cds.get(id, 0.0)) > 0.0:
		return
	if not has_power(id):
		var nm := String((Powers.DEFS[id] as Dictionary).get("name", id)).to_upper()
		_show_banner(nm + " LOCKED — " + Powers.unlock_hint(id))
		return
	_power_cds[id] = Powers.cooldown(id)
	match id:
		"fireball":
			_throw_fireball()
		"heal":
			_heal_hold = true
		_:
			push_warning("No effect for power: " + id)


func _on_skill_button_down() -> void:
	_skill_btn_down = true
	if active_skill_id() == "heal":
		_heal_hold = true


func _on_skill_button_up() -> void:
	_skill_btn_down = false
	if active_skill_id() == "heal":
		_heal_hold = false


func _on_skill_button_pressed() -> void:
	# Press fires non-hold skills (fireball). Heal is handled by hold.
	var id := active_skill_id()
	if id == "heal":
		return
	_use_power(id)


func _update_skill_ui() -> void:
	var id := active_skill_id()
	var nm := String((Powers.DEFS.get(id, {}) as Dictionary).get("name", id)).to_upper()
	if _fireball_btn != null:
		_fireball_btn.text = "SKILL: %s" % nm
	if _skill_set_btn != null:
		_skill_set_btn.text = "SET SKILL"


func _throw_fireball() -> void:
	var fb := Fireball.new()
	fb.game = self
	fb.position = player.global_position + Vector3(0, 1.5, 0)
	fb.dir = -player.camera.global_transform.basis.z
	add_child(fb)
	AudioGen.play_shotgun(self)


# Boss cutscenes (v1.7.0): letterbox bars + a caption card before and
# after a boss. Skippable with jump; the game keeps running underneath.
func _show_cutscene(caption: String) -> void:
	_cutscene_top.visible = true
	_cutscene_bottom.visible = true
	_cutscene_caption.text = caption
	_cutscene_caption.visible = true
	_cutscene_t = 2.5


func _hide_cutscene() -> void:
	_cutscene_t = 0.0
	_cutscene_top.visible = false
	_cutscene_bottom.visible = false
	_cutscene_caption.visible = false


func _open_map() -> void:
	_hide_panel(_pause_panel)
	_show_panel(_map_overlay)
	if _map_view != null:
		_map_view.queue_redraw()


func _close_map() -> void:
	_hide_panel(_map_overlay)
	_show_panel(_pause_panel)
	_set_mouse_captured(false)
	get_tree().paused = true
	AudioGen.play_horn(self)


# ---------------------------------------------------------------- combat

func fire_shot(shooter: Player, origin: Vector3, dir: Vector3, weapon: Dictionary) -> void:
	var pellets := int(weapon["pellets"])
	var spread := float(weapon["spread"])
	var range_m := float(weapon["range"])
	var damage := float(weapon["damage"])
	var up := Vector3.UP
	var right := dir.cross(up)
	if right.length() < 0.01:
		right = Vector3.RIGHT
	right = right.normalized()
	var up2 := right.cross(dir).normalized()
	for p in range(pellets):
		var pdir: Vector3 = dir
		if pellets > 1 or spread > 0.001:
			pdir = (dir + right * _rng.randf_range(-spread, spread)
				+ up2 * _rng.randf_range(-spread, spread)).normalized()
		_hit_scan(origin, pdir, range_m, damage)


func _hit_scan(origin: Vector3, dir: Vector3, range_m: float, damage: float) -> void:
	var best: Zombie = null
	var best_dist := range_m
	var best_head := false
	var best_point := Vector3.ZERO
	for z in zombies:
		if not (z as Zombie).is_alive():
			continue
		var center: Vector3 = (z as Zombie).global_position + Vector3(0, 1.0, 0)
		var to_z: Vector3 = center - origin
		var along := to_z.dot(dir)
		if along <= 0.0 or along > best_dist:
			continue
		var closest: Vector3 = origin + dir * along
		var perp := (center - closest).length()
		if perp < 0.9:
			best = z
			best_dist = along
			best_point = closest
			var hh := (z as Zombie).head_height()
			best_head = closest.y >= hh - 0.35 and closest.y <= hh + 0.25
	# The boss is a tall vertical bulk: a sphere around its chest, with a
	# headshot band at its crown. Zombies use the narrow center-line test.
	var best_boss: Boss = null
	var best_boss_dist := range_m
	var best_boss_head := false
	var best_boss_point := Vector3.ZERO
	if boss != null and boss.is_alive():
		var center_b: Vector3 = boss.global_position + Vector3(0, 1.1 * boss.scale.y, 0)
		var to_b: Vector3 = center_b - origin
		var along_b := to_b.dot(dir)
		if along_b > 0.0 and along_b <= best_boss_dist:
			var closest_b: Vector3 = origin + dir * along_b
			if (center_b - closest_b).length() < 1.3 * boss.scale.y:
				best_boss = boss
				best_boss_dist = along_b
				best_boss_point = closest_b
				best_boss_head = closest_b.y >= boss.head_height() - 0.5
	# 1.29.0: SPECIAL Power track boosts player-dealt weapon damage.
	var power_lvl := int((save_data.get("special_upgrades", {}) as Dictionary).get("power", 0))
	var final_damage := damage * (1.0 + 0.12 * float(clampi(power_lvl, 0, 3)))
	if best_boss != null and (best == null or best_boss_dist < best_dist):
		var died_boss: bool = best_boss.take_damage(final_damage, best_boss_head)
		AudioGen.play_hit(self)
		_spawn_hit_spark(best_boss_point)
		if died_boss:
			pass  # Score/tokens handled in _on_boss_died via signal.
		return
	if best != null:
		var died_now: bool = best.take_damage(final_damage, best_head)
		AudioGen.play_hit(self)
		_spawn_hit_spark(best_point)
		if died_now:
			pass  # Score/tokens handled in _on_zombie_died via signal.


func _spawn_hit_spark(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = int(10 * GameOptions.particle_scale())
	p.lifetime = 0.35
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector3(0, 1, 0)
	p.spread = 60.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -9, 0)
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.12
	p.color = Color(0.6, 0.1, 0.05)
	p.position = pos
	add_child(p)
	p.emitting = true
	var t := get_tree().create_timer(1.0)
	t.timeout.connect(p.queue_free)


func _on_zombie_died(z: Zombie) -> void:
	zombies.erase(z)
	kills += 1
	score += z.score_value
	if String(level["layout"]) == "town":
		_noise = minf(100.0, _noise + 6.0)
	if z.token_min > 0:
		var n := _rng.randi_range(z.token_min, z.token_max)
		# A13: luck track gives small extra token chance.
		var luck := int((save_data.get("special_upgrades", {}) as Dictionary).get("luck", 0))
		if luck > 0 and _rng.randf() < 0.12 * float(luck):
			n += 1
		for i in range(n):
			var off := Vector3(_rng.randf_range(-0.8, 0.8), 0, _rng.randf_range(-0.8, 0.8))
			spawn_token(z.global_position + off, 1)
	_update_hud_all()


func spawn_token(pos: Vector3, value: int) -> void:
	var t := Token.new()
	t.game = self
	t.value = value
	t.position = Vector3(pos.x, 0.4, pos.z)
	add_child(t)
	t.collected.connect(_on_token_collected)


func _on_token_collected(t: Token) -> void:
	save_data["tokens"] = int(save_data["tokens"]) + t.value
	GameSave.write_save(save_data)
	_update_hud_all()


# ---------------------------------------------------------------- upgrades & shop

func buy_upgrade(id: String) -> bool:
	var item: Dictionary = {}
	for it in ShopPanel.SHOP:
		if it["id"] == id:
			item = it
			break
	if item.is_empty():
		return false
	var lvl := upgrade_level(id)
	if lvl >= int(item["max"]):
		return false
	var cost := int(float(item["base"]) * pow(float(item["mult"]), lvl))
	if int(save_data["tokens"]) < cost:
		return false
	save_data["tokens"] = int(save_data["tokens"]) - cost
	(save_data["upgrades"] as Dictionary)[id] = lvl + 1
	GameSave.write_save(save_data)
	apply_upgrade(id)
	return true


func buy_avatar(kind: String, idx: int) -> bool:
	var av: Dictionary = save_data["avatar"]
	var costs: Array = ShopPanel.OUTFIT_COSTS if kind == "outfit" else (ShopPanel.ARM_COSTS if kind == "arms" else ShopPanel.HAT_COSTS)
	var owned_key := "outfits_owned" if kind == "outfit" else ("arms_owned" if kind == "arms" else "hats_owned")
	var owned: Array = av[owned_key]
	if not (idx in owned):
		var cost: int = costs[idx]
		if int(save_data["tokens"]) < cost:
			return false
		save_data["tokens"] = int(save_data["tokens"]) - cost
		owned.append(idx)
	av[kind] = idx
	GameSave.write_save(save_data)
	player.apply_avatar(int(av["outfit"]), int(av["hat"]))
	if kind == "arms":
		player.apply_arms(idx)
	return true


func apply_upgrade(id: String) -> void:
	match id:
		"health", "speed", "regen":
			_apply_player_stats()
		"pistol_damage", "pistol_rate", "pistol_mag", "pistol_reload", "shotgun_unlock", "shotgun_damage", "shotgun_rate", "shotgun_mag", "shotgun_reload", "smg_unlock", "smg_damage", "smg_rate", "smg_mag", "smg_reload", "rifle_unlock", "rifle_damage", "rifle_rate", "rifle_mag", "rifle_reload", "sniper_unlock", "sniper_damage", "sniper_rate", "sniper_mag", "sniper_reload", "ak_unlock", "ak_damage", "ak_rate", "ak_mag", "ak_reload":
			player.rebuild_weapons()
		"turret":
			_build_turret()
		"electric":
			_build_electric()
		"mines":
			_build_mines()
		"repair":
			_repair_fence()
		"fence":
			for seg in fence_segments:
				var s: Dictionary = seg
				if bool(s["alive"]):
					s["max_hp"] = float(s["max_hp"]) + 60.0
					s["hp"] = float(s["hp"]) + 60.0
		"spikes":
			_build_spikes()
		"porch":
			_apply_porch()
		"barbed":
			pass  # Zombies read the level live while chewing the fence.


# ---------------------------------------------------------------- save / run

func _autosave_run() -> void:
	if state == "over" or state == "complete":
		return
	save_data["run"] = {
		"level": level_index, "wave": wave, "score": score, "kills": kills,
		"health": player.health if player != null else 100.0,
		"weapon_index": player.weapon_index if player != null else 0,
	}
	GameSave.write_save(save_data)


func _clear_run() -> void:
	save_data["run"] = null
	GameSave.write_save(save_data)


func on_player_damaged() -> void:
	_flash_damage()
	if bool(GameOptions.getv("vibration", true)):
		Input.vibrate_handheld(90)


func _on_player_died() -> void:
	state = "over"
	_clear_run()
	_over_stats.text = "YOU DIED\n\n%s — Wave %d\nScore: %d   Kills: %d   Tokens: %d" % [
		String(level["name"]), wave, score, kills, int(save_data["tokens"])]
	_show_panel(_over_panel)
	_set_mouse_captured(false)
	get_tree().paused = true


# ---------------------------------------------------------------- HUD

func _style(bg: Color, border: Color, radius: int = 12, border_w: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _ignore(c: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _hlabel(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _hbutton(text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color("e8f5d8"))
	b.add_theme_stylebox_override("normal", _style(Color("16210f"), Color("7ac74f")))
	b.add_theme_stylebox_override("hover", _style(Color("1e2d14"), Color("39ff6a")))
	b.add_theme_stylebox_override("pressed", _style(Color("0f2a12"), Color("39ff6a")))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.layer = 10
	add_child(hud)
	var keys := PauseKeys.new()
	keys.game = self
	hud.add_child(keys)
	# Damage flash.
	_flash = ColorRect.new()
	_flash.color = Color(0.8, 0.05, 0.05, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_flash)
	# Crosshair.
	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ch := ColorRect.new()
	ch.color = Color(0.9, 1.0, 0.85, 0.9)
	ch.size = Vector2(18, 3)
	ch.position = Vector2(-9, -1.5)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.add_child(ch)
	var cv := ColorRect.new()
	cv.color = Color(0.9, 1.0, 0.85, 0.9)
	cv.size = Vector2(3, 18)
	cv.position = Vector2(-1.5, -9)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.add_child(cv)
	hud.add_child(_crosshair)
	# Top-left status.
	var tl := VBoxContainer.new()
	tl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tl.position = Vector2(16, 12)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(tl)
	_wave_label = _hlabel("WAVE 1", 30, Color("39ff6a"))
	tl.add_child(_wave_label)
	_left_label = _hlabel("ZOMBIES: 0", 22, Color("e8f5d8"))
	tl.add_child(_left_label)
	_score_label = _hlabel("SCORE 0   KILLS 0", 22, Color("e8f5d8"))
	tl.add_child(_score_label)
	# Town-clear meter + Noise bar (Saints Row territory/notoriety).
	# Only visible in the free-roam town.
	var is_town := String(level["layout"]) == "town"
	_town_label = _hlabel("TOWN CLEAR 0% — 0/8 DISTRICTS", 20, Color(1.0, 0.78, 0.15))
	tl.add_child(_town_label)
	var noise_row := HBoxContainer.new()
	noise_row.add_theme_constant_override("separation", 8)
	noise_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_noise_label = _hlabel("NOISE 0", 20, Color("ff9a3d"))
	noise_row.add_child(_noise_label)
	_noise_bar = ProgressBar.new()
	_noise_bar.min_value = 0
	_noise_bar.max_value = 100
	_noise_bar.value = 0
	_noise_bar.custom_minimum_size = Vector2(180, 20)
	_noise_bar.show_percentage = false
	_noise_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_noise_bar.add_theme_stylebox_override("background", _style(Color(0.08, 0.08, 0.08), Color("3a4a33"), 6, 1))
	_noise_bar.add_theme_stylebox_override("fill", _style(Color("ff7a1a"), Color("ff7a1a"), 6, 0))
	noise_row.add_child(_noise_bar)
	tl.add_child(noise_row)
	_town_label.visible = is_town
	noise_row.visible = is_town
	# Top-right: tokens, view, pause.
	var tr := HBoxContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.position = Vector2(-16, 12)
	tr.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tr.add_theme_constant_override("separation", 10)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(tr)
	_tokens_label = _hlabel("TOKENS 0", 26, Color(1.0, 0.78, 0.15))
	tr.add_child(_tokens_label)
	_view_btn = _hbutton("VIEW: 1ST", 20)
	_view_btn.custom_minimum_size = Vector2(150, 48)
	_view_btn.pressed.connect(cycle_view)
	tr.add_child(_view_btn)
	_pause_btn = _hbutton("II", 22)
	_pause_btn.custom_minimum_size = Vector2(64, 48)
	_pause_btn.pressed.connect(toggle_pause)
	tr.add_child(_pause_btn)
	# Bottom-left: health.
	var bl := VBoxContainer.new()
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.position = Vector2(16, -84)
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bl)
	_health_text = _hlabel("HEALTH 100", 22, Color("e8f5d8"))
	bl.add_child(_health_text)
	_health_bar = ProgressBar.new()
	_health_bar.min_value = 0
	_health_bar.max_value = 100
	_health_bar.value = 100
	_health_bar.custom_minimum_size = Vector2(340, 26)
	_health_bar.show_percentage = false
	_health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_bar.add_theme_stylebox_override("background", _style(Color(0.08, 0.08, 0.08), Color("3a4a33"), 6, 1))
	_health_bar.add_theme_stylebox_override("fill", _style(Color("39c94f"), Color("39c94f"), 6, 0))
	bl.add_child(_health_bar)
	# Bottom-right: weapon + ammo.
	var br := VBoxContainer.new()
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.position = Vector2(-16, -84)
	br.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(br)
	_weapon_label = _hlabel("PISTOL", 22, Color("9db38a"))
	_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	br.add_child(_weapon_label)
	_ammo_label = _hlabel("12 / 12", 34, Color("e8f5d8"))
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	br.add_child(_ammo_label)
	# Wave banner.
	_banner = _hlabel("", 56, Color("39ff6a"))
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_left = 40
	_banner.offset_right = -40
	_banner.offset_top = 90
	_banner.offset_bottom = 190
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.modulate.a = 0.0
	hud.add_child(_banner)
	# KZED 104.7 radio overlay (text; no fake TTS audio)
	_radio_label = _hlabel("", 20, Color("ffd966"))
	_radio_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_radio_label.offset_left = 20
	_radio_label.offset_right = -20
	_radio_label.offset_top = -170
	_radio_label.offset_bottom = -90
	_radio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_radio_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_radio_label.visible = false
	hud.add_child(_radio_label)
	_radio_toggle_btn = Button.new()
	_radio_toggle_btn.text = "RADIO: ON"
	_radio_toggle_btn.position = Vector2(10, 210)
	_radio_toggle_btn.size = Vector2(110, 34)
	_radio_toggle_btn.pressed.connect(_toggle_radio)
	hud.add_child(_radio_toggle_btn)
	# Power slots (bottom-center): one slot per power in the system,
	# built from Powers.DEFS so a new power adds its own slot.
	_power_slots = VBoxContainer.new()
	_power_slots.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_power_slots.position = Vector2(-640, -70)
	_power_slots.size = Vector2(1280, 60)
	_power_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_power_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_power_slots)
	for id in Powers.ids():
		var pl := _hlabel("", 20, Color("ff9a3d"))
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_power_slots.add_child(pl)
		_power_slot_labels[id] = pl
	# Minimap (top-right, town only) + the current street name under it.
	_minimap = TownMinimap.new()
	_minimap.game = self
	_minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimap.position = Vector2(-216, 72)
	_minimap.size = Vector2(200, 200)
	_minimap.visible = String(level["layout"]) == "town"
	hud.add_child(_minimap)
	_street_label = _hlabel("MAIN STREET", 16, Color("cfe8c0"))
	_street_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_street_label.position = Vector2(-216, 276)
	_street_label.size = Vector2(200, 24)
	_street_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_street_label.visible = String(level["layout"]) == "town"
	hud.add_child(_street_label)
	_waypoint_label = _hlabel("", 16, Color(1.0, 0.9, 0.2))
	_waypoint_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_waypoint_label.position = Vector2(-220, 76)
	_waypoint_label.size = Vector2(440, 24)
	_waypoint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_waypoint_label.visible = false
	hud.add_child(_waypoint_label)
	# Boss cutscene letterbox + caption (hidden until a boss moment).
	_cutscene_top = ColorRect.new()
	_cutscene_top.color = Color(0, 0, 0, 1)
	_cutscene_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_cutscene_top.custom_minimum_size = Vector2(0, 90)
	_cutscene_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutscene_top.visible = false
	hud.add_child(_cutscene_top)
	_cutscene_bottom = ColorRect.new()
	_cutscene_bottom.color = Color(0, 0, 0, 1)
	_cutscene_bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_cutscene_bottom.custom_minimum_size = Vector2(0, 90)
	_cutscene_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutscene_bottom.visible = false
	hud.add_child(_cutscene_bottom)
	_cutscene_caption = _hlabel("", 40, Color("e8f5d8"))
	_cutscene_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cutscene_caption.position = Vector2(0, -110)
	_cutscene_caption.size = Vector2(1280, 60)
	_cutscene_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cutscene_caption.visible = false
	hud.add_child(_cutscene_caption)
	# Pause-menu map overlay (Saints Row pause map).
	_map_overlay = _panel_center(Vector2(1020, 640))
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 10)
	_map_overlay.add_child(mvb)
	var mt := _hlabel("LA JARA — TOWN MAP", 32, Color("39ff6a"))
	mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mvb.add_child(mt)
	_map_view = TownMinimap.new()
	_map_view.game = self
	_map_view.big = true
	_map_view.custom_minimum_size = Vector2(980, 470)
	mvb.add_child(_map_view)
	var mlegend := _hlabel("GREEN YOU  •  RED ZOMBIES  •  TEAL TOWER (OPENCODE INC)  •  BROWN SHACK  •  GOLD TRACK LOT", 16, Color("9db38a"))
	mlegend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mvb.add_child(mlegend)
	var mclose := _hbutton("CLOSE MAP", 22)
	mclose.custom_minimum_size = Vector2(240, 56)
	mclose.pressed.connect(_close_map)
	mvb.add_child(mclose)
	_hide_panel(_map_overlay)
	# Boss health bar, top-center, hidden until Gorethax rises.
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.position = Vector2(-300, 8)
	_boss_box.custom_minimum_size = Vector2(600, 60)
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	hud.add_child(_boss_box)
	_boss_label = _hlabel("GORETHAX", 26, Color("ff5040"))
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_label)
	_boss_bar = ProgressBar.new()
	_boss_bar.min_value = 0
	_boss_bar.max_value = 2000
	_boss_bar.value = 2000
	_boss_bar.custom_minimum_size = Vector2(600, 24)
	_boss_bar.show_percentage = false
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_theme_stylebox_override("background", _style(Color(0.08, 0.02, 0.02), Color("5a2a2a"), 6, 1))
	_boss_bar.add_theme_stylebox_override("fill", _style(Color("c02020"), Color("c02020"), 6, 0))
	_boss_box.add_child(_boss_bar)
	# Touch controls.
	_joy_base = Panel.new()
	_joy_base.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.35), 75, 2))
	_joy_base.size = Vector2(150, 150)
	_joy_base.visible = false
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_joy_base)
	_joy_knob = Panel.new()
	_joy_knob.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, 0.25), Color(1, 1, 1, 0.6), 32, 2))
	_joy_knob.size = Vector2(64, 64)
	_joy_knob.visible = false
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_joy_knob)
	_fire_btn = _hbutton("FIRE", 24)
	_fire_btn.custom_minimum_size = Vector2(120, 120)
	_fire_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_fire_btn.position = Vector2(-140, -260)
	_fire_btn.button_down.connect(func() -> void: _fire_held = true)
	_fire_btn.button_up.connect(func() -> void: _fire_held = false)
	_fire_btn.visible = touch_mode
	hud.add_child(_fire_btn)
	_reload_btn = _hbutton("RELOAD", 18)
	_reload_btn.custom_minimum_size = Vector2(110, 56)
	_reload_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_reload_btn.position = Vector2(-140, -330)
	_reload_btn.pressed.connect(func() -> void: player.start_reload())
	_reload_btn.visible = touch_mode
	hud.add_child(_reload_btn)
	_jump_btn = _hbutton("JUMP", 18)
	_jump_btn.custom_minimum_size = Vector2(110, 56)
	_jump_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_jump_btn.position = Vector2(-270, -260)
	_jump_btn.pressed.connect(func() -> void:
		if player.is_on_floor():
			player.velocity.y = Player.JUMP_VELOCITY
	)
	_jump_btn.visible = touch_mode
	hud.add_child(_jump_btn)
	_weapon_btn = _hbutton("WPN", 18)
	_weapon_btn.custom_minimum_size = Vector2(110, 56)
	_weapon_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_weapon_btn.position = Vector2(-270, -330)
	_weapon_btn.pressed.connect(func() -> void:
		if player.weapons.size() > 1:
			player.switch_weapon((player.weapon_index + 1) % player.weapons.size())
	)
	_weapon_btn.visible = touch_mode
	hud.add_child(_weapon_btn)
	_interact_btn = _hbutton("USE", 18)
	_interact_btn.custom_minimum_size = Vector2(110, 56)
	_interact_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_interact_btn.position = Vector2(-400, -260)
	_interact_btn.pressed.connect(func() -> void: _interact_pressed = true)
	_interact_btn.visible = false
	hud.add_child(_interact_btn)
	# A16/A17: one dynamic skill button for the active skill (heal/fireball/...).
	# Only 1 skill active at a time. Glide is separate (hold) once unlocked.
	_fireball_btn = _hbutton("SKILL: HEAL", 18)
	_fireball_btn.custom_minimum_size = Vector2(150, 56)
	_fireball_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_fireball_btn.position = Vector2(-440, -330)
	_fireball_btn.button_down.connect(_on_skill_button_down)
	_fireball_btn.button_up.connect(_on_skill_button_up)
	_fireball_btn.pressed.connect(_on_skill_button_pressed)
	_fireball_btn.visible = touch_mode
	hud.add_child(_fireball_btn)
	_skill_set_btn = _hbutton("SET SKILL", 16)
	_skill_set_btn.custom_minimum_size = Vector2(110, 44)
	_skill_set_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skill_set_btn.position = Vector2(-560, -330)
	_skill_set_btn.pressed.connect(_cycle_active_skill)
	_skill_set_btn.visible = touch_mode
	hud.add_child(_skill_set_btn)
	_glide_btn = _hbutton("GLIDE", 18)
	_glide_btn.custom_minimum_size = Vector2(110, 56)
	_glide_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_glide_btn.position = Vector2(-400, -400)
	_glide_btn.button_down.connect(func() -> void: Input.action_press("glide"))
	_glide_btn.button_up.connect(func() -> void: Input.action_release("glide"))
	_glide_btn.visible = touch_mode
	hud.add_child(_glide_btn)
	_build_breather_panel()
	_build_pause_panel()
	_build_over_panel()
	_build_complete_panel()
	_shop = ShopPanel.new()
	_shop.game = self
	_shop.visible = false
	_shop.closed.connect(_close_shop)
	hud.add_child(_shop)
	_options = OptionsPanel.new()
	_options.visible = false
	_options.closed.connect(func() -> void:
		_options.visible = false
		_options_open = false
		if get_tree().paused:
			_pause_panel.visible = true
	)
	hud.add_child(_options)
	# Interact prompt (v1.11.0): bottom-center, shown near doors.
	_prompt_label = _hlabel("", 26, Color(1.0, 0.85, 0.3))
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.position = Vector2(-400, -190)
	_prompt_label.size = Vector2(800, 40)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.visible = false
	hud.add_child(_prompt_label)
	# Fade-to-black rect for door transitions (v1.11.0): added last so it
	# draws over everything. Starts black and fades in on every load;
	# door entries fade it back out before the scene change.
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 1)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_fade_rect)
	_fade_to(0.0, 0.6)


func _panel_center(min_size: Vector2) -> PanelContainer:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	p.add_theme_stylebox_override("panel", _style(Color("16210f"), Color("7ac74f"), 14, 2))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(p)
	hud.add_child(dim)
	hud.add_child(center)
	p.visible = false
	dim.visible = false
	p.set_meta("dim", dim)
	return p


func _show_panel(p: PanelContainer) -> void:
	p.visible = true
	(p.get_meta("dim") as ColorRect).visible = true


func _hide_panel(p: PanelContainer) -> void:
	p.visible = false
	(p.get_meta("dim") as ColorRect).visible = false


func _build_breather_panel() -> void:
	_breather_panel = _panel_center(Vector2(560, 260))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_breather_panel.add_child(vb)
	_breather_text = _hlabel("WAVE 1 INCOMING IN 5...", 28, Color("39ff6a"))
	_breather_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_breather_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var shop_btn := _hbutton("SPEND TOKENS", 22)
	shop_btn.custom_minimum_size = Vector2(230, 60)
	shop_btn.pressed.connect(func() -> void: open_shop("breather"))
	row.add_child(shop_btn)
	var go_btn := _hbutton("START NOW", 22)
	go_btn.custom_minimum_size = Vector2(200, 60)
	go_btn.pressed.connect(func() -> void: _breather_t = 0.01)
	row.add_child(go_btn)
	vb.add_child(row)


func _build_pause_panel() -> void:
	_pause_panel = _panel_center(Vector2(480, 420))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_pause_panel.add_child(vb)
	var t := _hlabel("PAUSED", 40, Color("39ff6a"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var resume_btn := _hbutton("RESUME", 24)
	resume_btn.custom_minimum_size = Vector2(320, 60)
	resume_btn.pressed.connect(resume_game)
	vb.add_child(resume_btn)
	var shop_btn := _hbutton("SPEND TOKENS", 24)
	shop_btn.custom_minimum_size = Vector2(320, 60)
	shop_btn.pressed.connect(func() -> void: open_shop("pause"))
	vb.add_child(shop_btn)
	var opt_btn := _hbutton("OPTIONS", 24)
	opt_btn.custom_minimum_size = Vector2(320, 60)
	opt_btn.pressed.connect(func() -> void:
		_hide_panel(_pause_panel)
		_options.visible = true
		_options_open = true
	)
	vb.add_child(opt_btn)
	var map_btn := _hbutton("MAP", 24)
	map_btn.custom_minimum_size = Vector2(320, 60)
	map_btn.pressed.connect(_open_map)
	vb.add_child(map_btn)
	var quit_btn := _hbutton("QUIT TO TITLE", 24)
	quit_btn.custom_minimum_size = Vector2(320, 60)
	quit_btn.pressed.connect(_quit_to_title)
	vb.add_child(quit_btn)


func _build_over_panel() -> void:
	_over_panel = _panel_center(Vector2(560, 360))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_over_panel.add_child(vb)
	var t := _hlabel("YOU DIED", 48, Color("ff5555"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	_over_stats = _hlabel("", 24, Color("e8f5d8"))
	_over_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_over_stats)
	var again_btn := _hbutton("PLAY AGAIN", 24)
	again_btn.custom_minimum_size = Vector2(320, 60)
	again_btn.pressed.connect(_play_again)
	vb.add_child(again_btn)
	var title_btn := _hbutton("TITLE SCREEN", 24)
	title_btn.custom_minimum_size = Vector2(320, 60)
	title_btn.pressed.connect(_quit_to_title)
	vb.add_child(title_btn)


func _build_complete_panel() -> void:
	_complete_panel = _panel_center(Vector2(560, 400))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_complete_panel.add_child(vb)
	var t := _hlabel("LEVEL COMPLETE!", 44, Color("39ff6a"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	_complete_stats = _hlabel("", 24, Color("e8f5d8"))
	_complete_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_complete_stats)
	var next_btn := _hbutton("NEXT LEVEL", 24)
	_next_btn = next_btn
	next_btn.custom_minimum_size = Vector2(320, 60)
	next_btn.pressed.connect(_next_level)
	vb.add_child(next_btn)
	var map_btn := _hbutton("WORLD MAP", 24)
	map_btn.custom_minimum_size = Vector2(320, 60)
	map_btn.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://world_map.tscn")
	)
	vb.add_child(map_btn)
	var title_btn := _hbutton("TITLE SCREEN", 24)
	title_btn.custom_minimum_size = Vector2(320, 60)
	title_btn.pressed.connect(_quit_to_title)
	vb.add_child(title_btn)


func _radio_all_lines() -> Array:
	var lines: Array = []
	for h in RadioDialogue.HOSTS:
		lines.append({"id":String(h.get("id","")), "title":String(h.get("segment","")), "line":String(h.get("line",""))})
	for a in RadioDialogue.ADS:
		lines.append({"id":String(a.get("id","")), "title":String(a.get("project","")), "line":String(a.get("line",""))})
	return lines


func _radio_active() -> bool:
	if not _radio_on:
		return false
	# Plays on car radio while driving (town + track). Never interrupts combat.
	if state == "track":
		return true
	if state == "roam" and _driving:
		return true
	return false


func _update_radio(delta: float) -> void:
	if _radio_label == null:
		return
	if not _radio_active():
		_radio_label.visible = false
		return
	_radio_label.visible = true
	var lines := _radio_all_lines()
	if lines.is_empty():
		return
	_radio_t -= delta
	if _radio_t <= 0.0:
		_radio_idx = (_radio_idx + 1) % lines.size()
		_radio_t = 8.0
	var item: Dictionary = lines[_radio_idx % lines.size()]
	var title := String(item.get("title",""))
	var line := String(item.get("line",""))
	_radio_label.text = RadioDialogue.STATION_NAME + " [" + title + "]\n" + line


func _toggle_radio() -> void:
	_radio_on = not _radio_on
	_radio_t = 0.0
	if _radio_toggle_btn != null:
		_radio_toggle_btn.text = "RADIO: ON" if _radio_on else "RADIO: OFF"
	if not _radio_on and _radio_label != null:
		_radio_label.visible = false


func _playto_dialogue_tick(delta: float) -> void:
	# Batch 2 Playto barks (pl-2-01/02/03/06): ambient NPC / cop near
	# Playto, and Jesse idle 30 s with Playto near. 60 s bark cooldowns
	# in _say_dialogue keep these from spamming.
	if _playto == null or not is_instance_valid(_playto) or player == null or _driving:
		return
	var ppos: Vector3 = _playto.global_position
	for n in _npcs:
		if is_instance_valid(n) and (n as Node3D).global_position.distance_to(ppos) < 5.0:
			_pl_bark_flip = not _pl_bark_flip
			_say_dialogue("pl-2-01" if _pl_bark_flip else "pl-2-02")
			break
	if _noise < 50.0:
		for c in _cops:
			if is_instance_valid(c) and (c as Node3D).global_position.distance_to(ppos) < 5.0:
				_say_dialogue("pl-2-03")
				break
	if player.global_position.distance_to(_idle_pos) > 0.5:
		_idle_pos = player.global_position
		_idle_t = 0.0
	else:
		_idle_t += delta
		if _idle_t >= 30.0 and player.global_position.distance_to(ppos) < 6.0:
			_idle_t = 0.0
			_say_dialogue("pl-2-06", true)


func _say_dialogue(id: String, force: bool = false) -> void:
	# Batch 2 wiring: verbatim lines by id. Story lines fire once per save; barks no-repeat 60s.
	if id == "":
		return
	var line := RadioDialogue.line_for(id)
	if line == "":
		return
	var now := Time.get_ticks_msec() / 1000.0
	var last := float(_dialogue_cooldowns.get(id, -9999.0))
	if not force and (now - last) < 60.0:
		return
	# story lines fire once per save
	var once_ids := ["ev-2-01","ev-2-02","ev-2-03","ev-2-04","ev-2-05","ev-2-06","ev-2-07","ev-2-08","ev-2-09","ev-2-10","ev-2-11","ev-2-12","tw-2-01","tw-2-02","tw-2-03","tw-2-04","tw-2-05","tw-2-06","tw-2-12","tw-2-13","tw-2-14","oc-2-01","oc-2-04","oc-2-06","oc-2-07","oc-2-08","tr-2-02","tr-2-03"]
	if id in once_ids:
		if bool(_dialogue_seen.get(id, false)):
			return
		_dialogue_seen[id] = true
		if save_data != null:
			if not save_data.has("dialogue_seen"):
				save_data["dialogue_seen"] = {}
			(save_data["dialogue_seen"] as Dictionary)[id] = true
			GameSave.write_save(save_data)
	_dialogue_cooldowns[id] = now
	# OpenClaw machine voice (v1.30): real generated audio for oc-2-01..07,
	# text banner stays. Missing file = text only, never a placeholder sound.
	if id.begins_with("oc-2-0") and id != "oc-2-08":
		var stream := load("res://audio/openclaw/%s.ogg" % id) as AudioStream
		if stream != null:
			var p := AudioStreamPlayer.new()
			p.stream = stream
			add_child(p)
			p.play()
			p.finished.connect(p.queue_free)
	if _banner_t > 0.3:
		_dialogue_queue.append(line)
	else:
		_show_banner(line)


func _show_banner(text: String) -> void:
	_banner.text = text
	_banner.modulate.a = 1.0
	_banner_t = 2.4


func _flash_damage() -> void:
	_flash.color.a = 0.4
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.5)


func _update_hud_all() -> void:
	if String(level["layout"]) == "town":
		_wave_label.text = "FREE ROAM — LA JARA"
	elif String(level["layout"]) == "tower":
		_wave_label.text = "OPENCODE INC — FLOOR %d" % _tower_floor
	else:
		_wave_label.text = "WAVE %d / %d" % [wave, int(level["target_waves"])]
	_left_label.text = "ZOMBIES: %d" % (spawn_queue + zombies.size())
	_score_label.text = "SCORE %d   KILLS %d" % [score, kills]
	_tokens_label.text = "TOKENS %d" % int(save_data["tokens"])
	if _boss_bar != null and boss != null and boss.is_alive():
		_boss_bar.max_value = boss.max_hp
		_boss_bar.value = boss.hp
	if _town_label != null:
		var cleared := (save_data.get("districts_cleared", []) as Array).size()
		_town_label.text = "TOWN CLEAR %d%% — %d/%d DISTRICTS" % [cleared * 100 / TOWN_DISTRICTS, cleared, TOWN_DISTRICTS]
	if _noise_bar != null:
		_noise_bar.value = _noise
		_noise_label.text = "NOISE %d" % int(_noise)
	for id in Powers.ids():
		var l: Label = _power_slot_labels.get(id)
		if l == null:
			continue
		var pdef: Dictionary = Powers.def(id)
		var nm := String(pdef.get("name", id)).to_upper()
		var key := String(pdef.get("key", "?"))
		if has_power(id):
			l.text = "%s [%s] — READY" % [nm, key] if float(_power_cds.get(id, 0.0)) <= 0.0 else "%s [%s] — ..." % [nm, key]
		else:
			l.text = "%s [%s] — LOCKED (%s)" % [nm, key, Powers.unlock_hint(id)]
	_update_skill_ui()
	if _glide_btn != null:
		_glide_btn.visible = touch_mode and has_power("glide")
	if _fireball_btn != null:
		_fireball_btn.visible = touch_mode
	if _skill_set_btn != null:
		_skill_set_btn.visible = touch_mode
	_on_health_changed(player.health, player.max_health)


func _on_health_changed(hp: float, max_hp: float) -> void:
	if _health_bar == null:
		return
	_health_bar.max_value = max_hp
	_health_bar.value = hp
	_health_text.text = "HEALTH %d / %d" % [int(ceil(hp)), int(max_hp)]
	var frac := clampf(hp / max_hp, 0.0, 1.0)
	var col := Color("39c94f") if frac > 0.5 else (Color("e8b93a") if frac > 0.25 else Color("e03a2f"))
	(_health_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = col


func _on_ammo_changed(mag: int, mag_size: int, weapon_name: String) -> void:
	if _ammo_label == null:
		return
	_weapon_label.text = weapon_name.to_upper()
	_ammo_label.text = "%d / %d" % [mag, mag_size]


# ---------------------------------------------------------------- view / pause / flow

func cycle_view() -> void:
	if player == null or state == "over" or state == "complete":
		return
	var mode := (player.view_mode + 1) % 3
	player.set_view_mode(mode)
	_view_btn.text = ["VIEW: 1ST", "VIEW: 3RD", "VIEW: 2D"][mode]
	_crosshair.visible = mode != 2
	AudioGen.play_click(self)


func toggle_pause() -> void:
	if state == "over" or state == "complete":
		return
	if _shop_open or _options_open:
		return
	if get_tree().paused:
		resume_game()
	else:
		get_tree().paused = true
		_show_panel(_pause_panel)
		_set_mouse_captured(false)


func resume_game() -> void:
	get_tree().paused = false
	_hide_panel(_pause_panel)
	_hide_panel(_map_overlay)
	_options.visible = false
	_options_open = false
	_shop.visible = false
	_shop_open = false
	_set_mouse_captured(true)


func open_shop(from: String) -> void:
	_shop_open = true
	_shop.set_meta("return", from)
	if from == "breather":
		_hide_panel(_breather_panel)
	elif from == "pause":
		_hide_panel(_pause_panel)
	get_tree().paused = true
	_shop.visible = true
	_shop._set_tab("stats")
	_set_mouse_captured(false)
	_say_dialogue("sh-2-01")


func _close_shop() -> void:
	_shop.visible = false
	_shop_open = false
	var ret: String = _shop.get_meta("return", "breather")
	if ret == "pause":
		_show_panel(_pause_panel)
	else:
		get_tree().paused = false
		_show_panel(_breather_panel)
		_set_mouse_captured(true)


func _quit_to_title() -> void:
	get_tree().paused = false
	_autosave_run()
	get_tree().change_scene_to_file("res://main.tscn")


func _play_again() -> void:
	get_tree().paused = false
	GameSave.launch_level = level_index
	GameSave.launch_run = {}
	get_tree().reload_current_scene()


func _next_level() -> void:
	get_tree().paused = false
	GameSave.launch_level = mini(level_index + 1, Levels.count() - 1)
	GameSave.launch_run = {}
	get_tree().change_scene_to_file("res://game.tscn")


func _set_mouse_captured(capture: bool) -> void:
	if touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventMouseMotion and not touch_mode:
		var mm := event as InputEventMouseMotion
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and player.view_mode != 2:
			player.apply_look(mm.relative.x, mm.relative.y)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_fire = mb.pressed
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var vp: Vector2 = get_viewport().get_visible_rect().size
		if st.pressed:
			if st.position.x < vp.x * 0.45 and _joy_id == -1:
				_joy_id = st.index
				_joy_origin = st.position
				_joy_vec = Vector2.ZERO
				_joy_base.position = st.position - Vector2(75, 75)
				_joy_base.visible = true
				_joy_knob.position = st.position - Vector2(32, 32)
				_joy_knob.visible = true
			elif _look_id == -1:
				_look_id = st.index
				_look_last = st.position
				if player.view_mode == 2:
					_aim_dragging = true
					_set_aim_from_screen(st.position)
		else:
			if st.index == _joy_id:
				_joy_id = -1
				_joy_vec = Vector2.ZERO
				_joy_base.visible = false
				_joy_knob.visible = false
			elif st.index == _look_id:
				_look_id = -1
				_aim_dragging = false
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _joy_id:
			var v: Vector2 = sd.position - _joy_origin
			if v.length() > 60.0:
				v = v.normalized() * 60.0
			_joy_vec = v / 60.0
			_joy_knob.position = _joy_origin + v - Vector2(32, 32)
		elif sd.index == _look_id:
			if player.view_mode == 2:
				_set_aim_from_screen(sd.position)
			else:
				player.apply_look(sd.relative.x * 2.4, sd.relative.y * 2.4)


func _set_aim_from_screen(screen_pos: Vector2) -> void:
	var cam := player.camera
	var origin := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.001:
		return
	var t := -origin.y / dir.y
	if t <= 0.0:
		return
	player.set_aim_world(origin + dir * t)


# ---------------------------------------------------------------- main loop

func _process(delta: float) -> void:
	if _banner_t > 0.0:
		_banner_t -= delta
		if _banner_t < 1.0:
			_banner.modulate.a = clampf(_banner_t, 0.0, 1.0)
	elif not _dialogue_queue.is_empty():
		_show_banner(String(_dialogue_queue.pop_front()))
	_update_radio(delta)
	if _pack_downloading and _pack_download_http != null and is_instance_valid(_pack_download_http):
		var got := _pack_download_http.get_downloaded_bytes()
		var total := _pack_download_http.get_body_size()
		var pname := PackManager.pack_display_name(_pack_download_name)
		if total > 0:
			var pct := int((float(got) * 100.0) / float(total))
			_set_pack_status("Downloading %s pack... %d%% (%d/%d MB)" % [pname, pct, int(got / 1048576), int(total / 1048576)], true)
		else:
			_set_pack_status("Downloading %s pack... %d MB" % [pname, int(got / 1048576)], true)
	if Input.is_key_pressed(KEY_R):
		if not _radio_key_down:
			_radio_key_down = true
			_toggle_radio()
	else:
		_radio_key_down = false
	# Brightness slider applies live, even from the pause menu.
	var b := GameOptions.brightness()
	if _env != null and b != _last_brightness:
		_last_brightness = b
		_apply_brightness()
	if get_tree().paused:
		return
	# v1.12.0: clouds drift east across the town, wrapping at the edge.
	for c in _clouds:
		var cd: Dictionary = c
		var n: Node3D = cd["node"]
		n.position.x += float(cd["speed"]) * delta
		if n.position.x > 160.0:
			n.position.x = -160.0
	if player == null or state == "over" or state == "complete":
		return
	# Cooldowns that tick in every live state.
	for id in _power_cds.keys():
		_power_cds[id] = maxf(0.0, float(_power_cds[id]) - delta)
	# Heal is a hold skill (A17). Hold H (desktop) or the dynamic skill button
	# when HEAL is the active skill. Heals slowly: HEAL_HP_PER_SEC.
	_heal_hold = false
	var can_skill := (state == "wave" or state == "roam" or state == "tower" or state == "roof")
	if can_skill and has_power("heal"):
		if Input.is_action_pressed("heal"):
			_heal_hold = true
		# Dynamic skill button hold is handled via _skill_btn_down.
		if _skill_btn_down and active_skill_id() == "heal":
			_heal_hold = true
	if _heal_hold and player != null and player.health < player.max_health:
		player.health = minf(player.max_health, player.health + HEAL_HP_PER_SEC * delta)
		if player.has_signal("health_changed"):
			player.emit_signal("health_changed", player.health, player.max_health)
	# Fireball keyboard (F) triggers active/use when fireball is active or pressed.
	if can_skill and Input.is_action_just_pressed("fireball"):
		if has_power("fireball"):
			_use_power("fireball")
		else:
			_show_banner("FIREBALL LOCKED — " + Powers.unlock_hint("fireball"))
	if _cutscene_t > 0.0:
		_cutscene_t -= delta
		if _cutscene_t <= 0.0:
			_hide_cutscene()
	# Desktop top-down aim follows the mouse.
	if player.view_mode == 2 and not touch_mode:
		_set_aim_from_screen(get_viewport().get_mouse_position())
	# Firing intent — only during a wave, while free-roaming the town,
	# inside the tower, or on the roof (boss arena).
	if touch_mode:
		player.want_fire = (_fire_held or _aim_dragging) and (state == "wave" or state == "roam" or state == "tower" or state == "roof")
	else:
		player.want_fire = _mouse_fire and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and (state == "wave" or state == "roam" or state == "tower" or state == "roof")
	# Turrets fight on their own during a wave.
	if state == "wave" and not _turrets.is_empty():
		_fire_turrets(delta)
	player.touch_move = _joy_vec
	# Keys.
	if Input.is_action_just_pressed("reload"):
		player.start_reload()
	if Input.is_action_just_pressed("weapon_1"):
		player.switch_weapon(0)
	if Input.is_action_just_pressed("weapon_2"):
		player.switch_weapon(1)
	if Input.is_action_just_pressed("weapon_3"):
		player.switch_weapon(2)
	if Input.is_action_just_pressed("weapon_4"):
		player.switch_weapon(3)
	if Input.is_action_just_pressed("weapon_5"):
		player.switch_weapon(4)
	if Input.is_action_just_pressed("weapon_6"):
		player.switch_weapon(5)
	if Input.is_action_just_pressed("view_toggle"):
		cycle_view()
	if Input.is_action_just_pressed("interact") or _interact_pressed:
		_interact_pressed = false
		_do_prompt_action()
	for id in Powers.ids():
		if Input.is_action_just_pressed(id):
			_use_power(id)
	if _cutscene_t > 0.0 and Input.is_action_just_pressed("jump"):
		_hide_cutscene()
	# Free roam: no waves, no breather — the town runs on its own clock.
	if state == "roam":
		_roam_tick(delta)
		_update_hud_all()
		return
	# Tower floor: no waves, no breather — clear the floor, then leave.
	if state == "tower":
		_tower_tick(delta)
		_update_hud_all()
		return
	if state == "track":
		_track_tick(delta)
		_update_hud_all()
		return
	if state == "roof":
		_roof_tick(delta)
		_update_hud_all()
		return
	# Breather countdown.
	if state == "breather":
		_breather_t -= delta
		_update_breather_text()
		if _breather_t <= 0.0:
			start_wave(wave)
		return
	if state != "wave":
		return
	# Spawning.
	if spawn_queue > 0:
		_spawn_t -= delta
		var cap := mini(12 + wave, 30)
		if _spawn_t <= 0.0 and zombies.size() < cap:
			_spawn_t = spawn_interval
			spawn_queue -= 1
			spawn_zombie_at(_spawn_point())
			_update_hud_all()
	# Wave clear: no zombies left to spawn, none alive, and no live boss.
	if spawn_queue == 0 and zombies.is_empty() and (boss == null or not boss.is_alive()):
		_wave_cleared()
		return
	_update_hud_all()


# --- Content packs (v1.25.0) ---

func _init_pack_ui() -> void:
	if hud == null:
		return
	_pack_status_label = Label.new()
	_pack_status_label.name = "PackStatus"
	_pack_status_label.visible = false
	_pack_status_label.anchor_left = 0.5
	_pack_status_label.anchor_right = 0.5
	_pack_status_label.anchor_top = 0.0
	_pack_status_label.anchor_bottom = 0.0
	_pack_status_label.offset_left = -260.0
	_pack_status_label.offset_right = 260.0
	_pack_status_label.offset_top = 140.0
	_pack_status_label.offset_bottom = 190.0
	_pack_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pack_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pack_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(_pack_status_label)

	_pack_cancel_btn = Button.new()
	_pack_cancel_btn.name = "PackCancel"
	_pack_cancel_btn.text = "CANCEL DOWNLOAD"
	_pack_cancel_btn.visible = false
	_pack_cancel_btn.anchor_left = 0.5
	_pack_cancel_btn.anchor_right = 0.5
	_pack_cancel_btn.anchor_top = 0.0
	_pack_cancel_btn.anchor_bottom = 0.0
	_pack_cancel_btn.offset_left = -120.0
	_pack_cancel_btn.offset_right = 120.0
	_pack_cancel_btn.offset_top = 196.0
	_pack_cancel_btn.offset_bottom = 232.0
	_pack_cancel_btn.pressed.connect(_cancel_pack_download)
	hud.add_child(_pack_cancel_btn)


func _set_pack_status(text: String, show_cancel: bool = false) -> void:
	if _pack_status_label != null:
		_pack_status_label.text = text
		_pack_status_label.visible = text != ""
	if _pack_cancel_btn != null:
		_pack_cancel_btn.visible = show_cancel


func _clear_pack_status() -> void:
	_set_pack_status("", false)


func get_waypoint_world() -> Vector3:
	return _waypoint_pos


func get_waypoint_world_active() -> bool:
	return _waypoint_active


func set_waypoint_from_map(world_pos: Vector3) -> void:
	if String(level.get("layout","")) != "town":
		return
	_waypoint_pos = Vector3(world_pos.x, 0.0, world_pos.z)
	_waypoint_active = true
	_ensure_waypoint_marker()
	_update_waypoint_marker()
	_show_banner("WAYPOINT SET")
	if _minimap != null:
		_minimap.queue_redraw()
	if _map_view != null:
		_map_view.queue_redraw()


func _ensure_waypoint_marker() -> void:
	if _waypoint_marker != null and is_instance_valid(_waypoint_marker):
		return
	var root := Node3D.new()
	root.name = "WaypointMarker"
	add_child(root)
	_waypoint_marker = root
	var pole := _cyl(root, 0.08, 0.08, 3.0, Vector3(0, 1.5, 0), _mat(Color(1.0, 0.9, 0.2)), false)
	pole.name = "Pole"
	var top := _cyl(root, 0.45, 0.0, 0.8, Vector3(0, 3.2, 0), _mat(Color(1.0, 0.85, 0.1)), false)
	top.name = "Top"
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.7
	tor.outer_radius = 1.0
	ring.mesh = tor
	ring.position = Vector3(0, 0.15, 0)
	ring.material_override = _mat(Color(1.0, 0.9, 0.2))
	root.add_child(ring)


func _update_waypoint_marker() -> void:
	if _waypoint_marker == null or not is_instance_valid(_waypoint_marker):
		return
	_waypoint_marker.visible = _waypoint_active
	if _waypoint_active:
		_waypoint_marker.global_position = Vector3(_waypoint_pos.x, 0.0, _waypoint_pos.z)


func _clear_waypoint(arrived: bool = false) -> void:
	_waypoint_active = false
	if _waypoint_marker != null and is_instance_valid(_waypoint_marker):
		_waypoint_marker.visible = false
	if arrived:
		_show_banner("WAYPOINT REACHED")
	if _minimap != null:
		_minimap.queue_redraw()
	if _map_view != null:
		_map_view.queue_redraw()


func _waypoint_tick() -> void:
	if not _waypoint_active or player == null:
		if _waypoint_label != null:
			_waypoint_label.visible = false
		return
	var to_wp := _waypoint_pos - player.global_position
	to_wp.y = 0.0
	var dist := to_wp.length()
	if dist < 4.0:
		_clear_waypoint(true)
		if _waypoint_label != null:
			_waypoint_label.visible = false
		return
	_update_waypoint_marker()
	if _waypoint_label != null:
		_waypoint_label.visible = true
		# Show direction + distance; edge-of-screen style cue by using camera-relative text.
		var cam := player.camera if player != null else null
		var dir_text := ""
		if cam != null:
			var local := cam.global_transform.basis.inverse() * to_wp.normalized()
			if absf(local.x) < 0.35:
				dir_text = "AHEAD"
			elif local.x < 0.0:
				dir_text = "LEFT"
			else:
				dir_text = "RIGHT"
			if local.z > 0.2:
				dir_text = "BEHIND " + dir_text
		_waypoint_label.text = "WAYPOINT %dm  %s (tap minimap to move/clear by arrival)" % [int(dist), dir_text]


func _fetch_pack_manifest() -> void:
	# Non-blocking manifest fetch on launch. Failure is non-fatal (offline play).
	var http := HTTPRequest.new()
	http.name = "PackManifestRequest"
	http.timeout = 10.0
	add_child(http)
	http.request_completed.connect(_on_manifest_request_completed.bind(http))
	var err := http.request(PackManager.MANIFEST_URL)
	if err != OK:
		_pack_manifest_error = "manifest request failed to start"
		http.queue_free()


func _on_manifest_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, http: HTTPRequest) -> void:
	if is_instance_valid(http):
		http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_pack_manifest_error = "manifest unavailable (http %d/%d)" % [result, response_code]
		_pack_manifest_loaded = false
		var rp := _pack_manifest_retry_pack
		var ra := _pack_manifest_retry_action
		_pack_manifest_retry_pack = ""
		_pack_manifest_retry_action = ""
		if rp != "":
			var pname := PackManager.pack_display_name(rp)
			_set_pack_status("%s pack not downloaded — connect to download it. (%s)" % [pname, _pack_manifest_error], false)
			_show_banner("%s PACK: MANIFEST UNAVAILABLE" % pname.to_upper())
		return
	var text := body.get_string_from_utf8()
	var parsed := PackManager.parse_manifest(text)
	if not bool(parsed.get("ok", false)):
		_pack_manifest_error = str(parsed.get("error", "invalid manifest"))
		_pack_manifest_loaded = false
		var rp2 := _pack_manifest_retry_pack
		var ra2 := _pack_manifest_retry_action
		_pack_manifest_retry_pack = ""
		_pack_manifest_retry_action = ""
		if rp2 != "":
			var pname := PackManager.pack_display_name(rp2)
			_set_pack_status("%s pack manifest invalid." % pname, false)
			_show_banner("%s PACK: MANIFEST INVALID" % pname.to_upper())
		return
	_pack_manifest = parsed.get("packs", {})
	_pack_manifest_loaded = true
	_pack_manifest_error = ""
	# If a pack entry was waiting on manifest, retry it now.
	var rp3 := _pack_manifest_retry_pack
	var ra3 := _pack_manifest_retry_action
	_pack_manifest_retry_pack = ""
	_pack_manifest_retry_action = ""
	if rp3 != "":
		_request_pack_and_enter(rp3, ra3)


func _request_pack_and_enter(pack_name: String, action: String) -> void:
	if _pack_downloading:
		_set_pack_status("Download already in progress...", true)
		return
	# If manifest not loaded yet, fetch it on demand then retry this entry.
	if not _pack_manifest_loaded:
		var pname := PackManager.pack_display_name(pack_name)
		_set_pack_status("Checking %s pack manifest..." % pname, true)
		_show_banner("CHECKING %s PACK..." % pname.to_upper())
		_pack_manifest_retry_pack = pack_name
		_pack_manifest_retry_action = action
		_fetch_pack_manifest()
		return
	var manifest_entry: Dictionary = {}
	if typeof(_pack_manifest.get(pack_name, null)) == TYPE_DICTIONARY:
		manifest_entry = _pack_manifest[pack_name]
	var gate := PackManager.entry_gate(pack_name, manifest_entry)
	if bool(gate.get("allowed", false)):
		_finish_pack_entry(pack_name, action)
		return
	# Need download or missing.
	if not manifest_entry.is_empty() and bool(gate.get("needs_download", false)):
		_start_pack_download(pack_name, manifest_entry, action)
		return
	# Missing and no manifest (offline/no manifest) or no URL.
	if not manifest_entry.is_empty():
		_start_pack_download(pack_name, manifest_entry, action)
		return
	var pname := PackManager.pack_display_name(pack_name)
	_set_pack_status("%s pack not in manifest — connect/check updates." % pname, false)
	_show_banner("%s PACK NOT IN MANIFEST" % pname.to_upper())


func _start_pack_download(pack_name: String, manifest_entry: Dictionary, pending_action: String) -> void:
	if _pack_downloading:
		return
	var url := str(manifest_entry.get("url", ""))
	if url == "":
		var pname := PackManager.pack_display_name(pack_name)
		_set_pack_status("%s pack not downloaded — connect to download it." % pname, false)
		return
	_pack_downloading = true
	_pack_download_name = pack_name
	_pack_download_entry = manifest_entry.duplicate(true)
	_pack_pending_action = pending_action
	_pack_download_bytes = int(manifest_entry.get("bytes", 0))
	var pname := PackManager.pack_display_name(pack_name)
	_set_pack_status("Downloading %s pack..." % pname, true)
	_show_banner("DOWNLOADING %s PACK..." % pname.to_upper())

	_pack_download_http = HTTPRequest.new()
	_pack_download_http.name = "PackDownloadRequest"
	_pack_download_http.timeout = 120.0
	_pack_download_http.use_threads = false
	add_child(_pack_download_http)
	_pack_download_http.request_completed.connect(_on_pack_download_completed.bind(_pack_download_http))
	var err := _pack_download_http.request(url)
	if err != OK:
		_pack_downloading = false
		_set_pack_status("%s pack download failed — connect to download it." % pname, false)
		_show_banner("%s PACK DOWNLOAD FAILED" % pname.to_upper())
		if is_instance_valid(_pack_download_http):
			_pack_download_http.queue_free()
		_pack_download_http = null


func _on_pack_download_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, http: HTTPRequest) -> void:
	if is_instance_valid(http):
		http.queue_free()
	if http != _pack_download_http:
		return
	_pack_download_http = null
	var pack_name := _pack_download_name
	var entry := _pack_download_entry.duplicate(true)
	var action := _pack_pending_action
	_pack_downloading = false
	_pack_download_name = ""
	_pack_download_entry = {}
	_pack_pending_action = ""
	var pname := PackManager.pack_display_name(pack_name)

	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_set_pack_status("%s pack not downloaded — connect to download it." % pname, false)
		_show_banner("%s PACK DOWNLOAD FAILED — CHECK CONNECTION" % pname.to_upper())
		return

	# Save to temp file, verify sha256, install atomically.
	PackManager._ensure_packs_dir()
	var tmp_path := PackManager.PACKS_DIR + "/" + pack_name + ".download.tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		_set_pack_status("%s pack download failed (disk)." % pname, false)
		return
	f.store_buffer(body)
	f.close()

	var expected_sha := str(entry.get("sha256", ""))
	if not PackManager.verify_sha256(tmp_path, expected_sha):
		var abs_tmp := ProjectSettings.globalize_path(tmp_path)
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(abs_tmp)
		_set_pack_status("%s pack verification failed (hash mismatch)." % pname, false)
		_show_banner("%s PACK VERIFY FAILED" % pname.to_upper())
		return

	var version := int(entry.get("version", 1))
	var install := PackManager.install_pack_file(pack_name, tmp_path, version, expected_sha)
	# Clean up temp download file if it still exists.
	var abs_tmp2 := ProjectSettings.globalize_path(tmp_path)
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(abs_tmp2)
	if not bool(install.get("ok", false)):
		_set_pack_status("%s pack install failed." % pname, false)
		_show_banner("%s PACK INSTALL FAILED" % pname.to_upper())
		return

	_clear_pack_status()
	_show_banner("%s PACK READY" % pname.to_upper())
	_finish_pack_entry(pack_name, action)


func _cancel_pack_download() -> void:
	if not _pack_downloading:
		_clear_pack_status()
		return
	var pname := PackManager.pack_display_name(_pack_download_name)
	if _pack_download_http != null and is_instance_valid(_pack_download_http):
		_pack_download_http.cancel_request()
		_pack_download_http.queue_free()
		_pack_download_http = null
	_pack_downloading = false
	_pack_download_name = ""
	_pack_download_entry = {}
	_pack_pending_action = ""
	_set_pack_status("%s pack download cancelled." % pname, false)
	_show_banner("%s PACK DOWNLOAD CANCELLED" % pname.to_upper())


func _finish_pack_entry(pack_name: String, action: String) -> void:
	var load_result := PackManager.load_installed_pack(pack_name)
	if not bool(load_result.get("ok", false)):
		# If manifest says it should exist but load failed, report clearly.
		var pname := PackManager.pack_display_name(pack_name)
		_set_pack_status("%s pack could not be loaded." % pname, false)
		_show_banner("%s PACK LOAD FAILED" % pname.to_upper())
		return
	_clear_pack_status()
	if action == "enter_tower":
		_do_enter_tower()
	elif action == "enter_track":
		_do_enter_track()


func _do_enter_tower() -> void:
	if state != "roam":
		return
	var floor := TowerData.next_enterable_floor(int(save_data.get("tower_floor", 0)))
	match floor:
		5:
			GameSave.launch_level = Levels.TOWER_F5_INDEX
		4:
			GameSave.launch_level = Levels.TOWER_F4_INDEX
		3:
			GameSave.launch_level = Levels.TOWER_F3_INDEX
		2:
			GameSave.launch_level = Levels.TOWER_F2_INDEX
		_:
			GameSave.launch_level = Levels.TOWER_F1_INDEX
	GameSave.launch_run = {}
	_fade_out_and_change_scene()


func _do_enter_track() -> void:
	if state != "roam":
		return
	GameSave.launch_level = Levels.TRACK_INDEX
	GameSave.launch_run = {}
	_fade_out_and_change_scene()
