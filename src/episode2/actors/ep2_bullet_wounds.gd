class_name Ep2BulletWounds
extends RefCounted
## Bullet holes in a person's clothes: a torn, blood-dark hole with frayed fabric round it, fixed to the nearest bone so it moves with
## the body. Spots are in the person's own frame (x to their LEFT, y up, facing +z), in metres for a 1.82 m man.

## Renegade as the heist film leaves him: right shoulder, left shoulder, left chest under the lapel, right lower chest, left belly.
const RENEGADE := [
	[Vector2(-0.19, 1.44), 0.06],
	[Vector2(0.22, 1.47), 0.055],
	[Vector2(0.12, 1.27), 0.065],
	[Vector2(-0.12, 1.16), 0.06],
	[Vector2(0.09, 1.02), 0.065],
]
const REF_HEIGHT := 1.82
const WINDOW := 0.045                               # half-size of the search window for the cloth's surface (metres)
const LIFT := 0.006                                 # off the surface, so the hole never sinks into the cloth
const BLOOD := Color(0.24, 0.015, 0.02)
const HOLE := Color(0.05, 0.01, 0.01)
const FRAY := Color(0.3, 0.13, 0.05)                 # torn cloth, scorched and soaked at the edge

static var _stain: Texture2D


## Put the holes on `f`. Returns the nodes made (each a BoneAttachment3D under the skeleton), [] if the body cannot be read.
static func apply(f: Ep2TownFolk, spots: Array = RENEGADE, rng_seed: int = 88) -> Array:
	clear(f)
	if f == null or f.model == null:
		return []
	var sks: Array = f.model.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return []
	var sk: Skeleton3D = sks[0]
	var meshes: Array = f.model.find_children("*", "MeshInstance3D", true, false).filter(
		func(m: MeshInstance3D) -> bool: return m.mesh != null and m.skin != null)
	if meshes.is_empty():
		return []
	var k: float = f.height_m / REF_HEIGHT
	var to_folk: Transform3D = f.global_transform.affine_inverse()
	var to_skel: Transform3D = sk.global_transform.affine_inverse()
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var made: Array = []
	for s in spots:
		var want: Vector2 = (s[0] as Vector2) * k
		var hit: Array = _front_point(meshes, to_folk, want, WINDOW * k)
		if hit.is_empty():
			continue
		var folk_p: Vector3 = hit[0]
		var folk_n: Vector3 = hit[1]
		var world_p: Vector3 = f.global_transform * folk_p
		var world_n: Vector3 = (f.global_transform.basis * folk_n).normalized()
		var skel_p: Vector3 = to_skel * world_p
		var skel_n: Vector3 = (to_skel.basis * world_n).normalized()
		var bone: int = _nearest_bone(sk, skel_p)
		if bone < 0:
			continue
		var att := BoneAttachment3D.new()
		att.name = "BulletWound%d" % made.size()
		att.bone_name = sk.get_bone_name(bone)
		sk.add_child(att)
		var rest: Transform3D = sk.get_bone_global_rest(bone)
		var local_p: Vector3 = rest.affine_inverse() * (skel_p + skel_n * (LIFT / maxf(sk.global_transform.basis.get_scale().y, 0.0001)))
		var local_n: Vector3 = (rest.basis.inverse() * skel_n).normalized()
		var holder := Node3D.new()
		holder.name = "Hole"
		att.add_child(holder)
		holder.transform = Transform3D(_facing(local_n), local_p)
		var world_scale: float = holder.global_transform.basis.get_scale().x
		holder.scale = Vector3.ONE / maxf(world_scale, 0.0001)
		_build(holder, float(s[1]) * k, rng)
		made.append(att)
	f.set_meta("bullet_wounds", made.size())
	return made


static func clear(f: Ep2TownFolk) -> void:
	if f == null or f.model == null:
		return
	for n in f.model.find_children("BulletWound*", "BoneAttachment3D", true, false):
		(n as Node).get_parent().remove_child(n)
		(n as Node).queue_free()
	if f.has_meta("bullet_wounds"):
		f.remove_meta("bullet_wounds")


## How many holes `f` carries (a gate reads it).
static func count(f: Ep2TownFolk) -> int:
	if f == null or f.model == null:
		return 0
	return f.model.find_children("BulletWound*", "BoneAttachment3D", true, false).size()


