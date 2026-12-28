extends Node
## The whiskey at the saloon bar, played in the real room and measured on the drawn poses:
##   Lil Blunt's glass tips TOWARD him (the rim comes to his lips, the base lifts away), held in his own glove;
##   Inferno lays his rifle on the bar with one sound on contact, takes his glass, drinks with the rim at his mouth, puts it back,
##   and has the rifle in both hands again before he walks away. His hand and mouth are measured on the drawn skin, not on the points aimed at.
## Prints EP2_BAR_DRINK: N checks, M FAIL.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const MOUTH_FROM_HEAD := Vector3(-0.045, -0.128, 0.300)      # native 2.4 m model: the slit of the painted mouth, right of the cigar
const BAR_EDGE_Z := -8.475                                   # saloon-local: the customers' edge of the bar's top
const BINS := 24                                             # 15 degrees each, round the glass
var _checks := 0
var _fails := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _saloon(p: Vector3) -> Vector3:
	return Ep2GoldTown.local_to_world("Bldg_Saloon", p)


func _ready() -> void:
	GameManager.personal_armory = {}
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	c.skip_armory_intro()
	c._minister_task = ""
	c.get_opponent().position = Ep2GoldTown.DROP_POINT
	var bull: Ep2Actor = c.get_bull()
	bull.visible = true
	c._player_pos = _saloon(GoldTownChamber.BAR_SPOT)
	c._advance_to(GoldTownChamber.Beat.DRINKS)
	bull.position = _saloon(Vector3(0.9, 0.0, -6.6))
	c._bull_route([c._bull_path.back() if not c._bull_path.is_empty() else _saloon(GoldTownChamber.BAR_SPOT + Vector3(1.4, 0.0, -0.1))], 1.4)
	var hero: Ep2BullHero = bull.get_node("BullHero")
	var tap: Ep2SpatialTap = Ep2SpatialFit.attach_tap(bull.model)
	var sk: Skeleton3D = bull.skeleton
	var rh: int = sk.find_bone("RightHand")
	var lh: int = sk.find_bone("LeftHand")
	var head: int = sk.find_bone("Head")
	var h: float = bull.height_m / 2.4
	var face_rest: Basis = sk.get_bone_global_rest(head).basis.orthonormalized().inverse()
	var tip := -1.0
	var tip_away := 1.0
	var glove := false
	var lined := false
	var rim_best := INF
	var bull_tip := -1.0
	var sip_clear := INF
	var bar_gap := INF
	var rifle_still := 0.0
	var settled := false
	var rested := Transform3D()
	var on_bar := false
	var sounds: Array = []
	var sound_t := -1.0
	var contact_t := -1.0
	var glass_step := 0.0
	var glass_prev := Vector3.INF
	var grip_sip := INF
	var t := 0.0
	var leaves := false
	var leave_grip := INF
	var hidden := 0
	var fingers: Array = _skin(bull, func(bone: String, _p: Vector3) -> bool: return bone.begins_with("LeftHand") or bone.begins_with("LeftFingers") or bone.begins_with("LeftThumb"))
	var lip_at: Vector3 = sk.get_bone_global_rest(head).origin * sk.global_basis.get_scale().x / h + MOUTH_FROM_HEAD
	var lips: Array = _skin(bull, func(bone: String, p: Vector3) -> bool: return bone == "Head" and p.distance_to(lip_at) < 0.025)
	var delt: Array = _skin(bull, func(bone: String, p: Vector3) -> bool: return bone != "Head" and bone != "neck" and p.x < -0.25 and p.y > 1.55 and p.y < 1.85 and p.z < 0.05)
	var delt_rest: Array = delt.map(func(parts: Array) -> Vector3: return _at_rest(sk, parts))
	var shoulder: int = sk.find_bone("RightShoulder")
	var delt_lag := 0.0                                          # how far the skin behind his right shoulder is from where the shoulder carries it
	var bent := 0.0
	var neck: Array = _neck_edges(bull)
	var torn := 0.0                                              # how much the longest-pulled edge of his straps, scarf and neck has grown (native metres)
	var held := {}                                               # state -> [fewest degrees held, widest gap, deepest skin in the glass]
	var lip_gap := 0.0
	var lip_high := -INF
	var under_bar := 0.0
	var tick := 0
	while t < 70.0 and c.get_beat_name() == "DRINKS":
		c.step(1.0 / 60.0)
		await get_tree().process_frame
		t += 1.0 / 60.0
		if tap.captures == 0:
			continue
		var bar_top: float = _saloon(Vector3(0.0, GoldTownChamber.BAR_TOP_Y, 0.0)).y
		var hand_r: Vector3 = tap.world(rh).origin
		var hand_l: Vector3 = tap.world(lh).origin
		if not hero.rifle.visible:
			hidden += 1
		# --- the rifle on the bar: level, its lowest point on the wood, not moving
		var axis_flat: float = absf(hero.rifle.global_basis.z.normalized().y)
		if axis_flat < 0.02 and hero.rifle.global_position.y < bar_top + 0.4 and (_saloon(Vector3.ZERO) - hero.rifle.global_position).length() < 12.0:
			var low: float = _lowest(hero.rifle)
			if low - bar_top < 0.01:
				if not on_bar:
					on_bar = true
					contact_t = t
					rested = hero.rifle.global_transform
				bar_gap = minf(bar_gap, absf(low - bar_top))
				# from the frame it is down until he takes hold of it again
				if hero.bar != null and hero.bar.rifle_state == Ep2BullBar.BarRifle.ON_BAR:
					if not settled:
						settled = true
						rested = hero.rifle.global_transform
					rifle_still = maxf(rifle_still, hero.rifle.global_position.distance_to(rested.origin))
		for n in c.find_children("*", "AudioStreamPlayer3D", true, false):
			var stream: AudioStream = (n as AudioStreamPlayer3D).stream
			if stream != null and stream.resource_path.contains("rifle_on_bar") and not sounds.has(n.get_instance_id()):
				sounds.append(n.get_instance_id())
				sound_t = t
				if hero.rifle.global_position.distance_to((n as Node3D).global_position) > 0.5:
					sounds.append(-1)
		# --- Lil Blunt's glass in the camera's own frame
		var fp: Node3D = c._fp_glass
		if fp != null and fp.visible:
			var up: Vector3 = fp.basis.y.normalized()
			tip = maxf(tip, up.z)
			tip_away = minf(tip_away, up.z)
			glove = glove or fp.find_child("GunHand", true, false) != null
			lined = lined or (fp.find_child("FistLining", true, false) != null and fp.find_child("FingerLeather", true, false) != null)
		# --- Inferno's glass
		var g: Node3D = c._glass2
		if g != null and g.visible and not c._barman.is_serving():
			var hw: Transform3D = tap.world(head)
			var skel: Basis = tap.skeleton_at_capture.basis.orthonormalized()
			var face: Basis = hw.basis.orthonormalized() * face_rest
			var mouth: Vector3 = hw.origin + face * (MOUTH_FROM_HEAD * h)
			var rim: Vector3 = g.global_transform * Vector3(0.0, GoldTownChamber._aabb_of(g).size.y, 0.0)
			var d: float = rim.distance_to(mouth)
			if d < 0.06:
				bull_tip = maxf(bull_tip, -g.global_basis.y.normalized().dot(Basis(Vector3.UP, bull.rotation.y) * Vector3.BACK))
				sip_clear = minf(sip_clear, hand_r.distance_to(hero.rifle.global_position))
				grip_sip = minf(grip_sip, hand_l.distance_to(g.global_position))
			rim_best = minf(rim_best, d)
			if glass_prev.is_finite():
				glass_step = maxf(glass_step, g.global_position.distance_to(glass_prev))
			glass_prev = g.global_position
			# --- his drawn hand round the glass and the glass at his drawn mouth
			tick += 1
			if hero.bar != null and hero.bar.holds_glass() and tick % 4 == 0:
				var skin: PackedVector3Array = _drawn(sk, fingers)
				var state: String = Ep2BullBar.Glass.keys()[hero.bar.glass_state]
				var m: Array = _round_glass(g, skin)
				var was: Array = held.get(state, [360, 0.0, 0.0])
				held[state] = [mini(was[0], m[0]), maxf(was[1], m[1]), maxf(was[2], m[2])]
				for p in skin:
					if _over_bar(p):
						under_bar = maxf(under_bar, bar_top - p.y)
				if hero.bar.lean > 0.3:
					bent = maxf(bent, hero.bar.lean)
					var carry: Transform3D = Ep2SpatialFit.bone_world(sk, shoulder) * sk.get_bone_global_rest(shoulder).affine_inverse()
					var now: PackedVector3Array = _drawn(sk, delt)
					for i in now.size():
						delt_lag = maxf(delt_lag, now[i].distance_to(carry * (delt_rest[i] as Vector3)))
				if tick % 12 == 0:
					torn = maxf(torn, _growth(sk, neck, h))
				if hero.bar.glass_state == Ep2BullBar.Glass.SWALLOW:
					var lip := Vector3.ZERO
					for p in _drawn(sk, lips):
						lip += p / lips.size()
					var edge: Vector3 = _rim_edge(g, lip)
					lip_gap = maxf(lip_gap, edge.distance_to(lip))
					lip_high = maxf(lip_high, edge.y - lip.y)
	leaves = c.get_beat_name() == "MINISTER2"
	for i in 40:                                     # it stands in his left fist by the time he has set off
		c.step(1.0 / 60.0)
		await get_tree().process_frame
	leave_grip = _seg(hero.rifle, tap.world(lh).origin)
	var leave_up: float = hero.rifle.global_basis.z.normalized().y
	check("Lil Blunt's glass tips toward him: its open top turns to the eye", tip > 0.5, "camera-space up.z %.2f" % tip)
	check("...and never pours away from him", tip_away > -0.02, "%.2f" % tip_away)
	check("...in his own gloved hand, whole inside where it closes round the glass", glove and lined, "gloved %s, lined %s" % [glove, lined])
	check("Inferno lays his rifle flat on the bar, on the wood", on_bar and bar_gap < 0.01, "gap %.3f m" % bar_gap)
	check("...with one sound, from the rifle, on the frame it lands", sounds.size() == 1 and absf(sound_t - contact_t) <= 0.05, "%d sounds, sound %.2f s, contact %.2f s" % [sounds.size(), sound_t, contact_t])
	check("...and it lies still while he drinks", settled and rifle_still < 0.005, "%.3f m" % rifle_still)
	check("the rifle is never invisible in the whole scene", hidden == 0, "%d frames" % hidden)
	check("he drinks: the glass's rim is on his drawn lips for the whole swallow", rim_best < 0.06 and lips.size() >= 3 and lip_gap < 0.03, "%.3f m away, %.3f m above them (%d lip points)" % [lip_gap, lip_high, lips.size()])
	check("...the glass tips toward him", bull_tip > 0.5, "%.2f" % bull_tip)
	var closed: bool = grip_sip < 0.40 and fingers.size() > 400 and under_bar < 0.06
	for state in ["RAISING", "TO_MOUTH", "SWALLOW", "DOWN"]:
		var m: Array = held.get(state, [0, INF, INF])
		print("  %s: his drawn hand is on %d of 360 degrees of the glass, gap %.3f m, skin in the glass %.3f m" % [state, m[0], m[1], m[2]])
		closed = closed and m[0] >= 180 and m[1] < 0.01 and m[2] < 0.03
	check("...his drawn hand is closed round it from the lift to the bar, not through it nor deep in the wood", closed, "%.2f m wrist to glass, %.3f m into the bar" % [grip_sip, under_bar])
	var shoulder_whole: bool = bent > 0.4 and delt.size() > 200 and delt_lag < 0.16
	var neck_whole: bool = neck.size() > 2000 and torn > 0.0 and torn < 0.14
	check("his shoulder, neck, scarf and straps stay whole as he drinks and bends to the bar", shoulder_whole and neck_whole, "%.3f m of shoulder left behind at a bend of %.0f degrees (%d skin points), an edge at his neck grows %.3f m (%d edges)" % [delt_lag, rad_to_deg(bent), delt.size(), torn, neck.size()])
	check("...and his other hand is off the rifle", sip_clear < INF and sip_clear > 0.30, "%.2f m" % sip_clear)
	check("his glass never jumps", glass_step < 0.08, "%.3f m a frame" % glass_step)
	check("both glasses stand on the bar at the end", c._glass.visible and c._glass2 != null and absf(c._glass2.global_position.y - _saloon(Vector3(0.0, 1.2, 0.0)).y) < 0.01 and c._glass2.global_basis.y.y > 0.99)
	check("he leaves with the rifle upright in his left hand", leaves and hero.rifle.visible and leave_grip < 0.30 and leave_up > 0.85, "%s, wrist %.2f m from the rifle, up %.2f" % [c.get_beat_name(), leave_grip, leave_up])
	# --- left early: from any point of the scene the rifle is in his hands again
	c._advance_to(GoldTownChamber.Beat.DRINKS)
	bull.position = _saloon(Vector3(0.9, 0.0, -7.2))
	c._bull_route([_saloon((c.get_script() as Script).get_script_constant_map().get("BULL_AT_BAR", Vector3(0.8, 0.0, -7.8)))], 1.4)
	for i in 60 * 6:
		c.step(1.0 / 60.0)
		await get_tree().process_frame
	var was_down: bool = hero.has_method("rifle_at_bar") and hero.call("rifle_at_bar")
	c._advance_to(GoldTownChamber.Beat.MINISTER2)
	for i in 3:
		c.step(1.0 / 60.0)
		await get_tree().process_frame
	leave_grip = _seg(hero.rifle, tap.world(rh).origin) + _seg(hero.rifle, tap.world(lh).origin)
	check("the scene cut short: his rifle is back in his hands", was_down and not hero.call("rifle_at_bar") and hero.rifle.visible and leave_grip < 0.60, "%.2f m" % leave_grip)
	_nothing_behind_the_glass(c)
	print("EP2_BAR_DRINK: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _lowest(root: Node3D) -> float:
	var low := INF
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = (mi as MeshInstance3D).global_transform
		for v in (mi as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			low = minf(low, (xf * v).y)
	return low


## Metres from `p` to the rifle's long axis.
func _seg(rifle: Node3D, p: Vector3) -> float:
	var l: Vector3 = rifle.global_transform.affine_inverse() * p
	return (rifle.global_transform.basis * (l - Vector3(0.0, 0.05, clampf(l.z, -0.6, 0.6)))).length()


## The skinned points of `bull` that `keep`(heaviest bone, bind-pose point in native metres) picks: [[bone, point in the bone's frame, weight], ...] each.
func _skin(bull: Ep2Actor, keep: Callable) -> Array:
	var out: Array = []
	var sk: Skeleton3D = bull.skeleton
	var h: float = bull.height_m / 2.4
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.skin == null:
			continue
		var bone: PackedInt32Array = []
		for bi in m.skin.get_bind_count():
			bone.append(m.skin.get_bind_bone(bi) if m.skin.get_bind_bone(bi) >= 0 else sk.find_bone(m.skin.get_bind_name(bi)))
		for si in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var per: int = (arr[Mesh.ARRAY_BONES] as PackedInt32Array).size() / maxi(v.size(), 1)
			var kept := {}
			for i in v.size():
				var parts: Array = []
				var top: Array = [-1, Vector3.ZERO, 0.0]
				for k in per:
					var w: float = arr[Mesh.ARRAY_WEIGHTS][i * per + k]
					if w > 0.0:
						var b: int = arr[Mesh.ARRAY_BONES][i * per + k]
						parts.append([bone[b], m.skin.get_bind_pose(b) * v[i], w])
						if w > top[2]:
							top = parts.back()
				if top[0] >= 0 and keep.call(sk.get_bone_name(top[0]), sk.get_bone_global_rest(top[0]) * (top[1] as Vector3) * sk.global_basis.get_scale().x / h):
					out.append(parts)
					kept[i] = parts
			# the middle of every triangle and of its sides, so the points lie close enough together to measure a grip
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for t in range(0, idx.size(), 3):
				var tri: Array = [kept.get(idx[t]), kept.get(idx[t + 1]), kept.get(idx[t + 2])]
				if tri.has(null):
					continue
				for mix in [[0, 1], [1, 2], [2, 0], [0, 1, 2]]:
					var point: Array = []
					for c in mix:
						point.append_array(tri[c])
					out.append(point)
	return out


## The edges round his neck: [one end, other end, length at rest in native metres], each end as in _skin.
func _neck_edges(bull: Ep2Actor) -> Array:
	var out: Array = []
	var sk: Skeleton3D = bull.skeleton
	var native: float = sk.global_basis.get_scale().x / (bull.height_m / 2.4)
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.skin == null:
			continue
		for si in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(si)
			var count: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var per: int = (arr[Mesh.ARRAY_BONES] as PackedInt32Array).size() / maxi(count, 1)
			var ends := {}
			var rest := {}
			for i in count:
				var parts: Array = []
				for k in per:
					var w: float = arr[Mesh.ARRAY_WEIGHTS][i * per + k]
					if w > 0.0:
						var b: int = arr[Mesh.ARRAY_BONES][i * per + k]
						var bone: int = m.skin.get_bind_bone(b) if m.skin.get_bind_bone(b) >= 0 else sk.find_bone(m.skin.get_bind_name(b))
						parts.append([bone, m.skin.get_bind_pose(b) * (arr[Mesh.ARRAY_VERTEX][i] as Vector3), w])
				if parts.is_empty():
					continue
				var p: Vector3 = _at_rest(sk, parts) * native
				if p.y > 1.68 and p.y < 2.08 and absf(p.x + 0.03) < 0.36:
					ends[i] = parts
					rest[i] = p
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for t in range(0, idx.size(), 3):
				for e in [[0, 1], [1, 2], [2, 0]]:
					var a: int = idx[t + e[0]]
					var b: int = idx[t + e[1]]
					if a < b and ends.has(a) and ends.has(b):
						out.append([ends[a], ends[b], (rest[a] as Vector3).distance_to(rest[b])])
	return out


## How much the longest-pulled of those edges has grown on the last pose (native metres).
func _growth(sk: Skeleton3D, edges: Array, h: float) -> float:
	var a: PackedVector3Array = _drawn(sk, edges.map(func(e: Array) -> Array: return e[0]))
	var b: PackedVector3Array = _drawn(sk, edges.map(func(e: Array) -> Array: return e[1]))
	var most := 0.0
	for i in edges.size():
		most = maxf(most, a[i].distance_to(b[i]) / h - float(edges[i][2]))
	return most


## Where one of those points is in the skeleton's rest pose (the skeleton's frame).
func _at_rest(sk: Skeleton3D, parts: Array) -> Vector3:
	var p := Vector3.ZERO
	var all := 0.0
	for q in parts:
		p += sk.get_bone_global_rest(q[0]) * (q[1] as Vector3) * float(q[2])
		all += float(q[2])
	return p / all


## Where those points are drawn on the last pose (world).
func _drawn(sk: Skeleton3D, pts: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var bones := {}
	for parts in pts:
		var p := Vector3.ZERO
		var all := 0.0
		for q in parts:
			if not bones.has(q[0]):
				bones[q[0]] = Ep2SpatialFit.bone_world(sk, q[0])
			p += (bones[q[0]] as Transform3D) * (q[1] as Vector3) * float(q[2])
			all += float(q[2])
		out.append(p / all)
	return out


## [degrees of the glass's side with hand skin on it, gap from the nearest skin to the glass, how deep the deepest skin is in it].
func _round_glass(g: Node3D, skin: PackedVector3Array) -> Array:
	var box: AABB = GoldTownChamber._aabb_of(g)
	var r: float = minf(box.size.x, box.size.z) * 0.5
	var inv: Transform3D = g.global_transform.orthonormalized().affine_inverse()
	var seen := {}
	var gap := INF
	var deep := 0.0
	for p in skin:
		var q: Vector3 = inv * p
		var out: float = Vector2(q.x, q.z).length() - r
		if q.y < 0.0 or q.y > box.size.y:
			continue
		gap = minf(gap, maxf(out, 0.0))
		deep = maxf(deep, -out)
		if out < 0.025:
			seen[int(fposmod(atan2(q.z, q.x), TAU) / TAU * BINS)] = true
	return [seen.size() * 360 / BINS, gap, deep]


func _over_bar(p: Vector3) -> bool:
	var edge: Vector3 = _saloon(Vector3(0.0, 0.0, BAR_EDGE_Z))
	return (p - edge).dot(_saloon(Vector3(0.0, 0.0, BAR_EDGE_Z - 1.0)) - edge) > 0.0


## The point of the glass's rim nearest to `p`.
func _rim_edge(g: Node3D, p: Vector3) -> Vector3:
	var box: AABB = GoldTownChamber._aabb_of(g)
	var q: Vector3 = g.global_transform.orthonormalized().affine_inverse() * p
	var side: Vector3 = Vector3(q.x, 0.0, q.z).normalized() * minf(box.size.x, box.size.z) * 0.5
	return g.global_transform.orthonormalized() * (side + Vector3(0.0, box.size.y, 0.0))


## With each weapon he can own: none of it is drawn from the first frame his glass is up until it is back on the bar, the key light on his glove is the one he
## shoots by, and the same weapon is back where it was carried afterwards.
func _nothing_behind_the_glass(c: GoldTownChamber) -> void:
	var vm: Ep2Viewmodel = c.get_viewmodel()
	c._player_pos = _saloon(GoldTownChamber.BAR_SPOT)
	c._advance_to(GoldTownChamber.Beat.DRINKS)
	c._bull_task = "elsewhere"                       # no talk of Inferno's starts, so the scene stays at the bar
	c._drinks_said = false
	for i in 1800:                                   # what the scenes above had left to say or drink
		if not c._show_active and not c.is_drinking(): break
		c.step(1.0 / 60.0)
	for id in Ep2ArmoryState.IDS: c.armory.acquire(id)
	for id in Ep2ArmoryState.IDS + [Ep2ArmoryState.PICK]:
		c.select_weapon(id)
		for i in 60: c.step(1.0 / 60.0)
		var up: bool = c.armory.equipped == id and vm.rifle.is_visible_in_tree()
		var carried: Vector3 = vm.rifle.position
		var light: float = vm.key_energy()
		var dimmed: float = 0.0
		var drawn: int = 0
		var frames: int = 0
		c._drink_together()
		for i in 240:
			c.step(1.0 / 60.0)
			if c._fp_drink_t < 0.0:
				if frames > 0: break
				continue
			frames += 1
			dimmed = maxf(dimmed, absf(vm.key_energy() - light))
			if vm.rifle.is_visible_in_tree(): drawn += 1
		check("%s: it is not drawn behind his glass" % id, up and frames > 100 and drawn == 0, "%d of %d frames" % [drawn, frames])
		check("...and the light on his glove is unchanged", dimmed < 0.001, "%.3f off %.3f" % [dimmed, light])
		for i in 60: c.step(1.0 / 60.0)
		check("...and it is back in his hand after", vm.rifle.is_visible_in_tree() and vm.rifle.position.distance_to(carried) < 0.02, "%.3f m from its carry" % vm.rifle.position.distance_to(carried))
