class_name Ep2HorseWound
extends Node3D
## The blood of a shot horse and the bandage round it. Each piece is a copy of the horse's own skin there, so it lies on the coat and
## moves with it in every gait. The round goes through: both flanks bleed, and the neck, which is what a rider sees from the saddle.
const BLOOD := "res://src/episode2/extras/horse/horse_blood.png"
const BANDAGE := "res://src/episode2/extras/horse/horse_bandage.png"
const PROUD := 0.007                        # metres off the hair
## Boxes on the resting horse (nose +x, y up), the side, and the smallest height where the blood may lie.
const FLANK := Rect2(-0.44, 0.84, 0.52, 0.565)
const NECK := Rect2(0.26, 1.30, 0.44, 0.56)
const BAND_X := Vector2(-0.29, -0.07)
const DRIP_STEP := 0.7                      # metres the horse walks between two drops on the ground
const DRIPS_MAX := 22

static var _skins: Dictionary = {}           # piece name -> its ArrayMesh, shared by every horse

var wounds: int = -1                        # -1: not told yet, its pieces are drawn clear so the prebuilt room compiles their look
var _skin: MeshInstance3D
var _pieces: Dictionary = {}
var _bandage: MeshInstance3D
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
		for key in ["flank_l", "flank_r", "neck_l", "neck_r", "band"]:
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


## Shows `count` wounds: the first bleeds from both flanks and the near side of the neck, the second from the other side too.
func show_wounds(count: int) -> void:
	if count == wounds: return
	wounds = count
	_stood = 0.0
	_pooled = false
	for key in _pieces:
		_pieces[key].visible = count > (1 if key == "neck_r" else 0)
	fade(1.0, "")
	if _drops != null:
		_drops.visible = count > 0
		_drops.emitting = count > 0
	bandage(0.0)


## How much blood is left on the pieces whose name holds `part` ("" for all), 0..1.
func fade(left: float, part: String) -> void:
	for key: String in _pieces:
		if part == "" or part in key:
			_pieces[key].material_override.albedo_color.a = left


func blood_left(part: String) -> float:
	return _pieces[part].material_override.albedo_color.a if _pieces.has(part) and _pieces[part].visible else 0.0


## The linen round the barrel, 0 (none) to 1 (all the way round).
func bandage(done: float) -> void:
	if _bandage == null: return
	_bandage.visible = done > 0.0
	_bandage.material_override.uv1_offset.y = 0.5 * (1.0 - clampf(done, 0.0, 1.0))
	_bandage.set_meta("done", done)


func bandaged() -> float:
	return float(_bandage.get_meta("done", 0.0)) if _bandage != null and _bandage.visible else 0.0


## Blood falls where the horse walks and gathers under it where it stands. `ground` gives the height under a point.
func bleed(delta: float, ground: Callable) -> void:
	if wounds <= 0 or not is_inside_tree(): return
	var horse: Node3D = get_parent()
	var under: Vector3 = horse.position + horse.basis * Vector3(0.12, 0, -0.18)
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
		_bandage = _wear("band", load(BANDAGE), true)
		_bandage.material_override.uv1_offset.y = 0.5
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
	if not _skins.has(key): _skins[key] = _cut(key)
	var mi := MeshInstance3D.new()
	mi.name = "Wound_" + key
	mi.mesh = _skins[key]
	mi.skin = _skin.skin
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.albedo_texture = picture
	m.texture_repeat = false
	m.roughness = 0.95 if linen else 0.42
	m.metallic_specular = 0.2 if linen else 0.25
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if linen else BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	_skin.get_parent().add_child(mi)
	mi.transform = _skin.transform
	mi.skeleton = mi.get_path_to(_skin.get_node(_skin.skeleton))
	return mi


## The horse's own triangles under one piece, a little proud of the coat, with a flat picture laid over them.
func _cut(key: String) -> ArrayMesh:
	var src: Array = _skin.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var per: int = src[Mesh.ARRAY_BONES].size() / pos.size()
	var side: float = -1.0 if key.ends_with("_l") else 1.0
	var box: Rect2 = NECK if key.begins_with("neck") else FLANK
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
		if key == "band":
			if mid.x < BAND_X.x - .08 or mid.x > BAND_X.y + .08 or mid.y < .80: continue
			for i in tri: uvs.append(Vector2((pos[i].x - BAND_X.x) / (BAND_X.y - BAND_X.x), _round(pos[i])))
			for k in [1, 2]:                                   # a triangle across the seam stays in one piece
				if uvs[k].y - uvs[0].y > .5: uvs[k].y -= 1.0
				elif uvs[0].y - uvs[k].y > .5: uvs[k].y += 1.0
			for k in 3: uvs[k].y *= .5
		else:
			if face.z * side <= 0.05 or not box.grow(.06).has_point(Vector2(mid.x, mid.y)): continue
			for i in tri: uvs.append(Vector2((pos[i].x - box.position.x) / box.size.x, 1.0 - (pos[i].y - box.position.y) / box.size.y))
		for k in 3:
			var i: int = tri[k]
			v.append(pos[i] + nrm[i] * (PROUD * (2.0 if key == "band" else 1.0)))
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
