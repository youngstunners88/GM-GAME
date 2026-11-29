---
name: checkpoint-rollback
description: A death that sends Lil Blunt back to a checkpoint puts EVERYTHING back as it was there, in both episodes - score, coins, rings, the BTC/ETH/SOL purse, bear tallies, Chill Buds, the music that was playing, and no blood or bodies from the failed attempt - and puts back the Episode 1 coins and rings collected since. Use for any death/retry/respawn/checkpoint work, "the music keeps playing after I die", "I kept the BTC after dying", "blood stays after a retry", a new combat room, or a new Episode 1 collectible.
---

# Checkpoint rollback (founder 2026-11-29)

> "If the player dies on the way on Inferno's bike the music needs to go back to the music of the forest and not continue with the
> driving music. Also whatever points and BTC the player may have incurred needs to be revoked or reset to whatever it was when
> they were at the check point initially. This is the case for any part of the game whether episode 2 or 1. Also the blood and
> bodies that died obviously need to reset."

## The contract

| What | Rolled back? | Where |
|---|---|---|
| Score, coins, Ethereum rings, SMOKE | yes | `GameManager.checkpoint_ledger()` / `restore_checkpoint_ledger()` |
| Purse BTC (incl. 0.5 / 0.25 kill rewards), ETH, SOL | yes | same |
| Bear tally, bears wounded, Chill Buds | yes (a bud used during the failed attempt comes back) | same |
| Music | yes: the checkpoint's bed crossfades back in 2.5 s | `Ep2Interlude._checkpoint_take(music)` / `_checkpoint_restore()` |
| Blood pools, spurts, impact marks | yes: freed with the attempt | `Ep2Interlude.attempt_fx_root()` - parent them there, never to `_visuals` |
| Bear / bandit / raider bodies | yes: each room rebuilds its encounter in its retry | the room's own retry |
| Episode 1 coins and rings collected since the checkpoint | yes: put back where they were | `GameManager.note_pickup()` + `rollback_to_checkpoint()` |
| WBTC, TITANX, GOLD, DIAMONDS, XAUT | **no** - protocol holdings, lifetime counters may never decrease (goldmine-economy-invariants I4); same rule as `boss_contact_restart` | - |
| A passed stampede, a town horse shot dead | **no** - once per save (founder 2026-11-01 / 11-05) | - |
| Ammo, guns, arrows, corpse claims | yes, by the room's existing armory snapshot | `armory.snapshot()` / `restore()` |

Episode 1: only a respawn AT a checkpoint rewinds. A respawn near the death spot (no checkpoint reached yet) rewinds nothing. A
full life wipe reloads the level, which already resets everything.

## Wiring a room (Episode 2)

1. Where the room takes its armory snapshot (the checkpoint), call `_checkpoint_take(<that place's music path>)`. Name the track
   explicitly when the room has just started a crossfade (reading the current bed mid-blend can return the old song).
2. First line of the room's retry: `_checkpoint_restore()`.
3. Every blood/impact effect: `BLOOD_FX.pool(attempt_fx_root(), ...)`.
4. The last heart: `if _health <= 0 and _auto_bud_revive(): <refill hearts>` before the fail call (the automatic Dude bud).

Wired today: `woods_quad.gd` (mine exit), `lake_trail.gd` (trail start), `river_cover.gd` (each gate).

## Wiring a collectible (Episode 1)

Call `GameManager.note_pickup(self)` as the first line of `collect()`, before the exit tween changes the node. Skip it for a pickup
that credits a protocol holding (GOLD, DIAMONDS, WBTC, TITANX faces). Wired: `coin.gd` (plain face), `crypto_coin.gd` (no
`protocol_credit`), `ethereum_ring.gd`.

## Traps

- A test that expects a death must set `GameManager.chill_buds = 0`: a local `user://` save from an earlier test can carry buds,
  and with one in Tabs the last heart is a revive, not a death.
- `Node.duplicate()` does not copy non-exported script vars, so a pickup's `_collected` flag comes back false. That is what you want.
- Never put a once-per-save fact in the ledger. The wildlife gate caught the stampede coming back.

## Evidence

`tests/ep2_new_fixes_1129_test.tscn` (pinned in CI): quad death restores 2.0 BTC from 2.5, the tally and the lift song, and frees
the pool; a bud revives at 0 hearts; an Episode 1 ring comes back with its ETH and score taken back.
