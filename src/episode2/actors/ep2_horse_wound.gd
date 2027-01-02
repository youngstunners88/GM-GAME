class_name Ep2HorseWound
extends Node3D
## The blood of a shot horse and the linen that dresses it: a pad on each hole, a bandage round the neck and one round the barrel. Each piece is a copy of the horse's own skin there, so it lies on the coat and
## moves with it in every gait. Each wound is where it was struck (`spots`); a horse whose wounds nobody saw bleeds at the flanks and neck.
const BLOOD := "res://src/episode2/extras/horse/horse_blood.png"
const BANDAGE := "res://src/episode2/extras/horse/horse_bandage.png"
const PROUD := 0.007                        # metres off the hair
## Boxes on the resting horse (nose +x, y up), the side, and the smallest height where the blood may lie.
const FLANK := Rect2(-0.44, 0.84, 0.52, 0.565)
const NECK := Rect2(0.26, 1.30, 0.44, 0.56)
const BAND_X := Vector2(-0.29, -0.07)
## The holes on the resting horse, and the half-size of the linen pad on each.
const HOLE := {"neck": Vector2(0.48, 1.65), "flank": Vector2(-0.18, 1.18)}
const PAD := {"neck": Vector2(0.115, 0.105), "flank": Vector2(0.15, 0.12)}
## The bandage round the neck: a point on the neck's middle line, which way the neck runs, and half its width.
const NECK_MID := Vector3(0.52, 1.61, 0.055)
const NECK_RUN := Vector2(0.7071, 0.7071)
const NECK_BAND := 0.085
const PIECES := ["flank_l", "flank_r", "neck_l", "neck_r", "band", "ring"]
const DRIP_STEP := 0.7                      # metres the horse walks between two drops on the ground
const DRIPS_MAX := 22

static var _skins: Dictionary = {}           # piece name -> its ArrayMesh, shared by every horse
static var _linen: StandardMaterial3D = null

## Where a spot can be worked on: along, height.
const SPOT_X := Vector2(-0.95, 0.95)
const SPOT_Y := Vector2(0.45, 1.74)
const BANDABLE := Vector2(-0.46, 0.14)       # along the barrel where a bandage goes round it

var spots: Array = []                       # [along, height, side] of each wound, or empty: the flanks and neck above
var wounds: int = -1                        # -1: not told yet, its pieces are drawn clear so the prebuilt room compiles their look
var _skin: MeshInstance3D
var _pieces: Dictionary = {}
var dressed: int = 0                        # how many wounds the linen on it was put over
var _bands: Dictionary = {}                 # "flank" and "neck" -> the bandage round it
var _pads: Dictionary = {}                  # "flank_l" ... "neck_r" -> the linen pad on that hole
var _spots: Dictionary = {}
var _drops: CPUParticles3D
var _marks: Array[Node3D] = []
var _last_drip := Vector3.INF
var _stood: float = 0.0
var _pooled: bool = false


## The pieces cut from the horse's coat, one a slice, so that `of` only hangs them.
static func cut_ahead(horse: Node3D) -> void:
	for node in horse.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.skin == null or mi.mesh == null: continue
		var w := Ep2HorseWound.new()
		w._skin = mi
		horse.add_child(w)                          # freed with the horse if the room goes half-way
		for key in PIECES:
			if Ep2Slice.due(): await Ep2Slice.next()
			if not _skins.has(key): _skins[key] = w._cut(key)
		horse.remove_child(w)
		w.free()
		return


## The wound of `horse` (made on the first call), or null when it has no skinned model.
static func of(horse: Node3D) -> Ep2HorseWound:
	var have: Node = horse.get_node_or_null("HorseWound")
	if have != null: return have
	for node in horse.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.skin == null or mi.mesh == null: continue
		var w := Ep2HorseWound.new()
		w.name = "HorseWound"
		w._skin = mi
		horse.add_child(w)
		w._build(horse)
		return w
	return null


static func key_of(site: String, side: float) -> String:
	return site + ("_l" if side < 0.0 else "_r")


