extends RefCounted
## THE AUCTION'S NEW RICH CROWD (founder prompt 2026-12-16): the thirteen kept founder GLBs (8 men, 5 women) plus the seven created
## characters (3 gold-jewellery men, 4 high-class women; the women re-rigged 2026-12-17 so their gowns ride the hips), in
## conversational knots around the hall.
##
## Every row is [model path, house-local position (y = floor), height m, faces: "block" or Vector3, knot id, voice slot, bucket].
## They join the room's own _crowd/_folk (reactions, LOD, falling, solid blockers) and are skipped gracefully when the streamed
## GLBs are not in the pack. Streamed (extras/auction, loaded by path, no class_name).
## Positions judged 2026-12-17 against the centre aisle, benches/bleachers, SERVER routes, the heist crew/ways, the runner lanes,
## the doorman/desk and every existing mark (tests/ep2_auction_new_people_test and the road test keep them clear).

const FLOOR_Y := 0.12
const BLOCK := Vector3(0.0, 0.0, 26.0)
const PER_STEP := 4

const PEOPLE := [
	# --- gold-jewellery men, right front floor by the rail, visible bidders facing the block (created trio) ---
	# --- gold-jewellery men, right front floor by the rail, visible bidders facing the block (created trio) ---
	[Ep2Extras.AUCTION_BARON, Vector3(5.30, FLOOR_Y, 13.20), 1.86, "block", "gold_front", "auction_baron", "gold_men"],
	[Ep2Extras.AUCTION_BANKER, Vector3(6.15, FLOOR_Y, 13.25), 1.68, "block", "gold_front", "auction_banker", "gold_men"],
	[Ep2Extras.AUCTION_MAGNATE, Vector3(5.70, FLOOR_Y, 14.10), 1.84, "block", "gold_front", "auction_magnate", "gold_men"],
	# --- founder men with gold watch chains / gold waistcoat, left front floor, facing the block ---
	[Ep2Extras.AUCTION_FROCK, Vector3(-6.30, FLOOR_Y, 13.00), 1.79, "block", "gold_left", "auction_baron", "founder_men"],
	[Ep2Extras.AUCTION_GREYWATCH, Vector3(-7.10, FLOOR_Y, 13.30), 1.74, "block", "gold_left", "auction_banker", "founder_men"],
	[Ep2Extras.AUCTION_GOLDWAISTCOAT, Vector3(-6.70, FLOOR_Y, 14.00), 1.76, "block", "gold_left", "auction_magnate", "founder_men"],
	# --- cluster just inside the porch doors, talking before they go in ---
	[Ep2Extras.AUCTION_BROWNVEST, Vector3(2.60, FLOOR_Y, 3.00), 1.75, Vector3(3.0, 0, 3.4), "porch", "auction_magnate", "founder_men"],
	[Ep2Extras.AUCTION_TANHAT, Vector3(3.42, FLOOR_Y, 3.20), 1.73, Vector3(3.0, 0, 3.4), "porch", "auction_baron", "founder_men"],
	[Ep2Extras.AUCTION_BROWNDRESS, Vector3(3.00, FLOOR_Y, 3.92), 1.60, Vector3(3.0, 0, 3.4), "porch", "auction_dowager", "high_women"],
	# --- high-class women in the left standing room behind the rail (created trio) ---
	[Ep2Extras.AUCTION_DOWAGER, Vector3(-6.55, FLOOR_Y, 6.55), 1.60, Vector3(-6.75, 0, 7.15), "women_left", "auction_dowager", "high_women"],
	[Ep2Extras.AUCTION_WIDOW, Vector3(-7.25, FLOOR_Y, 7.15), 1.61, Vector3(-6.75, 0, 7.15), "women_left", "auction_widow", "high_women"],
	[Ep2Extras.AUCTION_BANKERWIFE, Vector3(-6.45, FLOOR_Y, 7.65), 1.63, Vector3(-6.75, 0, 7.15), "women_left", "auction_bankerwife", "high_women"],
	# --- two founder men in the right standing room ---
	[Ep2Extras.AUCTION_TOPHAT, Vector3(6.60, FLOOR_Y, 6.40), 1.80, Vector3(6.90, 0, 6.75), "men_right", "auction_baron", "founder_men"],
	[Ep2Extras.AUCTION_ATTENDEE, Vector3(7.20, FLOOR_Y, 7.10), 1.76, Vector3(6.90, 0, 6.75), "men_right", "auction_magnate", "founder_men"],
	# --- women near the right bleacher front (young heiress + grey suit) ---
	[Ep2Extras.AUCTION_HEIRESS, Vector3(6.30, FLOOR_Y, 10.80), 1.64, Vector3(6.70, 0, 10.85), "women_right", "auction_heiress", "high_women"],
	[Ep2Extras.AUCTION_GREYSUIT, Vector3(7.10, FLOOR_Y, 10.90), 1.66, Vector3(6.70, 0, 10.85), "women_right", "auction_bankerwife", "high_women"],
	# --- women near the left bleacher front (blue dress + black dress) ---
	[Ep2Extras.AUCTION_BLUEDRESS, Vector3(-6.40, FLOOR_Y, 10.60), 1.63, Vector3(-6.75, 0, 10.40), "women_left_front", "auction_heiress", "high_women"],
	[Ep2Extras.AUCTION_BLACKDRESS, Vector3(-7.10, FLOOR_Y, 10.20), 1.64, Vector3(-6.75, 0, 10.40), "women_left_front", "auction_widow", "high_women"],
	# --- a sober pair between the benches on the left (bowler + black gothic dress) ---
	[Ep2Extras.AUCTION_BOWLER, Vector3(-6.30, FLOOR_Y, 16.30), 1.77, Vector3(-6.70, 0, 16.40), "benches_left", "auction_banker", "founder_men"],
	[Ep2Extras.AUCTION_GOTHIC, Vector3(-7.10, FLOOR_Y, 16.50), 1.67, Vector3(-6.70, 0, 16.40), "benches_left", "auction_bankerwife", "high_women"],
]


## Build every new person (and the chatter node is attached by the hall after this step). `made` fills as the slices run.
static func populate(house: Node3D) -> Array:
	var made: Array = []
	for step in populate_steps(house, made):
		(step as Callable).call()
	return made


## The same rows in the same order, PER_STEP per job so build_next stays inside BUILD_CALLS.
static func populate_steps(house: Node3D, made: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261216
	var steps: Array = []
	for i0 in range(0, PEOPLE.size(), PER_STEP):
		steps.append(func() -> void:
			for row in PEOPLE.slice(i0, i0 + PER_STEP):
				var path: String = str(row[0])
				if not Ep2Extras.has(path):
					continue
				var pos: Vector3 = row[1]
				var f: Ep2TownFolk = house.call("_person", path, pos, float(row[2]))
				f.name = "AuctionCrowd%d" % made.size()
				if str(row[3]) == "block":
					f.face_point(BLOCK)
				else:
					f.face_point(row[3])
				f.rotation.y = f.facing
				f.set_meta("auction_new", true)
				f.set_meta("chatter_slot", str(row[5]))
				f.set_meta("chatter_knot", str(row[4]))
				f.set_meta("chatter_bucket", str(row[6]))
				f.set_meta("chatter_base_clip", "Idle")
				f.hold_clip("Idle")
				var ap: AnimationPlayer = f.anim_player()
				if ap != null and ap.current_animation != "":
					ap.seek(rng.randf_range(0.0, maxf(ap.current_animation_length - 0.1, 0.0)), true)
				house.call("_solid", pos.x, pos.z, 0.28, 0.28)
				made.append(f)
		)
	return steps
