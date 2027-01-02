class_name Ep2GoldCoat
extends RefCounted
## The golden Bitcoin frock coat on Lil Blunt: in first person the cloth sleeve and shirt edge over his forearm, behind the bracer; on his whole body
## the coat itself. Ep2ArmoryState.gold_coat is the story's fact; `follow` makes every arm and body in the game wear what it says.

const BODY_COAT := "res://src/episode2/extras/costume/lil_blunt_gold_coat.glb"
const CLOTH := "res://src/episode2/extras/costume/gold_coat_cloth_%s.jpg"
## The sheet: once round the sleeve and about twice that up the arm, in glove metres.
const SHEET_LEN := 2.05
## Past the bracer's mouth, glove metres: the shirt's edge, then the coat's.
const SHIRT_FROM := 0.022
const COAT_FROM := 0.052
const CUFF_R := 0.154
const SLEEVE_R := 0.186
const EASE := 0.020                          # the cloth stands at least this far off his arm
const DEPTH := 0.95
const AROUND := 40
const RING := 0.022
const WRINKLE := 0.012
const SLEEVE := "CoatSleeve"
const SHIRT := "ShirtCuff"
const ON_BODY := "GoldCoatOnBody"
const DIMMED := &"scene_base"                # Ep2Viewmodel.SCENE_BASE: the mark of a material turned down to the room's exposure
const GROUP := &"gold_coat_arms"
## Held so near the frame's edge that only his bracer shows (the pistols, the pickaxe), the cuff comes this much further down, over the bracer's
## last strap and never its leaf.
const LOW_CUFF := 0.100
const LOW_WIDE := 0.016                   # ...and it is cut this much wider, clear of the strap and its studs

static var worn: bool = false
static var _state: Ep2ArmoryState = null
static var _arms: Array[WeakRef] = []
static var _bodies: Array[WeakRef] = []
static var _body_cloth: StandardMaterial3D = null
static var _cloth: StandardMaterial3D = null
static var _linen: StandardMaterial3D = null
static var _meshes: Dictionary = {}          # straight arm's measures -> [sleeve, shirt], shared by every arm of that shape


## Wear what `state` says from now on, until another state is followed.
static func follow(state: Ep2ArmoryState) -> void:
	if _state != null and _state.changed.is_connected(_read):
		_state.changed.disconnect(_read)
	_state = state
	if state != null:
		state.changed.connect(_read)
	_read()


static func _read() -> void:
	wear(_state != null and _state.gold_coat)


## Every arm he has, in every room, puts the coat on or takes it off.
static func wear(on: bool) -> void:
	if on == worn:
		return
	worn = on
	var live: Array[WeakRef] = []
	for ref in _arms:
		var arm := ref.get_ref() as MeshInstance3D
		if arm != null:
			live.append(ref)
			_dress(arm)
	_arms = live
	for arm in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GROUP):      # a view copied from another has arms nobody grew
		_dress(arm)
	_bodies = _bodies.filter(func(r: WeakRef) -> bool: return r.get_ref() != null)
	for ref in _bodies:
		_dress_body(ref.get_ref())


## Lil Blunt's whole body was built (the model of RunnerView.HERO_MODEL): it wears the coat if he does.
static func on_body(hero: Node3D) -> void:
	_bodies.append(weakref(hero))
	_dress_body(hero)


