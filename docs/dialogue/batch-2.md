# Batch 2 — dialogue for ZCorpse

Status: APPROVED by Jesse Dec 11, 2026 as written (52 lines).

Drafted Dec 11, 2026 under the approved story bible + placement
map. Defaults used where Jesse hasn't ruled: NPCs know Playto by
name; the tower company stays deliberately unnamed; OpenClaw
taunts are text lines (machine voice still Jesse's call).
Only Jesse approves the lines.

## Event levels — Supply Run
| id | speaker | trigger | line |
|---|---|---|---|
| ev-2-01 | Local | TALK TO LOCAL (briefing) | Jesse! Thank God. The Conoco's got supplies in the back and about forty dead between us and 'em. |
| ev-2-02 | Local | Briefing | One wave. That's all I'm asking. You clear it, we eat this week. |
| ev-2-03 | Local | Briefing | Playto coming? Good. That dog's got better instincts than half this town. |
| ev-2-04 | Local | Wave starts | Here they come down Main! Hold the lot, Jesse! |
| ev-2-05 | Local | Wave cleared | You did it. You actually did it. Take your cut — you earned every can. |
| ev-2-06 | Local | Return to town | Tell 'em on Walnut the Conoco run worked. Tell 'em we're still here. |

## Event levels — Lost Cache
| id | speaker | trigger | line |
|---|---|---|---|
| ev-2-07 | Local | INSPECT CACHE (briefing) | Somebody stashed three caches around town before it went bad. Nobody remembers who. Everybody wants 'em. |
| ev-2-08 | Local | Briefing | Find all three, Jesse. And if the dead find you first — well. Run loud or run quiet, your call. |
| ev-2-09 | Jesse | Cache 1 of 3 found | One down. Somebody packed this like they knew. |
| ev-2-10 | Jesse | Cache 2 of 3 found | Two. Whoever you were — thanks. |
| ev-2-11 | Jesse | Cache 3 of 3 found | That's all three. La Jara provides. |
| ev-2-12 | Local | Event complete | You found 'em all? Jesse, this town owes you more than it can pay. |

## Tower — floor entry
| id | speaker | trigger | line |
|---|---|---|---|
| tw-2-01 | Jesse | Floor 1 entry | Okay. Ground floor. Everybody here used to have a desk and a lunch break. |
| tw-2-02 | Jesse | Floor 2 entry | Executives. Even dead, they dress better than me. |
| tw-2-03 | Jesse | Floor 3 entry | Security floor. Of course the guards got tougher. They always do. |
| tw-2-04 | Jesse | Floor 4 entry | The boardroom. Twelve chairs, twelve reasons this town went to hell. |
| tw-2-05 | Jesse | Floor 5 entry | What were they keeping up here? No — don't answer that. I can see it moving. |
| tw-2-06 | Jesse | Roof entry | The roof. And there's the machine they left in charge. |

## Tower — hiders
| id | speaker | trigger | line |
|---|---|---|---|
| tw-2-07 | Hider | Discovered, F1–F2 | Don't shoot! I'm alive! I've been in this closet since Tuesday! |
| tw-2-08 | Hider | Discovered | You're Jesse, right? From Walnut? God, it's good to see a face that blinks. |
| tw-2-09 | Hider | Freed | The stairs down are clear? Then I'm gone. Tell my sister I made it. |
| tw-2-10 | Hider | Discovered, F3–F4 | The guards changed first. We heard them through the walls for days. |
| tw-2-11 | Hider | Freed, F5 | The cages — they break out when you get close. Please tell me you already know that. |

## Tower — captain / board taunts (living? no — the dead don't talk; these are PA recordings)
| id | speaker | trigger | line |
|---|---|---|---|
| tw-2-12 | PA recording | Floor 3 entry | [recording] Security reminder: all personnel will remain at their posts. Remain at your posts. Remain— |
| tw-2-13 | PA recording | Floor 4 entry | [recording] The board thanks you for your loyalty. Loyalty is forever. Forever. Forever. |
| tw-2-14 | PA recording | Floor 5 entry | [recording] Containment is a team effort. Please do not tap on the glass. |

## OpenClaw — boss taunts (text; machine voice is Jesse's call)
| id | speaker | trigger | line |
|---|---|---|---|
| oc-2-01 | OpenClaw | Fight start | INTRUDER IDENTIFIED: JESSE. THREAT LEVEL: LOCAL. |
| oc-2-02 | OpenClaw | Phase 1 telegraph | CHARGE SEQUENCE ARMED. PLEASE REMAIN STATIONARY. |
| oc-2-03 | OpenClaw | Phase 1 charge missed | RECALCULATING. YOU MOVE LIKE A TOWN THAT REFUSES TO DIE. |
| oc-2-04 | OpenClaw | Phase 2 begins | ESCALATION APPROVED. THE ROOF IS MINE. THE SKY IS MINE. |
| oc-2-05 | OpenClaw | Hit by fireball | FIRE DETECTED. FIRE WAS NOT IN THE PROJECTION. |
| oc-2-06 | OpenClaw | Low health | SYSTEMS FAILING. TELL THE TOWN... THE TOWN WAS NEVER THEIRS. |
| oc-2-07 | OpenClaw | Death | SIGNAL LOST. LA JARA... IS... YOURS. |
| oc-2-08 | Jesse | Glide granted | The sky's ours again. Come on, Playto — let's fly home. |

## Playto greetings
| id | speaker | trigger | line |
|---|---|---|---|
| pl-2-01 | Ambient NPC | Playto within 5 m | Playto! There's my girl. Still keeping Jesse alive, huh? |
| pl-2-02 | Ambient NPC | Playto within 5 m | That dog's braver than all of us. Don't tell her I said so. |
| pl-2-03 | Cop | Playto within 5 m, Noise <50 | Officer Playto. Best nose on the force. |
| pl-2-04 | Jesse | Playto retrieves token | Good girl. Every single time. |
| pl-2-05 | Jesse | Playto attacks zombie | Get 'em, Playto! That's my girl! |
| pl-2-06 | Jesse | Player idle 30 s with Playto near | Twenty-two years you looked after me. Guess we're not done yet. |

## Shop — currency shopkeeper
| id | speaker | trigger | line |
|---|---|---|---|
| sh-2-01 | Shopkeeper | Shop open | Jesse! Armor, power, luck — I trade in the good tokens now. Cash is for lighting fires. |
| sh-2-02 | Shopkeeper | Buy armor | Smart. Main Street's not getting any softer. |
| sh-2-03 | Shopkeeper | Buy power | Hit 'em harder. They'd do the same to you. |
| sh-2-04 | Shopkeeper | Buy luck | Luck. In La Jara. Hey — it's worked for you so far. |
| sh-2-05 | Shopkeeper | Can't afford | Come back with tokens, Jesse. The dead are carrying plenty. |
| sh-2-06 | Shopkeeper | Track maxed | That's as good as it gets, friend. You're the upgrade now. |

## Track — Track Lot host
| id | speaker | trigger | line |
|---|---|---|---|
| tr-2-01 | Track host | Track entry | Welcome to the Track Lot, Jesse! Fastest dirt in the San Luis Valley! |
| tr-2-02 | Track host | First car skill grant | You can drive anything in town now. Try not to prove it all at once. |
| tr-2-03 | Track host | Race start | Green green green! And watch the chicane — she bites! |
| tr-2-04 | Track host | Player crashes | Ooh! The Sanremo felt that one! She's fine. Probably. |
| tr-2-05 | Track host | Player finishes | That's a lap, Jesse! The zombies are applauding. Slowly. With their whole arms. |
