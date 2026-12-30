# Replaying the repairs
Use Godot 4.3 stable. Import the project before running the scenes below. Run from root.

```sh
godot --headless --editor --import
for test in auction_fork mouths personal_armory weapons touch_controls stockpile_life; do
  godot --headless "tests/ep2_${test}_test.tscn" || exit 1
done
mkdir -p /tmp/gm-views
godot --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 30 tests/ep2_repair_test.tscn -- shots=/tmp/gm-views
python3 scripts/repo_locator.py --refresh
```

The rendered scene uses a separate inspection camera in a real town. It samples a voiced frame at 0.32 s and pauses the player for capture. The camera never takes over the gameplay controller. Headless runs omit pixel and drawn-text checks. Confirm the sign, roof, markers, sky and occlusion at the four viewpoints. Compare the two workers at rest and during their own takes. Do a separate live playback pass for timing. Before release, check the browser with cold and warm extras caches, ride through the fork and return, and measure on target hardware.

## Implementation run
Started from master 9b8ef97108216bd61273b33fc702114e6c3152bf on codex/gm-targeted-repairs. Used Godot 4.3 stable, Linux, Compatibility, Mesa llvmpipe and dummy audio. Baseline scenes ran from an unchanged source archive after initial edits. The sparse inventory initially omitted tools used by unrelated tests. Avoid importing the tracked 4.3 resources with 4.7, which rewrites import metadata.

- Baseline and modified auction_fork passed 15 checks, mouths 21, personal_armory 73. weapons passed 106 checks including pick reach, real bear damage and gun selection.
- Headless dummy mesh diagnostics occurred equally in both auction runs (904). Mesa reported four null-material diagnostics in both baseline and changed town captures. Baseline shutdown also reported leaked resources. These warnings prevent a clean-console claim.
- Comparing the same inspection cameras, the hall is visible near the sign and along the branch, while the mesa blocks it at (48, 1.7, 1410). The original camera transform is unknown.
- A separate isolated live playback probe on the two GLBs measured peak opening of 0.76 and 0.97 for carrier and weighmaster, both returning to zero. Baseline models already moved. Full-town stills isolate the recorded lines from unrelated story arbitration. They are not proof of the exact original conversation.
- Isolated vista at (155, 1.7, 1200), 960 × 540, 4 warmup and 12 timed frames per state, two cycles. A blank view took 1 draw call and 2 primitives. The initial detailed preview added 51 calls and 25,206 primitives. Removing distant signs, lamps, fires and pennants reduced that to 10 calls and 3,326 primitives. Final frame samples were 59–60 ms hidden and 66–75 ms visible. Cold preview creation took 3.49 s in the isolated synchronous harness versus 4.66 s for the initial version. The shared CPU was busy. These are diagnostic samples, not browser performance predictions. The game uses Ep2Slice.warm during prebuild.
- The rendered repair scene at 1e6ca46 passed 42 assertions including capture writes, repeated speech, pause and interrupt, a silent listener, the mounted override, unowned state and handoff visibility. The first paused capture was premature because the 3D player starts on a physics step. The fixture now waits for that step. Comparing the repeat-turn images exposed a stale open jaw on an idle skeleton. Explicitly resetting the dedicated bones restored the closed pose.
- touch_controls passed 196 checks after restoring the tracked OGV files omitted by the initial sparse checkout. The first run failed the cliff film setup.
- stockpile_life passed 59 checks, including the scale dispute, routes, collisions, errands, priority and return to work. One busy-parent add_child diagnostic appeared during the simulated morning. It did not fail an assertion and its caller has not been isolated.
- The first local web export completed but tools/ep2_shots/bull_legibility_shot.tscn referenced an absent script. The second local preset excludes this developer-only shot scene. No source asset was removed. The local export uses all gameplay resources, not the production split-pack release workflow.

### Player review at the sampled positions
| Dimension | Score out of 2 | Evidence |
|---|---|---|
| Orientation | 2 | The sign, building and smoke agree along the approach. The mesa blocks the side view. |
| World surfaces | 2 | The hall meets the desert horizon and shares the terrain depth test in the sampled views. |
| HUD hierarchy | 2 | The held pick replaces the numeral and shell group. Switching to the Winchester restores it. |
| Dialogue readability | 1 | The two faces articulate and reset in close-up. Facial detail still occupies few pixels at long range. |
| Performance | 1 | The shell adds ten draws. Software timings and cold loads need comparison on target hardware. |

This is a local review of selected views. No release verdict, provider assessment or deployment is implied.

The final Godot 4.3 web export completed with no export errors after excluding only the orphan shot scene in the temporary preset. The local Chrome request to /?ep2=1 reached the Godot startup screen and stopped at the missing WebGL2 check. Browser play, real device performance, production split-pack handoff and a full mission playthrough remain unverified. To repeat, serve the extracted build over HTTP in a WebGL2-capable browser and use /?ep2=1. No production changes were made.

## Integrated shipping branch
After merging 08d647a6 and its export bcd8dfaa, the single Ep2AuctionFar owns the town view, including the upstream gate and updated mesa placement. The earlier benchmark predates the gate. The integrated Godot 4.3 scenes passed 10 pickaxe_and_skyline checks, 21 mouths checks and 42 repair checks. Captures showed the porch and smoke along the approach, correct firearm and pick readouts, and visibly closed and open lips on both workers. The local export script now excludes the orphan shot when generating a preset. CI already excludes tools. The earlier release notes describe the pre-merge local run.
