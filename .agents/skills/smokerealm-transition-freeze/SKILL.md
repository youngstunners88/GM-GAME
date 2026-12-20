---
name: smokerealm-transition-freeze
description: Diagnose SmokeRealm freezes, stalled movement and long frames when Lil Blunt crosses rooms, boards a vehicle or walks through a portal. Use for the Episode 2 smelter walkway and similar reports.
---

# Trace a playable transition

1. Record the BUILD, platform, camera direction, held input, story beat, first visit or return, and whether sound, camera and actors still advance. Inspect the current route and its next two rooms. Check story prerequisites before changing collision.
2. Use the workflow's pinned Godot version and a complete import. Isolate saves with a temporary XDG_DATA_HOME. Start with the nearest real session fixture. Set up only the starting checkpoint, then drive held input through the router. Keep the session and physics running. Session.step drains the entire background queue and hides scheduling bugs.
3. Sample Time.get_ticks_usec at process_frame boundaries. Log long intervals with active room, player position, beat, pending room, build index and readiness. Bound the loop and run the process under timeout. A responsive camera with zero progress calls for checking input, collision, companion paths and handoff requirements. For long frames, time the next room's build, checkpoint writes, viewport resizing and renderer warmup separately. For a dead process inspect script errors, browser memory and WebGL context loss.
4. Run the same trace before and after the change. Profile cold and warm work with the ep2-prebuild-frame-budget probe. A budget check after a costly callable cannot interrupt it. Split measured outliers while preserving order and content. If protecting an interaction, prove the queued work resumes and finishes before its exit. Keep the waiting override and check return routes.
5. Check that an idle player stays still, a held key crosses once, and the same destination takes over with intact pose, gaze and gear. Run the changed scene through the following exit. Report worst times separately for approach, crossing and subsequent travel. Verify browser rendering separately on the relevant build. Keep native, exported and live evidence distinct.

## Smelting facility example

Run from the project root with GODOT_BIN pointing at Godot 4.3.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
timeout 180 "$GODOT_BIN" --headless res://tests/ep2_walkway_frames_test.tscn
GM_PREBUILD_IDS=mine_lift,woods_quad GM_PREBUILD_WARM=1 timeout 300 "$GODOT_BIN" --headless res://tools/ep2_perf/prebuild_steps.tscn
for gate in door_crossing door_stride interlude; do
  timeout 400 "$GODOT_BIN" --headless "res://tests/ep2_${gate}_test.tscn" || exit 1
done
timeout 400 "$GODOT_BIN" --headless res://tests/seamless_chain_test.tscn
```

Check the session's _process and the lift's arrival, boarding, lever and rise beats. The lift is already visible through the portal. The next pending scene is woods_quad, which also constructs the distant town. Check the build index before the lever and readiness by the surface.
