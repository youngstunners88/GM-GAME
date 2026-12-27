---
name: ep2-town-score-lake-arrival
description: Town main/GMTown alternation, equal-power region mixes, and a readable continuous approach to Logan's Lake.
---

Use the founder brief Drive1pK3fGt7uFLIW_qu5owBo9qeMyrbDb5eF and audio1jwIPPi3ta-pZls6XhTbpuddzW0TY9cmF (GMTown.mp3). Keep the existing main town theme; alternate with GMTown at each outgoing tail with8s equal-power overlap. AudioManager owns both decks and follows speech ducking. Disconnect retiring deck EOF handlers so they cannot stop the incoming song. Region departure cancels rotation; draw overrides remain exclusive and stale releases cannot interrupt a newer region.

Town→trail and trail→lake must retain the audible outgoing deck. Start lake music during the last80m and retain that deck across chamber activation. Keep the shore beat8s; mounted and unhorsed arrival, combat, shared inventory and lake staging remain playable.

Preview the actual prebuilt lake, dock/cabin and supplied Logan before arrival. Retry streamed people while hidden rooms are frozen; copy one root per frame, identify copied roots by instance ID (anonymous duplicate names are unstable), and pick up newly arriving roots. Do not introduce primitive substitute people or omit an unreadable preview from review. Capture riding camera at80/45/15/0m, inspect water/tree opening and Logan's place, then lake handoff. Native node presence alone does not prove visibility.

Run region-score12, existing quad equal-power/VO, lake-trail/unhorse, world-routes, lake-art and lake narrative gates. Check actual audio output and browser playback when available; mathematical power is not a listening test. Use the full repository release workflow through actual public BUILD, exact deployed files and reviewed captures. Preserve title/access locks, nonthreaded4.3 Compatibility and190MiB per-file gates; no unrelated art degradation.

Godot4.3 nonthreaded Web may report a constant near-zero playback position despite audible output. Track the active deck with a monotonic clock (paused with the saved base) and reset it on each play/restore. Do not use the backend position alone to schedule the town rotation. Capture decks in fade lambdas through WeakRef: a validity guard inside a lambda is too late to prevent Godot’s freed-capture error. An interrupted mix must carry the audible outgoing pair rather than discard its louder member; cap it at two outgoing decks and clean them at completion. Browser verification rejects USER ERROR as well as SCRIPT ERROR, checks AudioContext running and a nonzero analyser signal.

## The lake song belongs to the lake
Leaving the lake for the trail, or for the ridge, returns to the two town songs: `Ep2DrawMusic.leave_lake(c)` and `LakeTrailChamber.hold_music()` (the trail
does not start the lake song again until he has ridden `LAKE_SONG_REARM` away and come back). Check a resumed run too: it takes another path through
`Ep2SessionRoot`. Gate: `tests/ep2_lake_fix_1227_test.tscn -- world`.
