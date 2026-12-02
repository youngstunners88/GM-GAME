# New Fixes C (local edition, 2026-12-02): town buildings, routes and the map, the auction

This is the **local-machine edition** of `prompts/PROMPT_NEW_FIXES_2026-11-29_C_WORLD_AUCTION.md`. That file holds the
founder's items C1-C12, and it stays the authority on WHAT to fix. This file covers HOW to do it on this laptop: the tools
installed here, the ground rules that shipped all of Part B without a revert, and the traps that cost time in A and B.
Read both files. If they disagree on what to fix, the cloud brief wins. If they disagree on how, this file wins.

**State on 2026-12-02:** Parts A and B are on master and live (last build `2026-12-01-4050bfa`: B1-B10, ride fire and the
rifle boot). **No C item has been started.** `git log` and STATUS.md show no C branch and no C commit. Every C bug is still
in master.

---

## 0. Before any code (do this once, about 30 minutes)

1. Work from `~/Documents/GitHub/GM-GAME` worktrees. Start every item from fresh `origin/master`, on its own branch
   `claude/new-fixes-c<N>-<slug>` in its own worktree `~/Documents/GitHub/GM-GAME-c<N>`. Never use bare `git stash`;
   use a WIP commit instead.
2. Read `CLAUDE.md`, `.claude/context-manifests/default.md`, `docs/founder-feedback/2026-11-29_new_fixes.md`, and the
   images `image07-10` and `image15-18` in `docs/founder-feedback/2026-11-29_new_fixes/`. Look at each image yourself.
3. **Find out why the earlier fix did not hold** for every item the founder calls a repeat (C1 Rich & Utah's roof, C6
   the shore trail, C5 the route). Use `git log -S '<symbol>' --oneline`, old STATUS entries and
   `git show 7e5e9fbb` (never merged; read it, do not merge it). Put one line per item in the vault log, saying what
   broke it before. A fix that ignores the old cause will break the same way again.
   Method for every repeat (root-cause tracing, after obra/superpowers `systematic-debugging`):
   1. **Reproduce** it in a capture or a probe number.
   2. **Trace** it back to the commit or overwrite that undid the old fix.
   3. **Fix** the cause.
   4. **Add a gate** that catches that exact regression, so it can't silently come back a third time.
   Before calling any item done, re-run the proof that showed the bug and see it gone
   (`verification-before-completion`). Keep each diff surgical: change only what the item needs, and no drive-by
   refactors in shared files.
4. **Measure the streamed extras pack before you add anything:**
   `python3 tools/pck_audit.py` (or the `pck_report.py` route in skill `ep2-streamed-extras-web`). The gate is
   **199,229,440 B**. On 2026-11-30 the margin was about 842 KB. C4 (stockpile) and C11 (hall dressing) both add to the
   pack, so set a budget for each before modelling: reuse kits, shared trim-sheet materials, instancing, no new 2K
   textures.
5. Confirm the engine works:
   `../GM-GAME/.godot-cache/Godot_v4.3-stable_linux.x86_64 --headless --import`, then
   `git checkout -- '*.import'` to drop the import churn.

### Ask the founder these questions up front (one message, then get on with the items that don't depend on them)
- **C12:** the Seedance 2.5 film through Muapi costs money on every call. Show the shot list first, with its duration,
  number of calls and an estimated cost. Do not spend anything until he says yes.
- **C7:** is the region map right and the world wrong, or the other way round? Recommend one, with a top-down picture of
  each.
- **C8:** which beat has the papers men: the claim-wagon clerk, or the gate men at the arch (image17)? And which voices?
  (Trap: ElevenLabs voices are split across two keys, see memory `gm-game-touchups-1116`. Find which key owns a voice
  before you generate with it.)

---

## 1. Tools on this machine (use these; they are installed and work)

The full index is `~/creative-hub/AGENTS.md` (skill `creative-hub`).

