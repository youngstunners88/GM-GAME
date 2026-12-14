extends RefCounted
## New Fixes C11 (founder 2026-11-29: "fill the hall and seat people"). The hall's eight floor benches and its two banks of bleachers
## stood empty while everybody stood. This seats an audience on them: twelve townsfolk, sitting the way people sit at an event, facing
## the block, hands in their laps, each on their own breath (the clip starts at their own point in its loop).
##
## The seated pose is the same one the heist's surrey passengers use (Ep2RanchPose.install_bench, built from each person's own skeleton):
## thighs forward, knees together, feet on the boards in front, hands in the lap. Nothing about a model changes.
##
## Every seat is checked when the room is built, against everyone already in the hall: nobody sits within reach of a standing person,
## a server's walk, Jack's way in or out, or a twin of their own body (tests/ep2_lake_auction_road_test keeps those rules).
## When Jack takes the pot the audience stands up where it sat (the bleachers watch on their feet, the floor steps out in front of its
## bench) and turns to him. Streamed (extras/auction, loaded by path, no class_name).

const FLOOR_Y := 0.12
## Twn_Bench (tools/ep2_cad/town_interior_cad.py): seat 0.45 high, 0.42 deep, 1.6 long, the sitter faces +z. Placed on the 0.12 floor.
const BENCH_TOP := 0.57
const BENCHES := [Vector2(-3.6, 15.2), Vector2(3.6, 15.2), Vector2(-6.6, 15.2), Vector2(6.6, 15.2),
	Vector2(-3.6, 18.6), Vector2(3.6, 18.6), Vector2(-6.6, 18.6), Vector2(6.6, 18.6)]
const BENCH_SPOTS := [-0.4, 0.4]                     # two to a bench, 0.8 m apart
## Auc_Bleacher (tools/ep2_cad/auction_house_cad.py): three 0.8 m tiers, tops 0.51 / 0.96 / 1.41, the front tier's face at |x| 8.2.
const TIER_TOP := [0.51, 0.96, 1.41]
const TIER_FRONT := 8.2
const TIER_DEPTH := 0.8
const BLEACH_Z := [6.6, 7.8, 9.0, 10.2, 11.4, 12.6, 13.8, 15.0, 16.2, 17.4]
const HIP_ABOVE := 0.07                              # the hips sit this far over the boards
const HIP_IN := 0.24                                 # and this far back from the seat's front edge
const MAX_BENCH := 8
const MAX_BLEACH := 5                                  # four on the bleachers + the clerk at his desk
const CLEAR := 0.75                                  # seat and knees from anybody standing or walking
const TWIN := 3.05                                   # the same Tripo body never within 3 m of itself (the hall's twin rule)
const BLOCK := Vector3(0.0, 0.0, 26.0)
## Who comes and sits (models only: the seat decides the place). Sunday best, the same townsfolk as the rest of the room.
const POOL := ["townswoman_grandma", "townsman_clerk", "townswoman_lady", "townsman_oldtimer", "townsgirl_bob", "townsman_grandfather",
	"townswoman_dressmaker", "townsman_rancher", "townsgirl_braided", "townsman_bald_worker", "townswoman_grandmother", "townsman_youth"]
const HEIGHTS := {"townsgirl_bob": 1.62, "townsgirl_braided": 1.6, "townswoman_lady": 1.64, "townswoman_dressmaker": 1.62,
	"townswoman_grandma": 1.58, "townswoman_grandmother": 1.6, "townsman_youth": 1.78, "townsman_grandfather": 1.72}
## Ways people walk that a sitter's knees must not reach (house-local): Jack's way in and out (extras/auction/heist.gd JACK_WAY / OUT_WAY).
const KEEP_OFF := [[Vector3(-7.9, 0, 20.3), Vector3(-6.5, 0, 20.0)], [Vector3(-6.5, 0, 20.0), Vector3(-4.6, 0, 20.45)],
	[Vector3(-4.6, 0, 20.45), Vector3(-3.6, 0, 22.3)], [Vector3(-6.95, 0, 23.55), Vector3(-9.8, 0, 25.45)]]
const CLIP := "AudienceSit"                          # "sit" in the name: Ep2TownFolk leaves a seated clip's height alone


## Seat the audience. Returns [[folk, seat (house-local hip point), stand point], ...]; the house keeps them in its _folk (solid,
## shootable, counted by the panic's walk checks) but not in its answering _crowd (a seated person does not clap on his feet).
static func populate(house: Node3D) -> Array:
	var out: Array = []
	for step in populate_steps(house, out):
		(step as Callable).call()
	return out


