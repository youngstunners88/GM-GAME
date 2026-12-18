extends Node
## FIX THE SHIT 7 M6 (founder 2026-12-18, the claim wagon on the auction road): "Make this clearer and make sure that the character on the
## horse moves properly not just gliding and he mustnt move through the other man who is standing."
## The claim cart is the articulated road cart; once the papers are done it drives off (CartMove BLOCKING -> CLEARING_WAIT -> PULLING_OUT ->
## PARKED). Over the whole pull-out:
##  - it moves along its own heading (angle between heading and velocity < 15 deg every moving frame: no sideways slide);
##  - the donkey walks (walk clip, never parked) and the wheels turn by distance / radius while it moves;
##  - its solid footprint stays >= 0.8 m from the clerk and the certificate officer the whole way;
##  - it waits for a horse standing in its way, and the horse cannot pass through it while it moves;
##  - it ends parked off the road and the road is open;
##  - the CLAIM OFFICE placard's capital letters are >= 10 px tall at 10 m in the mounted camera (68 deg, 720 px).
## Mutation (2026-12-18): with the old sideways lerp restored the heading / clearance checks fail (see the M6 board notes).
## Run: godot --headless --path . res://tests/ep2_m6_cart_move_test.tscn -> "EP2_M6_CART_MOVE: N checks, 0 FAIL"
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const DT := 1.0 / 30.0
const CAP_FRACTION := 85.0 / 480.0          # sign_CLAIMOFFICE.png: CLAIM OFFICE's capitals are 85 px of the board's 480
var _n := 0
var _fail := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_n += 1
	if not ok:
		_fail += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _room() -> AuctionRoadChamber:
	var r := ROAD.instantiate() as AuctionRoadChamber
	r.handoff = {"road_mounted": true}
	add_child(r)
	r.set_physics_process(false)
	r.bind_armory(Ep2ArmoryState.post_hideout())
	r.setup(0, [], 0)
	r.step(DT)
	return r


## Distance from p to the cart's (unpadded) footprint at its current pose (0 inside).
static func _box_dist(r: AuctionRoadChamber, p: Vector3) -> float:
	var cart: Node3D = r.get("_cart")
	var h: Vector3 = cart.global_basis.z.normalized()
	var side := Vector3(h.z, 0.0, -h.x)
	var c: Vector3 = cart.global_position + h * AuctionRoadChamber.CART_MID_Z
	var rel := Vector3(p.x - c.x, 0.0, p.z - c.z)
	var a: float = maxf(absf(rel.dot(h)) - AuctionRoadChamber.CART_HALF.x, 0.0)
	var b: float = maxf(absf(rel.dot(side)) - AuctionRoadChamber.CART_HALF.y, 0.0)
	return Vector2(a, b).length()


