extends RefCounted
## A man shot off a moving horse or wagon: he keeps its speed, goes over to the side, strikes the ground, rolls and lies there.
## `begin` takes him out of the saddle, `step` carries him to the ground. Preloaded by its users (no class_name).


## `folk` sits in `mount`; he lands beside `mount` under the same `ground` node. `hips`: his hips in his own frame. `side`: +1 falls to
## the mount's left. `thrown`: the horse went down under him. `aside`: m/s he leaves the saddle sideways.
static func begin(folk: Ep2TownFolk, mount: Node3D, ground: Node3D, hips: Vector3, pace: float, side: float, thrown: bool = false,
		aside: float = 2.3) -> Dictionary:
	var ahead: Vector3 = mount.basis.z.normalized()
	var out: Vector3 = mount.basis.x.normalized() * side
	var at: Vector3 = mount.transform * (folk.transform * hips)
	folk.get_parent().remove_child(folk)
	ground.add_child(folk)
	folk.rotation = Vector3(0.0, mount.rotation.y, 0.0)
	folk.facing = mount.rotation.y
	folk.clip_blend = 0.32
	folk.play_clip("Idle")
	folk._lay_out()
	folk.facing = mount.rotation.y
	return {"hips": at, "v": ahead * pace * (0.95 if thrown else 0.62) + out * aside + Vector3.UP * (2.2 if thrown else 1.5),
		"tip": 0.0, "roll": 0.0, "spin": 0.0, "turn": signf(out.dot(mount.basis.x)), "down": false, "done": false,
		"low": folk._lie_lift, "hip_h": hips.y}


## One frame of the fall `f`. `struck` is called with the place he first hits the ground. True once he lies still.
static func step(folk: Ep2TownFolk, f: Dictionary, delta: float, struck: Callable = Callable()) -> bool:
	if bool(f["done"]):
		folk.step(delta)
		return true
	var v: Vector3 = f["v"]
	var hips: Vector3 = f["hips"]
	v.y -= 9.8 * delta
	hips += v * delta
	f["tip"] = minf(1.0, float(f["tip"]) + delta * 1.9)
	if hips.y <= float(f["low"]) + 0.02 and v.y < 0.0:
		if not bool(f["down"]):
			f["down"] = true
			f["spin"] = clampf(Vector2(v.x, v.z).length() * 1.5, 2.0, 9.0)
			if struck.is_valid():
				struck.call(hips)
			v.y = -v.y * 0.22
		else:
			v.y = 0.0
		hips.y = float(f["low"]) + 0.02
	if bool(f["down"]):
		var slide: float = maxf(0.0, 1.0 - 3.4 * delta)
		v.x *= slide
		v.z *= slide
		f["spin"] = float(f["spin"]) * slide
		f["roll"] = float(f["roll"]) + float(f["spin"]) * delta
		if float(f["spin"]) < 1.2:
			# the last of the roll puts him flat on his back
			var rest: float = roundf(float(f["roll"]) / TAU) * TAU
			f["roll"] = move_toward(float(f["roll"]), rest, 3.6 * delta)
			f["done"] = is_equal_approx(float(f["roll"]), rest) and float(f["tip"]) >= 1.0 and hips.y <= float(f["low"]) + 0.03
	f["v"] = v
	f["hips"] = hips
	var tip: float = float(f["tip"])
	var k: float = tip * tip * (3.0 - 2.0 * tip)
	var lay := Basis(Vector3.RIGHT, -PI * 0.5 * k)
	var roll := Basis((lay * Vector3.UP).normalized(), float(f["roll"]) * float(f["turn"]))
	var turned: Basis = roll * lay
	folk.model.quaternion = turned.get_rotation_quaternion()
	folk.model.position.y = 0.0
	folk.position = hips - folk.basis * (turned * Vector3(0.0, float(f["hip_h"]), 0.0))
	if bool(f["done"]):
		folk.place(Vector3(folk.position.x, 0.0, folk.position.z))
		folk._fall = 1.0
		folk.fall_dead()
		folk.step(0.0)
	return bool(f["done"])


## Metres along the ray to the nearest point of a body between `a` and `b`, INF when it passes wider than `reach`.
static func ray_hit(eye: Vector3, dir: Vector3, a: Vector3, b: Vector3, reach: float) -> float:
	var far: Vector3 = eye + dir.normalized() * 400.0
	var near: PackedVector3Array = Geometry3D.get_closest_points_between_segments(eye, far, a, b)
	return near[0].distance_to(eye) if near[0].distance_to(near[1]) <= reach else INF
