class_name Levels
extends RefCounted
## The level arenas of the ZCorpse world map. Each reuses the same wave /
## token / upgrade systems with its own layout, mood and difficulty tuning.
## Level 6 is the free-roam town (v1.7.0): no waves, the whole town is open.
## Levels 7-10 are the tower interior (v1.11.0-v1.15.0): clear-out floors,
## not wave levels — they are entered from the town streets, never from
## the world map (world_map.gd only lists levels 0-5).
## Level 11 is the drivable race track course (v1.16.0), entered from the
## town Track Lot — on foot in this build (driving locked).
## Level 12 is tower Floor 5 (monsters, v1.17.0).
## Level 13 is the roof boss arena (OpenClaw, v1.18.0).

const TOWN_INDEX := 5
const TOWER_F1_INDEX := 6
const TOWER_F2_INDEX := 7
const TOWER_F3_INDEX := 8
const TOWER_F4_INDEX := 9
const TRACK_INDEX := 10
const TOWER_F5_INDEX := 11
const ROOF_INDEX := 12
const EVENT_SUPPLY_INDEX := 13
const EVENT_CACHE_INDEX := 14

const LEVELS: Array = [
	{
		"name": "The WaterShack Yard", "short": "WaterShack Yard",
		"desc": "Night one at Gabe's. Hold the yard, keep the shack standing.",
		"layout": "yard", "target_waves": 1,
		"count_mul": 1.0, "hp_mul": 1.0, "speed_mul": 1.0,
		"half": 20.0, "fence": true,
		"fog": Color(0.05, 0.09, 0.05), "fog_density": 0.016,
		"sky_top": Color(0.01, 0.02, 0.05), "sky_horizon": Color(0.10, 0.14, 0.10),
		"moon": Color(0.75, 0.85, 0.65), "ground": Color(0.10, 0.13, 0.08),
	},
	{
		"name": "The Front Yard & The Fence", "short": "Front Yard",
		"desc": "They're coming over the fence. The gate won't hold forever.",
		"layout": "front", "target_waves": 1,
		"count_mul": 1.15, "hp_mul": 1.1, "speed_mul": 1.05,
		"half": 22.0, "fence": true,
		"fog": Color(0.07, 0.08, 0.06), "fog_density": 0.018,
		"sky_top": Color(0.02, 0.02, 0.05), "sky_horizon": Color(0.13, 0.12, 0.08),
		"moon": Color(0.85, 0.75, 0.55), "ground": Color(0.12, 0.11, 0.08),
	},
	{
		"name": "The Shack Interior", "short": "Shack Interior",
		"desc": "Inside now. Tight corners, warm lamplight, nowhere to run.",
		"layout": "interior", "target_waves": 1,
		"count_mul": 1.0, "hp_mul": 1.15, "speed_mul": 1.1,
		"half": 12.0, "fence": false,
		"fog": Color(0.08, 0.06, 0.03), "fog_density": 0.010,
		"sky_top": Color(0.02, 0.01, 0.01), "sky_horizon": Color(0.12, 0.08, 0.04),
		"moon": Color(0.9, 0.7, 0.4), "ground": Color(0.16, 0.11, 0.07),
	},
	{
		"name": "Main Street, La Jara", "short": "Main Street",
		"desc": "The whole town's gone quiet. Hold the street till dawn.",
		"layout": "street", "target_waves": 1,
		"count_mul": 1.35, "hp_mul": 1.25, "speed_mul": 1.1,
		"half": 26.0, "fence": true,
		"fog": Color(0.05, 0.06, 0.09), "fog_density": 0.02,
		"sky_top": Color(0.01, 0.02, 0.06), "sky_horizon": Color(0.10, 0.10, 0.16),
		"moon": Color(0.7, 0.8, 0.95), "ground": Color(0.09, 0.09, 0.10),
	},
	{
		"name": "The Road", "short": "The Road",
		"desc": "Derby wreck, open ground, red moon. The last stand.",
		"layout": "road", "target_waves": 1,
		"count_mul": 1.5, "hp_mul": 1.4, "speed_mul": 1.2,
		"half": 28.0, "fence": false,
		"fog": Color(0.10, 0.04, 0.03), "fog_density": 0.02,
		"sky_top": Color(0.05, 0.01, 0.01), "sky_horizon": Color(0.25, 0.06, 0.04),
		"moon": Color(0.95, 0.35, 0.25), "ground": Color(0.11, 0.08, 0.06),
	},
	{
		"name": "La Jara — Free Roam", "short": "Free Roam",
		"desc": "The whole town is open. Roam, clear districts, find the tower.",
		"layout": "town", "target_waves": 0,
		"count_mul": 1.0, "hp_mul": 1.0, "speed_mul": 1.0,
		"half": 150.0, "fence": false,
		"fog": Color(0.05, 0.06, 0.09), "fog_density": 0.014,
		"sky_top": Color(0.01, 0.02, 0.06), "sky_horizon": Color(0.10, 0.10, 0.16),
		"moon": Color(0.7, 0.8, 0.95), "ground": Color(0.09, 0.09, 0.10),
	},
	{
		"name": "Opencode Inc — Floor 1", "short": "Tower F1",
		"desc": "Inside the tower. 45 employees and visitors — some chase, some hide till you're close. Clear the floor.",
		"layout": "tower", "target_waves": 0,
		"count_mul": 1.0, "hp_mul": 1.15, "speed_mul": 1.1,
		"half": 13.0, "fence": false,
		"fog": Color(0.06, 0.06, 0.05), "fog_density": 0.008,
		"sky_top": Color(0.02, 0.02, 0.02), "sky_horizon": Color(0.10, 0.09, 0.06),
		"moon": Color(0.9, 0.75, 0.45), "ground": Color(0.14, 0.14, 0.17),
	},
	{
		"name": "Opencode Inc — Floor 2", "short": "Tower F2",
		"desc": "The exec floor. 30 executives — tougher, slower, hit harder. Some hide behind desks and under the boardroom table. Clear the floor.",
		"layout": "tower", "target_waves": 0,
		"count_mul": 1.0, "hp_mul": 1.15, "speed_mul": 1.1,
		"half": 15.0, "fence": false,
		"fog": Color(0.05, 0.05, 0.06), "fog_density": 0.008,
		"sky_top": Color(0.02, 0.02, 0.03), "sky_horizon": Color(0.09, 0.09, 0.11),
		"moon": Color(0.85, 0.8, 0.6), "ground": Color(0.12, 0.12, 0.16),
	},
	{
		"name": "Opencode Inc — Floor 3", "short": "Tower F3",
		"desc": "The security floor. 25 guards and a captain — fast, trained, hit hard. Some hide in lockers and the break room. Clear the floor.",
		"layout": "tower", "target_waves": 0,
		"count_mul": 1.0, "hp_mul": 1.15, "speed_mul": 1.1,
		"half": 15.0, "fence": false,
		"fog": Color(0.04, 0.05, 0.07), "fog_density": 0.008,
		"sky_top": Color(0.01, 0.02, 0.04), "sky_horizon": Color(0.08, 0.10, 0.14),
		"moon": Color(0.75, 0.85, 1.0), "ground": Color(0.11, 0.12, 0.15),
	},
	{
		"name": "Opencode Inc — Floor 4", "short": "Tower F4",
		"desc": "The executive board floor. 12 board members and 6 aides — few, slow, very tough, heavy hits. Clear the floor.",
		"layout": "tower", "target_waves": 0,
		"count_mul": 1.0, "hp_mul": 1.15, "speed_mul": 1.1,
		"half": 15.0, "fence": false,
		"fog": Color(0.05, 0.04, 0.05), "fog_density": 0.008,
		"sky_top": Color(0.02, 0.01, 0.03), "sky_horizon": Color(0.10, 0.08, 0.10),
		"moon": Color(0.9, 0.82, 0.65), "ground": Color(0.13, 0.11, 0.12),
	},
	{
		"name": "La Jara Race Track", "short": "Race Track",
		"desc": "The drivable course. Driving arrives with the car build — on foot for now.",
		"layout": "track", "target_waves": 0,
		"count_mul": 1.0, "hp_mul": 1.0, "speed_mul": 1.0,
		"half": 60.0, "fence": false,
		"fog": Color(0.06, 0.07, 0.09), "fog_density": 0.008,
		"sky_top": Color(0.02, 0.03, 0.08), "sky_horizon": Color(0.18, 0.20, 0.28),
		"moon": Color(0.8, 0.85, 1.0), "ground": Color(0.10, 0.12, 0.09),
	},
	{
		"name": "Opencode Inc — Floor 5", "short": "Tower F5",
		"desc": "The monster lair. 20 lab-made monsters, 8 caged. Toughest regular zombies. Clear the floor.",
		"layout": "tower", "target_waves": 0,
		"count_mul": 1.0, "hp_mul": 1.15, "speed_mul": 1.1,
		"half": 15.0, "fence": false,
		"fog": Color(0.04, 0.08, 0.04), "fog_density": 0.012,
		"sky_top": Color(0.01, 0.03, 0.01), "sky_horizon": Color(0.06, 0.14, 0.08),
		"moon": Color(0.55, 1.0, 0.45), "ground": Color(0.10, 0.12, 0.10),
	},
	{
		"name": "Opencode Inc — Roof", "short": "Tower Roof",
		"desc": "The roof. One boss: OpenClaw. Slay it to earn Glide.",
		"layout": "roof", "target_waves": 0,
		"count_mul": 1.0, "hp_mul": 1.0, "speed_mul": 1.0,
		"half": 18.0, "fence": false,
		"fog": Color(0.06, 0.07, 0.10), "fog_density": 0.010,
		"sky_top": Color(0.02, 0.03, 0.08), "sky_horizon": Color(0.16, 0.18, 0.26),
		"moon": Color(0.85, 0.9, 1.0), "ground": Color(0.18, 0.18, 0.20),
	},
]


