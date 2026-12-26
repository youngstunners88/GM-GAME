---
name: ep2-bar-drink-beat
description: The whiskey at the GoldMine saloon bar - the glass tips TOWARD the drinker's mouth, Inferno first lays his rifle on the bar with a heard clunk, then takes his glass, drinks, sets it down and picks the rifle up again. Use for "the whiskey moves in the wrong direction", "put down the rifle on the table and grab the glass", "sound of the rifle being placed", or any NPC who must free his hands of a gun to use something.
---

# The drink at the bar

**Built 2026-12-23:** `src/episode2/actors/ep2_bull_bar.gd` (states, rifle, glass, bend, head), `gold_town.gd` `_tick_bull_at_bar` / `_build_fp_glass`,
gate `tests/ep2_bar_drink_test.tscn`, pictures `tools/ep2_shots/touches_shot.tscn -- mode=drink eye=player|side|face|front`. Two facts the notes below missed:
`Ep2BullRestArm` pins both his arms to rest, so no clip can move them (solve the hands instead); he drinks LEFT-handed, because Lil Blunt stands on his left
and the rifle needs the bar to his right. His hand is open, not a fist: the glass sits between thumb and fingertips (`GLASS_IN_HAND`).

**Order since 2026-12-26 (`ep2-inferno-stance`):** he waits and talks in the stance, and the rifle lies on the bar for the drink only.

Code: `gold_town.gd` `_drink_together`, `_tick_drink`, `_pour_two`, `Beat.DRINKS`; `ep2_bull_hero.gd`; `ep2_bull_hip_fire.gd`.

## 1. Lil Blunt's glass (first person)
Camera space: the eye looks down -Z, so +Z is toward the mouth. To drink, the rim comes to the lips and the BASE lifts away:
the glass's +Y must gain +Z, a POSITIVE turn about X. The code turns it by -1.05 rad, which puts the rim at z -0.87, away from him.
- Flip the sign, then retune `FP_GLASS_LIP`: the rim, not the glass's centre, meets the lower edge of the view.
- Tilt follows the drink: near level while it rises, 35-60 degrees while he swallows, level again before it goes down.
- The whiskey inside is a fixed cylinder. Tipped, it must not poke through the glass; lower its level as he drinks.
- A glass with no hand is a floating prop. Show his own gloved hand round it (`ep2-lil-blunt-hands-arms`: the locked glove) with the rifle lowered.
- `_town_sfx("whiskey_gulp")` plays at the start of the lift. Move it to when the rim is at his lips.

## 2. Inferno puts the rifle down
While he stands, `Ep2BullHipFire.hold` is 1 and its right-hand solve overwrites the `Stand_and_Drink` clip: the hand stays on the rifle with the
glass parented to it. Freeing the hands is the fix; a new drink clip is not.

One owner, one enum on the hero: `BarRifle { HELD, LAYING, ON_BAR, LIFTING }`.

| Step | What is seen | Notes |
|---|---|---|
| 1 | He turns square to the bar | the barman serves both glasses meanwhile |
| 2 | LAYING, about 0.9 s | both hands take the rifle down flat, muzzle along the bar and away from everyone |
| 3 | contact | the sound plays on THIS frame, at the rifle (3D), once |
| 4 | ON_BAR | `hold` eases to 0, the rifle keeps a fixed world transform |
| 5 | right hand takes the glass | the glass joins the hand at contact, not before |
| 6 | toast, then he drinks | the rim to his muzzle, base up, same rule as section 1 |
| 7 | glass back on the bar | at contact, where the hand put it |
| 8 | LIFTING, before he leaves | hands on the rifle, then up; `hold` back to 1 |

Traps:
- `Ep2BullHero._step` hides the rifle unless `hold >= 0.999`, and `_sync_rifle` snaps it back to his fist on every skeleton update. Both must respect ON_BAR,
  or the rifle vanishes or jumps to his hand.
- The rifle rests on `BAR_TOP_Y` (1.20 m) by its lowest point, clear of both glasses, the coin, the darts box and the bar edge. Measure its bounds.
- `_tick_drink` calls `_pour_two()` to put the glasses back, which serves again. Set the glass down from the hand instead.
- Beat skipped, Lil Blunt walks out, a shot fired, the law steps in, save and load, revisit: from any state the rifle ends in his hands and no copy stays on the bar.
- He must never ride or fight without it. `ep2-bull-props-visible` still applies.
- He says a toast between steps 5 and 6. Speech never waits for a hand (`ep2-npc-conversation-flow`): start laying the rifle as he reaches the bar.

## 3. The sound
None exists. Make `rifle_on_bar.ogg` (0.5-0.9 s: a heavy wood-on-wood thump, a short metal rattle, no ring) in `src/episode2/extras/audio/town/`, by
`tools/ep2_audio/synth_coin_flick.py`'s method or `elevenlabs-town-audio`. Add a softer `glass_on_bar.ogg` if the glass lands silent.
`_town_sfx` is not spatial: play this one from an `AudioStreamPlayer3D` at the rifle. Check the peak against `coin_land.ogg`, and listen to it or say you could not.

## Prove it
- Film the whole beat from Lil Blunt's eye and from the side (`game-film-proof`), a contact sheet every 0.2 s.
- Checks, each failing on the old code: at the sip, `(camera basis inverse * glass up).z > 0.5`; Inferno's glass rim within 6 cm of his mouth; his right palm more than
  30 cm from the rifle; the rifle within 1 cm of the bar top; the sound started once, within one frame of contact; the rifle back in both hands before he walks.
- `ep2_gold_town_test` finds "they really drink" by clip name and lip position: keep it true and add the checks above.
