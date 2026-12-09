class_name TowerData
extends RefCounted
## The tower side quest (v1.11.0): Opencode Inc, one of many enterable
## clear-outs in the town streets. Floors are designed one at a time
## (Jesse, Dec 7, 2026) and each floor is its own clear-out: kill every
## zombie on the floor, then the stairwell opens. The arc Jesse locked
## Dec 8, 2026: the quest ends with the player keeping the fireball power
## and a rooftop boss fight (boss identity still Jesse's call).

# Floor definitions, in quest order. Floors 1-4 are built (v1.11.0-v1.15.0);
# later floors add an entry here and a builder case in game.gd.
# count = zombies on the floor; hiders = zombies that stand dormant until
# the player gets within HIDER_RANGE (they hide among the desks).
# kind "exec" (floor 2): tougher, slower, harder-hitting executives.
# kind "security" (floor 3): fastest zombie type so far, fit guards plus
# a single guard captain spawned separately in the security office.
# kind "board" (floor 4): fewest, toughest human zombies (old money).
# kind "monster" (floor 5): lab-made monsters, toughest regular zombies.
#   caged monsters are dormant in cages until the player gets close.
const FLOORS: Array = [
	{
		"floor": 1, "name": "OPENCODE INC — FLOOR 1",
		"count": 45, "hiders": 15, "kind": "employee",
		"desc": "Employees and visitors. Some chase, some hide till you're close.",
	},
	{
		"floor": 2, "name": "OPENCODE INC — FLOOR 2",
		"count": 30, "hiders": 10, "kind": "exec",
		"desc": "Execs. Tougher, slower, hit harder. Some hide behind desks and under the boardroom table.",
	},
	{
		"floor": 3, "name": "OPENCODE INC — FLOOR 3",
		"count": 25, "hiders": 8, "kind": "security",
		"desc": "Security. Fast, trained guards and a captain in the security office. Some hide in lockers and the break room.",
	},
	{
		"floor": 4, "name": "OPENCODE INC — FLOOR 4",
		"count": 12, "hiders": 6, "kind": "board",
		"desc": "Executive board. Few, slow, very tough, heavy hits. Aides hide until you're close.",
	},
	{
		"floor": 5, "name": "OPENCODE INC — FLOOR 5",
		"count": 20, "hiders": 8, "kind": "monster",
		"desc": "Monster lair. 20 lab-made monsters — 8 caged break out when you get close. Toughest regular zombies.",
	},
]

const HIDER_RANGE := 8.0
const DOOR_RANGE := 3.0
# First-time clear bonus, paid once per floor.
const CLEAR_BONUS := 150
# Exec tuning (v1.13.0, Jesse Dec 8, 2026): ~1.5x employee toughness,
# slower, hit harder, worth more.
const EXEC_HP_MUL := 1.5
const EXEC_SPEED_MUL := 0.85
const EXEC_DMG_MUL := 1.5
const EXEC_SCORE := 150
# Security guard tuning (v1.14.0, Jesse Dec 8, 2026): 1.25x employee HP,
# fastest zombie type so far, hits harder than employees but less than execs.
# Employee baseline (wave 1, tower hp_mul 1.15 / speed_mul 1.1): 57.5 HP,
# 1.87 speed, 9 damage. Guards land at ~71.9 HP, ~2.15 speed, ~11 damage.
const SECURITY_HP_MUL := 1.252
const SECURITY_SPEED_MUL := 1.15
const SECURITY_DMG_MUL := 1.222
const SECURITY_SCORE := 125
# Guard captain (v1.14.0): single tougher zombie in the security office,
# ~3x employee HP, guard-like speed, heavier hit than guards.
const CAPTAIN_HP_MUL := 3.0
const CAPTAIN_SPEED_MUL := 1.15
const CAPTAIN_DMG_MUL := 1.778
const CAPTAIN_SCORE := 200
# Board tuning (v1.15.0, Jesse Dec 8, 2026): ~2x exec toughness, slower,
# very heavy hits. Employee baseline 57.5 HP / 1.87 speed / 9 damage.
# Board lands at ~172.5 HP, ~1.2 speed, ~27 damage.
const BOARD_HP_MUL := 3.0
const BOARD_SPEED_MUL := 0.642
const BOARD_DMG_MUL := 3.0
const BOARD_SCORE := 225
# Monster tuning (v1.17.0, Jesse Dec 8, 2026): toughest regular zombies.
# ~1.5x board HP, slower than guards but heavy, heaviest regular hits.
# Employee baseline 57.5 HP / 1.87 speed / 9 damage.
# Monsters land at ~250.1 HP, ~1.103 speed, ~35.1 damage.
const MONSTER_HP_MUL := 4.348
const MONSTER_SPEED_MUL := 0.589
const MONSTER_DMG_MUL := 3.9
const MONSTER_SCORE := 300

# OpenClaw (v1.18.0, Jesse Dec 8, 2026): tower final roof boss.
# Clearly above any one monster: 500 HP, 1.3 speed, 40 damage.
const OPENCLAW_HP := 500.0
const OPENCLAW_SPEED := 1.3
const OPENCLAW_DAMAGE := 40.0
const OPENCLAW_SCORE := 500
const OPENCLAW_TOKENS := 75
const OPENCLAW_NAME := "OPENCLAW"


static func floor_def(floor: int) -> Dictionary:
	for f in FLOORS:
		if int((f as Dictionary).get("floor", 0)) == floor:
			return f as Dictionary
	return {} as Dictionary


# The floor the tower door opens to: the next uncleared floor that
# exists, or the highest built floor again (replay) once all are clear.
static func next_enterable_floor(cleared: int) -> int:
	return mini(cleared + 1, FLOORS.size())