static func _dress_body(hero: Node3D) -> void:
	var coat := hero.find_child(ON_BODY, true, false) as MeshInstance3D
	if coat != null:
		coat.visible = worn
	if coat != null or not worn or not ResourceLoader.exists(BODY_COAT):
		return
	for n in hero.find_children("*", "MeshInstance3D", true, false):
		var body: MeshInstance3D = n
		if body.skin == null:
			continue
		var cut: Node = (load(BODY_COAT) as PackedScene).instantiate()
		coat = MeshInstance3D.new()
		coat.name = ON_BODY
		coat.mesh = (cut.find_child("GoldCoat", true, false) as MeshInstance3D).mesh
		cut.free()
		if _body_cloth == null:
			_body_cloth = cloth().duplicate() as StandardMaterial3D
			_body_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
			_body_cloth.vertex_color_use_as_albedo = true
			# lit from within and brightened as the rest of him is (RunnerView.self_light, brighten_hero)
			_body_cloth.metallic = 0.45
			_body_cloth.roughness = 0.32
			_body_cloth.normal_scale = 1.8
			_body_cloth.albedo_color = Color(1.85, 1.62, 0.84)
			_body_cloth.emission_enabled = true
			_body_cloth.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			_body_cloth.emission = Color(1.0, 0.80, 0.32)
			_body_cloth.emission_texture = _body_cloth.albedo_texture
			_body_cloth.emission_energy_multiplier = 0.34
		coat.material_override = _body_cloth
		coat.skin = body.skin
		coat.skeleton = body.skeleton
		coat.transform = body.transform
		coat.layers = body.layers
		coat.cast_shadow = body.cast_shadow
		body.get_parent().add_child(coat)
		return


## A forearm was grown, or bent anew: it wears the coat if he does.
static func on_arm(arm: MeshInstance3D) -> void:
	if not arm.has_meta("coat_arm"):
		arm.set_meta("coat_arm", true)
		arm.add_to_group(GROUP)
		if _arms.size() > 64:
			_arms = _arms.filter(func(r: WeakRef) -> bool: return r.get_ref() != null)
		_arms.append(weakref(arm))
	_dress(arm)


## A hand that came with its own short arm (the pistols): the sleeve hangs on a bare anchor in its bracer, the medallion toward `front` (glove frame).
static func on_hand(hand: Node3D, front: Vector3) -> void:
	var anchor := MeshInstance3D.new()
	anchor.name = "CoatArm"
	anchor.set_meta("his_own", true)
	anchor.set_meta("arm_cut", {"bend": {}, "elbow": Ep2LilBluntArms.ELBOW_K * Ep2LilBluntArms.ARM_LEN, "len": Ep2LilBluntArms.ARM_LEN,
		"inside": Ep2LilBluntArms.ARM_INSIDE, "low_cuff": true})
	hand.add_child(anchor)
	Ep2LilBluntArms.place_arm(anchor, false, front)
	on_arm(anchor)


static func sleeve_of(arm: Node) -> MeshInstance3D:
	return arm.get_node_or_null(SLEEVE) as MeshInstance3D


static func cloth() -> StandardMaterial3D:
	if _cloth == null:
		_cloth = StandardMaterial3D.new()
		_cloth.resource_name = "GoldCoatCloth"
		_cloth.albedo_color = Color(1.0, 0.97, 0.90)
		_cloth.metallic = 0.5
		_cloth.metallic_specular = 0.6
		_cloth.roughness = 0.36
	if _cloth.albedo_texture == null and ResourceLoader.exists(CLOTH % "albedo"):
		_cloth.albedo_texture = load(CLOTH % "albedo") as Texture2D
		_cloth.normal_enabled = true
		_cloth.normal_texture = load(CLOTH % "normal") as Texture2D
		_cloth.normal_scale = 1.35
	elif _cloth.albedo_texture == null:
		_cloth.albedo_color = Color(0.71, 0.50, 0.18)      # the streamed pack is not in yet
	if _cloth.albedo_texture != null:
		_cloth.albedo_color = Color(1.0, 0.97, 0.90)
	return _cloth


static func linen() -> StandardMaterial3D:
	if _linen == null:
		_linen = StandardMaterial3D.new()
		_linen.resource_name = "ShirtLinen"
		_linen.albedo_color = Color(0.80, 0.76, 0.67)
		_linen.roughness = 0.9
		_linen.metallic_specular = 0.25
	return _linen


## The arms still without their cloth, for a caller that tailors them one a frame before he puts the coat on.
static func untailored() -> Array:
	return (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GROUP).filter(func(arm: Node) -> bool: return sleeve_of(arm) == null and not (arm.get_meta("arm_cut", {}) as Dictionary).is_empty())


