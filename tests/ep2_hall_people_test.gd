extends Node
## FIX THE SHIT F11 gate (founder 2026-12-06: "everyone in it is a complete failure, including the auctioneer ... Jack Hammer is just
## standing there"). Headless, on the real auction road room:
##  1. No person in the hall stands or walks on a clip that holds an arm straight out at shoulder height (a T-pose, the grandfather's
##     "invisible cane"): every standing clip (Idle, through the hall's STAND_FIX map) and every server's Walk, 12 poses each, at most 1/12;
##     and nobody STANDS in a crouch (a knee bent past KNEE deg; a good idle on these rigs bends 16-38, the rancher's crouch 63).
##  2. Jack Hammer acts: he comes in by the side door during the first call, bids on the third, and is never motionless through the calls.
##  3. A bid is a bid: the paddle (right hand) goes ABOVE the shoulder, and the auctioneer turns to the bidder.
## Mutation-checked 2026-12-08: with STAND_FIX emptied, check 1 fails on townsman_grandfather / townsboy / townsgirl_braided and the
## crouch check on the rancher, bald worker, grandfather and braided girl.
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const OUT := 2.2              # hand out from the body axis, in shoulder half-widths, while within ~25 cm of shoulder height
const KNEE := 46.0            # degrees a standing knee may bend
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


static func _bi(sk: Skeleton3D, n: String) -> int:
	var want: String = n.to_lower()
	for i in sk.get_bone_count():
		var have: String = sk.get_bone_name(i).to_lower()
		if have == want or have.ends_with(":" + want) or have.ends_with("_" + want):
			return i
	return -1


## [poses of 12 with an arm held out, the right hand's highest point above its shoulder in hips-to-shoulder heights, the most a knee bends
## in degrees] for `clip` on `folk`.
static func clip_arms(folk: Ep2TownFolk, clip: String) -> Array:
	var ap: AnimationPlayer = folk.anim_player()
	var rigs: Array = folk.model.find_children("*", "Skeleton3D", true, false) if folk.model != null else []
	if ap == null or rigs.is_empty():
		return [-1, 0.0, 0.0]
	var name: String = ""
	for a in ap.get_animation_list():
		var an: String = str(a).to_lower()
		if an == clip or an.ends_with("/" + clip) or an.ends_with("|" + clip):
			name = str(a)
			break
	if name == "":
		return [-1, 0.0, 0.0]
	var sk: Skeleton3D = rigs[0]
	var ids := {}
	for n in ["Hips", "LeftArm", "RightArm", "LeftHand", "RightHand"]:
		ids[n] = _bi(sk, n)
	if ids.values().has(-1):
		return [-1, 0.0, 0.0]
	var legs: Array = []
	for side in ["Left", "Right"]:
		legs.append([_bi(sk, side + "UpLeg"), _bi(sk, side + "Leg"), _bi(sk, side + "Foot")])
	var anim: Animation = ap.get_animation(name)
	var was: String = ap.current_animation
	ap.play(name)
	var bad: int = 0
	var top: float = -9.0
	var knee: float = 0.0
	for k in 12:
		ap.seek(anim.length * (float(k) + 0.5) / 12.0, true)
		sk.force_update_all_bone_transforms()
		var c: Vector3 = sk.get_bone_global_pose(ids["Hips"]).origin
		var l: Vector3 = sk.get_bone_global_pose(ids["LeftArm"]).origin
		var r: Vector3 = sk.get_bone_global_pose(ids["RightArm"]).origin
		var half: float = maxf(Vector2(l.x - r.x, l.z - r.z).length() * 0.5, 0.01)
		var rest_h: float = maxf(absf(l.y - c.y), 0.01)
		var out_any: bool = false
		for side in ["Left", "Right"]:
			var sh: Vector3 = sk.get_bone_global_pose(ids[side + "Arm"]).origin
			var h: Vector3 = sk.get_bone_global_pose(ids[side + "Hand"]).origin
			if absf(h.y - sh.y) < rest_h * 0.45 and Vector2(h.x - c.x, h.z - c.z).length() / half > OUT:
				out_any = true
		bad += 1 if out_any else 0
		top = maxf(top, (sk.get_bone_global_pose(ids["RightHand"]).origin.y - r.y) / rest_h)
		for leg in legs:
			if not (leg as Array).has(-1):
				var p1: Vector3 = sk.get_bone_global_pose(leg[0]).origin
				var p2: Vector3 = sk.get_bone_global_pose(leg[1]).origin
				var p3: Vector3 = sk.get_bone_global_pose(leg[2]).origin
				knee = maxf(knee, 180.0 - rad_to_deg((p1 - p2).angle_to(p3 - p2)))
	if was != "":
		ap.play(was)
	return [bad, top, knee]


