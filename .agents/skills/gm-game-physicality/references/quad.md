# Inferno relaxes after danger

Worked test plan from tests/ep2_m1_quad_posture_test.gd at f8e915423. No new playtest is claimed.

1. **Reference.** Compare woods approach, crossing the clear mark, and town cruising. The existing gate expects at least 35° off upright in ALERT and at most 25° in CRUISE. Crossing while a road bear remains alert must retain ALERT.
2. **Blockout.** Fix pelvis to seat and mark grips in quad space. Rotate the chest upright, extending elbows while keeping both palms planted. Compare a side view against the riding camera. If arms cannot reach, check shoulder placement before stretching limbs.
3. **Transfer.** Check the seated clip's 7.6–9.0 s rise against current source. If clip time advances but the torso stays folded, log actor.motion_time and the motion layer's spine cache before editing keys. Sample after skeleton_updated.
4. **Playtest.** Run the existing scene from project root with Godot 4.3 using `godot --headless --path . res://tests/ep2_m1_quad_posture_test.tscn`. Also capture rendered woods and town rides. Report peak grip errors by side, posture change, head clearance, transition continuity and the held-alert control case. A passing headless test alone cannot establish how natural the transition looks.
