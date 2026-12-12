class_name ShopPanel
extends Control
## Spend Tokens shop — Stats / Weapons / Avatar / Defense / Home. Every purchase
## costs tokens, has rising costs, and calls game.apply_upgrade so the
## effect is real in the arena (not a menu-only number).

signal closed

const COL_BG := Color("0a0f0a")
const COL_PANEL := Color("16210f")
const COL_PANEL2 := Color("1e2d14")
const COL_GREEN := Color("39ff6a")
const COL_GREEN_DIM := Color("7ac74f")
const COL_TEXT := Color("e8f5d8")
const COL_MUTED := Color("9db38a")
const COL_GOLD := Color(1.0, 0.78, 0.15)
const COL_RED := Color("ff5555")

const SHOP: Array = [
	{"cat": "stats", "id": "health", "name": "Max Health", "desc": "+25 max HP per level", "max": 5, "base": 50, "mult": 1.6},
	{"cat": "stats", "id": "speed", "name": "Move Speed", "desc": "+8% move speed per level", "max": 5, "base": 45, "mult": 1.6},
	{"cat": "stats", "id": "regen", "name": "Health Regen", "desc": "+0.6 HP/s regen per level", "max": 5, "base": 50, "mult": 1.6},
	{"cat": "weapons", "id": "pistol_damage", "name": "Pistol Damage", "desc": "+15% pistol damage per level", "max": 5, "base": 60, "mult": 1.7},
	{"cat": "weapons", "id": "pistol_rate", "name": "Pistol Fire Rate", "desc": "+8% pistol fire rate per level", "max": 5, "base": 60, "mult": 1.7},
	{"cat": "weapons", "id": "pistol_mag", "name": "Pistol Magazine", "desc": "+4 pistol magazine per level", "max": 5, "base": 40, "mult": 1.5},
	{"cat": "weapons", "id": "pistol_reload", "name": "Pistol Reload", "desc": "12% faster pistol reload per level", "max": 5, "base": 40, "mult": 1.5},
	{"cat": "weapons", "id": "shotgun_unlock", "name": "Unlock Shotgun", "desc": "Unlock the shotgun (press 2 or the weapon button)", "max": 1, "base": 150, "mult": 1.0},
	{"cat": "weapons", "id": "shotgun_damage", "name": "Shotgun Damage", "desc": "+12% shotgun damage per level", "max": 5, "base": 70, "mult": 1.7},
	{"cat": "weapons", "id": "shotgun_rate", "name": "Shotgun Fire Rate", "desc": "+8% shotgun fire rate per level", "max": 5, "base": 70, "mult": 1.7},
	{"cat": "weapons", "id": "shotgun_mag", "name": "Shotgun Magazine", "desc": "+2 shotgun shells per level", "max": 5, "base": 50, "mult": 1.5},
	{"cat": "weapons", "id": "shotgun_reload", "name": "Shotgun Reload", "desc": "12% faster shotgun reload per level", "max": 5, "base": 50, "mult": 1.5},
	{"cat": "weapons", "id": "smg_unlock", "name": "Unlock SMG", "desc": "Unlock the SMG — very fast fire, big magazine (press 3 or the WPN button)", "max": 1, "base": 200, "mult": 1.0},
	{"cat": "weapons", "id": "smg_damage", "name": "SMG Damage", "desc": "+12% SMG damage per level", "max": 5, "base": 70, "mult": 1.7},
	{"cat": "weapons", "id": "smg_rate", "name": "SMG Fire Rate", "desc": "+8% SMG fire rate per level", "max": 5, "base": 70, "mult": 1.7},
	{"cat": "weapons", "id": "smg_mag", "name": "SMG Magazine", "desc": "+6 SMG magazine per level", "max": 5, "base": 50, "mult": 1.5},
	{"cat": "weapons", "id": "smg_reload", "name": "SMG Reload", "desc": "12% faster SMG reload per level", "max": 5, "base": 50, "mult": 1.5},
	{"cat": "weapons", "id": "rifle_unlock", "name": "Unlock Hunting Rifle", "desc": "Unlock the hunting rifle — huge damage, long range, slow fire (press 4 or the WPN button)", "max": 1, "base": 300, "mult": 1.0},
	{"cat": "weapons", "id": "rifle_damage", "name": "Rifle Damage", "desc": "+15% rifle damage per level", "max": 5, "base": 80, "mult": 1.7},
	{"cat": "weapons", "id": "rifle_rate", "name": "Rifle Fire Rate", "desc": "+8% rifle fire rate per level", "max": 5, "base": 80, "mult": 1.7},
	{"cat": "weapons", "id": "rifle_mag", "name": "Rifle Magazine", "desc": "+1 rifle magazine per level", "max": 5, "base": 60, "mult": 1.5},
	{"cat": "weapons", "id": "rifle_reload", "name": "Rifle Reload", "desc": "12% faster rifle reload per level", "max": 5, "base": 60, "mult": 1.5},
	{"cat": "weapons", "id": "sniper_unlock", "name": "Unlock M170 Sniper Rifle", "desc": "Unlock the M170 sniper — massive damage, longest range, slowest fire (press 5 or the WPN button)", "max": 1, "base": 450, "mult": 1.0},
	{"cat": "weapons", "id": "sniper_damage", "name": "Sniper Damage", "desc": "+15% sniper damage per level", "max": 5, "base": 90, "mult": 1.7},
	{"cat": "weapons", "id": "sniper_rate", "name": "Sniper Fire Rate", "desc": "+8% sniper fire rate per level", "max": 5, "base": 90, "mult": 1.7},
	{"cat": "weapons", "id": "sniper_mag", "name": "Sniper Magazine", "desc": "+1 sniper magazine per level", "max": 5, "base": 60, "mult": 1.5},
	{"cat": "weapons", "id": "sniper_reload", "name": "Sniper Reload", "desc": "12% faster sniper reload per level", "max": 5, "base": 60, "mult": 1.5},
	{"cat": "weapons", "id": "ak_unlock", "name": "Unlock AK-47", "desc": "Unlock the AK-47 — full-auto, big magazine, mid damage (press 6 or the WPN button)", "max": 1, "base": 400, "mult": 1.0},
	{"cat": "weapons", "id": "ak_damage", "name": "AK-47 Damage", "desc": "+12% AK-47 damage per level", "max": 5, "base": 80, "mult": 1.7},
	{"cat": "weapons", "id": "ak_rate", "name": "AK-47 Fire Rate", "desc": "+8% AK-47 fire rate per level", "max": 5, "base": 80, "mult": 1.7},
	{"cat": "weapons", "id": "ak_mag", "name": "AK-47 Magazine", "desc": "+6 AK-47 magazine per level", "max": 5, "base": 60, "mult": 1.5},
	{"cat": "weapons", "id": "ak_reload", "name": "AK-47 Reload", "desc": "12% faster AK-47 reload per level", "max": 5, "base": 60, "mult": 1.5},
	{"cat": "defense", "id": "turret", "name": "Auto-Turret", "desc": "A turret by the shack that shoots zombies on its own — more damage + faster fire per level, a second turret at Lv 3", "max": 3, "base": 120, "mult": 1.8},
	{"cat": "defense", "id": "electric", "name": "Electric Fence", "desc": "Zombies chewing the fence take 8 damage/s per level — the wire crackles blue", "max": 3, "base": 90, "mult": 1.7},
	{"cat": "defense", "id": "mines", "name": "Land Mines", "desc": "+3 mines per level, refilled every wave — a zombie that steps on one blows up and hurts everything nearby", "max": 3, "base": 80, "mult": 1.7},
	{"cat": "defense", "id": "repair", "name": "Fence Repair", "desc": "Instantly repairs every fence segment to full HP (even broken ones stand back up) and +20 max HP", "max": 5, "base": 40, "mult": 1.6},
	{"cat": "home", "id": "fence", "name": "Reinforced Fence", "desc": "+60 fence HP per level — the fence holds longer", "max": 3, "base": 60, "mult": 1.8},
	{"cat": "home", "id": "barbed", "name": "Barbed Wire", "desc": "Zombies chewing the fence take 3 damage/s per level", "max": 3, "base": 50, "mult": 1.7},
	{"cat": "home", "id": "spikes", "name": "Spike Traps", "desc": "Spike strips inside the fence: more damage per level", "max": 3, "base": 70, "mult": 1.8},
	{"cat": "home", "id": "porch", "name": "Porch Lights", "desc": "Brighter lights, thinner fog — see them coming", "max": 3, "base": 60, "mult": 1.7},
]