## The clip this person actually plays for `clip` in the hall (the hall's per-model map, as Ep2TownFolk.play_clip resolves it).
static func resolved(folk: Ep2TownFolk, clip: String) -> String:
	if folk.has_meta("clip_map"):
		return str((folk.get_meta("clip_map") as Dictionary).get(clip, clip)).to_lower()
	return clip


func _ready() -> void:
	var road: AuctionRoadChamber = ROAD.instantiate() as AuctionRoadChamber
	road.handoff = {"road_mounted": false}
	add_child(road)
	road.set_physics_process(false)
	road.bind_armory(Ep2ArmoryState.post_hideout())
	road.setup(0, [], 0)
	road._claim_done = true
	road._spooked = true
	var house: Ep2AuctionHouse = road.house()
	if house == null or not house.built:
		check("the hall is built (streamed people in the pack)", false)
		_done()
		return
	# 1. standing and walking clips
	var worst: Array = []
	var crouch: Array = []
	var seen: Dictionary = {}
	var server_folk: Array = []
	for s in house._servers:
		server_folk.append(s[0])
	for f in house._folk + [house.jack]:
		var folk: Ep2TownFolk = f
		if folk == null or house._band.has(folk) or folk.anim_player() == null:
			continue
		var key: String = folk.model.scene_file_path.get_file().get_basename() if folk.model != null else str(folk.name)
		var clips: Array = ["idle"]
		if server_folk.has(folk) or folk == house.jack:
			clips.append("walk")
		for c in clips:
			var want: String = resolved(folk, c)
			var tag: String = "%s:%s" % [key, want]
			if seen.has(tag):
				continue
			seen[tag] = true
			var r: Array = clip_arms(folk, want)
			if int(r[0]) > 1:
				worst.append("%s %d/12" % [tag, r[0]])
			if c == "idle" and float(r[2]) > KNEE:
				crouch.append("%s knee %d" % [tag, int(r[2])])
	check("F11: nobody in the hall stands or walks with an arm held straight out (%d model clips measured)" % seen.size(), worst.is_empty(), str(worst))
	check("F11: nobody in the hall stands in a crouch (every standing clip's knee within %d deg)" % int(KNEE), crouch.is_empty(), str(crouch))
	# 3. the paddle goes up: each bidder's Greet lifts the right hand above the shoulder
	var low: Array = []
	for i in house.BIDDERS.size():
		var b: Ep2TownFolk = house._crowd[i]
		var r: Array = clip_arms(b, "greet")
		if float(r[1]) < 0.2:
			low.append("%s %.2f" % [b.name, r[1]])
	var rj: Array = clip_arms(house.jack, "greet")
	check("F11: a bid lifts the hand (paddle) above the shoulder, for every bidder and for Jack", low.is_empty() and float(rj[1]) >= 0.2,
		"%s jack %.2f" % [low, rj[1]])
	# 2. Jack acts through the calls
	road._player_pos = road.from_house(Vector3(0.6, 0, 12.6))
	var moved: float = 0.0
	var last: Vector3 = house.jack.position
	var hidden_at_start: bool = false
	var t: float = 0.0
	var renegade_turned: bool = false
	while t < 60.0 and house.phase in ["", "calls"]:
		road.step(1.0 / 30.0)
		t += 1.0 / 30.0
		if house.phase == "calls" and t < 0.5:
			hidden_at_start = not house.jack.visible
		if house.jack.visible:
			moved += house.jack.position.distance_to(last)
		last = house.jack.position
		if house.jack_bid and absf(wrapf(house.renegade.facing - atan2(house.jack.position.x - house.renegade.position.x,
				house.jack.position.z - house.renegade.position.z), -PI, PI)) < 0.2:
			renegade_turned = true
	check("F11: Jack is not in the hall when the calls start, then walks in by the side door (%.1f m walked)" % moved,
		hidden_at_start and moved > 6.0 and house.jack_entry == "in", house.jack_entry)
	check("F11: Jack bids on a call, and the auctioneer turns to him", house.jack_bid and renegade_turned, str(house.bids_log))
	check("F11: the recognition follows his bid (phase jack)", house.phase == "jack", house.phase)
	road.queue_free()
	_done()


func _done() -> void:
	print("EP2_HALL_PEOPLE: %d checks, %d FAIL" % [checks, failures])
	if failures == 0:
		print("ALL PASS")
	get_tree().quit(1 if failures > 0 else 0)
