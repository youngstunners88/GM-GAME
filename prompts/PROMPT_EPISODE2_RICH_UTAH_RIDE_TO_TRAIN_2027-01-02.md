# Episode 2 build: Rich and Utah ride in, join Lil Blunt, and the three of them chase Jack Hammer to GoldMine Station

For Claude Code, run at the root of `youngstunners88/GM-GAME`. Written 2027-01-02 against master `4b9ec2f2`.

## 0. Before you touch anything

1. Follow the repo's own start: `python3 scripts/ship.py go`, then `python3 scripts/ship.py job "..."` with a brief (`ops/shipping/BRIEF.md`). Put the seven continuity answers from section 5 in that brief.
2. Read `src/episode2/CONTEXT.md` (founder locks: first person, no third-person camera, never unarm him).
3. Read `docs/repository-intelligence/FILE_MAP_rich_utah_ride.md`. **It replaces searching.** Open only the line ranges it lists for the part you are on. Do not grep the whole repo, do not read whole 2,000-line files, and do not load more skills than section 10 names.
4. Read `STATUS.md`'s top seven entries (2027-01-02): the chase, the gold coat, the station and the gang's machine guns were all built today, and this build sits on top of them.

## 1. What the founder asked for, in his words

> I want Rich and Utah to come down to the auction hall on their horses. Their horses have to have golden hooves. [...] one black horse with some white on its snout and one horse that is a light color brown that we have not seen in the game before, that also has some white on its snout. So these are unique horses, and basically when Lil Blunt is going out of the hall, they should be coming in on their horses. And even if he's not going out, they would be still coming through on their horses. And when they meet Lil Blunt outside, they express how they heard word that Jack Hammer's men were thinking of robbing the auction, and Lil Blunt confirms this, and then Lil Blunt gets on the horse, and that's when they go after Jack Hammer. So we've already built in the chase towards the train station, but now we need to include that they see that Lil Blunt has the golden Bitcoin jacket, and that they are teaming up with Lil Blunt, and they are now riding and firing, shooting the horsemen that are coming and pursuing Jack Hammer all the way to the train station.

## 2. The scene, beat by beat (his order; do not reorder)

| # | Beat | Hook in the code (file map section) |
|---|---|---|
| 1 | The heist film ends. Rich and Utah start riding down the auction road toward the hall, whether or not Lil Blunt ever goes out. | `_on_heist_film_done()` (1) |
| 2 | Renegade hands over the gold coat, as now. Nothing about the handover changes. | `Ep2CoatHandover` (4) |
| 3 | As Lil Blunt comes out of the hall (front, side or back door), Rich and Utah are riding in. He should see them arrive, not find them already parked: hooves heard first, then the two riders in the yard. If he stays inside, they still ride in and wait outside by the rail, facing the hall. They never ride into the hall. | `Ep2AuctionHouse.inside()`, `HITCH` (2) |
| 4 | They meet him outside. Rich and Utah say they heard word that Jack Hammer's men were thinking of robbing the auction. | new, near the rail |
| 5 | Lil Blunt confirms it. | new |
| 6 | Lil Blunt gets on his horse. "Mount up [E]" opens only after his confirming line. | `_can_remount()`, `_remount()` (1) |
| 7 | They see the golden Bitcoin coat on him and say they are riding with him. | new, during the mount |
| 8 | The three ride after Jack Hammer along the existing chase, Rich and Utah beside him, shooting Hammer's horsemen who come at them. | `EliteRide`, `_ride_after_gang()`, `_tick_chase()` (1, 5) |
| 9 | All the way to the train at GoldMine Station. The episode ends there, as now, with Rich and Utah pulled up beside him. | `_tick_chase()` end, `Ep2HeistGetaway.at_train()` (3) |

The talk (beats 4 to 7) happens while he keeps control: he can walk and turn, nothing freezes, and no beat waits on a timer he cannot see. The gang's carriages must still be on the road, in reach, when the three set off; measure it (section 7).

## 3. The two horses

Neither horse exists yet. Every horse in Episode 2 is `src/episode2/assets/town/horse.glb` recoloured by `Ep2HorseCoat` (`src/episode2/art/ep2_horse_coat.gd`), which today only tints the whole body: there are no markings and no hooves of a different colour.

- **Rich's horse (my default; the founder can swap them): black, with white on the snout, golden hooves.**
- **Utah's horse: a light brown coat that is new to the game, with white on the snout, golden hooves.** "New" means it must read as clearly different from all four coats already in the game (brown, white, black, palomino) in the same light. Give it its own name in `COATS` (for example `fawn`).
- **Golden hooves:** gold metal, not yellow paint: it should catch the light at a gallop. Both horses.
- **White on the snout:** a marking on the front of the face and muzzle, soft-edged, not a painted box. Both horses.
- **Unique:** no other horse in the game gets these markings or the gold hooves: not Lil Blunt's, not the two tied at the rail (one of them is already black), not Dude's stable, not the gang's.

