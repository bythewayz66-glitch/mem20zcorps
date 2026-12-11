class_name Powers
extends RefCounted
## The superpowers system (v1.7.0): a data-driven registry of every power
## in the game. A power is earned by clearing content (never bought, never
## picked up), bound to one key, and gated by a cooldown. Fireball is the
## first power; adding another is a DEF entry + an input action of the same
## name (see input_setup.gd) + an effect branch in Game._use_power.
##
## Saints Row is the model: in Saints Row IV powers are quest rewards that
## grow with the story, slotted on the HUD with cooldowns. ZCorpse keeps
## that shape but combat-only — no traversal powers, so driving stays the
## power fantasy and the race track still matters.

const DEFS := {
	"heal": {
		"name": "Heal",
		"desc": "Hold to slowly heal",
		"key": "H",
		"cooldown": 0.0,
		"unlock_hint": "BUILT IN",
		"builtin": true,
	},
	"fireball": {
		"name": "Fireball",
		"desc": "Hurl an exploding fireball",
		"key": "F",
		"cooldown": 2.0,
		"unlock_hint": "CLEAR THE TOWER",
	},
	"glide": {
		"name": "Glide",
		"desc": "Hold to glide while falling (no lift)",
		"key": "G",
		"cooldown": 0.0,
		"unlock_hint": "SLAY OPENCLAW",
	},
}


static func ids() -> Array:
	return DEFS.keys()


static func def(id: String) -> Dictionary:
	return DEFS.get(id, {}) as Dictionary


static func cooldown(id: String) -> float:
	return float(def(id).get("cooldown", 0.0))


static func unlock_hint(id: String) -> String:
	return String(def(id).get("unlock_hint", ""))
