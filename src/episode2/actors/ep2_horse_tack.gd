class_name Ep2HorseTack
extends Node3D
## What a ridden horse wears: saddle and cinch on its back, bridle on its head, and a pair of leather reins from the bit rings to the
## fist that holds them, or over the horn when nobody does. It is a child of the horse, so it goes wherever the horse goes.
const BIT: Array = [Vector3(1.088, 1.428, -0.049), Vector3(1.066, 1.397, 0.102)]
const HORN := Vector3(0.10, 1.73, 0.05)
const STRAP := Vector2(0.0105, 0.0022)        # half width and half thickness of a rein
const PARTS := 14
const BRIDLE_SEEN := 70.0                     # metres
const SEEN := 45.0
## Where a rein lies against the side of the neck on its way: along x, height, and how far each side of the middle line.
const NECK := Vector3(0.66, 1.63, 0.155)
const NECK_MID := 0.045
const LOOP := 0.17                            # metres of spare rein hanging out of the fist

static var _leather: StandardMaterial3D = null

var frame: Ep2HorseFrame
## The fist holding the reins (the horse's own space), the way the leather runs through it, and how much of the reins is in it: 0 they
## lie over the horn, 1 they are held.
var fist := Vector3.ZERO
var through := Vector3.UP
var held: float = 0.0
## 0 the reins are still coiled on the horn, 1 they are run out to the bit.
var run_out: float = 1.0
## The ends of both reins as last worked out, [left, right] x [at the bit, at the hand or horn], horse space.
var ends: Array = [[Vector3.ZERO, Vector3.ZERO], [Vector3.ZERO, Vector3.ZERO]]
var _reins: ImmediateMesh
var _saddle: Node3D
var _cinch: Node3D


## The tack of `horse`, if it wears any. `horse` may be the model or an actor that carries it.
static func of(horse: Node3D) -> Ep2HorseTack:
	return horse.find_child("HorseTack", true, false) as Ep2HorseTack if horse != null else null


## Saddle and bridle `horse`; what it already wears stays. Null when the model or the kit is not in the build.
static func put_on(horse: Node3D) -> Ep2HorseTack:
	var have: Ep2HorseTack = of(horse)
	if have != null: return have
	if horse == null or not Ep2StableKit.ready(): return null
	var model: Node3D = model_of(horse)
	var f: Ep2HorseFrame = Ep2HorseFrame.of(model) if model != null else null
	if f == null: return null
	var t := Ep2HorseTack.new()
	t.name = "HorseTack"
	t.frame = f
	model.add_child(t)
	t._saddle = t._hang("SaddleLoose", "spine")
	t._cinch = t._hang("Cinch", "spine")
	bridle(horse)
	var mi := MeshInstance3D.new()
	mi.name = "Reins"
	mi.set_meta(Ep2HorseCoat.NOT_COAT, true)
	t._reins = ImmediateMesh.new()
	mi.mesh = t._reins
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1.5, -0.5, -2.5), Vector3(6.0, 3.5, 5.0))
	t.add_child(mi)
	f.skel.skeleton_updated.connect(t._moved)
	t.draw()
	return t


## Only the headstall: how a horse for sale stands in the yard.
static func bridle(horse: Node3D) -> void:
	if horse == null or not Ep2StableKit.ready() or horse.find_child("BridleHook", true, false) != null: return
	var model: Node3D = model_of(horse)
	var f: Ep2HorseFrame = Ep2HorseFrame.of(model) if model != null else null
	if f == null: return
	var mi: MeshInstance3D = Ep2StableKit.piece("Bridle")
	mi.set_meta(Ep2HorseCoat.NOT_COAT, true)
	mi.visibility_range_end = BRIDLE_SEEN
	f.wear(mi, "head")


## The rigged model in `horse`: the node whose own space has the nose at +x.
static func model_of(horse: Node3D) -> Node3D:
	for node in horse.find_children("*", "Skeleton3D", true, false):
		var n: Node = node
		while n != horse and n.get_parent() != horse and n.scene_file_path == "": n = n.get_parent()
		return n as Node3D
	return null


func _hang(piece: String, bone: String) -> Node3D:
	var mi: MeshInstance3D = Ep2StableKit.piece(piece)
	mi.set_meta(Ep2HorseCoat.NOT_COAT, true)
	frame.wear(mi, bone)
	return mi