No new model and no purchase. The model already has what this needs: one skinned mesh with a `head` joint and four hoof joints (`FL_ho`, `FR_ho`, `HL_ho`, `HR_ho`), so a mask built from those joints' skin weights (or from the texture's UV islands) can drive the white snout and the gold hooves in the coat shader. Choose the method, but it must work in the web export's renderer as well as on desktop, and it must not change `horse.glb` or the look of any other horse (their captures stay pixel-identical).

## 4. The lines (drafts for the founder to change)

Keep each line short; the whole talk, beats 4 to 7, under about 15 seconds. Lil Blunt is chill and cheeky. Rich and Utah are his partners in the Shipment and the guns (`.claude/skills/ep2-continuity/SKILL.md`, "Who is what to whom").

| Beat | Speaker | Draft |
|---|---|---|
| 4 | RICH | "Lil Blunt! We heard word Jack Hammer's men were fixing to rob the auction." |
| 4 | UTAH | "Tell me we're not too late." |
| 5 | LIL BLUNT | "You're late, boys. They took the week's lot, and Hammer's riding for the train." |
| 7 | UTAH | "Is that Renegade's gold coat on you? Bitcoin and all?" |
| 7 | RICH | "Then we ride with you. Let's go get him." |

- Add them to `assets/town-audio.json` under `lines_pending_rerecord` with speakers `rich`, `utah`, `lil_blunt`, and show them as captions until takes exist, the way the coat lines work today (STATUS, "Waiting on you").
- Do not buy or generate recordings. Recording is paid; it waits for the founder's yes. If a recorded take of his already fits a line word for word, you may use it.
- Check the words against what is true at that moment (section 5): "the week's lot" is the hall's own phrase (`DOOR_LINE`); the old shouts about "the pot" were removed on purpose, so do not bring them back.

## 5. Continuity: the seven questions, answered (check each against the code, put them in the brief)

1. **What just happened:** Hammer's men robbed the auction in the film; Renegade is wounded and gave Lil Blunt his gold coat; Jack Hammer and his crew left in the two royal carriages for the train.
2. **Whose is it:** the coat was Renegade's and is now Lil Blunt's (`Ep2ArmoryState.gold_coat`). The two new horses are Rich's and Utah's, not Dude's and not the gang's.
3. **Who knows:** Rich and Utah heard a rumour of a plan; they did not see the robbery. They learn it from Lil Blunt, and they recognise Renegade's coat by sight.
4. **What he says:** one short confirming line (beat 5).
5. **What he can see:** the riders come down the road he rode in on, so he can see them from the porch, the yard and the front door. Anything he can see he can shoot and hear: their hooves are heard before they are seen.
6. **Where the facts go next:** a new saved fact that Rich and Utah have joined, saved and restored like `gold_coat` (`ep2_armory_state.gd` 131, 451-454, 695-698, 773) and restored in `_on_setup()`. Continue, a retry or a reload after they have joined puts them with him, not back on the road. The next chapter (the train) starts with three riders.
7. **What would contradict it:** search the next rooms' lines, objectives and toasts for words that assume he rides alone. Check whether any of Hammer's gate or door guards can still be standing when Rich and Utah ride past (`hammer_men()`); two partners must not ride silently past an armed Hammer man. Check where Rich and Utah were last (the day-88 dock, `river_cover.gd`) and that nothing there contradicts their being here. Check what the game already does if the player shoots Rich or Utah elsewhere, and do the same here; do not invent a new rule.

## 6. The ride itself