## J11 (founder 2026-12-14, the pause while Logan speaks): the same seating, one seat spot per call, so the auction house can build the
## audience a person a frame (all of them in one frame was ~0.25 s). The state - who is in the hall already, the walks, the draws and
## the pool's turn - is carried from call to call in `st`, so the hall comes out the same. `out` gets [person, seat, stand] rows at the end.
static func populate_steps(house: Node3D, out: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1202
	var st: Dictionary = {"rng": rng, "others": [], "walks": [], "made": [], "pool_at": 0}
	var steps: Array = []
	steps.append(func() -> void:
		var others: Array = st.others                    # [position, model] of everyone already in the hall
		for f in house.find_children("*", "Ep2TownFolk", false, false):
			var folk: Ep2TownFolk = f
			others.append([folk.position, _model_of(folk)])
		if Ep2Extras.has(Ep2AuctionHouse.HEIST):        # Hammer's crew comes in later (heist.gd builds them): their marks count already
			for row in load(Ep2AuctionHouse.HEIST).CREW:
				others.append([row[1], str(row[0])])
		var walks: Array = st.walks
		walks.append_array(KEEP_OFF)
		for s in house.get("_servers"):
			var route: Array = s[1]
			for i in route.size():
				walks.append([route[i], route[(i + 1) % route.size()]]))
	for spot in [_clerk_spot()] + _bench_spots() + _bleacher_spots():
		steps.append(func() -> void: _seat_one(house, spot, st))
	steps.append(func() -> void:
		out.append_array((st.made as Array).map(func(m: Array) -> Array: return [m[0], m[1], m[2]])))
	return steps


static func _seat_one(house: Node3D, spot: Array, st: Dictionary) -> void:
	var rng: RandomNumberGenerator = st.rng
	var others: Array = st.others
	var walks: Array = st.walks
	var made: Array = st.made
	var is_bench: bool = bool(spot[4])
	var count: int = made.filter(func(m: Array) -> bool: return bool(m[3]) == is_bench).size()
	if spot.size() < 7 and count >= (MAX_BENCH if is_bench else MAX_BLEACH):
		return
	var seat: Vector3 = spot[0]
	var fwd: Vector3 = spot[1]
	var knees: Vector3 = seat + fwd * 0.48
	if not _clear(seat, knees, others, walks, made):
		return
	var stand_at: Vector3 = spot[5]
	var model: String = str(spot[6]) if spot.size() > 6 and _twin_free(str(spot[6]), seat, stand_at, others, made) else ""
	var pool_at: int = int(st.pool_at)
	for k in (POOL.size() if spot.size() < 7 else 0):
		var m: String = POOL[(pool_at + k) % POOL.size()]
		if _twin_free(m, seat, stand_at, others, made):
			model = m
			st.pool_at = (pool_at + k + 1) % POOL.size()
			break
	if model == "":
		return
	var f: Ep2TownFolk = house.call("_person", model, Vector3(seat.x, seat.y, seat.z), float(HEIGHTS.get(model, 1.76)) * rng.randf_range(0.97, 1.03))
	f.name = "Seated%d" % made.size()
	f.facing = atan2(fwd.x, fwd.z)
	f.rotation.y = f.facing
	var hip_y: float = _install(f, float(spot[2]), float(spot[3]))
	if hip_y <= 0.0:
		f.queue_free()                               # a rig the pose cannot read: nobody sits rather than a man floating over a bench
		return
	f.place(Vector3(seat.x, seat.y - hip_y, seat.z))
	f.hold_clip(CLIP)
	var ap: AnimationPlayer = f.anim_player()
	if ap != null and ap.current_animation != "":
		ap.seek(rng.randf_range(0.0, maxf(ap.current_animation_length - 0.05, 0.0)), true)
	var stand: Vector3 = spot[5]
	made.append([f, seat, stand, is_bench, model])
	house.call("_solid", seat.x + fwd.x * 0.2, seat.z + fwd.z * 0.2, 0.3, 0.3)


## They get up when the pot is taken: on the boards in front of the bench, or on their own tier, and turn to look.
static func stand_up(sitters: Array, look_at: Vector3) -> void:
	for row in sitters:
		var f: Ep2TownFolk = row[0]
		if f == null or not is_instance_valid(f) or f.dead:
			continue
		f.place(row[2])
		f.face_point(look_at)
		f.hold_clip("Alert" if f.anim_player() != null and f.anim_player().has_animation("Alert") else "Idle")


## The clerk at his desk inside the door (Ep2AuctionHouse.CLERK_CHAIR: a captain's chair, seat 0.46, his back to the wall, facing +x).
static func _clerk_spot() -> Array:
	var chair: Vector3 = Ep2AuctionHouse.CLERK_CHAIR
	var seat := Vector3(chair.x - 0.04, chair.y + 0.46 + HIP_ABOVE, chair.z)
	return [seat, Vector3(1, 0, 0), 0.46, 0.42, false, Vector3(chair.x + 0.2, FLOOR_Y, chair.z + 1.3), "townsman_clerk"]


## [hip point, facing, drop to the feet's boards, foot reach, bench?, stand point(, model)]
static func _bench_spots() -> Array:
	var out: Array = []
	for b in BENCHES:
		for dx in BENCH_SPOTS:
			var seat := Vector3(b.x + float(dx), BENCH_TOP + HIP_ABOVE, b.y - 0.21 + HIP_IN)
			out.append([seat, Vector3(0, 0, 1), BENCH_TOP - FLOOR_Y, 0.5, true, Vector3(seat.x, FLOOR_Y, b.y + 0.62)])
	# the front benches first (they read from the door), alternating sides; inner spots before the outer ones
	out.sort_custom(func(a: Array, c: Array) -> bool:
		var ka: float = -(a[0] as Vector3).z * 10.0 + absf((a[0] as Vector3).x)
		var kc: float = -(c[0] as Vector3).z * 10.0 + absf((c[0] as Vector3).x)
		return ka > kc if absf(ka - kc) > 0.01 else (a[0] as Vector3).x < (c[0] as Vector3).x)
	return out


static func _bleacher_spots() -> Array:
	var out: Array = []
	for tier in [0, 1]:
		for z in BLEACH_Z:
			for side in [-1.0, 1.0]:
				var front: float = TIER_FRONT + TIER_DEPTH * float(tier)
				var seat := Vector3(side * (front + HIP_IN), float(TIER_TOP[tier]) + HIP_ABOVE, float(z))
				var below: float = FLOOR_Y if tier == 0 else float(TIER_TOP[tier - 1])
				var fwd := Vector3(-side, 0, 0)
				out.append([seat, fwd, float(TIER_TOP[tier]) - below, 0.45, false, Vector3(side * (front + 0.4), float(TIER_TOP[tier]), float(z))])
	return out


static func _clear(seat: Vector3, knees: Vector3, others: Array, walks: Array, made: Array) -> bool:
	for o in others:
		var p: Vector3 = o[0]
		if absf(p.y - seat.y) < 1.6 and (_flat(p, seat) < CLEAR or _flat(p, knees) < CLEAR):
			return false
	for w in walks:
		if absf(seat.y) < 1.0 and (_seg(knees, w[0], w[1]) < CLEAR or _seg(seat, w[0], w[1]) < CLEAR):
			return false
	for m in made:
		if _flat(m[1], seat) < 0.78:
			return false
	return true


## Neither where they sit nor where they stand up (the panic) within TWIN of the same body.
static func _twin_free(model: String, seat: Vector3, stand: Vector3, others: Array, made: Array) -> bool:
	for o in others:
		if str(o[1]) == model and (_flat(o[0], seat) < TWIN or _flat(o[0], stand) < TWIN):
			return false
	for m in made:
		if str(m[4]) == model and (_flat(m[1], seat) < TWIN or _flat(m[2], stand) < TWIN or _flat(m[2], seat) < TWIN):
			return false
	return true


static func _model_of(f: Ep2TownFolk) -> String:
	return f.model.scene_file_path.get_file().get_basename() if f.model != null else ""


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _seg(p: Vector3, a: Vector3, b: Vector3) -> float:
	var p2 := Vector2(p.x, p.z)
	return p2.distance_to(Geometry2D.get_closest_point_to_segment(p2, Vector2(a.x, a.z), Vector2(b.x, b.z)))


## Build this person's seated clip from their own skeleton; returns the seated hips' height over the root (<= 0: not buildable).
## The same reading the heist's surrey uses (extras/auction/heist.gd _install_clips).
static func _install(f: Ep2TownFolk, drop: float, reach: float) -> float:
	if f.model == null:
		return -1.0
	var sks: Array = f.model.find_children("*", "Skeleton3D", true, false)
	var ap: AnimationPlayer = f.anim_player()
	if sks.is_empty() or ap == null:
		return -1.0
	var sk: Skeleton3D = sks[0]
	var rel: Transform3D = Transform3D.IDENTITY
	var c: Node = sk
	while c != null and c != f.model:
		if c is Node3D:
			rel = (c as Node3D).transform * rel
		c = c.get_parent()
	var inverse: Basis = rel.basis.inverse()
	var unit: float = maxf(0.0001, f.model.scale.y * rel.basis.get_scale().y)
	var fwd: Vector3 = (inverse * Vector3.BACK).normalized()
	var up: Vector3 = (inverse * Vector3.UP).normalized()
	if not Ep2RanchPose.install_bench(ap, sk, fwd, up, unit, drop, reach, false, 0.1, 0.04, CLIP):
		return -1.0
	var anim: Animation = ap.get_animation(CLIP)
	var hips: int = sk.find_bone("Hips")
	if anim == null or hips < 0:
		return -1.0
	for t in anim.get_track_count():
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and NodePath(anim.track_get_path(t)).get_concatenated_subnames() == sk.get_bone_name(hips):
			var bone_pos: Vector3 = anim.position_track_interpolate(t, 0.0)
			var parent_xf: Transform3D = sk.get_bone_global_rest(sk.get_bone_parent(hips)) if sk.get_bone_parent(hips) >= 0 else Transform3D.IDENTITY
			return ((f.model.transform * rel) * (parent_xf * bone_pos)).y
	return -1.0
