---
name: ep2-kills-are-seen
description: Nobody in the game "just dies" - a kill by Inferno or any helper is seen, heard and named, and never happens behind Lil Blunt's back. TRIGGER on "why does Hattie just die", "the bears die by themselves", "make it clear that Inferno shot them", a corpse nobody shot, a companion who steals kills, or edits to _bull_fire_at / the bears in woods_quad.gd.
---

# A death always has a visible cause

**Fault:** Inferno shot bears up to 40 m off, behind trees or behind Lil Blunt, with a quiet shot and no trace. Hattie dropped dead alone.

## Rules
1. **A helper kills only what the player can see:** inside 45 m, in front of him, no trunk or fir boughs between (`_bear_in_his_sight`).
   Elsewhere he may wound or miss, never finish. One exception: a bear nearly on top of Lil Blunt may be shot to save him.
2. **Show the whole chain:** he raises the rifle, muzzle flash, tracer from the MUZZLE to the wound (`_tracer`), blood, her cry, she falls.
   A miss has its tracer and its mark on the ground too.
3. **Name it:** `INFERNO SHOT HATTIE` (`_claim_kill`). Nothing may write over it: his own noise is no reason to scold the player.
4. **It is his kill, not the player's** (`killed_by` = `bull`).
5. **A bear that was dead before he came lies still** (`Ep2BearKit.lie_dead`), it does not fall again when the place loads.

## Prove it
- `tests/ep2_inferno_kill_seen_test.tscn`: 60 rounds behind his back kill nobody; in view the round, the words and the owner are right.
- `tools/ep2_shots/inferno_kill_shot.tscn`: before, the round, after. If a tree hides her in the picture, the sight rule is too loose.
- `ep2_vicious_bears_test`, `ep2_bear_attacks_test`, `ep2_protected_woods_test`, `ep2_companion_cart_test`, `ep2_interlude_test`.
