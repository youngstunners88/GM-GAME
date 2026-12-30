# Town and auction sightlines
The [system map](SYSTEM-MAP.md) links the executable survey. Values below are observations for checking transforms. Keep edits in the survey.

| Landmark | Frame and source | Rendering and ownership |
|---|---|---|
| Gold Town / gold_town | Ep2LakeRoad.ORIGIN at Dude's is (−13, 0, 1230) m | Town draws the approach, mesas and AuctionVista. Stockpile FRONT is (29, 0, 1458), yaw −π/2 in stockpile_site.gd. |
| Lake trail / lake_trail | Ep2LakeRoad.fork_point() uses smoothed POINTS at 172 m. lake_xform() maps Logan's Lake into the trail. | LakeTrailChamber borrows town at negative ORIGIN. Its early view and road preview replace the short branch and vista. Restore returns ownership. |
| Auction / auction_road | AuctionRoadChamber.porch_transform() uses FORK_YAW and PORCH_S (395 m). Apply inverse trail_xform then add ORIGIN for town. Observed porch (432.324, 0, 1482.741), bearing 135° from fork. | The town smoke subset of FarMarkers and the exterior of auction_house.glb share the road frame. Only the actual road builds the interactive hall. |

Town uses its own sun and desert grade. The existing shell retains the road's distant contrast treatment. The beacon shader supplies aerial attenuation. Depth testing still hides the hall behind mesas. No camera range, traffic, navigation or collision changes. Test the town, fork and return with the world-building-workflow skill. Watch late extras mounting and avoid two overlapping shells.
