# Inferno fix 2 (founder, 2026-12-27)

| Ask | What it was | Now |
|---|---|---|
| The circled patch on Inferno's arm (screenshot: Inferno on the quad in town, seen from his left) | Unpainted skin on the back of his left upper arm, covered while he stands, open when he reaches for the bar; and skin behind the shoulder that did not lean with his chest | `tools/ep2_forge/inferno_hidden_fur.py`, `Ep2BullHipFire._hold_bars` |
| Hold the rifle upright like the picture "Inferno Bull with rifle" (asked before) | That stance was used only while he stood and talked in town; everywhere else he had both hands on the rifle before his chest | `Ep2BullHero.at_ease` is the default, walking too |

Stays: on the quad the rifle is on the handlebar mount (founder notes 2026-12-24).
Pictures: `docs/captures/inferno-arm-stance/`.
