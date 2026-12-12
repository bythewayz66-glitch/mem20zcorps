extends SceneTree

func _fail(msg: String) -> void:
	push_error(msg)
	print("FAIL: " + msg)
	quit(1)

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)
	else:
		print("PASS: " + msg)

func _initialize() -> void:
	# A4 NPC models exist
	for p in ["res://models/npc-kim.glb","res://models/npc-mechanic.glb","res://models/npc-granny/scene.gltf"]:
		_check(ResourceLoader.exists(p), "A4 npc model exists: " + p)
	# A7 survivor model
	_check(ResourceLoader.exists("res://models/player-survivor.glb"), "A7 survivor model exists")
	# A12 zombies/shack
	for p in ["res://models/zombie-animated.glb","res://models/zombie-melee/scene.gltf","res://models/shack-cabin.glb","res://models/shack-furniture.glb"]:
		_check(ResourceLoader.exists(p), "A12 model exists: " + p)
	# A5 guns
	for p in ["res://models/guns128/gun-pistol-new.glb","res://models/guns128/gun-shotgun-new/scene.gltf","res://models/guns128/gun-smg-uzi/scene.gltf","res://models/guns128/gun-rifle-m4/scene.gltf"]:
		_check(ResourceLoader.exists(p), "A5 gun exists: " + p)
	# B1 openclaw
	_check(ResourceLoader.exists("res://models/swap/openclaw_robot_new.glb"), "B1 openclaw model exists")
	# Radio/dialogue data
	var rd = load("res://radio_dialogue.gd")
	_check(rd.ADS.size() == 12, "KZED has 12 ads")
	_check(rd.HOSTS.size() == 6, "KZED has 6 host segments")
	_check(rd.batch2_ids().size() >= 51, "Batch 2 has >=51 lines")
	for id in ["ev-2-01","tw-2-01","oc-2-01","pl-2-01","sh-2-01","tr-2-01","oc-2-08"]:
		_check(rd.line_for(id) != "", "Batch 2 line exists: " + id)
	# A13 special upgrades math
	var sd = GameSave.default_save()
	_check(int((sd.get("special_upgrades",{}) as Dictionary).get("armor",0)) == 0, "special_upgrades default")
	# Credits file
	_check(FileAccess.file_exists("res://docs/MODEL_CREDITS_1.28.md"), "model credits file exists")
	# BASE_VERSION sync
	var main_txt = FileAccess.get_file_as_string("res://main.gd")
	_check(main_txt.find('BASE_VERSION := "1.28.0"') != -1, "BASE_VERSION is 1.28.0")
	_check(main_txt.find('return 34') != -1, "APK code returns 34")
	print("v128_regression_test: all checks passed")
	quit(0)