func _ready() -> void:
	print("EP2 M6 cart move")
	var r := _room()
	var cart: Ep2RoadCart = r.get("_cart")
	check("the claim cart is the articulated road cart (walking donkey, wheels, driver)", cart != null and cart.ready_art)
	if cart == null or not cart.ready_art:
		_done()
		return
	var people: Array = []
	for k in ["_clerk", "_claimant"]:
		if r.get(k) != null:
			people.append(r.get(k))
	check("the clerk and the certificate officer stand by it", people.size() == 2, str(people.size()))
	check("standing across the road it BLOCKS", r.cart_move == AuctionRoadChamber.CartMove.BLOCKING)
	var min_clear: float = INF
	for f in people:
		min_clear = minf(min_clear, _box_dist(r, (f as Node3D).global_position))
	check("...and nobody stands inside it (>= 0.8 m)", min_clear >= 0.8, "%.2f m" % min_clear)
	# the papers are done; he waits where the claim held him
	r._player_pos = r.at(AuctionRoadChamber.CLAIM_S - 6.0, 0.0)
	r._finish_claim()
	var states: Array = [r.cart_move]
	var worst_angle: float = 0.0
	var moving_frames: int = 0
	var frozen_legs: int = 0
	var wheel_bad: int = 0
	var prev: Vector3 = cart.global_position
	var travelled: float = 0.0
	var blocked_tested: bool = false
	var held: bool = true
	var horse_through: bool = false
	var frames: int = 0
	while r.cart_move != AuctionRoadChamber.CartMove.PARKED and frames < 1200:
		frames += 1
		# halfway along: Lil Blunt rides into its way and stands there for a second -> it must wait, and he must not pass through it
		if not blocked_tested and r.cart_move == AuctionRoadChamber.CartMove.PULLING_OUT and r.get("_cart_path") > r.cart_path_length() * 0.5:
			blocked_tested = true
			var pose: Array = r.cart_pose(minf(r.get("_cart_path") + 3.4, r.cart_path_length()))
			r._player_pos = r._collide((pose[0] as Vector3) + (pose[1] as Vector3) * 0.0)
			var stuck_at: float = r.get("_cart_path")
			for i in 30:
				r.step(DT)
				var into: Vector3 = r._collide(cart.global_position + cart.global_basis.z * AuctionRoadChamber.CART_MID_Z)
				if _box_dist(r, into) <= 0.0:
					horse_through = true
			held = absf(float(r.get("_cart_path")) - stuck_at) < 0.6
			r._player_pos = r.at(AuctionRoadChamber.CLAIM_S - 6.0, 0.0)
			prev = cart.global_position
		r.step(DT)
		if states[-1] != r.cart_move:
			states.append(r.cart_move)
		var v: Vector3 = cart.global_position - prev
		v.y = 0.0
		if v.length() > 0.001:
			moving_frames += 1
			travelled += v.length()
			var h: Vector3 = cart.global_basis.z
			h.y = 0.0
			worst_angle = maxf(worst_angle, rad_to_deg(h.normalized().angle_to(v.normalized())))
			var walk: AnimationPlayer = cart.get("_walk")
			# the frame it arrives it stops and stands (PARKED); every other moving frame shows the walk clip (sampled by distance)
			if r.cart_move != AuctionRoadChamber.CartMove.PARKED and (cart.parked or walk == null or not str(walk.assigned_animation).ends_with("donkey_walk")):
				frozen_legs += 1
			for w in cart.get("_wheels"):
				if absf(angle_difference((w as Node3D).rotation.x, fposmod(cart.distance_m / Ep2RoadCart.WHEEL_RADIUS, TAU))) > 0.01:
					wheel_bad += 1
		for f in people:
			min_clear = minf(min_clear, _box_dist(r, (f as Node3D).global_position))
		prev = cart.global_position
	check("it goes BLOCKING -> CLEARING_WAIT -> PULLING_OUT -> PARKED", states == [0, 1, 2, 3], str(states))
	check("it drives the whole planned path", travelled > r.cart_path_length() * 0.9, "%.1f of %.1f m" % [travelled, r.cart_path_length()])
	check("it moves along its own heading every frame (no sideways glide, < 15 deg)", moving_frames > 30 and worst_angle < 15.0, "worst %.1f deg over %d frames" % [worst_angle, moving_frames])
	check("the donkey walks whenever the cart moves (never frozen legs)", frozen_legs == 0, "%d frames" % frozen_legs)
	check("the wheels turn by distance / radius", wheel_bad == 0 and cart.distance_m > r.cart_path_length() * 0.9, "%d bad, %.1f m rolled" % [wheel_bad, cart.distance_m])
	check("it never comes within 0.8 m of the clerk or the certificate officer", min_clear >= 0.8, "closest %.2f m" % min_clear)
	check("it waits for a horse standing in its way", blocked_tested and held)
	check("...and the horse never ends up inside it", not horse_through)
	var mid: Vector3 = cart.global_position + cart.global_basis.z * AuctionRoadChamber.CART_MID_Z
	check("parked, it stands off the road (whole footprint past the road's edge)", absf(mid.dot(r._right)) - AuctionRoadChamber.CART_HALF.y > AuctionRoadChamber.ROAD_HALF, "%.2f" % mid.dot(r._right))
	var free: Vector3 = r._collide(r.at(AuctionRoadChamber.CLAIM_S + 4.0, 0.0))
	check("...and the road past it is open", free.distance_to(r.at(AuctionRoadChamber.CLAIM_S + 4.0, 0.0)) < 0.01)
	var solid: Vector3 = r._collide(mid)
	check("...and it is still solid there", _box_dist(r, solid) > 0.0)
	# "make this clearer": the placard's capitals on screen
	var board_h: float = AuctionRoadChamber.CLAIM_BOARD_W * 480.0 / 1024.0
	var cap_px: float = board_h * CAP_FRACTION / (2.0 * 10.0 * tan(deg_to_rad(68.0) * 0.5)) * 720.0
	check("CLAIM OFFICE's capitals are >= 10 px tall at 10 m from the saddle", cap_px >= 10.0, "%.1f px" % cap_px)
	var lit: int = 0
	for b in cart.find_children("ClaimBoard_*", "Node3D", false, false):
		lit += 1 if cart.get_node_or_null("LanternLight_" + str(b.name).trim_prefix("ClaimBoard_")) != null else 0
	check("each placard has its own lantern for dusk", lit == 2, str(lit))
	# revisit: the room resets, the cart is back across the road and blocking (the claim is asked again, as before)
	r.setup(0, [], 0)
	check("a fresh visit puts it back across the road, blocking", r.cart_move == AuctionRoadChamber.CartMove.BLOCKING and cart.global_position.distance_to(r.at(AuctionRoadChamber.CLAIM_S, AuctionRoadChamber.WAGON_D)) < 0.01)
	_done()


func _done() -> void:
	print("EP2_M6_CART_MOVE: %d checks, %d FAIL" % [_n, _fail])
	get_tree().quit(0 if _fail == 0 else 1)
