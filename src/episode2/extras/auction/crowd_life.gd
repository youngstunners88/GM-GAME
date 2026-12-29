extends Node
## Life on top of the auction crowd's clips: weight shifts over planted feet, breathing, and heads and shoulders that follow what is
## happening in the hall (a bidder, whoever is talking in the knot, the player walking by, the auctioneer).

const DRAW_FAR := 28.0                 # m from the player: beyond this nobody is solved
const PLAYER_NOTICE := 2.6
const BID_HOLD := 2.6
const NEEDS := ["Hips", "neck", "Head", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]

var _rows: Array = []                  # {folk, mod, knot, rng, until, look}
var _bids_seen: int = 0
var _bidder: Node3D = null
var _bid_left: float = 0.0


class Life extends SkeletonModifier3D:
	var folk: Node3D = null
	var look_at_world: Vector3 = Vector3.ZERO
	var sway: float = 1.0              # 0.5 for gowns: a skirt weighted to the legs swings if the hips travel far
	var live: float = 0.0              # 0 = leave the clip alone (walking, dead, far), 1 = full
	var want_live: float = 0.0
	var _t: float = 0.0
	var _phase: float = 0.0
	var _shift: float = 0.0            # -1 left foot .. +1 right foot
	var _shift_to: float = 0.0
	var _shift_in: float = 0.0
	var _yaw: float = 0.0
	var _pitch: float = 0.0
	var _rng := RandomNumberGenerator.new()
	var _b: Dictionary = {}

	func setup(p_folk: Node3D, p_seed: int) -> void:
		folk = p_folk
		_rng.seed = p_seed
		_phase = _rng.randf() * TAU
		_shift_to = _rng.randf_range(-1.0, 1.0)
		_shift = _shift_to
		_shift_in = _rng.randf_range(1.0, 6.0)

	func _process(delta: float) -> void:
		_t += delta
		live = move_toward(live, want_live, delta * 3.0)
		_shift_in -= delta
		if _shift_in <= 0.0:
			_shift_in = _rng.randf_range(4.0, 9.0)
			_shift_to = _rng.randf_range(0.45, 1.0) * (-1.0 if _shift_to > 0.0 else 1.0)
		_shift = lerpf(_shift, _shift_to, 1.0 - exp(-delta * 1.6))
		var yaw: float = 0.0
		var pitch: float = 0.0
		if folk != null and look_at_world != Vector3.ZERO:
			var to: Vector3 = folk.global_transform.affine_inverse() * look_at_world
			yaw = atan2(to.x, to.z)
			if absf(yaw) > deg_to_rad(105.0):   # behind him: nobody wrings his neck round
				yaw = 0.0
			else:
				var eye: float = float(folk.get("height_m")) * 0.93
				pitch = clampf(atan2(to.y - eye, Vector2(to.x, to.z).length()), -0.3, 0.3)
			yaw = clampf(yaw, -deg_to_rad(70.0), deg_to_rad(70.0))
		_yaw = lerp_angle(_yaw, yaw, 1.0 - exp(-delta * 3.5))
		_pitch = lerpf(_pitch, pitch, 1.0 - exp(-delta * 3.5))

	func _bones(sk: Skeleton3D) -> bool:
		if not _b.is_empty():
			return _b.get("ok", false)
		var names: Dictionary = {}
		for i in sk.get_bone_count():
			names[sk.get_bone_name(i)] = i
		var need: Array = ["Hips", "neck", "Head", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]
		_b["ok"] = need.all(func(n: String) -> bool: return names.has(n))
		if not _b["ok"]:
			return false
		for n in need:
			_b[n] = names[n]
		var spine: Array = []                       # hips upward
		var at: int = sk.get_bone_parent(names["neck"])
		while at >= 0 and at != names["Hips"]:
			spine.push_front(at)
			at = sk.get_bone_parent(at)
		_b["spine"] = spine
		return true

	func _turn(sk: Skeleton3D, bone: int, q: Quaternion) -> void:
		var g: Transform3D = sk.get_bone_global_pose(bone)
		sk.set_bone_global_pose(bone, Transform3D(Basis(q) * g.basis, g.origin))

	func _process_modification() -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null or folk == null or live <= 0.001 or not _bones(sk):
			return
		var inv: Basis = sk.global_transform.basis.inverse()
		var up: Vector3 = (inv * Vector3.UP).normalized()
		var side: Vector3 = (inv * folk.global_transform.basis.x).normalized()
		var fwd: Vector3 = (inv * folk.global_transform.basis.z).normalized()
		var metre: float = (inv * Vector3.UP).length()       # one world metre in skeleton units
		var feet: Array = [sk.get_bone_global_pose(_b["LeftFoot"]), sk.get_bone_global_pose(_b["RightFoot"])]

		# weight over one leg: the hips travel sideways and settle a little, the pelvis tips toward the free leg
		var s: float = _shift * sway * live
		var breath: float = sin(_t * 1.55 + _phase)
		var hips: Transform3D = sk.get_bone_global_pose(_b["Hips"])
		hips.origin += side * (s * 0.038 * metre) - up * ((0.006 + 0.012 * absf(s)) * live * metre)
		hips.basis = Basis(Quaternion(fwd, -s * 0.045)) * hips.basis
		sk.set_bone_global_pose(_b["Hips"], hips)
		_leg(sk, _b["LeftUpLeg"], _b["LeftLeg"], _b["LeftFoot"], feet[0], fwd)
		_leg(sk, _b["RightUpLeg"], _b["RightLeg"], _b["RightFoot"], feet[1], fwd)

		var spine: Array = _b["spine"]
		var chain: Array = spine.duplicate()
		var turn: Array = []
		for i in spine.size():
			turn.append(0.34 / spine.size())
		chain.append_array([_b["neck"], _b["Head"]])
		turn.append_array([0.26, 0.40])
		for i in chain.size():
			_turn(sk, chain[i], Quaternion(up, _yaw * turn[i] * live))
		if spine.size() > 0:
			_turn(sk, spine[0], Quaternion(fwd, s * 0.04))          # the chest stays level over the tipped pelvis
			_turn(sk, spine[spine.size() - 1], Quaternion(side, -breath * 0.014 * live))
		_turn(sk, _b["Head"], Quaternion((inv * folk.global_transform.basis.x).normalized().rotated(up, _yaw), -_pitch * live))

	## Two-bone solve: the foot goes back exactly where the clip had it.
	func _leg(sk: Skeleton3D, upper: int, lower: int, foot: int, want: Transform3D, fwd: Vector3) -> void:
		var h: Vector3 = sk.get_bone_global_pose(upper).origin
		var k: Vector3 = sk.get_bone_global_pose(lower).origin
		var f: Vector3 = sk.get_bone_global_pose(foot).origin
		var a: float = h.distance_to(k)
		var b: float = k.distance_to(f)
		var reach: Vector3 = want.origin - h
		var d: float = clampf(reach.length(), absf(a - b) + 1e-5, a + b - 1e-5)
		var dir: Vector3 = reach.normalized()
		var pole: Vector3 = (k - h) - dir * (k - h).dot(dir)
		if pole.length() < a * 0.05:
			pole = fwd - dir * fwd.dot(dir)
		pole = pole.normalized()
		var along: float = (a * a - b * b + d * d) / (2.0 * d)
		var knee: Vector3 = h + dir * along + pole * sqrt(maxf(a * a - along * along, 0.0))
		_turn(sk, upper, Quaternion((k - h).normalized(), (knee - h).normalized()))
		var k2: Vector3 = sk.get_bone_global_pose(lower).origin
		var f2: Vector3 = sk.get_bone_global_pose(foot).origin
		_turn(sk, lower, Quaternion((f2 - k2).normalized(), (want.origin - k2).normalized()))
		var placed: Transform3D = sk.get_bone_global_pose(foot)
		sk.set_bone_global_pose(foot, Transform3D(want.basis, placed.origin))


