class_name Ep2LookWarm
extends RefCounted
## Shows a hidden room one new look (material features, mesh kind and whether a lamp reaches it) at a time, so the browser compiles its shaders over many frames.
## `begin` hides every drawn piece, `aim` picks the pieces a camera sees, `reveal` shows the next look, `finish` shows the rest.

## Tests set this: without a renderer there is nothing to compile, so the warm-up is skipped.
static var forced: bool = false

## A hidden piece waits on this layer: no camera draws it (their masks hold 20 layers), but the lamps still find it. The engine joins a
## lamp to a piece only if their masks meet when they first touch, so on layer 0 the piece would stay unlit once shown.
const HIDDEN_LAYER := 1 << 24

var _hidden: Dictionary = {}      # GeometryInstance3D -> its own layers
var _keys: Dictionary = {}        # GeometryInstance3D -> look
var _material_keys: Dictionary = {}
var _seen: Dictionary = {}
var _lamps: Array = []            # every omni and spot light of the room
var _queue: Array = []            # [[look, pieces], ...] in the aimed view
var _total: int = 0

const QUICK_MS := 90
const MAX_BATCH := 4
var _batch: int = 1
var _last_ms: int = 0


static func wanted() -> bool:
	return forced or DisplayServer.get_name() != "headless"


func begin(root: Node) -> void:
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var piece := n as GeometryInstance3D
		if piece.layers == 0:
			continue
		_hidden[piece] = piece.layers
		_keys[piece] = _look_of(piece)
		piece.layers = HIDDEN_LAYER
	_lamps = root.find_children("*", "OmniLight3D", true, false) + root.find_children("*", "SpotLight3D", true, false)
	var looks: Dictionary = {}
	for k in _keys.values():
		looks[k] = true
	_total = looks.size()


## Queue the hidden pieces in this camera's view (null = all that are left). Looks already shown come back at once.
func aim(camera: Camera3D) -> void:
	_queue.clear()
	var planes: Array = camera.get_frustum() if camera != null else []
	var groups: Dictionary = {}
	var lit: Array = _lamp_boxes()
	for piece in _hidden.keys():
		if not is_instance_valid(piece):
			_hidden.erase(piece)
			continue
		if not planes.is_empty() and not _in_view(planes, piece):
			continue
		var k: String = _keys[piece] + _lamp_look(lit, piece)
		if _seen.has(k):
			_show(piece)
		else:
			if not groups.has(k):
				groups[k] = []
			groups[k].append(piece)
	for k in groups:
		_queue.append([k, groups[k]])


## How many looks to show now: more while the draws are quick, one again after a slow one.
func next_batch() -> int:
	var now: int = Time.get_ticks_msec()
	var took: int = now - _last_ms if _last_ms > 0 else QUICK_MS
	_last_ms = now
	_batch = mini(_batch * 2, MAX_BATCH) if took < QUICK_MS else 1
	return _batch


## Show the next look. False when the aimed view has none left.
func reveal() -> bool:
	if _queue.is_empty():
		return false
	var next: Array = _queue.pop_back()
	_seen[next[0]] = true
	for piece in next[1]:
		if is_instance_valid(piece):
			_show(piece)
	return true


func finish() -> void:
	_queue.clear()
	for piece in _hidden.keys():
		if is_instance_valid(piece):
			_show(piece)
	_hidden.clear()


## Looks of the aimed view still to show.
func waiting() -> int:
	return _queue.size()


func fraction() -> float:
	return 1.0 if _total == 0 else clampf(float(_seen.size()) / float(_total), 0.0, 1.0)


## A box round everything still hidden, in world space.
func hidden_bounds() -> AABB:
	var box := AABB()
	for piece in _hidden.keys():
		if is_instance_valid(piece) and (piece as Node3D).is_inside_tree():
			var b: AABB = (piece as Node3D).global_transform * (piece as GeometryInstance3D).get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
	return box


func _show(piece: GeometryInstance3D) -> void:
	if piece.layers == HIDDEN_LAYER:
		piece.layers = _hidden[piece]
	_hidden.erase(piece)


## [world box, cull mask, kind] of each lamp that is on, where it stands now: some ride on the camera.
func _lamp_boxes() -> Array:
	var out: Array = []
	for l in _lamps:
		if is_instance_valid(l) and (l as Light3D).is_visible_in_tree():
			out.append([(l as Light3D).global_transform * (l as Light3D).get_aabb(), (l as Light3D).light_cull_mask, "o" if l is OmniLight3D else "p"])
	return out


## A piece within a lamp's reach is drawn by another shader than the same piece out of it.
func _lamp_look(lit: Array, piece: GeometryInstance3D) -> String:
	if lit.is_empty() or not piece.is_inside_tree():
		return ""
	var box: AABB = piece.global_transform * piece.get_aabb()
	var look: String = ""
	for l in lit:
		if not look.contains(l[2]) and (int(l[1]) & int(_hidden[piece])) != 0 and (l[0] as AABB).intersects(box):
			look += l[2]
	return "+" + look if look != "" else ""


static func _in_view(planes: Array, piece: GeometryInstance3D) -> bool:
	if not piece.is_inside_tree():
		return false
	var box: AABB = piece.global_transform * piece.get_aabb()
	for p in planes:
		if (p as Plane).distance_to(box.get_support(-(p as Plane).normal)) > 0.0:
			return false
	return true


func _look_of(piece: GeometryInstance3D) -> String:
	var mesh: Mesh = null
	var kind: String = piece.get_class()
	if piece is MeshInstance3D:
		mesh = (piece as MeshInstance3D).mesh
		if (piece as MeshInstance3D).skin != null:
			kind += "+skin"
	elif piece is MultiMeshInstance3D and (piece as MultiMeshInstance3D).multimesh != null:
		mesh = (piece as MultiMeshInstance3D).multimesh.mesh
	var parts: Array = [kind, _material_look(piece.material_override), _material_look(piece.material_overlay)]
	if mesh != null and piece.material_override == null:
		for i in mesh.get_surface_count():
			var own: Material = (piece as MeshInstance3D).get_surface_override_material(i) if piece is MeshInstance3D else null
			parts.append(_material_look(own if own != null else mesh.surface_get_material(i)))
	return "|".join(parts)


## The settings that choose a material's shader: every switch and mode, and which texture slots are filled.
func _material_look(m: Material) -> String:
	if m == null:
		return "-"
	if _material_keys.has(m):
		return _material_keys[m]
	var look: String = ""
	if m is ShaderMaterial:
		look = "s%d" % ((m as ShaderMaterial).shader.get_instance_id() if (m as ShaderMaterial).shader != null else 0)
	else:
		var bits: PackedStringArray = []
		for p in m.get_property_list():
			if not (int(p.usage) & PROPERTY_USAGE_STORAGE) or p.name == "resource_local_to_scene" or p.name == "render_priority":
				continue
			match int(p.type):
				TYPE_BOOL, TYPE_INT:
					bits.append(str(int(m.get(p.name))))
				TYPE_OBJECT:
					bits.append("t" if m.get(p.name) != null else "n")
		look = "".join(bits)
	if m.next_pass != null:
		look += ">" + _material_look(m.next_pass)
	_material_keys[m] = look
	return look
