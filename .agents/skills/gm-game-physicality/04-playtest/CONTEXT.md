# Verify the whole action

Replay the same input from 01 in Godot 4.3 Compatibility with the same camera and scale. Compare the full baseline and candidate side by side, including entry, exit and loops. Inspect at normal speed, then step through the worst interval. Check a diagnostic angle separately. Measure final poses after modifiers.

* For each plant, transform the sole into the supporting surface's local frame. Report maximum tangential displacement from first contact and worst signed normal gap in consistent units. Split at toe roll or release.
* For each grip, track peak palm-to-handle distance and orientation error separately for each hand. Report the frame of the peak. Test release separately.
* Compare input-to-first-response time, event count, stopping distance and recovery against 01 where relevant. Repeat with low and normal render rates at fixed physics settings, pauses, interrupted actions and relevant touch controls.

Record build, commands, captures, values, units, targets and pass/fail/untested per check. Missing runtime evidence leaves the result unverified. Return timing failures to 02, contact or clock failures to 03. If the metrics pass but the action still reads poorly, revisit the silhouette and camera in 01.