const GOWNS := ["dowager", "heiress", "bankerwife", "widow", "dress", "gothic", "lady", "matron"]


## Fit the layer to everyone in `people` who has the town skeleton's legs.
func setup(people: Array) -> void:
	var seed_at: int = 7001
	for p in people:
		var folk: Ep2TownFolk = p as Ep2TownFolk
		if folk == null or folk.model == null:
			continue
		var rigs: Array = folk.model.find_children("*", "Skeleton3D", true, false)
		if rigs.is_empty() or NEEDS.any(func(n: String) -> bool: return (rigs[0] as Skeleton3D).find_bone(n) < 0):
			continue
		var mod := Life.new()
		mod.name = "Life"
		(rigs[0] as Skeleton3D).add_child(mod)
		seed_at += 1
		mod.setup(folk, seed_at)
		var file: String = folk.model.scene_file_path.get_file()
		if GOWNS.any(func(g: String) -> bool: return file.contains(g)):
			mod.sway = 0.5
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_at * 31
		_rows.append({"folk": folk, "mod": mod, "knot": str(folk.get_meta("chatter_knot", "")), "rng": rng,
			"until": 0.0, "glance": Vector3.ZERO})


static func _head(n: Node3D) -> Vector3:
	var h: float = float(n.get("height_m")) if n.get("height_m") != null else 1.75
	return n.global_position + Vector3(0.0, h * 0.93, 0.0)


