class_name TowerData
extends RefCounted
## The tower side quest (v1.11.0): Opencode Inc, one of many enterable
## clear-outs in the town streets. Floors are designed one at a time
## (Jesse, Dec 7, 2026) and each floor is its own clear-out: kill every
## zombie on the floor, then the stairwell opens. The arc Jesse locked
## Dec 8, 2026: the quest ends with the player keeping the fireball power
## and a rooftop boss fight (boss identity still Jesse's call).

# Floor definitions, in quest order. Only floor 1 is built in v1.11.0;
# later floors add an entry here and a builder case in game.gd.
# count = zombies on the floor; hiders = zombies that stand dormant until
# the player gets within HIDER_RANGE (they hide among the desks).
const FLOORS: Array = [
	{
		"floor": 1, "name": "OPENCODE INC — FLOOR 1",
		"count": 45, "hiders": 15,
		"desc": "Employees and visitors. Some chase, some hide till you're close.",
	},
]

const HIDER_RANGE := 8.0
const DOOR_RANGE := 3.0
# First-time clear bonus, paid once per floor.
const CLEAR_BONUS := 150


static func floor_def(floor: int) -> Dictionary:
	for f in FLOORS:
		if int((f as Dictionary).get("floor", 0)) == floor:
			return f as Dictionary
	return {} as Dictionary