const OUTFIT_COSTS: Array = [0, 60, 60, 120, 150, 150]
const HAT_COSTS: Array = [0, 40, 40, 80, 100]
const ARM_COSTS: Array = [0, 100]

var game: Node = null
var _tab := "stats"
var _tokens_label: Label
var _list: VBoxContainer
var _tab_buttons: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(900, 560)
	panel.add_theme_stylebox_override("panel", _style(COL_PANEL, COL_GREEN_DIM, 14, 2))
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	var title := _label("SPEND TOKENS", 34, COL_GREEN)
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_tokens_label = _label("", 28, COL_GOLD)
	header.add_child(_tokens_label)
	var close_btn := _button("X", 24)
	close_btn.custom_minimum_size = Vector2(56, 56)
	close_btn.pressed.connect(func() -> void: closed.emit())
	header.add_child(close_btn)
	vb.add_child(header)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	for t in [["stats", "STATS"], ["weapons", "WEAPONS"], ["avatar", "AVATAR"], ["defense", "DEFENSE"], ["home", "HOME"], ["special", "SPECIAL"]]:
		var b := _button(t[1], 22)
		b.custom_minimum_size = Vector2(140, 56)
		b.toggle_mode = true
		b.pressed.connect(_set_tab.bind(t[0]))
		tabs.add_child(b)
		_tab_buttons[t[0]] = b
	vb.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_set_tab("stats")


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


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _button(text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", COL_TEXT)
	b.add_theme_stylebox_override("normal", _style(COL_PANEL2, COL_GREEN_DIM))
	b.add_theme_stylebox_override("hover", _style(Color("243d18"), COL_GREEN))
	b.add_theme_stylebox_override("pressed", _style(Color("0f2a12"), COL_GREEN))
	b.add_theme_stylebox_override("disabled", _style(Color("101408"), Color("3a4a33")))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_disabled_color", COL_MUTED)
	return b


func _set_tab(tab: String) -> void:
	_tab = tab
	for k in _tab_buttons.keys():
		(_tab_buttons[k] as Button).button_pressed = (k == tab)
	_refresh()


func _cost(item: Dictionary, level: int) -> int:
	return int(float(item["base"]) * pow(float(item["mult"]), level))


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	var special := int(game.save_data.get("special_currency", 0))
	var spent := 0
	var su: Dictionary = game.save_data.get("special_upgrades", {}) as Dictionary
	for k in su.keys():
		spent += int(su[k])
	_tokens_label.text = "TOKENS: %d  SPECIAL: %d" % [int(game.save_data["tokens"]), max(0, special - spent)]
	if _tab == "avatar":
		_build_avatar_rows()
		return
	if _tab == "special":
		_build_special_rows()
		return
	for item in SHOP:
		if item["cat"] != _tab:
			continue
		var lvl: int = game.upgrade_level(item["id"])
		var maxed := lvl >= int(item["max"])
		var cost := 0 if maxed else _cost(item, lvl)
		var row := _row(item["name"], item["desc"], "Lv %d/%d" % [lvl, int(item["max"])],
			"MAXED" if maxed else "%d TOKENS" % cost)
		var buy := row.get_meta("buy") as Button
		buy.disabled = maxed or game.save_data["tokens"] < cost
		if String(item["id"]).ends_with("_unlock") and lvl > 0:
			buy.disabled = true
		buy.pressed.connect(_buy.bind(item))
		_list.add_child(row)


func _row(name: String, desc: String, level_text: String, cost_text: String) -> PanelContainer:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _style(COL_PANEL2, COL_GREEN_DIM, 10, 1))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(_label(name, 24, COL_TEXT))
	vb.add_child(_label(desc, 18, COL_MUTED))
	h.add_child(vb)
	h.add_child(_label(level_text, 22, COL_GREEN))
	h.add_child(_label(cost_text, 22, COL_GOLD))
	var buy := _button("BUY", 22)
	buy.custom_minimum_size = Vector2(120, 56)
	h.add_child(buy)
	row.add_child(h)
	row.set_meta("buy", buy)
	return row


