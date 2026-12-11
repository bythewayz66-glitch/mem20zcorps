extends SceneTree
## Headless checks for v1.21.0 drivable car on the track course only.
## Covers: car spawns on track, enter/exit, driving moves car, collisions
## with boundary wall/prop, prompts no DRIVING LOCKED, driving off outside track.
## Run: timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/car_test.gd

var _passed := 0
var _failed := 0


func _check(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


func _await_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _init() -> void:
	_check("TRACK_INDEX is 10 (track only)", Levels.TRACK_INDEX == 10)
	var tl := Levels.get_level(Levels.TRACK_INDEX)
	_check("track level is La Jara Race Track", String(tl["name"]) == "La Jara Race Track")
	_check("track layout is track", String(tl["layout"]) == "track")

	# Boot track level.
	GameSave.launch_level = Levels.TRACK_INDEX
	GameSave.launch_run = {}
	var g := Game.new()
	root.add_child(g)
	await _await_frames(3)

	_check("track boots in track state", g.state == "track")
	_check("player exists on track", g.player != null)
	_check("track car spawned", g._track_car != null)
	_check("track car is CharacterBody3D", g._track_car is CharacterBody3D)
	_check("not driving initially", g._driving == false)
	_check("car has sanremo visual", g._track_car.find_child("Sanremo", true, false) != null)
	_check("track banner has no DRIVING LOCKED", g._banner.text.to_upper().find("DRIVING LOCKED") == -1)
	_check("sanremo GLB exists", FileAccess.file_exists("res://models/swap/sanremo_70.glb"))

	# Enter car prompt near car.
	g.player.global_position = g._track_car.global_position + Vector3(2.0, 0.2, 0.0)
	g._track_tick(0.1)
	_check("enter car prompt shown near car", g._prompt_label.visible)
	_check("enter prompt has no DRIVING LOCKED", g._prompt_label.text.to_upper().find("DRIVING LOCKED") == -1)
	_check("enter prompt action is enter_car", g._prompt_action == "enter_car")

	# Enter car.
	g._enter_car()
	await _await_frames(2)
	_check("driving after enter", g._driving == true)
	_check("player hidden while driving", not g.player.visible)
	_check("player physics disabled while driving", not g.player.is_physics_processing())

	# Driving moves car.
	var start_pos := g._track_car.global_position
	g._car_yaw = 0.0
	g._track_car.rotation.y = 0.0
	for _i in range(5):
		g._car_speed = 8.0
		g._drive_car(0.1)
	var moved_pos := g._track_car.global_position
	_check("car moves when driven", start_pos.distance_to(moved_pos) > 0.1)
	_check("car stayed on ground", absf(g._track_car.global_position.y) < 0.2)

	# Exit car.
	g._exit_car()
	await _await_frames(2)
	_check("not driving after exit", g._driving == false)
	_check("player visible after exit", g.player.visible)
	_check("player physics enabled after exit", g.player.is_physics_processing())
	_check("player placed near car on exit", g.player.global_position.distance_to(g._track_car.global_position) < 5.0)

	# Boundary wall stops car (drive into east wall).
	g._enter_car()
	g._track_car.global_position = Vector3(g.arena_half - 2.5, 0.0, 0.0)
	g._car_yaw = -PI / 2.0 # face +X toward east wall
	g._track_car.rotation.y = g._car_yaw
	g._car_speed = 12.0
	for _i in range(30):
		g._drive_car(0.05)
	_check("car blocked by boundary wall", g._track_car.global_position.x < g.arena_half - 0.5)
	g._exit_car()

	# Track prop collision stops car (drive into tyre stack at 3.5,0,20).
	g._enter_car()
	g._track_car.global_position = Vector3(3.5, 0.0, 16.0)
	g._track_car.rotation.y = PI # yaw=PI => forward (0,0,1) = +Z
	g._car_yaw = PI
	g._car_speed = 10.0
	for _i in range(40):
		g._drive_car(0.05)
	# tyre stack is at z=20 with collision size z=1; car should not pass through it freely
	_check("car blocked by track prop/tyre stack", g._track_car.global_position.z < 21.5)
	_check("car did not tunnel far past tyre stack", g._track_car.global_position.z < 23.0)
	g._exit_car()

	# Exit prompt works.
	g.player.global_position = Vector3(0, 0.2, g.arena_half - 2.0)
	g._track_tick(0.1)
	_check("track exit prompt visible", g._prompt_label.visible)
	_check("track exit prompt has no DRIVING LOCKED", g._prompt_label.text.to_upper().find("DRIVING LOCKED") == -1)
	_check("track exit action is exit_track", g._prompt_action == "exit_track")

	g.queue_free()
	await _await_frames(2)

	# Touch-mode driving (Android, no keyboard).
	GameSave.launch_level = Levels.TRACK_INDEX
	GameSave.launch_run = {}
	var tg := Game.new()
	root.add_child(tg)
	await _await_frames(3)
	tg.touch_mode = true
	tg.player.touch_move = Vector2.ZERO

	# Touch prompt near car should not mention keys.
	tg.player.global_position = tg._track_car.global_position + Vector3(2.0, 0.2, 0.0)
	tg._track_tick(0.1)
	_check("touch enter prompt visible", tg._prompt_label.visible)
	_check("touch enter prompt has USE", tg._prompt_label.text.find("[USE]") != -1)
	_check("touch enter prompt has no [E]", tg._prompt_label.text.find("[E]") == -1)
	_check("touch enter prompt has no WASD", tg._prompt_label.text.to_upper().find("WASD") == -1)
	_check("touch enter prompt mentions stick", tg._prompt_label.text.to_lower().find("stick") != -1)

	# Enter via USE button path (_interact_pressed) in touch mode.
	tg._interact_pressed = true
	if tg._interact_pressed:
		tg._interact_pressed = false
		tg._do_prompt_action()
	await _await_frames(2)
	_check("touch USE enters car", tg._driving == true)

	# Driving prompt in touch mode.
	tg._track_tick(0.1)
	_check("touch exit prompt shows USE", tg._prompt_label.text.find("[USE]") != -1)
	_check("touch exit prompt has no [E]", tg._prompt_label.text.find("[E]") == -1)
	_check("touch exit prompt has no WASD", tg._prompt_label.text.to_upper().find("WASD") == -1)

	# Joystick at rest (dead zone) does not move car.
	tg._track_car.global_position = Vector3(0, 0.05, 0)
	tg._car_yaw = 0.0
	tg._track_car.rotation.y = 0.0
	tg._car_speed = 0.0
	tg.player.touch_move = Vector2(0.01, -0.01) # below 0.05 magnitude
	var rest_pos := tg._track_car.global_position
	for _i in range(5):
		tg._drive_car(0.1)
	_check("touch dead-zone joystick does not move car", tg._track_car.global_position.distance_to(rest_pos) < 0.01)

	# Joystick up drives car forward.
	tg._track_car.global_position = Vector3(0, 0.05, 0)
	tg._car_yaw = 0.0
	tg._track_car.rotation.y = 0.0
	tg._car_speed = 0.0
	tg.player.touch_move = Vector2(0.0, -1.0) # up = gas
	var up_start := tg._track_car.global_position
	for _i in range(8):
		tg._drive_car(0.1)
	_check("touch joystick up moves car forward", up_start.distance_to(tg._track_car.global_position) > 0.5)
	_check("touch joystick up gives positive speed", tg._car_speed > 1.0)

	# Joystick down brakes then reverses.
	tg._track_car.global_position = Vector3(0, 0.05, 10.0)
	tg._car_yaw = 0.0
	tg._track_car.rotation.y = 0.0
	tg._car_speed = 8.0
	tg.player.touch_move = Vector2(0.0, 1.0) # down = brake
	tg._drive_car(0.2)
	_check("touch joystick down brakes", tg._car_speed < 8.0)
	# brake to stop then reverse
	tg._car_speed = 0.0
	var rev_start := tg._track_car.global_position
	for _i in range(10):
		tg._drive_car(0.1)
	_check("touch joystick down reverses when stopped", tg._car_speed < -0.5)
	_check("touch reverse moves car backward (+Z when yaw=0)", tg._track_car.global_position.z > rev_start.z + 0.1)

	# Joystick left/right steers.
	tg._track_car.global_position = Vector3(0, 0.05, 0)
	tg._car_yaw = 0.0
	tg._track_car.rotation.y = 0.0
	tg._car_speed = 8.0
	tg.player.touch_move = Vector2(-1.0, 0.0) # left
	tg._drive_car(0.2)
	_check("touch joystick left steers left (yaw increases)", tg._car_yaw > 0.01)
	var yaw_after_left := tg._car_yaw
	tg.player.touch_move = Vector2(1.0, 0.0) # right
	tg._drive_car(0.2)
	_check("touch joystick right steers right (yaw decreases)", tg._car_yaw < yaw_after_left)

	# Exit via USE button path in touch mode.
	tg.player.touch_move = Vector2.ZERO
	tg._track_tick(0.1)
	_check("touch exit prompt action is exit_car", tg._prompt_action == "exit_car")
	tg._interact_pressed = true
	if tg._interact_pressed:
		tg._interact_pressed = false
		tg._do_prompt_action()
	await _await_frames(2)
	_check("touch USE exits car", tg._driving == false)
	_check("player visible after touch exit", tg.player.visible)

	# Desktop keyboard driving still works with touch_mode off.
	tg.touch_mode = false
	tg.player.touch_move = Vector2.ZERO
	tg._enter_car()
	_check("desktop enter works with touch_mode off", tg._driving == true)
	var desk_start := tg._track_car.global_position
	tg._car_yaw = 0.0
	tg._track_car.rotation.y = 0.0
	tg._car_speed = 0.0
	# simulate keyboard by calling drive path directly with no joystick: set speed manually
	# and ensure desktop path does not consume touch_move
	tg.player.touch_move = Vector2(0.0, -1.0) # would be gas on touch, should be ignored on desktop
	tg._car_speed = 6.0
	for _i in range(5):
		tg._drive_car(0.1)
	# with no keyboard pressed, desktop path applies friction; movement still happens from existing speed
	_check("desktop drive path moves car (friction/coast) with touch_mode off", tg._track_car.global_position.distance_to(desk_start) > 0.1)
	# ensure touch input did not act as accel: speed should have decayed (no keyboard accel)
	_check("desktop ignores touch_move when touch_mode off (speed decayed)", tg._car_speed < 6.0)
	tg._exit_car()

	tg.queue_free()
	await _await_frames(2)

	# Driving stays off outside track (town).
	GameSave.launch_level = Levels.TOWN_INDEX
	GameSave.launch_run = {}
	var town := Game.new()
	root.add_child(town)
	await _await_frames(3)
	_check("town boots in roam", town.state == "roam")
	_check("no track car in town", town._track_car == null)
	_check("not driving in town", town._driving == false)
	_check("town has no enter_car action", town._prompt_action != "enter_car")
	town.queue_free()
	await _await_frames(1)

	print("car_test: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