## The cinch is drawn up round the barrel (or still hangs loose, out of sight under the blanket).
func cinched(on: bool) -> void:
	_cinch.visible = on


func is_cinched() -> bool:
	return _cinch.visible


## Nobody has hold of them: they lie over the horn.
func let_go() -> void:
	held = 0.0


## `at` and `along` in the space the horse stands in.
func hold(at: Vector3, along: Vector3, share: float) -> void:
	var into: Transform3D = frame.horse.transform.affine_inverse()
	fist = into * at
	through = (into.basis * along).normalized()
	held = share


## The horse's body has just moved (and a neck bent to the water with it): the reins follow in the same frame.
func _moved() -> void:
	if not is_visible_in_tree(): return
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye != null and eye.global_position.distance_squared_to(global_position) > SEEN * SEEN: return
	draw()


## Lay the reins for the pose the horse is in now.
func draw() -> void:
	var head: Transform3D = frame.inside("head")
	var on: Transform3D = frame.inside("spine")
	var horn: Vector3 = on * HORN
	var grip: Vector3 = horn.lerp(fist, held)
	var show: bool = DisplayServer.get_name() != "headless"
	if show:
		_reins.clear_surfaces()
		_reins.surface_begin(Mesh.PRIMITIVE_TRIANGLES, leather())
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var bit: Vector3 = horn.lerp(head * (BIT[i] as Vector3), run_out)
		var end: Vector3 = grip + Vector3(0.0, 0.0, side * lerpf(0.035, 0.008, held))
		ends[i] = [bit, end]
		if not show: continue
		# over the neck it lies on the side it came from; held beside him on the ground there is no neck between
		var beside: float = held * smoothstep(0.55, 1.0, (on.affine_inverse() * fist).distance_to(Vector3(0.45, 1.75, 0.0)))
		var line: float = bit.distance_to(end)
		var hang: Vector3 = bit.lerp(end, 0.5) - Vector3.UP * clampf(0.36 - 0.12 * line, 0.05, 0.3)
		var neck: Vector3 = (on * Vector3(NECK.x, NECK.y, NECK_MID + side * NECK.z)).lerp(head * Vector3(NECK.x, NECK.y, NECK_MID + side * NECK.z), 0.35)
		strap(_reins, [bit, bit.lerp(neck, 0.5).lerp(hang, beside) - Vector3.UP * 0.03, neck.lerp(hang, beside), end], Vector3(0.0, 0.0, side))
	if show:
		# what is left over hangs out of the fist, or down the near side from the horn
		var out: Vector3 = (Vector3.DOWN * 0.8 + Vector3(-0.25, 0.0, -0.5)) * LOOP
		strap(_reins, [grip, grip + through * 0.05 * held + Vector3(0.0, 0.0, -0.05), grip + out + Vector3(0.05, 0.0, 0.0), grip + out * 1.25], Vector3(0.0, 0.0, -1.0))
		_reins.surface_end()


## One strap in the open surface of `into`, along a cubic through four control points, its flat face toward `face`.
static func strap(into: ImmediateMesh, c: Array, face: Vector3) -> void:
	var last: Array = []
	for k in PARTS + 1:
		var u: float = float(k) / PARTS
		var p: Vector3 = (c[0] as Vector3).bezier_interpolate(c[1], c[2], c[3], u)
		var t: Vector3 = (c[0] as Vector3).bezier_derivative(c[1], c[2], c[3], minf(u + 0.001, 1.0)).normalized()
		var n: Vector3 = (face - t * face.dot(t)).normalized()
		var w: Vector3 = t.cross(n)
		var ring: Array = [p + w * STRAP.x + n * STRAP.y, p - w * STRAP.x + n * STRAP.y, p - w * STRAP.x - n * STRAP.y, p + w * STRAP.x - n * STRAP.y]
		var out: Array = [n, -w, -n, w]
		if not last.is_empty():
			for s in 4:
				var e: int = (s + 1) % 4
				for v in [last[s], ring[e], ring[s], last[s], last[e], ring[e]]:
					into.surface_set_normal(out[s])
					into.surface_add_vertex(v)
		last = ring


static func leather() -> StandardMaterial3D:
	if _leather == null:
		_leather = StandardMaterial3D.new()
		_leather.albedo_color = Color(0.20, 0.10, 0.045)
		_leather.roughness = 0.62
		_leather.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _leather
