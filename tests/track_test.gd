extends SceneTree
## Headless checks for race track build (v1.16.0): Track Lot dressed with
## representative track pieces (no cars), gas station moved off the lot,
## drivable course entry exists and opens on foot, driving locked with a
## clear prompt, no car/driving code paths active.
## Run: timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/track_test.gd

var _passed := 0
var _failed := 0


func _check(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


func _init() -> void:
	_check("Levels has 13 entries (roof added)", Levels.count() == 13)
	_check("TRACK_INDEX is 10", Levels.TRACK_INDEX == 10)
	var tl := Levels.get_level(Levels.TRACK_INDEX)
	_check("track level layout is track", String(tl["layout"]) == "track")
	_check("track level half is 60", float(tl["half"]) == 60.0)
	_check("track level name is La Jara Race Track", String(tl["name"]) == "La Jara Race Track")

	# Gas station moved off the Track Lot (TRACK_POS is 110,0,60).
	var gas_found := false
	var gas_pos := Vector3.ZERO
	for e in TownSwap.STANDALONE:
		var d: Dictionary = e
		if String(d.get("model", "")) == "gas_station_small":
			gas_found = true
			gas_pos = d.get("pos", Vector3.ZERO)
	_check("gas_station_small exists in standalone placements", gas_found)
	_check("gas station moved off lot to (130,0,90)", gas_pos.is_equal_approx(Vector3(130.0, 0, 90.0)))
	_check("gas station is not at old track-lot position", not gas_pos.is_equal_approx(Vector3(110.0, 0, 60.0)))

	# Representative track pieces present on the lot (no cars).
	var want := {
		"track_checkpoint_arch": false,
		"track_grandstand": false,
		"track_pit_garage": false,
		"track_control_tower": false,
		"track_tyre_stack": 0,
		"track_bollard_cone": 0,
		"track_flag_post": 0,
	}
	for e in TownSwap.STANDALONE:
		var d: Dictionary = e
		var m := String(d.get("model", ""))
		if want.has(m):
			if m == "track_tyre_stack" or m == "track_bollard_cone" or m == "track_flag_post":
				want[m] = int(want[m]) + 1
			else:
				want[m] = true
	_check("checkpoint arch on lot", bool(want["track_checkpoint_arch"]))
	_check("grandstand on lot", bool(want["track_grandstand"]))
	_check("pit garage on lot", bool(want["track_pit_garage"]))
	_check("control tower on lot", bool(want["track_control_tower"]))
	_check("tyre stacks on lot (2)", int(want["track_tyre_stack"]) >= 2)
	_check("bollard cones on lot (2)", int(want["track_bollard_cone"]) >= 2)
	_check("flag posts on lot (2)", int(want["track_flag_post"]) >= 2)
	# Do NOT include track pieces that contain cars (86/87).
	var has_car_piece := false
	for e in TownSwap.STANDALONE:
		var d: Dictionary = e
		var m := String(d.get("model", ""))
		if m == "track_pit_garage_block" or m == "track_start_finish_gantry":
			has_car_piece = true
	_check("no car-containing track pieces placed on lot (86/87 excluded)", not has_car_piece)

	# v1.20.0 Sanremo '70 showpiece: parked static prop at Track Lot.
	var sanremo_found := false
	var sanremo_pos := Vector3.ZERO
	var sanremo_kind := ""
	for e in TownSwap.STANDALONE:
		var d: Dictionary = e
		if String(d.get("model", "")) == "sanremo_70":
			sanremo_found = true
			sanremo_pos = d.get("pos", Vector3.ZERO)
			sanremo_kind = String(d.get("kind", ""))
	_check("sanremo_70 showpiece exists in standalone placements", sanremo_found)
	_check("sanremo_70 is at Track Lot (108,0,62)", sanremo_pos.is_equal_approx(Vector3(108.0, 0, 62.0)))
	_check("sanremo_70 is parked prop kind", sanremo_kind == "parked")
	_check("sanremo_70 GLB exists", FileAccess.file_exists("res://models/swap/sanremo_70.glb"))

	# Track models exist on disk (representative + course pieces used).
	var models := [
		"res://models/swap/track_checkpoint_arch.glb",
		"res://models/swap/track_grandstand.glb",
		"res://models/swap/track_pit_garage.glb",
		"res://models/swap/track_control_tower.glb",
		"res://models/swap/track_tyre_stack.glb",
		"res://models/swap/track_bollard_cone.glb",
		"res://models/swap/track_flag_post.glb",
		"res://models/swap/track_straight.glb",
		"res://models/swap/track_curve.glb",
		"res://models/swap/track_start_finish.glb",
		"res://models/swap/track_chicane.glb",
		"res://models/swap/track_bridge.glb",
		"res://models/swap/track_slope.glb",
		"res://models/swap/track_gokart_gantry.glb",
	]
	var all_models_exist := true
	for p in models:
		if not FileAccess.file_exists(p):
			all_models_exist = false
			print("MISSING MODEL: ", p)
	_check("representative/course track GLBs exist", all_models_exist)

	# Boot town and verify track entry exists and opens on foot.
	GameSave.launch_level = Levels.TOWN_INDEX
	GameSave.launch_run = {}
	var town := Game.new()
	root.add_child(town)
	await process_frame
	await process_frame
	_check("town boots in roam", town.state == "roam")
	var entry := town.TOWN_TRACK_POS + Vector3(0, 0, -10.0)
	town.player.position = entry
	town._roam_tick(0.1)
	_check("track entry prompt shows on foot", town._prompt_label.visible)
	_check("track prompt mentions driving locked", town._prompt_label.text.to_upper().find("DRIVING LOCKED") != -1)
	_check("track prompt action is enter_track", town._prompt_action == "enter_track")
	# No car/driving code paths active on Game.
	_check("no enter_vehicle method", not town.has_method("enter_vehicle"))
	_check("no exit_vehicle method", not town.has_method("exit_vehicle"))
	_check("no driving state property used", not ("driving" in town))
	_check("no vehicle node property used", not ("vehicle" in town))
	town.queue_free()
	await process_frame

	# Boot track level directly (on-foot course).
	GameSave.launch_level = Levels.TRACK_INDEX
	GameSave.launch_run = {}
	var track := Game.new()
	root.add_child(track)
	await process_frame
	await process_frame
	_check("track boots in track state", track.state == "track")
	_check("track level is on foot (player exists)", track.player != null)
	_check("track has no zombies", track.zombies.is_empty())
	_check("track banner/locked prompt was shown", track._banner.text.find("DRIVING LOCKED") != -1 or track._wave_label.text.find("Race Track") != -1)

	# Exit prompt visible near south edge.
	var exit_pos := Vector3(0, 0, track.arena_half - 2.0)
	track.player.position = exit_pos
	track._track_tick(0.1)
	_check("track exit prompt shows", track._prompt_label.visible)
	_check("track exit prompt mentions driving locked/car build", track._prompt_label.text.to_upper().find("DRIVING") != -1)
	_check("track exit action is exit_track", track._prompt_action == "exit_track")

	# Course pieces present in scene.
	var names := {}
	for c in track.get_children():
		names[String(c.name)] = true
	_check("course has start/finish", names.has("TrackStartFinish"))
	_check("course has straight", names.has("TrackStraight"))
	_check("course has curve", names.has("TrackCurve"))
	_check("course has chicane", names.has("TrackChicane"))
	_check("course has checkpoint arch", names.has("TrackCheckpointArch"))
	_check("course has gantry/prop", names.has("TrackGantry"))

	track.queue_free()
	await process_frame

	print("track_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