static func _dress(arm: MeshInstance3D) -> void:
	if worn:
		tailor(arm)
	for piece in [SLEEVE, SHIRT]:
		if arm.has_node(piece):
			(arm.get_node(piece) as Node3D).visible = worn


## Cut and hang the cloth of one arm, shown only if he wears the coat.
static func tailor(arm: MeshInstance3D) -> void:
	var sleeve := sleeve_of(arm)
	var cut: Dictionary = arm.get_meta("arm_cut", {})
	if cut.is_empty():
		return
	if sleeve == null:
		for piece in [SLEEVE, SHIRT]:
			var mi := MeshInstance3D.new()
			mi.name = piece
			mi.set_meta("his_own", true)
			mi.visible = worn
			arm.add_child(mi)
	sleeve = sleeve_of(arm)
	var shirt := arm.get_node(SHIRT) as MeshInstance3D
	var low: bool = cut.get("low_cuff", false)
	var from: float = float(cut.get("inside", Ep2LilBluntArms.ARM_INSIDE)) - (LOW_CUFF if low else 0.0)
	var bend: Dictionary = cut["bend"]
	if bend.is_empty():
		var key: Array = [float(cut["len"]), from]
		if not _meshes.has(key):
			_meshes[key] = [_sleeve_mesh(cut, from), _shirt_mesh(cut, from)]
		sleeve.mesh = _meshes[key][0]
		shirt.mesh = _meshes[key][1]
	elif sleeve.get_meta("goal", Vector3.INF) != cut["goal"]:
		sleeve.set_meta("goal", cut["goal"])
		sleeve.mesh = _sleeve_mesh(cut, from, sleeve.mesh as ArrayMesh)
		shirt.mesh = _shirt_mesh(cut, from, shirt.mesh as ArrayMesh)
	_as_lit(sleeve, arm, cloth())
	_as_lit(shirt, arm, linen())


## The cloth takes the light, shadow and scene exposure its arm was given.
static func _as_lit(piece: MeshInstance3D, arm: MeshInstance3D, mat: StandardMaterial3D) -> void:
	piece.layers = arm.layers
	piece.cast_shadow = arm.cast_shadow
	var like: MeshInstance3D = arm
	if arm.mesh == null:                     # a pistol's anchor: lit as the hand it hangs on
		for n in arm.get_parent().find_children("*", "MeshInstance3D", true, false):
			if (n as MeshInstance3D).mesh != null and not arm.is_ancestor_of(n):
				like = n
				break
		piece.layers = like.layers
		piece.cast_shadow = like.cast_shadow
	var on_arm_mat := like.get_active_material(0) as BaseMaterial3D if like.mesh != null else null
	if on_arm_mat == null or on_arm_mat == like.mesh.surface_get_material(0):
		piece.material_override = null
		return
	var m := mat.duplicate() as StandardMaterial3D
	m.disable_receive_shadows = on_arm_mat.disable_receive_shadows
	if on_arm_mat.has_meta(DIMMED):
		var was: Color = (on_arm_mat.get_meta(DIMMED) as Array)[0]
		var dim: float = on_arm_mat.albedo_color.g / maxf(was.g, 0.001)
		m.set_meta(DIMMED, [m.albedo_color, m.metallic_specular])
		m.albedo_color = Color(m.albedo_color.r * dim, m.albedo_color.g * dim, m.albedo_color.b * dim)
		m.metallic_specular *= dim
	piece.material_override = m


## The sleeve's half width `d` past its edge, round an arm `skin` wide there.
static func _cloth_r(d: float, skin: float) -> float:
	return maxf(lerpf(CUFF_R, SLEEVE_R, smoothstep(0.0, 0.55, d)), skin + EASE)


