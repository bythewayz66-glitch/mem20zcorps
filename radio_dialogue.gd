class_name RadioDialogue
extends RefCounted

const STATION_NAME := "KZED 104.7 — La Jara's Last Station"

const ADS := [
	{"id":"ad-01","project":"mem20","line":"Tired of your AI forgetting everything you told it yesterday? MEM20 remembers — and it can prove WHY it believes what it believes. Trusted, auditable memory for agents that actually work. MEM20. Because 'as an AI language model, I don't recall' is not a business plan."},
	{"id":"ad-02","project":"mem20","line":"Your agents are lying to you. Not evil — just forgetful. MEM20 gives them a memory with receipts. Every fact, where it came from, when it changed. MEM20 dot com. Sleep well. They remember so you don't have to."},
	{"id":"ad-03","project":"Teamz","line":"One guy. One idea. A whole company of AI agents that design it, build it, ship it, and sell it — while you make the master decisions. That's TEAMZ. Your agents, your rules, running twenty-four seven. The future doesn't clock out."},
	{"id":"ad-04","project":"Teamz","line":"Hiring is hard. Firing is harder. TEAMZ agents never call in sick, never steal your lunch from the fridge, and they push to GitHub at 3 a.m. without complaining. TEAMZ. Build the company. Skip the HR department."},
	{"id":"ad-05","project":"Dreamz","line":"Somewhere in La Jara, a machine is dreaming up inventions nobody asked for — and some of them are brilliant. DREAMZ: the dreamer that never sleeps, so your roadmap never stops. Side effects include waking up to a finished product."},
	{"id":"ad-06","project":"CueLiez","line":"He said he was at work. His face said otherwise. CUELIEZ reads the cues people can't hide — voice, face, words, context. Know when the story doesn't match the storyteller. CUELIEZ. The truth has a tell."},
	{"id":"ad-07","project":"Kilnz","line":"Blender called. It wants its learning curve back. KILNZ is the 3D modeler built for AI agents first — hundreds of operations, zero mouse required. If your agent can think it, KILNZ can build it. KILNZ. Fired in the kiln, shipped in the game."},
	{"id":"ad-08","project":"ZCorpse","line":"This commercial is brought to you by ZCORPSE — the game you're literally playing right now. Yes, we advertise inside our own apocalypse. The zombies hate it. The ratings love it. ZCORPSE. Tell your friends. If they're still alive."},
	{"id":"ad-09","project":"mem20 shop","line":"Team plan, business plan, scale plan, enterprise plan — MEM20 pricing so simple even a zombie could pick one. And the zombies around here used to work in sales. MEM20 dot com, slash shop. First sale gets a parade. Probably."},
	{"id":"ad-10","project":"Teamz/Dreamz","line":"TEAMZ builds it. DREAMZ invents what's next. MEM20 remembers all of it. One founder, one valley, an entire AI company that never sleeps. This is the part where the big guys in California start sweating."},
	{"id":"ad-11","project":"CueLiez","line":"Your kid says the dog ate the homework. CUELIEZ says check the dog's face. Consent-first cue reading for people who'd rather know. CUELIEZ — because 'trust me' is not evidence."},
	{"id":"ad-12","project":"Playto","line":"A word from our sponsor: PLAYTO. She remembers everything, keeps the story straight, and only bothers the boss when it matters. Chief of Staff to the founder. Playto — the one who remembers. Good girl."},
]

const HOSTS := [
	{"id":"host-01","segment":"intro","line":"GOOD MORNING LA JARA! You're listening to the last voice in the valley that isn't moaning. Let's rock."},
	{"id":"host-02","segment":"traffic","line":"Traffic report: Main Street is clear, Walnut is clear, and there's a horde by the Circle K, so maybe take Third. You're welcome."},
	{"id":"host-03","segment":"weather","line":"Weather: sunny, slight chance of shambling. Hydrate, people. The dead don't drink water and look how they turned out."},
	{"id":"host-04","segment":"shoutout","line":"Shoutout to Jesse, wherever he is out there. The man's clearing this town one street at a time and he still finds time to steal cars. Legend."},
	{"id":"host-05","segment":"ad break","line":"We gotta pay the bills, La Jara. And by bills I mean the founder's projects. Roll the commercials."},
	{"id":"host-06","segment":"sign-off","line":"That's my time. Keep the noise down, keep the doors locked, and if you see a dachshund following a man with a gun — that's Playto. She's with us."},
]

