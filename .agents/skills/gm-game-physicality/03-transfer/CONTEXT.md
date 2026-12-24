# Transfer the approved motion

Inspect current code and assets first. Map proxy joints to rest-relative local rotations, check axes, scale and skin at neutral and maximum reach. For sprites, map the contact marker into each frame relative to its pivot. Preserve collision ownership. If the controller moves the root, avoid adding clip travel again.

Drive gait phase from actual distance along the floor divided by distance per full cycle. At zero travel transition to a stop or idle. Test blocked movement and reversal. Lock planted soles relative to their support until toe-off. Keep airborne trajectories under the existing controller.

Measure palms against independently authored grip points. At pickup preserve the world transform across reparenting, follow the load through release and retain its final world state. Fire each gameplay event once at its intended beat. Handle interruption on either side of contact without duplicate items or stuck controls.

Log changed paths, source revision or patch identity, clock, contacts, constraints carried forward, replay steps and rollback. If the proxy works but the mesh tears, isolate rest pose, skin and modifier order before changing timing.