func tick(delta: float, player_local: Vector3) -> void:
	var house: Node3D = get_parent() as Node3D
	if house == null or _rows.is_empty():
		return
	var bids: Array = house.get("bids_log")
	if bids.size() < _bids_seen:
		_bids_seen = 0
	if bids.size() > _bids_seen:
		_bids_seen = bids.size()
		_bidder = house.get_node_or_null(NodePath(str(bids[-1][1]))) as Node3D
		_bid_left = BID_HOLD
	_bid_left -= delta
	var player: Vector3 = house.to_global(player_local)
	var talking: Dictionary = {}                    # knot -> who is speaking
	for r in _rows:
		var voice: AudioStreamPlayer3D = (r.folk as Node).get_node_or_null("ChatterVoice") as AudioStreamPlayer3D
		if voice != null and voice.playing:
			talking[r.knot] = r.folk
	var phase: String = str(house.get("phase"))
	var block: Vector3 = house.to_global(Vector3(0.0, 1.9, 24.0))
	for r in _rows:
		var folk: Ep2TownFolk = r.folk
		if not is_instance_valid(folk):
			continue
		var mod: Life = r.mod
		var near: bool = folk.position.distance_to(player_local) < DRAW_FAR
		mod.want_live = 1.0 if near and not folk.dead and not folk.is_walking() else 0.0
		if folk.dead:
			mod.live = 0.0
		mod.active = mod.live > 0.0 or mod.want_live > 0.0
		if not mod.active:
			continue
		r.until -= delta
		var rng: RandomNumberGenerator = r.rng
		if r.until <= 0.0:                          # a fresh idle glance: mostly the block, now and then the room
			r.until = rng.randf_range(2.0, 6.0)
			var roll: float = rng.randf()
			if roll < 0.55:
				r.glance = block
			elif roll < 0.85:
				r.glance = folk.global_transform * Vector3(rng.randf_range(-2.0, 2.0), rng.randf_range(1.2, 1.9), 2.0)
			else:
				r.glance = folk.global_transform * Vector3(0.0, 1.0, 1.5)
		var look: Vector3 = r.glance
		var other: Node3D = talking.get(r.knot)
		if phase in ["steal", "flee", "robbed"] and house.get("jack") != null:
			look = _head(house.get("jack"))
		elif _bid_left > 0.0 and is_instance_valid(_bidder) and _bidder != folk:
			look = _head(_bidder)
		elif other != null and other != folk:
			look = _head(other)
		elif folk.position.distance_to(player_local) < PLAYER_NOTICE and rng.seed % 3 != 0:
			look = player + Vector3(0.0, 1.55, 0.0)
		mod.look_at_world = look