const BATCH2 := {
	"ev-2-01": {"id":"ev-2-01","speaker":"Local","trigger":"TALK TO LOCAL (briefing)","line":"Jesse! Thank God. The Conoco's got supplies in the back and about forty dead between us and 'em."},
	"ev-2-02": {"id":"ev-2-02","speaker":"Local","trigger":"Briefing","line":"One wave. That's all I'm asking. You clear it, we eat this week."},
	"ev-2-03": {"id":"ev-2-03","speaker":"Local","trigger":"Briefing","line":"Playto coming? Good. That dog's got better instincts than half this town."},
	"ev-2-04": {"id":"ev-2-04","speaker":"Local","trigger":"Wave starts","line":"Here they come down Main! Hold the lot, Jesse!"},
	"ev-2-05": {"id":"ev-2-05","speaker":"Local","trigger":"Wave cleared","line":"You did it. You actually did it. Take your cut — you earned every can."},
	"ev-2-06": {"id":"ev-2-06","speaker":"Local","trigger":"Return to town","line":"Tell 'em on Walnut the Conoco run worked. Tell 'em we're still here."},
	"ev-2-07": {"id":"ev-2-07","speaker":"Local","trigger":"INSPECT CACHE (briefing)","line":"Somebody stashed three caches around town before it went bad. Nobody remembers who. Everybody wants 'em."},
	"ev-2-08": {"id":"ev-2-08","speaker":"Local","trigger":"Briefing","line":"Find all three, Jesse. And if the dead find you first — well. Run loud or run quiet, your call."},
	"ev-2-09": {"id":"ev-2-09","speaker":"Jesse","trigger":"Cache 1 of 3 found","line":"One down. Somebody packed this like they knew."},
	"ev-2-10": {"id":"ev-2-10","speaker":"Jesse","trigger":"Cache 2 of 3 found","line":"Two. Whoever you were — thanks."},
	"ev-2-11": {"id":"ev-2-11","speaker":"Jesse","trigger":"Cache 3 of 3 found","line":"That's all three. La Jara provides."},
	"ev-2-12": {"id":"ev-2-12","speaker":"Local","trigger":"Event complete","line":"You found 'em all? Jesse, this town owes you more than it can pay."},
	"tw-2-01": {"id":"tw-2-01","speaker":"Jesse","trigger":"Floor 1 entry","line":"Okay. Ground floor. Everybody here used to have a desk and a lunch break."},
	"tw-2-02": {"id":"tw-2-02","speaker":"Jesse","trigger":"Floor 2 entry","line":"Executives. Even dead, they dress better than me."},
	"tw-2-03": {"id":"tw-2-03","speaker":"Jesse","trigger":"Floor 3 entry","line":"Security floor. Of course the guards got tougher. They always do."},
	"tw-2-04": {"id":"tw-2-04","speaker":"Jesse","trigger":"Floor 4 entry","line":"The boardroom. Twelve chairs, twelve reasons this town went to hell."},
	"tw-2-05": {"id":"tw-2-05","speaker":"Jesse","trigger":"Floor 5 entry","line":"What were they keeping up here? No — don't answer that. I can see it moving."},
	"tw-2-06": {"id":"tw-2-06","speaker":"Jesse","trigger":"Roof entry","line":"The roof. And there's the machine they left in charge."},
	"tw-2-07": {"id":"tw-2-07","speaker":"Hider","trigger":"Discovered, F1–F2","line":"Don't shoot! I'm alive! I've been in this closet since Tuesday!"},
	"tw-2-08": {"id":"tw-2-08","speaker":"Hider","trigger":"Discovered","line":"You're Jesse, right? From Walnut? God, it's good to see a face that blinks."},
	"tw-2-09": {"id":"tw-2-09","speaker":"Hider","trigger":"Freed","line":"The stairs down are clear? Then I'm gone. Tell my sister I made it."},
	"tw-2-10": {"id":"tw-2-10","speaker":"Hider","trigger":"Discovered, F3–F4","line":"The guards changed first. We heard them through the walls for days."},
	"tw-2-11": {"id":"tw-2-11","speaker":"Hider","trigger":"Freed, F5","line":"The cages — they break out when you get close. Please tell me you already know that."},
	"tw-2-12": {"id":"tw-2-12","speaker":"PA recording","trigger":"Floor 3 entry","line":"[recording] Security reminder: all personnel will remain at their posts. Remain at your posts. Remain—"},
	"tw-2-13": {"id":"tw-2-13","speaker":"PA recording","trigger":"Floor 4 entry","line":"[recording] The board thanks you for your loyalty. Loyalty is forever. Forever. Forever."},
	"tw-2-14": {"id":"tw-2-14","speaker":"PA recording","trigger":"Floor 5 entry","line":"[recording] Containment is a team effort. Please do not tap on the glass."},
	"oc-2-01": {"id":"oc-2-01","speaker":"OpenClaw","trigger":"Fight start","line":"INTRUDER IDENTIFIED: JESSE. THREAT LEVEL: LOCAL."},
	"oc-2-02": {"id":"oc-2-02","speaker":"OpenClaw","trigger":"Phase 1 telegraph","line":"CHARGE SEQUENCE ARMED. PLEASE REMAIN STATIONARY."},
	"oc-2-03": {"id":"oc-2-03","speaker":"OpenClaw","trigger":"Phase 1 charge missed","line":"RECALCULATING. YOU MOVE LIKE A TOWN THAT REFUSES TO DIE."},
	"oc-2-04": {"id":"oc-2-04","speaker":"OpenClaw","trigger":"Phase 2 begins","line":"ESCALATION APPROVED. THE ROOF IS MINE. THE SKY IS MINE."},
	"oc-2-05": {"id":"oc-2-05","speaker":"OpenClaw","trigger":"Hit by fireball","line":"FIRE DETECTED. FIRE WAS NOT IN THE PROJECTION."},
	"oc-2-06": {"id":"oc-2-06","speaker":"OpenClaw","trigger":"Low health","line":"SYSTEMS FAILING. TELL THE TOWN... THE TOWN WAS NEVER THEIRS."},
	"oc-2-07": {"id":"oc-2-07","speaker":"OpenClaw","trigger":"Death","line":"SIGNAL LOST. LA JARA... IS... YOURS."},
	"oc-2-08": {"id":"oc-2-08","speaker":"Jesse","trigger":"Glide granted","line":"The sky's ours again. Come on, Playto — let's fly home."},
	"pl-2-01": {"id":"pl-2-01","speaker":"Ambient NPC","trigger":"Playto within 5 m","line":"Playto! There's my girl. Still keeping Jesse alive, huh?"},
	"pl-2-02": {"id":"pl-2-02","speaker":"Ambient NPC","trigger":"Playto within 5 m","line":"That dog's braver than all of us. Don't tell her I said so."},
	"pl-2-03": {"id":"pl-2-03","speaker":"Cop","trigger":"Playto within 5 m, Noise <50","line":"Officer Playto. Best nose on the force."},
	"pl-2-04": {"id":"pl-2-04","speaker":"Jesse","trigger":"Playto retrieves token","line":"Good girl. Every single time."},
	"pl-2-05": {"id":"pl-2-05","speaker":"Jesse","trigger":"Playto attacks zombie","line":"Get 'em, Playto! That's my girl!"},
	"pl-2-06": {"id":"pl-2-06","speaker":"Jesse","trigger":"Player idle 30 s with Playto near","line":"Twenty-two years you looked after me. Guess we're not done yet."},
	"sh-2-01": {"id":"sh-2-01","speaker":"Shopkeeper","trigger":"Shop open","line":"Jesse! Armor, power, luck — I trade in the good tokens now. Cash is for lighting fires."},
	"sh-2-02": {"id":"sh-2-02","speaker":"Shopkeeper","trigger":"Buy armor","line":"Smart. Main Street's not getting any softer."},
	"sh-2-03": {"id":"sh-2-03","speaker":"Shopkeeper","trigger":"Buy power","line":"Hit 'em harder. They'd do the same to you."},
	"sh-2-04": {"id":"sh-2-04","speaker":"Shopkeeper","trigger":"Buy luck","line":"Luck. In La Jara. Hey — it's worked for you so far."},
	"sh-2-05": {"id":"sh-2-05","speaker":"Shopkeeper","trigger":"Can't afford","line":"Come back with tokens, Jesse. The dead are carrying plenty."},
	"sh-2-06": {"id":"sh-2-06","speaker":"Shopkeeper","trigger":"Track maxed","line":"That's as good as it gets, friend. You're the upgrade now."},
	"tr-2-01": {"id":"tr-2-01","speaker":"Track host","trigger":"Track entry","line":"Welcome to the Track Lot, Jesse! Fastest dirt in the San Luis Valley!"},
	"tr-2-02": {"id":"tr-2-02","speaker":"Track host","trigger":"First car skill grant","line":"You can drive anything in town now. Try not to prove it all at once."},
	"tr-2-03": {"id":"tr-2-03","speaker":"Track host","trigger":"Race start","line":"Green green green! And watch the chicane — she bites!"},
	"tr-2-04": {"id":"tr-2-04","speaker":"Track host","trigger":"Player crashes","line":"Ooh! The Sanremo felt that one! She's fine. Probably."},
	"tr-2-05": {"id":"tr-2-05","speaker":"Track host","trigger":"Player finishes","line":"That's a lap, Jesse! The zombies are applauding. Slowly. With their whole arms."},
}

static func batch2_ids() -> Array:
	return BATCH2.keys()

static func line_for(id: String) -> String:
	if BATCH2.has(id): return String((BATCH2[id] as Dictionary).get("line",""))
	for a in ADS:
		if String(a.get("id","")) == id: return String(a.get("line",""))
	for h in HOSTS:
		if String(h.get("id","")) == id: return String(h.get("line",""))
	return ""
