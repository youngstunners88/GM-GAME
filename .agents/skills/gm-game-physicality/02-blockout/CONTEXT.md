# Test the simplest body

Copy the key times and constraints from 01. Use a collision capsule, pelvis and chest boxes, joint markers and a simple prop at real scale. In 2D use the hitbox, pivot and sole markers. Match floor, obstacles, camera and lens. Keep one clock and one owner of displacement.

For a stop, mark the braking foot, let the pelvis travel over the support and settle the chest after the hips. For a lift, move the hips toward the load before it leaves the ground. For recoil, trace the force through grip, shoulder, torso and support. Keep the input response immediate where gameplay requires it.

Compare synchronized guide and proxy side by side at each beat. Check reach, balance, silhouette and obstacle clearance. Separate camera motion for a second pass. If it fails here, fix timing or the path before rigging. Record marker paths, support intervals, displacement owner, timing, constraints, comparison links and unresolved differences for 03.