static func _sleeve_mesh(cut: Dictionary, from: float, into: ArrayMesh = null) -> ArrayMesh:
	var start: float = from + COAT_FROM
	var fore: float = cut["elbow"]
	var rings: Array = []                    # [along the arm, half width, sideways middle, v, wrinkle]
	var edge: Vector2 = Ep2LilBluntArms._limb_at(start, fore)
	var wide: float = LOW_WIDE if cut.get("low_cuff", false) else 0.0
	var r0: float = _cloth_r(0.0, edge.x) + wide
	rings.append([start + 0.05, r0 - 0.016, edge.y, 0.0, 0.0])
	rings.append([start + 0.002, r0 - 0.013, edge.y, 0.0, 0.0])
	rings.append([start - 0.003, r0 - 0.006, edge.y, 0.001, 0.0])
	var d: float = 0.0
	while start + d < float(cut["len"]):
		var o: Vector2 = Ep2LilBluntArms._limb_at(start + d, fore)
		rings.append([start + d, _cloth_r(d, o.x) + wide, o.y, 0.002 + d / SHEET_LEN, WRINKLE * smoothstep(0.06, 0.30, d)])
		d += RING
	return _tube(rings, cut["bend"], cloth(), into)


static func _shirt_mesh(cut: Dictionary, from: float, into: ArrayMesh = null) -> ArrayMesh:
	var fore: float = cut["elbow"]
	var a: float = from + SHIRT_FROM
	var b: float = from + COAT_FROM + 0.04
	var skin: Vector2 = Ep2LilBluntArms._limb_at(a, fore)
	var r: float = _cloth_r(0.0, Ep2LilBluntArms._limb_at(from + COAT_FROM, fore).x) - 0.013 + (LOW_WIDE if cut.get("low_cuff", false) else 0.0)
	return _tube([[a + 0.02, skin.x * 0.96, skin.y, 0.0, 0.0], [a + 0.004, r - 0.010, skin.y, 0.0, 0.0], [a, r - 0.004, skin.y, 0.0, 0.0], [a + 0.005, r, skin.y, 0.0, 0.0],
		[b, r, skin.y, 0.1, 0.0]], cut["bend"], linen(), into)


## A tube of cloth through `rings`, in the arm's own frame: +z (u 0.5) faces his eye.
static func _tube(rings: Array, bend: Dictionary, mat: Material, into: ArrayMesh = null) -> ArrayMesh:
	var e: Dictionary = Ep2BowView._elbow(Vector3.ZERO, Vector3.UP, bend)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row: int = AROUND + 1
	for ring: Array in rings:
		var d: float = ring[0]
		var centre := Vector3(0.0, d, 0.0)
		var frame := Basis.IDENTITY
		if not e.is_empty():
			var at: Array = Ep2BowView._ring_at(e, d)
			centre = at[0]
			frame = at[1]
		for i in row:
			var a: float = TAU * (float(i) / AROUND - 0.5)
			var fold: float = 0.5 * sin(a * 2.0 + d * 17.0) + 0.3 * sin(a * 3.0 - d * 23.0 + 1.7) + 0.2 * sin(a + d * 41.0)
			var r: float = float(ring[1]) + fold * float(ring[4])
			st.set_uv(Vector2(float(i) / AROUND, ring[3]))
			st.set_smooth_group(0)
			st.add_vertex(centre + frame * Vector3(-sin(a) * r - float(ring[2]), 0.0, cos(a) * r * DEPTH))
	for k in rings.size() - 1:
		for i in AROUND:
			var p: int = k * row + i
			for v in [p, p + 1, p + row, p + 1, p + row + 1, p + row]:
				st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	var a: Array = st.commit_to_arrays()
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for k in rings.size():                   # no seam where the sheet closes round the arm
		var both: Vector3 = (n[k * row] + n[k * row + AROUND]).normalized()
		n[k * row] = both
		n[k * row + AROUND] = both
	a[Mesh.ARRAY_NORMAL] = n
	var mesh: ArrayMesh = into if into != null else ArrayMesh.new()
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, mat)
	return mesh
