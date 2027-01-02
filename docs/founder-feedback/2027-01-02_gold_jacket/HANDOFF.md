# Gold jacket: for the chase session and for the voice recordings

## Already placed, nothing for you to add
- `auction_road.gd` has two hook lines, outside the functions you own: the last line of the `if _house != null` block in `_tick`
  (`Ep2CoatHandover.of(self).step(delta, self)`) and the end of the return in `_viewmodel_lowered`. Keep both when you merge.
- The flag is `Ep2ArmoryState.gold_coat` (saved as `"gold_coat"`); `put_on_gold_coat()` sets it. `bullet_cost()` is yours to add and read it.

## What the chase should know
- **He cannot ride off without the coat.** If he mounts first, `Ep2CoatHandover` keeps `_chase_t` at 0 (the horse stands, his view turns to
  Renegade) until the coat is his: 0 to 2.6 s in the test. `_elite` is advanced in that time as before. Please let nobody fire at him while
  `armory.gold_coat` is false.
- Renegade no longer shouts after the film: `WOUND_LINE`, `AFTER_LINES`, their takes, lip tracks and his pointing are gone. "Drive!" stays.
- He may stand near the hitching rail after the handover (about house x -3, z -14), on the left of the rider. He is a person: ride round him.
- Renegade cannot be shot between the film and the handover (`Ep2AuctionHouse.coat_due`).

## Lines to record (voice: renegade, `X0KF3ROqwE8cLCsWuhs6`)
They wait in `assets/town-audio.json`, `lines_pending_second_account`. Until a take exists they are written on the screen; with a take they are
spoken by themselves, no code to change. Move them to `lines`, then run `generate-town-audio.mjs --generate --speakers renegade` and the lip tool.

| id | line |
|---|---|
| `auction_coat_1` | Take my coat. They'll turn those machine guns on you now. |
| `auction_coat_2` | It won't stop it all. It'll keep you riding. |