static func story_count() -> int:
	return 13


static func count() -> int:
	return LEVELS.size()


static func get_level(i: int) -> Dictionary:
	if i == EVENT_SUPPLY_INDEX:
		return {
			"name": "Event: Supply Run", "short": "Event 1",
			"desc": "Help a local clear out a stash house. Kill the zombies and collect the reward.",
			"layout": "event_supply", "target_waves": 1,
			"count_mul": 0.7, "hp_mul": 0.8, "speed_mul": 0.9,
			"half": 18.0, "fence": false,
			"fog": Color(0.10, 0.08, 0.06), "fog_density": 0.01,
			"sky_top": Color(0.08, 0.06, 0.10), "sky_horizon": Color(0.20, 0.14, 0.12),
			"moon": Color(0.9, 0.7, 0.5), "ground": Color(0.16, 0.14, 0.12),
		}
	if i == EVENT_CACHE_INDEX:
		return {
			"name": "Event: Lost Cache", "short": "Event 2",
			"desc": "Find the lost cache markers before the dead close in.",
			"layout": "event_cache", "target_waves": 1,
			"count_mul": 0.6, "hp_mul": 0.8, "speed_mul": 0.9,
			"half": 18.0, "fence": false,
			"fog": Color(0.06, 0.08, 0.10), "fog_density": 0.01,
			"sky_top": Color(0.05, 0.06, 0.12), "sky_horizon": Color(0.16, 0.18, 0.24),
			"moon": Color(0.8, 0.85, 1.0), "ground": Color(0.12, 0.14, 0.12),
		}
	return LEVELS[clampi(i, 0, LEVELS.size() - 1)]


static func stars_for(health_frac: float) -> int:
	if health_frac >= 0.75:
		return 3
	if health_frac >= 0.4:
		return 2
	return 1