func _buy(item: Dictionary) -> void:
	if game.buy_upgrade(item["id"]):
		AudioGen.play_click(game)
		if game.has_method("_say_dialogue"):
			game._say_dialogue("sh-2-01")
		_refresh()
	else:
		if game.has_method("_say_dialogue"):
			game._say_dialogue("sh-2-05")


func _build_avatar_rows() -> void:
	var av: Dictionary = game.save_data["avatar"]
	# Outfits.
	_list.add_child(_label("OUTFIT — changes Jesse's shirt, pants and arms in-game", 20, COL_GREEN))
	for i in Player.OUTFITS.size():
		var o: Dictionary = Player.OUTFITS[i]
		var owned: bool = int(i) in (av["outfits_owned"] as Array)
		var equipped := int(av["outfit"]) == i
		var cost_text := "EQUIPPED" if equipped else ("OWNED" if owned else "%d TOKENS" % OUTFIT_COSTS[i])
		var row := _row(String(o["name"]), "Jesse's outfit, visible in third person + top-down", "", cost_text)
		var buy := row.get_meta("buy") as Button
		buy.text = "EQUIP" if owned else "BUY"
		buy.disabled = equipped or (not owned and game.save_data["tokens"] < OUTFIT_COSTS[i])
		buy.pressed.connect(_buy_avatar.bind("outfit", i))
		_list.add_child(row)
	_list.add_child(_label("HAT — visible on Jesse's head in third person + top-down", 20, COL_GREEN))
	for i in Player.HATS.size():
		var owned_h: bool = int(i) in (av["hats_owned"] as Array)
		var equipped_h := int(av["hat"]) == i
		var cost_text_h := "EQUIPPED" if equipped_h else ("OWNED" if owned_h else "%d TOKENS" % HAT_COSTS[i])
		var row2 := _row(String(Player.HATS[i]), "A hat for Jesse", "", cost_text_h)
		var buy2 := row2.get_meta("buy") as Button
		buy2.text = "EQUIP" if owned_h else "BUY"
		buy2.disabled = equipped_h or (not owned_h and game.save_data["tokens"] < HAT_COSTS[i])
		buy2.pressed.connect(_buy_avatar.bind("hat", i))
		_list.add_child(row2)
	_list.add_child(_label("ARMS — real first-person arms holding the gun (Rafferty set is animated)", 20, COL_GREEN))
	for i in Player.ARMS.size():
		var a: Dictionary = Player.ARMS[i]
		var owned_a: bool = int(i) in (av["arms_owned"] as Array)
		var equipped_a := int(av["arms"]) == i
		var cost_text_a := "EQUIPPED" if equipped_a else ("OWNED" if owned_a else "%d TOKENS" % ARM_COSTS[i])
		var row3 := _row(String(a["name"]), "First-person arms, visible holding the gun", "", cost_text_a)
		var buy3 := row3.get_meta("buy") as Button
		buy3.text = "EQUIP" if owned_a else "BUY"
		buy3.disabled = equipped_a or (not owned_a and game.save_data["tokens"] < ARM_COSTS[i])
		buy3.pressed.connect(_buy_avatar.bind("arms", i))
		_list.add_child(row3)