## Where a blow landed, from Ep2BloodFx.wound's answer on a horse; [] when it found no horse.
static func spot_of(hit: Dictionary) -> Array:
	if not hit.has("rest") or (hit["skel"] as Skeleton3D).find_bone("HL_ho") < 0:
		return []
	var p: Vector3 = hit["rest"]
	return [snappedf(clampf(p.x, SPOT_X.x, SPOT_X.y), 0.01), snappedf(clampf(p.y, SPOT_Y.x, SPOT_Y.y), 0.01), -1.0 if p.z < 0.05 else 1.0]


## Spots out of a saved game: `count` good ones, or none.
static func read_spots(data: Variant, count: int) -> Array:
	var out: Array = []
	if not data is Array or (data as Array).size() != count:
		return out
	for row in data:
		if not row is Array or (row as Array).size() != 3 or not (row as Array).all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(float(v))):
			return []
		out.append([clampf(float(row[0]), SPOT_X.x, SPOT_X.y), clampf(float(row[1]), SPOT_Y.x, SPOT_Y.y), -1.0 if float(row[2]) < 0.0 else 1.0])
	return out


## The places to tend, by name: "w0", "w1" ... for wounds that were seen, else the neck and the flank.
func sites() -> Array:
	return ["neck", "flank"] if spots.is_empty() else range(spots.size()).map(func(i: int) -> String: return "w%d" % i)


func hole_of(site: String) -> Vector2:
	if HOLE.has(site):
		return HOLE[site]
	var spot: Array = spots[int(site.trim_prefix("w"))]
	return Vector2(spot[0], spot[1])


func on_neck(site: String) -> bool:
	return site == "neck" or (not HOLE.has(site) and hole_of(site).x > 0.24 and hole_of(site).y > 1.30)


## The side that place is on: -1 left, +1 right, 0 both.
func side_of(site: String) -> float:
	return 0.0 if HOLE.has(site) else float(spots[int(site.trim_prefix("w"))][2])


func open_at(site: String, side: float) -> bool:
	return bleeds(site, side, wounds) if HOLE.has(site) else side == side_of(site)


## Whether the hole of `site` on that side (-1 left, +1 right) is open when the horse has `count` wounds.
static func bleeds(site: String, side: float, count: int) -> bool:
	return count > (1 if key_of(site, side) == "neck_r" else 0)


## The horse as the run knows it: its open wounds, or the linen over the ones that were mended.
func wear(count: int, linen: int, where: Array = []) -> void:
	var seen: Array = where if where.size() == maxi(count, linen) else []
	if count == wounds and linen == dressed and seen == spots: return
	if seen != spots: _move_to(seen)
	show_wounds(count)
	if count > 0 or linen == dressed: return
	_take_off()
	if linen <= 0: return
	dressed = linen
	if not spots.is_empty():
		for site in sites():
			pad(key_of(site, side_of(site)))
			bandage(1.0, site)
		return
	for key in ["flank_l", "flank_r", "neck_l", "neck_r"]:
		if key != "neck_r" or linen > 1: pad(key)
	for site in ["flank", "neck"]: bandage(1.0, site)


## Its wounds are somewhere else now: the old blood and linen go, and the new places are cut from the coat there.
func _move_to(where: Array) -> void:
	_take_off()
	for key in _pieces: _pieces[key].hide()
	for held in [_pieces, _pads, _bands]:
		for key: String in held.keys():
			if key.begins_with("w"):
				held[key].queue_free()
				held.erase(key)
	wounds = -1
	spots = where.duplicate(true)
	if spots.is_empty() or not ResourceLoader.exists(BLOOD): return
	for site in sites():
		var key: String = key_of(site, side_of(site))
		_pieces[key] = _wear(key, load(BLOOD), false)
		_pieces[key].hide()
		var hole: Vector2 = hole_of(site)
		if ResourceLoader.exists(BANDAGE) and (on_neck(site) or hole.x > BANDABLE.x and hole.x < BANDABLE.y and hole.y > 0.85):
			_bands[site] = _wear("ring_" + site if on_neck(site) else "band_" + site, load(BANDAGE), true)
			_bands[site].material_override.uv1_offset.y = 0.5
			_bands[site].hide()
	_drops.position = Vector3(hole_of("w0").x, 0.87 if hole_of("w0").y > 0.9 else 0.4, 0.05 + 0.2 * side_of("w0"))


