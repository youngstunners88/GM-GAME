---
name: gm-game-freeze
description: Diagnose and repair GM-GAME freezes, stalls, hitches and lost controls anywhere from the title screen to the auction - Episode 1 levels, bosses, vaults, Blaze Rush and study rooms, and every Episode 2 room and hand-over. Use for "freezes", "glitching", "jams", "stuck", "lag when I walk in", or for a sweep of the whole game.
---

**Never recovers, or only after 15-40 minutes of play: skill `ep2-browser-memory` (the browser's 2 GB heap is full).**

# 1. Sweep first, then reproduce the reported route

The three sweeps play each section, or each hand-over, retry and Continue, with scripted input and list its long frames, stuck controls, stuck pause and stranded clock.
Run three at a time at most, one section list each, with a fresh user directory:

```sh
G=.godot-cache/Godot_v4.3-stable_linux.x86_64
XDG_DATA_HOME=$(mktemp -d) GM_SWEEP_IDS=level_1,lounge GM_SWEEP_LIMIT_MS=33 timeout 90 $G --headless --path . --fixed-fps 60 res://tools/freeze_sweep/ep1_sections.tscn
XDG_DATA_HOME=$(mktemp -d) GM_SWEEP_IDS=gold_town GM_SWEEP_LIMIT_MS=60 timeout 90 $G --headless --path . --fixed-fps 60 res://tools/freeze_sweep/ep2_rooms.tscn
XDG_DATA_HOME=$(mktemp -d) GM_SWEEP_IDS="woods_quad>gold_town,retry:lake_trail,continue:gold_town" timeout 90 $G --headless --path . --fixed-fps 60 res://tools/freeze_sweep/ep2_routes.tscn
```

`GM_SWEEP_SECONDS` sets the play time, `GM_SWEEP_BEATS=1` walks the later story beats. An Episode 2 row names the next room's
build step running in that frame: `build=woods_quad#58:_build_cart(part)`.
For one room's step list use `GM_PREBUILD_IDS=<ids> GM_PREBUILD_WARM=1` with `tools/ep2_perf/prebuild_steps.tscn`.

For a player's report also record the served BUILD, device, browser, last input, audio and whether the picture recovers.
- Frames stop: a long call on the main thread (section 2), WebGL context loss, or memory.
- Frames continue: trace input, pause, beat, next room id, build index and the hand-off predicate. Check both ends of one-shot signals.

# 2. Which kind of long frame

| Sign | Cause | Repair |
|---|---|---|
| Long frame while the next room builds | One build step holds the frame | Pause points (section 3) |
| Long frame on the first entry, shot or boss line only | First read of a texture, song or scene | Read it during the level load, or `Ep2Slice.warm(path)` in the background build |
| Long frame before Episode 2 appears, `[TD] stall <ms> <script>` in the console | One load compiles every script that needs each other | Load steps (section 4) |
| Seconds-long frame in a browser when a room is first drawn; headless shows nothing | Every shader compiles in that draw | `Ep2LookWarm`; count `linkProgram` calls per frame (section 5) |
| Long frame as he enters a built room, with `linkProgram` calls in it | The first view needs shaders the warm-up never drew: materials changed in `_on_setup`, or lamps near him | Change materials in a build step; put his entry spot first in `_warm_views` (`GoldTownChamber._light_viewmodel`) |
| Long frame in a browser when a sound starts; headless shows nothing | The browser decodes the whole recording on its first play | `AudioServer.register_stream_as_sample` in a build step (`GoldTownChamber._decode_opening_sound`) |
| Slow frames all through a background build | The hidden viewport draws every frame | `_draw_hidden_room` in the session root |
| Same mesh computed in every room | Repeated work | A static cache keyed by its inputs (`Ep2LilBluntArms.arm_mesh`) |
| `SurfaceTool.index()` / `generate_normals()` on a large mesh | One long engine call | Share the corners and sum the normals in script, a slice at a time (`Ep2LakeLandscape._grow_ground`) |
| 3D lettering | `TextMesh.curve_step` 0.5 makes three times the vertices | `Ep2Signpost.CURVE_STEP` |
| "Can't change this state while flushing queries" | Bodies or hitboxes changed inside a contact signal | `CONNECT_DEFERRED`, `call_deferred`, `set_deferred` |

# 3. Pause points in Episode 2 builders

`Ep2SessionRoot` gives the next room a few ms per frame. A builder shares them through `src/episode2/session/ep2_slice.gd`:

```gdscript
if Ep2Slice.due(): await Ep2Slice.next()      # inside loops and between heavy calls
await Ep2Slice.warm(MODEL)                    # before load(MODEL).instantiate()
```

- Outside a background build `due()` is false, so tests, tools and a forced finish run straight through.
- A caller must `await` a builder that can pause, all the way up to the step. A missed `await` runs the next step on a half-built room.
- A builder that returns a value keeps a synchronous front: `hold()`, call the sliced version, `release()`, return the result.
- Assign shared fields before the first pause; later steps may read them.
- Never pause while `RandomNumberGenerator` state is shared with another running builder: the layout would change.
- One texture decode or mesh commit cannot be split. Reduce it or move it behind a wipe.

# 4. Script load steps

Loading a script compiles every script it names, in one frame. `src/episode2/ep2_load_steps.gd` lists the steps that share that out.

```sh
python3 tools/freeze_sweep/script_order.py --check    # after adding or renaming an Episode 2 script
python3 tools/freeze_sweep/script_order.py            # rewrite the steps
python3 tools/freeze_sweep/script_order.py --tangle   # the largest group that cannot be shared out
```

- Two rooms that name each other's class always compile together. Put a shared number in `Ep2SharedFacts`, or load the other room by path.
- Each extra step reads shared scripts again: more steps mean shorter frames and a longer total. Measure both.

# 5. Prove it

1. `tests/ep2_build_slice_test.tscn`: sliced and straight builds give the same nodes, walls and ground. Extend it for a new builder.
2. Compare the sweep before and after on the same machine with the same number of runs in parallel.
3. Run the room's own tests. For the Day 88 route: `tests/ep2_{river_cover,day88_dock,day88_range,logan_return_stall,auction_fork,auction_hall_once}_test.tscn`.
   Read script errors even on exit 0.
4. Measure in a visible browser. A `GM_HARNESS` build with `?debug=beacon&playtest=dude&ep2gate=skip` reaches the town without a code; never ship that build.
   Right after navigating, wrap `WebGL2RenderingContext.prototype` methods with `performance.now()` and log frames over 100 ms with `requestAnimationFrame`.
5. Verify the nonthreaded web build with frame timings and controls. A headless pass cannot establish browser smoothness: say so.
   Report source, local timings, exported replay and served BUILD separately.

# Traps

- The first frame of a section includes the probe's own room setup.
- `Parse Error` lines after the `EP1_SECTIONS` summary come from quitting while a level loads.
- "walked out of its exit" means the run ended in the neighbouring level; it is not a stuck state.
- `get_stack()` needs `-d` (with stdin closed), which also makes scripts slower: compare times only without it.
- Keep story state, inventory, gate counts, encounters and the picture unchanged. Never speed a room up by building less.
