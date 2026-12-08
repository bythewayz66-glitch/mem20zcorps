class_name TowerData
extends RefCounted
## The tower side quest (v1.11.0): Opencode Inc, one of many enterable
## clear-outs in the town streets. Floors are designed one at a time
## (Jesse, Dec 7, 2026) and each floor is its own clear-out: kill every
## zombie on the floor, then the stairwell opens. The arc Jesse locked
## Dec 8, 2026: the quest ends with the player keeping the fireball power
## and a rooftop boss fight (boss identity still Jesse's call).

# Floor definitions, in quest order. Floors 1-2 are built (v1.11.0, v1.13.0);
# later floors add an entry here and a builder case in game.gd.
# count = zombies on the floor; hiders = zombies that stand dormant until
# the player gets within HIDER_RANGE (they hide among the desks).
# kind "exec" (floor 2): tougher, slower, harder-hitting executives.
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


static func floor_def(floor: int) -> Dictionary:
	for f in FLOORS:
		if int((f as Dictionary).get("floor", 0)) == floor:
			return f as Dictionary
	return {} as Dictionary


# The floor the tower door opens to: the next uncleared floor that
# exists, or the highest built floor again (replay) once all are clear.
static func next_enterable_floor(cleared: int) -> int:
	return mini(cleared + 1, FLOORS.size())