## The same wounds again, open and undressed: the work on them was broken off.
func reopen() -> void:
	var count: int = wounds
	wounds = -1
	show_wounds(count)


## Every hole is closed: no more blood, and the linen stays on.
func heal() -> void:
	dressed = wounds
	wounds = 0
	for key in _pieces: _pieces[key].visible = false
	if _drops != null:
		_drops.emitting = false
		_drops.hide()


## Shows `count` wounds: the first bleeds from both flanks and the near side of the neck, the second from the other side too.
func show_wounds(count: int) -> void:
	if count == wounds: return
	if count == 0 and dressed > 0:
		wounds = 0
		return
	wounds = count
	_stood = 0.0
	_pooled = false
	for key in _pieces:
		_pieces[key].visible = count > 0 if key.begins_with("w") else spots.is_empty() and bleeds(key.get_slice("_", 0), -1.0 if key.ends_with("_l") else 1.0, count)
	fade(1.0, "")
	if _drops != null:
		_drops.visible = count > 0
		_drops.emitting = count > 0
	_take_off()


func _take_off() -> void:
	dressed = 0
	for key in _pads: _pads[key].hide()
	for site in _bands: bandage(0.0, site)


## How much blood is left on the pieces whose name holds `part` ("" for all), 0..1.
func fade(left: float, part: String) -> void:
	for key: String in _pieces:
		if part == "" or part in key:
			_pieces[key].material_override.albedo_color.a = left


func blood_left(part: String) -> float:
	return _pieces[part].material_override.albedo_color.a if _pieces.has(part) and _pieces[part].visible else 0.0


## The linen pad goes on that hole ("flank_l", "neck_r" ...).
func pad(key: String) -> void:
	if not _pads.has(key) and _pieces.has(key):
		_pads[key] = _dress("pad_" + key, _linen_look())
	if _pads.has(key): _pads[key].show()


func has_pad(key: String) -> bool: return _pads.has(key) and _pads[key].visible


## The bandage round the barrel ("flank") or the neck, 0 (none) to 1 (all the way round).
func bandage(done: float, site: String = "flank") -> void:
	if not _bands.has(site): return
	var band: MeshInstance3D = _bands[site]
	band.visible = done > 0.0
	band.material_override.uv1_offset.y = 0.5 * (1.0 - clampf(done, 0.0, 1.0))
	band.set_meta("done", done)


func bandaged(site: String = "flank") -> float:
	return float(_bands[site].get_meta("done", 0.0)) if _bands.has(site) and _bands[site].visible else 0.0


## A point of the coat (rest `x`, `y`, side -1 left or +1 right) where the skin is now, in the space the horse stands in: x along the
## coat toward the nose, y up it, z out of it.
func skin_at(x: float, y: float, side: float) -> Transform3D:
	var key := Vector3(x, y, side)
	var found: Variant = [key, spots.is_empty()]
	if not _spots.has(found): _spots[found] = _find_spot(key)
	var spot: Dictionary = _spots[found]
	var sk: Skeleton3D = _skin.get_node(_skin.skeleton)
	var at := Vector3.ZERO
	var out := Vector3.ZERO
	var nose := Vector3.ZERO
	for i in spot["bones"].size():
		var bind: int = spot["bones"][i]
		var named: String = _skin.skin.get_bind_name(bind)
		var bone: int = sk.find_bone(named) if named != "" else _skin.skin.get_bind_bone(bind)
		var moved: Transform3D = sk.get_bone_global_pose(bone) * _skin.skin.get_bind_pose(bind)
		var w: float = spot["weights"][i]
		at += moved * (spot["at"] as Vector3) * w
		out += moved.basis * (spot["out"] as Vector3) * w
		nose += moved.basis.x * w
	var to := Transform3D.IDENTITY
	var n: Node = sk
	while n != get_parent().get_parent() and n is Node3D:
		to = (n as Node3D).transform * to
		n = n.get_parent()
	out = (to.basis * out).normalized()
	nose = to.basis * nose
	nose = (nose - out * nose.dot(out)).normalized()
	var up: Vector3 = out.cross(nose) * -side
	return Transform3D(Basis(nose, up if up.y > 0.0 else -up, out), to * at)


