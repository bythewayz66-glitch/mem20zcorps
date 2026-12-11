extends SceneTree
## Headless checks for the tower roof boss (v1.18.0): OpenClaw on the
## Opencode Inc roof. One boss fight, no waves. Slaying OpenClaw unlocks
## Glide (hold G while falling, no lift). After clear the player can jump
## off the roof to the street (glide) or take stairs back to Floor 5.
## Run: timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/roof_test.gd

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
	_check("ROOF_INDEX is 12", Levels.ROOF_INDEX == 12)
	_check("TOWER_F5_INDEX is 11 (unchanged)", Levels.TOWER_F5_INDEX == 11)
	var rl := Levels.get_level(Levels.ROOF_INDEX)
	_check("roof level layout is roof", String(rl.get("layout", "")) == "roof")
	_check("roof level half is 18", is_equal_approx(float(rl.get("half", 0.0)), 18.0))
	_check("roof level name mentions Roof", String(rl.get("name", "")).find("Roof") != -1)

	# OpenClaw tuning.
	_check("OPENCLAW_HP is 500", is_equal_approx(TowerData.OPENCLAW_HP, 500.0))
	_check("OPENCLAW_SPEED is 1.3", is_equal_approx(TowerData.OPENCLAW_SPEED, 1.3))
	_check("OPENCLAW_DAMAGE is 40", is_equal_approx(TowerData.OPENCLAW_DAMAGE, 40.0))
	_check("OPENCLAW_SCORE is 500", TowerData.OPENCLAW_SCORE == 500)
	_check("OPENCLAW_TOKENS is 75", TowerData.OPENCLAW_TOKENS == 75)
	_check("OPENCLAW_NAME is OPENCLAW", TowerData.OPENCLAW_NAME == "OPENCLAW")

	# Model present.
	_check("openclaw GLB present", FileAccess.file_exists("res://models/swap/openclaw_robot.glb"))

	# Power defs.
	_check("glide power exists", Powers.DEFS.has("glide"))
	var gdef: Dictionary = Powers.DEFS.get("glide", {})
	_check("glide key is G", String(gdef.get("key", "")) == "G")
	_check("glide cooldown is 0", is_equal_approx(float(gdef.get("cooldown", -1.0)), 0.0))
	_check("glide unlock hint mentions OPENCLAW", String(gdef.get("unlock_hint", "")).find("OPENCLAW") != -1)
	_check("fireball still exists", Powers.DEFS.has("fireball"))

	# Boss OpenClaw setup (direct).
	var b := Boss.new()
	b.kind = "openclaw"
	b.boss_name = "OPENCLAW"
	root.add_child(b)
	await process_frame
	b.setup_openclaw()
	_check("boss kind is openclaw", b.kind == "openclaw")
	_check("boss name is OPENCLAW", b.boss_name == "OPENCLAW")
	_check("openclaw max hp is 500", is_equal_approx(b.max_hp, 500.0))
	_check("openclaw speed is 1.3", is_equal_approx(b.speed, 1.3))
	_check("openclaw damage is 40", is_equal_approx(b.damage, 40.0))
	_check("openclaw score is 500", b.score_value == 500)
	_check("openclaw token drop is 75", b.token_drop == 75)
	_check("openclaw alive", b.is_alive())
	_check("openclaw head_height > position.y", b.head_height() > b.global_position.y + 1.0)
	b.queue_free()
	await process_frame

	# Game boots on roof.
	GameSave.launch_level = Levels.ROOF_INDEX
	GameSave.launch_run = {}
	# Ensure a clean save state for this test run (do not assume glide).
	var save := GameSave.load_save()
	save["powers"] = []
	save["roof_cleared"] = false
	GameSave.write_save(save)

	var game := Game.new()
	root.add_child(game)
	await process_frame
	await process_frame

	_check("game state is roof", game.state == "roof")
	_check("boss spawned on roof", game.boss != null)
	_check("roof boss is openclaw", game.boss != null and game.boss.kind == "openclaw")
	_check("roof boss hp 500", game.boss != null and is_equal_approx(game.boss.max_hp, 500.0))
	_check("player exists on roof", game.player != null)
	_check("player glide locked before kill", game.player != null and game.player.glide_unlocked == false)
	_check("roof has stairs marker", game.get_node_or_null("RoofStairs") != null)
	_check("roof has jump marker", game.get_node_or_null("RoofJumpOff") != null)

	# Gun fires on the roof (regression: "roof" was missing from the
	# firing gate, so want_fire stayed false in the boss arena).
	game.touch_mode = true
	game._fire_held = true
	await process_frame
	_check("gun want_fire on roof (touch)", game.player != null and game.player.want_fire == true)
	game._fire_held = false
	await process_frame
	# Touch power buttons exist (a phone has no F/G keys).
	_check("touch fireball button exists", game._fireball_btn != null)
	_check("touch glide button exists", game._glide_btn != null)

	# Kill OpenClaw.
	var boss_ref: Boss = game.boss
	if boss_ref != null:
		boss_ref.take_damage(10000.0, false)
	await process_frame
	await process_frame

	_check("boss cleared after kill", game.boss == null)
	_check("roof cleared flag set", game._roof_cleared == true)
	_check("save roof_cleared true", bool(GameSave.load_save().get("roof_cleared", false)))
	_check("glide unlocked in save", game.has_power("glide"))
	_check("player glide unlocked after kill", game.player != null and game.player.glide_unlocked == true)

	# Reload roof after clear: should not respawn boss.
	var game2 := Game.new()
	root.add_child(game2)
	await process_frame
	await process_frame
	_check("cleared roof reloads without boss", game2.boss == null)
	_check("cleared roof state is roof", game2.state == "roof")
	_check("cleared roof keeps glide unlocked", game2.player != null and game2.player.glide_unlocked == true)

	# Cleanup test save side effects.
	var clean := GameSave.load_save()
	var powers: Array = clean.get("powers", [])
	if "glide" in powers:
		powers.erase("glide")
		clean["powers"] = powers
	clean["roof_cleared"] = false
	GameSave.write_save(clean)

	print("")
	print("========================================")
	print("Roof: %d passed, %d failed" % [_passed, _failed])
	print("========================================")
	quit(1 if _failed > 0 else 0)