- **Who rides where:** Rich and Utah ride on either side of him, on their own lanes through `EliteRide._room()`, so they never pass through a carriage, a gang rider, the cemetery sign, the kerbs or a lamp post. They keep pace with his horse, drop back or close up with the road, and never block his aim ahead.
- **Who they shoot:** Hammer's horsemen: the three elite riders, the crew (BlackSuit, RiverRider, RiverVeteran) and the men on the gang wagon. Rich fires his Winchester (lever time between rounds), Utah his golden Tommy in bursts, each with their own timing, aimed with `Ep2RideGun` (`target`, `want`, `kick`). They do not fire through a carriage (`_blocked()`), they fall silent past the cemetery like everyone else (`QUIET`), and they do not shoot into the royal carriages: Jack Hammer reaches the train, as now.
- **Leave the player the fight:** like the dock fight (`Ep2DockFight.KILLS` = 3), the two of them drop a capped number of riders in one ride, and most of their rounds miss, so the player still does most of the shooting.
- **His shots count:** today his rounds pass through Hammer's riders (STATUS: "Not done: your own shots still pass through the riders"). This build makes them hit. A rider who is hit leaves the saddle and falls with the horse's speed, the way `lake_trail.gd` already does it (`_begin_rider_fall()`, `_tick_rider_fall()`, `_drop_bandit()`); his horse runs on riderless and leaves the road. The body stays where it lands (the undertaker and burials already handle bodies on this road through `signal person_died` in `src/episode2/chamber/interlude_base.gd:11`).
- **Hammer's men shoot back:** at Lil Blunt, as now (the coat rules do not change), and some rounds go past Rich and Utah. Rich and Utah are not killed in this build.
- **The end:** at the train the three pull up together, and the episode ends as it does now.

## 7. Verification first (build these before the feature, or extend what exists)

Extend `tests/ep2_hammer_chase_variety_test.gd` (it already steps the real room and captures with `-- capture`), or add `tests/ep2_rich_utah_ride_test.gd` beside it and add it to `.github/workflows/export-game.yml` next to the chase gate. Each check must fail on today's game.

1. Both new horses exist with their coats; the light brown differs from each of brown, white, black and palomino by a set minimum in average flank colour, measured from a capture under the same light (pick the number, state it, and show it fails for a palomino).
2. The snout marking and the gold hooves are on those two horses only: every other horse in the auction room and the stable has none (count meshes with the new mask).
3. Rich and Utah start riding in when the film ends, with the player left inside the hall: they reach the yard and wait without entering `inside()`.
4. Leave by the front, the side and the back door: in each case they are in his view riding in, not already standing, within a number of seconds you measure and state.
5. The talk plays in order, each line once, and "Mount up [E]" is not offered before the confirming line. The player can move during it.
6. When the three set off, the palace carriage is still on its track (not parked at the train). Record how far ahead.
7. Every frame of the ride: no friendly horse or rider intersects a carriage, a gang rider, the cemetery sign, a kerb or a lamp post (the existing chase already checks this for the gang; extend it to the two new riders). Rich and Utah stay within 5 cm of their seat points across the gallop samples (the gang does 4.62 cm today).
8. A player shot whose ray crosses a Hammer rider drops that rider, for every mounted gang member, at least once each across the test rides. A miss drops nobody.
9. Rich and Utah together drop no more than their cap; no round of theirs passes through a carriage; none fire in the cemetery stretch.
10. The episode still ends at the train, both when he mounts early and when he mounts after the carriages have parked (the two rides the chase test already runs).
11. Save after they join, reload, Continue: they are with him.
12. All existing checks still pass: the whole chase test, `ep2_heist_film_test`, `ep2_gold_coat_test`, `ep2_gold_coat_bullets_test`, `ep2_auction_ride_through_test`, and the freeze checks (`.claude/skills/ep2-freeze-prevention/SKILL.md`, `python3 tools/freeze_sweep/script_order.py --check`).

**Pictures (look at them; a passing check is not a picture), real renderer, fixed fps:** both horses side on and close on the face and hooves, next to the four existing coats in one board; the arrival from the front door; the talk from his eye with the coat sleeve in view; three frames of the ride with both partners firing; a rider falling; the pull-up at the train. Put them in `docs/founder-feedback/2027-01-02_rich_utah_ride/` with a `board.jpg`.

## 8. What the founder can check in a browser

1. After the heist film, stay inside the hall for a while: step out and Rich and Utah are waiting by the rail on their horses.
2. Play it again and walk straight out the front door: you hear hooves, then see them ride into the yard.
3. One horse is black with white on its snout; the other is a light brown you have not seen before, also white on the snout. All eight hooves are gold.
4. They tell you they heard Hammer's men were planning to rob the auction; Lil Blunt says they already did. You can walk around while they talk.
5. "Mount up" shows only after Lil Blunt's answer. As you mount, they notice the gold coat and say they will ride with you.
6. On the ride they stay beside you and never run through the carriages, the cemetery sign or the kerbs.
7. You see and hear them shooting Hammer's horsemen, and your own shots knock riders out of the saddle too.
8. The guns go quiet past the cemetery, then the three of you pull up at GoldMine Station and the episode ends.
9. Quit after they have joined, Continue: they are still with you.

## 9. Guardrails (hard invariants)