## The front-most point of the body's skin inside a small window round (x, y) in the person's own frame, and its normal.
static func _front_point(meshes: Array, to_folk: Transform3D, want: Vector2, window: float) -> Array:
	var best_z: float = -INF
	var best: Array = []
	for m in meshes:
		var mi: MeshInstance3D = m
		var xf: Transform3D = to_folk * mi.global_transform
		for si in mi.mesh.get_surface_count():
			var arrays: Array = mi.mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			for i in verts.size():
				var p: Vector3 = xf * verts[i]
				if absf(p.x - want.x) > window or absf(p.y - want.y) > window or p.z <= best_z:
					continue
				best_z = p.z
				var n: Vector3 = (xf.basis * norms[i]).normalized() if i < norms.size() else Vector3.BACK
				if n.z < 0.2:
					n = Vector3.BACK
				best = [p, n]
	return best


static func _nearest_bone(sk: Skeleton3D, p: Vector3) -> int:
	var best: int = -1
	var best_d: float = INF
	for i in sk.get_bone_count():
		var n: String = sk.get_bone_name(i).to_lower()
		if "hand" in n or "head" in n or "neck" in n or "leg" in n or "foot" in n or "toe" in n or "finger" in n or "forearm" in n:
			continue
		var d: float = sk.get_bone_global_rest(i).origin.distance_to(p)
		if d < best_d:
			best_d = d
			best = i
	return best


## A basis whose +z is `n` (the hole faces out of the cloth).
static func _facing(n: Vector3) -> Basis:
	var z: Vector3 = n.normalized()
	var x: Vector3 = Vector3.UP.cross(z)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, z.cross(x).normalized(), z)


static func _build(holder: Node3D, r: float, rng: RandomNumberGenerator) -> void:
	var stain := MeshInstance3D.new()
	stain.name = "Blood"
	var q := QuadMesh.new()
	q.size = Vector2(r * 2.0, r * 3.1)
	stain.mesh = q
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = _stain_texture()
	sm.albedo_color = BLOOD
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.roughness = 0.35
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	stain.material_override = sm
	stain.position = Vector3(0, -r * 0.55, 0.0)                        # soaked down from the hole
	stain.rotation.z = rng.randf_range(-0.2, 0.2)
	holder.add_child(stain)
	var hole := MeshInstance3D.new()
	hole.name = "Hole"
	var c := CylinderMesh.new()
	c.top_radius = r * 0.42
	c.bottom_radius = r * 0.36
	c.height = 0.01
	c.radial_segments = 9
	c.rings = 1
	hole.mesh = c
	var hm := StandardMaterial3D.new()
	hm.albedo_color = HOLE
	hm.roughness = 0.9
	hole.material_override = hm
	hole.rotation.x = PI * 0.5
	hole.position = Vector3(0, 0, 0.002)
	holder.add_child(hole)
	var fray := StandardMaterial3D.new()
	fray.albedo_color = FRAY
	fray.roughness = 0.8
	fray.cull_mode = BaseMaterial3D.CULL_DISABLED
	var n: int = 6
	for i in n:
		var t := MeshInstance3D.new()
		t.name = "Fray%d" % i
		var pm := PrismMesh.new()
		var tuft: float = r * rng.randf_range(0.22, 0.42)
		pm.size = Vector3(r * rng.randf_range(0.3, 0.5), tuft, 0.004)
		t.mesh = pm
		t.material_override = fray
		var a: float = TAU * float(i) / float(n) + rng.randf_range(-0.45, 0.45)
		t.rotation.z = a - PI * 0.5
		t.rotation.x = rng.randf_range(0.08, 0.25)
		t.position = Vector3(cos(a), sin(a), 0) * (r * 0.38 + tuft * 0.4) + Vector3(0, 0, 0.003)
		holder.add_child(t)


## A soft, ragged-edged round stain (white: the material tints it).
static func _stain_texture() -> Texture2D:
	if _stain != null:
		return _stain
	var size: int = 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.09
	for y in size:
		for x in size:
			var p := Vector2(x - size * 0.5, y - size * 0.42) / (size * 0.5)
			var d: float = p.length() + 0.28 * noise.get_noise_2d(x, y)
			var a: float = clampf((0.95 - d) * 4.0, 0.0, 1.0)
			var shade: float = lerpf(0.55, 1.0, clampf(d, 0.0, 1.0))
			img.set_pixel(x, y, Color(shade, shade, shade, a * 0.92))
	_stain = ImageTexture.create_from_image(img)
	return _stain