| Need | Tool | How / traps |
|---|---|---|
| Hard-surface CAD (C4 stockpile pieces, C5 bridge trusses, C1 roof trim profiles) | **FreeCAD 1.1.4**: `freecadcmd` on PATH, plus the CLI harness (skill `cli-anything-freecad`) | `PATH=$HOME/.local/bin:$HOME/tools/venv-freecad/bin:$PATH cli-anything-freecad --json ...`. Working: `document new --name X -o proj.json` (no `-p` on create), `part add box/cylinder`, `part boolean cut`, `export render x.step`. **Traps:** STL export writes a valid file and then reports a false "invalid STEP" error, so check the file contents instead. GLB export writes nothing. The route is **STEP/STL → Blender → GLB**. For anything parametric, write a plain `freecadcmd` Python script in `tools/ep2_cad/` (see `auction_house_cad.py`, `gatling_cad.py`, `smelter_kit_cad.py`, `town_interior_cad.py`: copy their pattern) so the piece can be rebuilt. |
| Modelling, UVs, materials, export | **Blender 5.2.1** headless (`blender -b -P script.py`), plus the `blender-*` skills | Start with `blender-core`. For CAD → game, follow `blender-hardsurface-modeling`, then `blender-game-optimization` (triangle and draw-call budget), then `blender-export-pipelines` (Godot GLB). **Every new mesh must pass `blender-asset-qa`:** no z-fighting, no floating parts, no flipped normals. Most past roof seams were coplanar or open-edge faults that this skill catches. The town kit source is `tools/ep2_blender/build_town_kit.py`; regenerate from it, never hand-edit the GLB. |
| Engine, tests, captures | **Godot 4.3 pinned** at `../GM-GAME/.godot-cache/Godot_v4.3-stable_linux.x86_64` | Capture scenes go in `tools/ep2_shots/`; run them with `--rendering-method gl_compatibility`. Godot 4.7.2 (`godot` on PATH) is for looking only. Never gate or export with it. |
| Before/after boards, crops, diff images | ImageMagick 7 (`magick montage`), `vips` | One board per item: before \| after, from several angles, with labels. |
| Walk-round and route videos (C3, C5, C6, C7) | `ffmpeg` | Join capture frames into a short MP4 or GIF for the founder. |
| Region map (C5 bridge, C7) | `tools/ep2_map/build_map.py`, plus `review.tscn` | It already inks the river. Add the bridge and the auction road in the same ink style. |
| Local textures, free (C1 shingles, C2 curtains and glass, C4 timber) | ComfyUI at `~/ComfyUI` (its own AGENTS.md), Poly Haven (`tools/polyhaven`) | CC0 or local only. **No Tripo, Meshy or Runpod spending**, and no pod created, stopped or deleted. |
| Voice (C8) | `tools/ep2_voice`, skill `ep2-voice-id-lock` | Recorded speech, no subtitles (`ep2-speech-no-subtitles`). Match loudness to `town_voice_bank.gd`. |
| Film (C12) | `tools/ep2_film`, skills `ep2-seedance-film`, `ep2-cinematic-cutscene`, `ep2-film-always-plays`, `ep2-film-loudness`, `ep2-no-blackouts`, `ep2-seamless-transition` | Paid. Wait for the founder's yes (see §0). |
| Finding the old code fast (roof builders, route points, the trail attempts, the band's grip code) | **SocratiCode** MCP (`mcp__plugin_socraticode_socraticode__codebase_search`, `codebase_symbol`, `codebase_impact`), already installed. `graphify` (`/graphify`) for a map of a whole subsystem | Run `codebase_impact` on `gold_town.gd` / `woods_quad.gd` / `ep2_town_quad.gd` before C5, to see everything a route change touches. If the index is stale, run `codebase_update` first. |
| Measurement | `src/debug/ep2_spatial_fit.gd` (Part B's probe), gate `tests/ep2_spatial_fit_test.gd` | Use it for the route traces in C5 and C7 (zero building intersections), for C10 hand contact, and for C11 seated hips and soles. |

---

### Considered and not used (2026-12-02 review of the founder's tool list)
- **microsoft/TRELLIS.2** (image to PBR-textured GLB, MIT code). Not used: it needs a **24 GB GPU**, this laptop has a
  2 GB GeForce 920MX, and Runpod spending is banned. If FreeCAD and Blender can't reach image10's look for a C4 piece,
  stop and ask the founder for a pod budget. Run `ep2-mocap-licence-gate` on the Hugging Face weights card first.
- **Karpathy guidelines / obra superpowers:** their method is folded into §0.3 above. Don't install them mid-item.
- **Not relevant to Part C:** worldbuildlabs.com (a World-ID founders' accelerator, not a 3D tool), the trading,
  scraping and agent-framework repos, unsloth, Gemma notebooks, n8n, dspy, Portkey/OmniRoute, PaddleOCR, Meta TRIBE v2.
  Firecrawl is already in `.mcp.json` if a web page is needed. **G0DM0D3** is a jailbreak kit: never use it.

## 2. Ground rules (these are what shipped Part B cleanly; keep them)

- **One branch per item.** CI runs the gates. The first push of a new `claude/**` branch may not trigger CI; if it
  doesn't, push a second commit that touches `tests/`. **Never use workflow_dispatch:** gitleaks fails on full history.
- **Every new check must fail without its fix.** Prove it by temporarily reverting a code line, never by deleting an
  asset. Deleted GLBs survive in the import cache, so the check would still pass and prove nothing.
- **Never loosen an existing gate.** If a check measured the old route or layout (C5 and C7 will hit this in
  `ep2_gold_town_test`, `ep2_lake_auction_road_test` and the woods quad tests), rewrite it honestly and say why in the
  commit message.
- When you add checks, update the pinned `N checks, 0 failed` line in `.github/workflows/export-game.yml`.
  (Nit to fix while you're there: the spatial-fit `GATE_MISSING` message still prints "65" while the grep pins 74.)
- New GLBs go in `src/episode2/extras/<area>/`. Their `.import` files are gitignored, so add them with `git add -f`.
- **Files shared with the ride-boot work** (live in 4050bfa): `gold_town.gd` (the riding branch's
  `_quad.is_parked` → `ride_unstow` → `ride_hand_over`, and `_quad.set_meta("solid")`), `woods_quad.gd`
  (`_tick_bull_ride_cover`, `RIDE_HANDS_OFF_EASE`) and `ep2_town_quad.gd` (`BOOT_GRIP`, `hands_on_bars`). **C5 reroutes
  this quad.** Keep the boot, stow and draw working: `ep2_spatial_fit_test` must stay at **74/0**. A new route changes
  where the quad parks, and the town dismount check forces `park_here()` at 3 s, so re-measure it.
- Touch only the files your item needs. Session A's pickaxe-into-glass routing lives in `ep2_town_glass.gd`: don't break
  it in C2.

### Shipping (the same for every item; "live" means all five steps)
1. Branch CI is green.
2. Merge the branch's CI export commit and `origin/master`. On a `web/game/index.html` conflict, take master's version.
3. Run `bash scripts/ship-to-master.sh --gates "bash scripts/security-sentinel.sh >/dev/null && echo sentinel-ok"`.
4. Master CI succeeds, butler prints `Pushed to`, and `node scripts/live-itch-probe.mjs` passes with the new build tag.
5. Only then call it live. Commit a one-line STATUS entry to master and log it in the vault
   (`~/Documents/GitHub/GM-GAME/GM Game/Work Log/<date>.md`).
- End commits with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Don't wait idle. Run CI and render waits in the background (until-loops, not `sleep N; gh ...`) and start the next
  item meanwhile.

### Known traps (from A and B)
- After merging master, run `--import` before testing. A stale class cache gives parse errors but still prints PASS
  lines.
- A parse error makes a headless test hang (it never quits). Run tests with a `timeout`.
- `pgrep -f <pattern>` / `pkill -f` can match your own shell (exit 144). Kill by PID.
- Tests run in parallel with `xargs -P`. The B5 grandma-sole check fails sometimes under parallel load and passes alone.
  Re-run it alone before you believe it. `ep2_town_law` save/load fails locally and passes in CI (local environment).
- The auction crowd-twin flake was fixed in 5c860ee (a marks check in `ep2_lake_auction_road_test`). C11 adds seated
  people, so keep every Tripo body ≥ 3 m from its own twin, or that check fails.

---

## 3. Order and method per item

The order runs from cheap and visible to expensive. Ship each one as soon as it's green. Don't batch them.

**C3. Walk round the Reserve.** Start with this one: it's small, and it tests your shipping loop.
- Find every blocker round the Reserve with a ray and collision sweep: collision shapes, lot fences, props.
- Move or trim them. Keep the Reserve facing the church (P1-8).
- Proof: a closed walk-round path test (the player capsule goes all the way round, with no stuck frames), plus a
  top-down picture.

**C1. Roofs: the treasury, every building, and Rich & Utah's Armory.**
- Fix it in `tools/ep2_blender/build_town_kit.py` (gable end walls, ridge cap, fascia, soffit), then regenerate the kit.
- Fix the Armory in its own builder (skill `ep2-armory-two-story`). First find out why its roof fix "didn't hold": was a
  regenerated kit overwritten, was the wrong LAYOUT row used, or is it the `Bldg_Armory2` swap at `ep2_gold_town.gd`
  ~L311?
- Proof:
  - A ray audit: rays from inside every building upward and outward, with zero sky hits through a roof (skill
    `ep2-solid-models`, double-sided where needed). Add it as a gate.
  - Captures from the street, the side lanes, inside and above. Pass `blender-asset-qa` on the kit.

**C2. Windows.**
- Glass, frames, curtains or a lit interior card behind each window (skills `ep2-doors-windows`,
  `gm-game-episode2-town-windows-doors`).
- Proof: a count of windows that read as blank or boarded (before N, after 0), plus captures of image09's circled
  buildings. Leave `ep2_town_glass.gd` alone.

**C5. Route the quad round the buildings, with a bridge.**
- Trace the current route top-down against every building footprint and the Reserve. That is the "before".
- Read `7e5e9fbb` for its return path.
- New path in `woods_quad.gd` and `gold_town.gd` (in and out), and in `ep2_town_quad.gd` `drive()` points.
- Build the bridge over the river **and** the railway in CAD: a FreeCAD truss or trestle, then Blender, then a GLB in
  extras. Give it a deck collider at the height the quad drives.
- Draw the bridge on the region map with `build_map.py`.
- Proof:
  - A route trace with **zero building intersections** (spatial-fit probe), the quad's wheels on the deck (no sinking or
    floating), and a capture crossing it.
  - The ride-boot checks still at 74/0.

**C7. The auction: seen from far off, and in the right place.**
- Settle map versus world (the founder's answer from §0).
- Make `auction_road.gd` arrive from the direction the map shows.
- Add a far LOD or impostor, smoke, flags and lamps so the auction is visible from the road's start.
- Proof:
  - Captures every 50 m along the road. The hall is visible in the first one.
  - A test that the hall's bearing on the map and in the world match within a few degrees.

**C6. The shore trail.**
- Find out why the earlier attempts failed (likely: a decal hidden under grass, or the path drawn somewhere the camera
  never sees).
- Build a worn path, as a mesh strip or decal, from the shore to the overlook, ending at `WALK_ON_Z` 63.4 in
  `logans_lake.gd`. Do the same on the road to the auction.
- Proof:
  - A capture from the player's eye at the trail head. The path must read with the HUD hidden.
  - After the deploy, check it on itch: open the live build in Chrome (skill `claude-in-chrome`) and take a screenshot.
    The founder has asked for this one "many times".

**C4. The stockpile (CAD-heavy; budget it first).**
- Use FreeCAD for the hard-surface pieces: ore bins with chutes, a headframe or hoist, a sluice, rails with carts, a
  weighing scale, a lean-to and fencing. Graded piles go through Blender.
- One trim sheet and one material set for the whole kit. Instance repeated pieces.
- Keep `stockpile_workers.gd` (the wheelbarrow loop): its path must stay clear. Use the spatial-fit probe for the
  workers' soles and the barrow paths.
- Proof: before and after against image10 from 4 angles, the pack bytes before and after, `blender-asset-qa` passed.

**C9 → C11 → C10. The auction hall.**
- First read `PROMPT_EPISODE2_AUCTION_HEIST_UPGRADE_CLOUD_2026-11-29.md` and the heist STATUS entries.
- **C9:** swap the band and the XAUt across the stage. The stage climb and jump and the XAUt crate interaction (which
  opens mine4gold.app) must still work.
- **C11:** seat the crowd with the sit poses from `ep2-saloon-drinkers`, with their hips on the seats (probe). Dress
  the hall within the web frame budget.
- **C10:** measure the auctioneer's jitter frame by frame, the way B6 did for Rich, and fix the cause, not the symptom.
  Give the band real hand contact (fret and strum, bow, keys) with skill `ep2-prop-contact-animation` and the probe's
  hand-contact check. The band's mocap clips are in `~/Documents/SmokeRealm-mocap`.

**C8. The papers men.**
- Recorded voices, no text, and the Golden Thompson from the armory stock with a proper two-hand grip. Reuse Part B's
  arm IK (`Ep2ArmIK`, the `_hand_to` palm solve) and its palm-distance check.

**C12. The theft as a film.**
- Only after the founder approves the shot list.
- Cut back into play on the exact frame and position where the crew bursts out of the door, then hand over to the
  existing in-engine getaway (surrey, crew, loot) for the chase.

---

## 4. Done means (for each item)
- A before and after board (several angles for buildings), saved under `docs/founder-feedback/2026-11-29_new_fixes/proof/`.
- New checks in CI that fail without the fix, with the pin updated.
- Live through all five shipping steps, a STATUS entry, and a vault entry.
- Your report to the founder for each item covers:
  - what changed, in plain words
  - the before and after numbers
  - the build tag
  - what you did **not** check
  - any decision only he can make.

  End each report with a model recommendation.