- First person only. He keeps his gun in his hands; the camera never leaves his eyes.
- Reuse what exists: `EliteRide._mount()` to seat a man on a horse, `Ep2RiderSeat`, `Ep2RideGun`, `Ep2HorseCoat`, `Ep2HorseTack`, the lake trail's rider fall, the dock fight's cap and target picking, `Ep2Slice` to build out of sight. No second copy of any of them.
- No new purchased or generated model, texture set or recording. Rich and Utah use their existing streamed models (`Ep2Extras.RICH`, `Ep2Extras.UTAH`). Anything new and large goes in `src/episode2/extras/`. Both packs stay under 199,229,440 bytes; report the room left in each.
- Build the two riders a slice at a time, out of sight, the way `_ready_gang()` builds the gang, so the film's end and the hall do not stall. Report the largest frame time around the film's end before and after.
- Cost: report draw calls and triangles on the ride against today's build from the same camera points (STATUS reported 4 to 14 percent more draw calls for the gang). Aim for no more than 10 percent over today's ride.
- Nothing already built changes: the heist film, the coat handover and its lines, the coat's protection, the gang's beats, the station, the cemetery, "After Jack Hammer!" as the objective. The tied horses, Lil Blunt's horse and Dude's horses look exactly as before.
- Small diffs, one clear step per commit, each step able to ship alone (the horses first, then the arrival and talk, then the ride and the shooting). Follow the repo's ship route in `CLAUDE.md` and never force-push master.
- Update `.claude/ROUTING.md` (a row for this scene naming the new files), `docs/repository-intelligence/` (this build's file map, the character registry if a speaker changes) and `STATUS.md` in the commits that change those files.

## 10. The four skills the founder named

`harness-audit`, `be-ambitious`, `be-delusional` and `be-superintelligent` are already installed at `.claude/skills/<name>/SKILL.md`, identical to `DannyMac180/skills` main on 2027-01-02:

- https://github.com/DannyMac180/skills/tree/main/harness-audit
- https://github.com/DannyMac180/skills/tree/main/be-ambitious
- https://github.com/DannyMac180/skills/tree/main/be-delusional
- https://github.com/DannyMac180/skills/tree/main/be-superintelligent

Read them from `.claude/skills/`. Only if one is missing, install it from the URL above into `.claude/skills/<name>/`, then run `python3 scripts/build-routes.py`. Their rewrite step has already been done for you in this prompt (summary below), so do not stop to rewrite the prompt again; use them as the standard for the work.

- **be-ambitious (deeper, not bigger).** Field: staging a first-person set piece. What a top pro adds: the arrival is staged for the player's eye (heard first, then seen through the door), every line is checked against what the characters can know, and the ride is tuned at real speed from the saddle. Rawest material: the founder's own words (section 1), today's chase captures in `docs/founder-feedback/2027-01-02_hammer_chase/`, and the live room stepped by the test. Methods: the existing fixed-fps capture scenes, side-by-side boards (`ep2-reference-match-loop`), per-frame gate numbers. External check: the gates in section 7 and the founder playing section 8 in a browser.
- **be-delusional (same scope, pushed an order of magnitude, locked to an invariant).** Not "some riders can be shot" but every mounted Hammer man droppable by a shot from any of the three; not "mostly no clipping" but zero frames of any friendly horse through anything solid on the whole ride; zero regressions across every existing gate; no new asset bought. Honest floor: if one of these cannot pass without faking the check, stop on that one, ship what passes, and log it.
- **be-superintelligent (checks first, then the outcome, no script).** Section 7 is step 0. This prompt gives the outcome, the guardrails and the definition of done, and leaves the path to you. If a target cannot pass its check honestly, add an entry to `IMPOSSIBLE.md` in the repo's existing format (`underspecified`, `missing-check` or `model-ceiling`, the failing command and its result, what to try next).
- **harness-audit (the lens here is token burn).** Do not run a harness audit in this build. Apply its point: structure around the model should save work, not repeat it. Use the file map and the repo's routes instead of searching; run noisy gates through `bash scripts/quiet.sh`; run each test you changed once and the full gates once at the end (CLAUDE.md "Tests").

## 11. Definition of done

- Every check in section 7 passes, each shown failing on today's build first.
- The pictures exist, you have looked at them, and the board is in the founder-feedback folder.
- Both packs' room, the ride's draw calls and triangles against today, and the largest frame time at the film's end are reported.
- `STATUS.md` has an entry in the house style: what is new, what is not done (for example the lines waiting for recordings), and what was not checked (browser, phone, by ear) unless you actually checked it.

## 12. Report back to the founder

In plain words, short: what he will see, what is not done or waits on him (recordings), what was not checked, the numbers from section 11, and where the pictures are. Times in KST. State as fact only what a tool showed you.
