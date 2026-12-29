---
name: ep2-kills-are-seen
description: Nobody in the game "just dies" - a kill by Inferno or any helper is seen, heard and named, and never happens behind Lil Blunt's back. TRIGGER on "why does Hattie just die", "the bears die by themselves", "make it clear that Inferno shot them", "the gun needs to go off", "the gun did not fire", a corpse nobody shot, a companion who steals kills, or edits to _bull_fire_at / the bears in woods_quad.gd.
---

# A death always has a visible cause

**Fault 1:** Inferno shot bears up to 40 m off, behind trees or behind Lil Blunt, with a quiet shot and no trace. Hattie dropped dead alone.
**Fault 2 (after the words INFERNO SHOT HATTIE were added):** "the gun needs to actually go off". The words came, the shot was not noticed. His timer
fired the round, not his gun: with the alarm still on, a new bear was shot with the rifle upright in the carry. The flash was a 12 cm dot for
0.05 s, hidden by his own body, and the bear was hit on the same frame. The first check called the firing code by hand, so it saw none of this.

## Rules
1. **A helper kills only what the player can see:** inside 45 m, in front of him, no trunk or fir boughs between (`_bear_in_his_sight`).
   Elsewhere he may wound or miss, never finish. One exception: a bear nearly on top of Lil Blunt may be shot to save him.
2. **The gun fires or nothing happens.** `_bull_fire_at` is the only way he hurts a bear, and it refuses unless `Ep2BullHero.gun_on(target)`: the DRAWN
   barrel is up and has pointed at that bear for 0.12 s, on foot and on the quad's mount. Never add a path round it; no rifle, no kill.
   The bear is hit `BULL_ROUND_S` (0.1 s) after the bang, never on the same frame.
3. **Nobody may miss it.** `Ep2MuzzleBlast`: flash, light and smoke that never age before they were drawn once (8 physics steps can pass in one slow
   frame) and grow with the distance to the viewer. The bang (`_bull_bang`) is as loud as Lil Blunt's own gun and comes from Inferno's side: two plain
   players, one per ear. Never an `AudioStreamPlayer3D`: in the browser its volume arrives a frame late, so a slow frame swallows the crack
   (measured: first 50 ms at -39 dB on 150 ms frames; plain player -12 dB). Desktop recordings do not show this.
4. **Show the whole chain:** he raises the rifle, muzzle flash, tracer from the MUZZLE to the wound (`_tracer`), blood, her cry, she falls.
   A miss has its tracer and its mark on the ground too.
5. **Name it:** `INFERNO SHOT HATTIE` (`_claim_kill`). Nothing may write over it: his own noise is no reason to scold the player.
6. **It is his kill, not the player's** (`killed_by` = `bull`).
7. **A bear that was dead before he came lies still** (`Ep2BearKit.lie_dead`), it does not fall again when the place loads.

## Prove it
- **Watch it played.** A check that calls the firing code, or stops the clock, proves nothing about what the player sees.
- `tests/ep2_inferno_gun_fires_test.tscn` (`--fixed-fps 60`, `-- only=foot|ride`): the woods run by themselves, bears turn up while he is still alarmed, and every
  round is judged from the drawn rifle. A test that steps the woods must `await process_frame` for each step, or his rifle is never drawn up and he never fires.
- `tools/ep2_shots/inferno_gun_strip.tscn` (foot, `ride`): the killing shot frame by frame. LOOK at it from behind him: his body hides the muzzle.
- `tools/ep2_shots/inferno_bang_level.tscn`: records what the player hears; the bang against the forest, the music and his own Winchester.
- `tests/ep2_inferno_kill_seen_test.tscn`: 12 rounds behind his back kill nobody; in view the round, the words and the owner are right.
- `ep2_vicious_bears_test`, `ep2_bear_attacks_test`, `ep2_protected_woods_test`, `ep2_companion_cart_test`, `ep2_interlude_test`.