## The point of the coat nearest to there, looking at the horse from that side.
func _find_on_coat(key: Vector3) -> Dictionary:
	if _coat.is_empty(): _coat = _skin.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = _coat[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = _coat[Mesh.ARRAY_NORMAL]
	var best := 0
	var near := INF
	for i in pos.size():
		if nrm[i].z * key.z < 0.05: continue
		var score: float = Vector2(pos[i].x - key.x, pos[i].y - key.y).length() - pos[i].z * key.z * 0.12      # of two skins there, the outer
		if score < near:
			near = score
			best = i
	var per: int = _coat[Mesh.ARRAY_BONES].size() / pos.size()
	return {"at": Vector3(key.x, key.y, pos[best].z), "out": nrm[best],
		"bones": _coat[Mesh.ARRAY_BONES].slice(best * per, best * per + per), "weights": _coat[Mesh.ARRAY_WEIGHTS].slice(best * per, best * per + per)}


static var _coat: Array = []

func _find_spot(key: Vector3) -> Dictionary:
	if not spots.is_empty(): return _find_on_coat(key)
	var a: Array = _cut_piece(key_of("neck" if key.x > 0.2 else "flank", key.z)).surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var best := 0
	var near := INF
	for i in pos.size():
		var d: float = Vector2(pos[i].x - key.x, pos[i].y - key.y).length_squared()
		if d < near:
			near = d
			best = i
	var per: int = a[Mesh.ARRAY_BONES].size() / pos.size()
	return {"at": Vector3(key.x, key.y, pos[best].z), "out": a[Mesh.ARRAY_NORMAL][best],
		"bones": a[Mesh.ARRAY_BONES].slice(best * per, best * per + per), "weights": a[Mesh.ARRAY_WEIGHTS].slice(best * per, best * per + per)}


## Blood falls where the horse walks and gathers under it where it stands. `ground` gives the height under a point.
func bleed(delta: float, ground: Callable) -> void:
	if wounds <= 0 or not is_inside_tree(): return
	var horse: Node3D = get_parent()
	var under: Vector3 = horse.position + horse.basis * Vector3(0.12, 0, -0.18)
	if not spots.is_empty(): under = horse.position + horse.basis * Vector3(-0.2 * side_of("w0"), 0, hole_of("w0").x)
	var moved: float = under.distance_to(_last_drip) if _last_drip != Vector3.INF else INF
	if moved > DRIP_STEP:
		_drip(under, 0.05 + 0.05 * absf(sin(under.x * 7.0 + under.z * 5.0)), 0.3, ground)
		_last_drip = under
		_stood = 0.0
		_pooled = false
	else:
		_stood += delta
		if _stood > 2.0 and not _pooled:
			_pooled = true
			_drip(under, 0.24, 12.0, ground)


func _drip(at: Vector3, radius: float, grow: float, ground: Callable) -> void:
	var yard: Node3D = get_parent().get_parent()
	var spot := Vector3(at.x, float(ground.call(at)), at.z)
	_marks.append(Ep2BloodFx.pool(yard, yard.to_global(spot), radius, grow))
	if _marks.size() > DRIPS_MAX:
		var old: Node3D = _marks.pop_front()
		if is_instance_valid(old): old.queue_free()


func clear_ground() -> void:
	for m in _marks:
		if is_instance_valid(m): m.queue_free()
	_marks.clear()
	_last_drip = Vector3.INF


func _build(horse: Node3D) -> void:
	if ResourceLoader.exists(BLOOD):
		for key in ["flank_l", "flank_r", "neck_l", "neck_r"]:
			_pieces[key] = _wear(key, load(BLOOD), false)
	if ResourceLoader.exists(BANDAGE):
		_bands = {"flank": _wear("band", load(BANDAGE), true), "neck": _wear("ring", load(BANDAGE), true)}
		for site in _bands: _bands[site].material_override.uv1_offset.y = 0.5
	fade(0.0, "")
	var mesh := SphereMesh.new()
	mesh.radius = 0.011
	mesh.height = 0.034
	mesh.radial_segments = 6
	mesh.rings = 3
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.42, 0.01, 0.014)
	red.roughness = 0.2
	_drops = CPUParticles3D.new()
	_drops.name = "Drips"
	_drops.amount = 5
	_drops.lifetime = 0.42
	_drops.local_coords = false
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drops.emission_box_extents = Vector3(0.10, 0.0, 0.05)
	_drops.direction = Vector3.DOWN
	_drops.spread = 2.0
	_drops.gravity = Vector3(0, -9.8, 0)
	_drops.initial_velocity_min = 0.0
	_drops.initial_velocity_max = 0.1
	_drops.mesh = mesh
	_drops.material_override = red
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.position = Vector3(0.05, 0.87, -0.18)
	_drops.emitting = false
	_drops.hide()
	add_child(_drops)


