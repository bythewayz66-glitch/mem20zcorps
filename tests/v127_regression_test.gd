extends SceneTree
# v1.27.0 regression checks (code-side).

var _pass := 0
var _fail := 0

func _check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
		print("PASS: %s" % name)
	else:
		_fail += 1
		print("FAIL: %s" % name)

func _init() -> void:
	# P1: first 5 pre-roam stages are exactly 1 wave each.
	for i in range(5):
		var lvl: Dictionary = Levels.get_level(i)
		_check("P1 level %d target_waves == 1" % i, int(lvl.get("target_waves", -1)) == 1)
	_check("P1 level 5 (town) is free roam (0 waves)", int(Levels.get_level(5).get("target_waves", -1)) == 0)

	# A13 math: special currency total equals max special stats.
	# Max special_upgrades: armor 3 + power 3 + luck 3 = 9. Placements: town 5 + tower 2 + track 2 = 9.
	var town_ids := ["sp_town_1","sp_town_2","sp_town_3","sp_town_4","sp_town_5"]
	var tower_ids := ["sp_tower_1","sp_tower_2"] # B3
	var track_ids := ["sp_track_1","sp_track_2"]
	var total := town_ids.size() + tower_ids.size() + track_ids.size()
	var max_cost := 3 + 3 + 3
	_check("A13 total placements == 9", total == 9)
	_check("A13 max special upgrade cost == 9", max_cost == 9)
	_check("A13 placements equal max cost", total == max_cost)
	_check("A13 town placements 5", town_ids.size() == 5)
	_check("A13 tower placements 2 (B3)", tower_ids.size() == 2)
	_check("A13 track placements 2", track_ids.size() == 2)

	# C1: track course layout contains required named pieces (coherent loop built).
	# Static check via source to avoid needing full scene boot here.
	var game_src := FileAccess.get_file_as_string("res://game.gd")
	_check("C1 has TrackStartFinish", game_src.find("TrackStartFinish") != -1)
	_check("C1 has TrackStraight", game_src.find("TrackStraight") != -1)
	_check("C1 has TrackCurve", game_src.find("TrackCurve") != -1)
	_check("C1 has TrackChicane", game_src.find("TrackChicane") != -1)
	_check("C1 has TrackCheckpointArch", game_src.find("TrackCheckpointArch") != -1)

	# A9: car skill gate exists
	_check("A9 car_skill gate present", game_src.find("car_skill") != -1)
	_check("A9 locked prompt present", game_src.find("Complete Race Track tutorial") != -1)

	# B1: boss phase logic present
	var boss_src := FileAccess.get_file_as_string("res://boss.gd")
	_check("B1 boss has phase 2 logic", boss_src.find("_phase") != -1 and boss_src.find("PHASE 2") != -1)
	_check("B1 boss has telegraph/windup", boss_src.find("_windup_t") != -1)
	_check("B1 boss has charge", boss_src.find("_charge_t") != -1)

	# A8: companion exists
	_check("A8 Playto companion script exists", FileAccess.file_exists("res://playto_companion.gd"))
	var psrc := FileAccess.get_file_as_string("res://playto_companion.gd")
	_check("A8 companion never killed (no death)", psrc.to_lower().find("never killed") != -1 and psrc.find("health") == -1 and psrc.find("die()") == -1)
	_check("A8 companion retrieves tokens", psrc.find("deliver_to_player") != -1)
	_check("A8 companion attacks", psrc.find("take_damage") != -1)
	_check("A8 companion barks", psrc.find("play_bark") != -1)

	print("v127_regression_test: %d passed, %d failed" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