func _buy_avatar(kind: String, idx: int) -> void:
	if game.buy_avatar(kind, idx):
		AudioGen.play_click(game)
		_refresh()


func _special_cost() -> int:
	return 1


func _build_special_rows() -> void:
	var su: Dictionary = game.save_data.get("special_upgrades", {"armor":0,"power":0,"luck":0}) as Dictionary
	var total := int(game.save_data.get("special_currency", 0))
	var spent := int(su.get("armor",0)) + int(su.get("power",0)) + int(su.get("luck",0))
	var avail: int = max(0, total - spent)
	_list.add_child(_label("SPECIAL CURRENCY — spend found tokens on Armor / Power / Luck (max 3 each).", 20, COL_GREEN))
	_list.add_child(_label("Available: %d   (found %d / 9)" % [avail, total], 20, COL_GOLD))
	var defs := [
		{"id":"armor","name":"Armor Track","desc":"+Armor: take less damage from zombies/hits per level."},
		{"id":"power","name":"Power Track","desc":"+Power: deal more damage per level."},
		{"id":"luck","name":"Luck Track","desc":"+Luck: better token/drop luck per level."},
	]
	for d in defs:
		var lvl := int(su.get(d["id"], 0))
		var maxed := lvl >= 3
		var cost_text := "MAXED" if maxed else "1 SPECIAL"
		var row := _row(String(d["name"]), String(d["desc"]), "Lv %d/3" % lvl, cost_text)
		var buy := row.get_meta("buy") as Button
		buy.disabled = maxed or avail < _special_cost()
		buy.pressed.connect(_buy_special.bind(String(d["id"])))
		_list.add_child(row)


func _buy_special(track: String) -> void:
	var su: Dictionary = game.save_data.get("special_upgrades", {"armor":0,"power":0,"luck":0}) as Dictionary
	var total := int(game.save_data.get("special_currency", 0))
	var spent := int(su.get("armor",0)) + int(su.get("power",0)) + int(su.get("luck",0))
	var avail: int = max(0, total - spent)
	var lvl := int(su.get(track, 0))
	if lvl >= 3:
		if game.has_method("_say_dialogue"):
			game._say_dialogue("sh-2-06")
		return
	if avail < _special_cost():
		if game.has_method("_say_dialogue"):
			game._say_dialogue("sh-2-05")
		return
	su[track] = lvl + 1
	game.save_data["special_upgrades"] = su
	GameSave.write_save(game.save_data)
	AudioGen.play_click(game)
	if game.has_method("_say_dialogue"):
		match track:
			"armor": game._say_dialogue("sh-2-02")
			"power": game._say_dialogue("sh-2-03")
			"luck": game._say_dialogue("sh-2-04")
	_refresh()
