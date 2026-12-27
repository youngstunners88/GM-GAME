extends Node3D
## Inferno's boots on the floor: the lowest drawn point of each boot (skinned vertices), standing, walking and running, and how far a
## planted boot slides while he travels. And his walk is still his own: standing on the floor must not turn it into a crouched shuffle.
const SINK_M := 0.02               # a boot may dip this far
const FLOAT_M := 0.03              # one boot is at least this close to the floor at every moment of the walk
const SLIDE_M := 0.03              # a flat, planted boot may drift this far over one step
const STRIDE_MIN := 0.85           # his stride, heel kick and height against the walk clip he was given
const KICK_MIN := 0.75
const CROUCH_M := 0.03
var b: Ep2Actor
var verts: Array = []              # [rest position, [[bind, weight]...], "Left"/"Right"]
var mi: MeshInstance3D
var _checks := 0
var _fails := 0


func check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok: _fails += 1
	print("[%s] %s" % ["PASS" if ok else "FAIL", label])


func gather() -> void:
	mi = null
	for m in b.model.find_children("Inferno", "MeshInstance3D", true, false): mi = m
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var per: int = a[Mesh.ARRAY_BONES].size() / at.size()
		for v in at.size():
			if at[v].y > 0.03: continue
			var w: Array = []
			var side := "Right"
			var most := 0.0
			for k in per:
				var weight: float = a[Mesh.ARRAY_WEIGHTS][v * per + k]
				if weight <= 0.0: continue
				w.append([a[Mesh.ARRAY_BONES][v * per + k], weight])
				if weight > most:
					most = weight
					side = "Left" if _bind_name(a[Mesh.ARRAY_BONES][v * per + k]).begins_with("Left") else "Right"
			verts.append([at[v], w, side])


func _bind_name(i: int) -> String:
	var n: String = str(mi.skin.get_bind_name(i))
	return n if n != "" else b.skeleton.get_bone_name(mi.skin.get_bind_bone(i))


## side -> {"low": world height of its lowest point, "flat": centre of the points within 1.5 cm of it}
func boots() -> Dictionary:
	b.skeleton.force_update_all_bone_transforms()
	var x: Array[Transform3D] = []
	for i in mi.skin.get_bind_count():
		x.append(b.skeleton.global_transform * b.skeleton.get_bone_global_pose(b.skeleton.find_bone(_bind_name(i))) * mi.skin.get_bind_pose(i))
	var at: Dictionary = {"Left": [], "Right": []}
	for v in verts:
		var p := Vector3.ZERO
		for k in v[1]: p += (x[k[0]] * (v[0] as Vector3)) * float(k[1])
		at[v[2]].append(p)
	var out: Dictionary = {}
	for side in at:
		var low := INF
		for p in at[side]: low = minf(low, p.y)
		out[side] = {"low": low, "all": at[side]}
	return out


func _travel(speed: float, label: String, float_max: float) -> void:
	b.position = Vector3.ZERO
	b.facing = 0.0
	b.rotation.y = 0.0
	b.walk_to(Vector3(0, 0, 60), speed)
	for i in 90: b.step(1.0 / 60.0)
	var deep := INF
	var high := -INF
	var slide := 0.0
	var held: Dictionary = {}
	for i in 80:
		b.step(1.0 / 60.0)
		var now: Dictionary = boots()
		deep = minf(deep, minf(now.Left.low, now.Right.low))
		high = maxf(high, minf(now.Left.low, now.Right.low))
		for side in now:
			# flat on the floor: every sole point is down; it must not travel with him
			var top := -INF
			var mid := Vector3.ZERO
			for p in now[side].all:
				top = maxf(top, p.y)
				mid += p
			mid /= now[side].all.size()
			if top < 0.05:
				if not held.has(side): held[side] = mid
				slide = maxf(slide, Vector2(mid.x - held[side].x, mid.z - held[side].z).length())
			else:
				held.erase(side)
	b.stop()
	check("%s: deepest boot %.1f cm under the floor (<= %.0f)" % [label, maxf(-deep, 0.0) * 100.0, SINK_M * 100.0], deep >= -SINK_M)
	check("%s: lowest boot never more than %.1f cm up (<= %.0f)" % [label, high * 100.0, float_max * 100.0], high <= float_max)
	if float_max <= FLOAT_M:
		check("%s: a planted boot drifts %.1f cm (<= %.0f)" % [label, slide * 100.0, SLIDE_M * 100.0], slide <= SLIDE_M)