func _wear(key: String, picture: Texture2D, linen: bool) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = picture
	m.texture_repeat = false
	m.roughness = 0.95 if linen else 0.42
	m.metallic_specular = 0.2 if linen else 0.25
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if linen else BaseMaterial3D.TRANSPARENCY_ALPHA
	return _dress(key, m)


func _dress(key: String, look: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Wound_" + key
	mi.mesh = _cut_piece(key)
	mi.skin = _skin.skin
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = look
	_skin.get_parent().add_child(mi)
	mi.transform = _skin.transform
	mi.skeleton = mi.get_path_to(_skin.get_node(_skin.skeleton))
	return mi


func _cut_piece(key: String) -> ArrayMesh:
	var named: String = key if spots.is_empty() or not "w" in key else "%s %s" % [key, str(hole_of(_site_in(key)))]
	if not _skins.has(named): _skins[named] = _cut_pad(key.trim_prefix("pad_")) if key.begins_with("pad_") else _cut(key)
	return _skins[named]


## "w1" in "pad_w1_l", "band_w1".
static func _site_in(key: String) -> String:
	for part in key.split("_"):
		if part.begins_with("w"): return part
	return key.get_slice("_", 0)


## The part of a blood piece round its hole, a little higher off the coat than the bandages.
func _cut_pad(of_piece: String) -> ArrayMesh:
	var a: Array = _cut_piece(of_piece).surface_get_arrays(0)
	var site: String = of_piece.get_slice("_", 0)
	var hole: Vector2 = hole_of(site)
	var half: Vector2 = PAD["neck" if on_neck(site) else "flank"]
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv := PackedVector2Array()
	var kept := PackedInt32Array()
	for i in pos.size():
		uv.append(Vector2((pos[i].x - hole.x) / half.x, (hole.y - pos[i].y) / half.y) * 0.5 + Vector2(0.5, 0.5))
		pos[i] += nrm[i] * PROUD * 1.8
	var box := Rect2(-0.4, -0.4, 1.8, 1.8)
	for t in range(0, pos.size(), 3):
		if box.has_point(uv[t]) or box.has_point(uv[t + 1]) or box.has_point(uv[t + 2]): kept.append_array([t, t + 1, t + 2])
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	if not kept.is_empty(): mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


## Folded linen with a little blood come through it.
static func _linen_look() -> StandardMaterial3D:
	if _linen != null: return _linen
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 1.2
	var size := 56
	var img := Image.create(size, size, true, Image.FORMAT_RGBA8)
	for j in size:
		for i in size:
			var x: float = float(i) / size * 2.0 - 1.0
			var y: float = float(j) / size * 2.0 - 1.0
			var weave: float = .95 + .05 * sin(x * 75.0) * sin(y * 75.0)
			var fold: float = 1.0 - .20 * maxf(0.0, noise.get_noise_2d(x * .6 + y * .5, (y - x * .25) * 4.5)) * 2.0
			var seep: float = (1.0 - smoothstep(.06, .30, Vector2(x, y).length() + .16 * noise.get_noise_2d(x * 2.0, y * 2.0))) * .6
			var tied: float = 1.0 - .35 * (1.0 - smoothstep(.0, .05, absf(absf(x) - .62) - .02))
			var c: Color = (Color(.90, .76, .58) * weave * fold * tied).lerp(Color(.42, .08, .05), seep)
			var edge: float = pow(pow(absf(x), 3.2) + pow(absf(y), 3.2), 1.0 / 3.2)
			c.a = 1.0 if edge < .90 + .08 * noise.get_noise_2d(x * 5.0, y * 5.0) else 0.0
			img.set_pixel(i, j, c)
	img.generate_mipmaps()
	_linen = StandardMaterial3D.new()
	_linen.albedo_texture = ImageTexture.create_from_image(img)
	_linen.texture_repeat = false
	_linen.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_linen.roughness = .95
	_linen.metallic_specular = 0.2
	return _linen


## The horse's own triangles under one piece, a little proud of the coat, with a flat picture laid over them.
func _cut(key: String) -> ArrayMesh:
	var src: Array = _skin.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var per: int = src[Mesh.ARRAY_BONES].size() / pos.size()
	var side: float = -1.0 if key.ends_with("_l") else 1.0
	var box: Rect2 = NECK if key.begins_with("neck") else FLANK
	var band_x: Vector2 = BAND_X
	var ring_at: float = 0.0
	var part: String = key.get_slice("_", 0)
	if "w" in key:                                       # the same picture, its hole over this one
		var site: String = _site_in(key)
		var drawn: String = "neck" if on_neck(site) else "flank"
		box = NECK if on_neck(site) else FLANK
		box.position += hole_of(site) - (HOLE[drawn] as Vector2)
		band_x += Vector2.ONE * (hole_of(site).x - (HOLE["flank"] as Vector2).x)
		ring_at = clampf(_along_neck(Vector3(hole_of(site).x, hole_of(site).y, 0.0)), -0.12, 0.16)
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for t in range(0, idx.size(), 3):
		var tri: Array = [idx[t], idx[t + 1], idx[t + 2]]
		var mid: Vector3 = (pos[tri[0]] + pos[tri[1]] + pos[tri[2]]) / 3.0
		var face: Vector3 = nrm[tri[0]] + nrm[tri[1]] + nrm[tri[2]]
		var uvs: Array = []
		if part in ["band", "ring"]:
			if part == "band":
				if mid.x < band_x.x - .08 or mid.x > band_x.y + .08 or mid.y < .80: continue
				for i in tri: uvs.append(Vector2((pos[i].x - band_x.x) / (band_x.y - band_x.x), _round(pos[i])))
			else:
				if mid.y < 1.2 or absf(_along_neck(mid) - ring_at) > NECK_BAND + .08: continue
				for i in tri: uvs.append(Vector2((_along_neck(pos[i]) - ring_at) / NECK_BAND * .5 + .5, _round_neck(pos[i])))
			for k in [1, 2]:                                   # a triangle across the seam stays in one piece
				if uvs[k].y - uvs[0].y > .5: uvs[k].y -= 1.0
				elif uvs[0].y - uvs[k].y > .5: uvs[k].y += 1.0
			for k in 3: uvs[k].y *= .5
		else:
			if face.z * side <= 0.05 or not box.grow(.06).has_point(Vector2(mid.x, mid.y)): continue
			for i in tri: uvs.append(Vector2((pos[i].x - box.position.x) / box.size.x, 1.0 - (pos[i].y - box.position.y) / box.size.y))
		for k in 3:
			var i: int = tri[k]
			v.append(pos[i] + nrm[i] * (PROUD * (2.0 if part in ["band", "ring"] else 1.0)))
			n.append(nrm[i])
			uv.append(uvs[k])
			for b in per:
				bones.append(src[Mesh.ARRAY_BONES][i * per + b])
				weights.append(src[Mesh.ARRAY_WEIGHTS][i * per + b])
	var mesh := ArrayMesh.new()
	if v.is_empty(): return mesh
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_BONES] = bones
	out[Mesh.ARRAY_WEIGHTS] = weights
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return mesh


## 0..1 round the barrel, from under the belly up the left side, over the back and down the right.
static func _round(p: Vector3) -> float:
	return fposmod(atan2(-(p.z - .05), -(p.y - 1.16)) / TAU, 1.0)


static func _along_neck(p: Vector3) -> float:
	return (Vector2(p.x, p.y) - Vector2(NECK_MID.x, NECK_MID.y)).dot(NECK_RUN)


## 0..1 round the neck, from the throat up the left side, over the mane and down the right.
static func _round_neck(p: Vector3) -> float:
	var up: float = (Vector2(p.x, p.y) - Vector2(NECK_MID.x, NECK_MID.y)).dot(Vector2(-NECK_RUN.y, NECK_RUN.x))
	return fposmod(atan2(-(p.z - NECK_MID.z), -up) / TAU, 1.0)