## How a walk clip moves him: stride (one ankle, front to back), heel kick (how high an ankle comes over its lowest) and mean hip height, in metres.
func _gait(clip: Animation) -> Dictionary:
	var man: Dictionary = Ep2BullGait._measure(b)
	var hips := 0.0
	var span := {"Left": [], "Right": []}
	var high := {"Left": [], "Right": []}
	for i in 48:
		var t: float = clip.length * i / 48.0
		var rot: Dictionary = Ep2BullGait._pose_at(man.sk, clip, t)
		var hp: Vector3 = Ep2BullGait._hips_at(man.sk, clip, t)
		hips += hp.dot(man.up) * float(man.unit) / 48.0
		for side in span:
			var at: Vector3 = Ep2BullGait.SOLVE._global(man.sk, man.b[side + "Foot"], rot, hp, man.b.Hips).origin
			span[side].append(at.dot(man.fwd) * float(man.unit))
			high[side].append(at.dot(man.up) * float(man.unit))
	return {"hips": hips, "stride": (span.Left.max() - span.Left.min() + span.Right.max() - span.Right.min()) * 0.5,
		"kick": (high.Left.max() - high.Left.min() + high.Right.max() - high.Right.min()) * 0.5}


func _ready() -> void:
	b = Ep2Actor.new()
	add_child(b)
	b.setup(SmeltingFacilityChamber.BULL_RIG_MODEL, SmeltingFacilityChamber.BULL_RIG_H, SmeltingFacilityChamber.BULL_HEIGHT, {"walk": SmeltingFacilityChamber.BULL_WALK_CLIP, "run": SmeltingFacilityChamber.BULL_RUN_CLIP}, [SmeltingFacilityChamber.BULL_IDLE])
	var t0: int = Time.get_ticks_msec()
	var given: Dictionary = _gait(b.anim.get_animation("walk"))
	if not OS.get_cmdline_user_args().has("old"):
		Ep2BullGait.install(b)
	var now: Dictionary = _gait(b.anim.get_animation("walk"))
	check("his walk keeps its stride: %.2f m of the clip's %.2f" % [now.stride, given.stride], now.stride >= given.stride * STRIDE_MIN)
	check("his walk keeps its heel kick: %.2f m of the clip's %.2f" % [now.kick, given.kick], now.kick >= given.kick * KICK_MIN)
	check("he does not crouch: hips at %.2f m, the clip's %.2f" % [now.hips, given.hips], now.hips >= given.hips - CROUCH_M)
	print("gait built in %d ms" % (Time.get_ticks_msec() - t0))
	b.idle_clip = SmeltingFacilityChamber.BULL_IDLE
	b.play(SmeltingFacilityChamber.BULL_IDLE, 1.0, 0.0)
	b.step(0.1)
	gather()
	check("both soles are measured (%d points)" % verts.size(), verts.size() > 60)
	var still: Dictionary = boots()
	check("standing: soles at %.1f / %.1f cm" % [still.Left.low * 100.0, still.Right.low * 100.0], absf(still.Left.low) < SINK_M and absf(still.Right.low) < SINK_M)
	_travel(1.4, "slow walk 1.4 m/s", FLOAT_M)
	_travel(2.2, "walk 2.2 m/s", FLOAT_M)
	_travel(3.4, "fast walk 3.4 m/s", FLOAT_M)
	_travel(4.4, "run 4.4 m/s", 0.25)
	print("EP2_BULL_BOOTS: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails else 0)
