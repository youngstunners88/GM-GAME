class_name Ep2StableYard
extends Node3D
signal voice_line_requested(line_id: String, voice_id: String)
## A chamber displays this line and plays its recording when one is available.
signal conversation_line(who: String, text: String, line_id: String, voice_id: String)
## The referral sale completed. `paid` is BTC-equivalent faces debited in one
## tender; `credit` is the BTC amount Dude carries until the auction.
signal horse_bought(paid: int, credit: int)
## Lil Blunt picked a horse (E beside it). `coat` is its colour name (Ep2HorseCoat.COATS); the ride to the lake carries it.
signal horse_chosen(index: int, coat: String)

const DUDE := "res://src/episode2/assets/town/dude_stable_owner.glb"
const ASSISTANT := "res://src/episode2/assets/town/stable_assistant.glb"
const RANCH_POSE = preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const DUDE_VOICE := "Pe1gOSDKAuczOZqgCiEm"
const LIL_BLUNT_VOICE := "HMGfKwZCRujgXyRDUW0b"
const GREET := "dude_greet_01"
const HORSE_PRICE := 2
const BUD_PRICE := 1
const BUD_PACK := 2
const STABLE_POS := Vector3(-16.0, 0.0, 1222.0)
const PADDOCK := Rect2(-24.0, 1204.0, 20.0, 36.0)
const ACCESS_CLEAR := Rect2(-4.0, 1216.0, 16.0, 12.0)
const TALK_RADIUS := 3.0
const MOUNTED_TALK_RADIUS := 4.0            # the horse keeps him a little further off
const GREET_RADIUS := 9.0
## Walk off mid-sentence beyond this and Dude calls it rude (and says goodbye). Not once the horse is paid for: then leaving is the point.
const LEAVE_RADIUS := 11.5
const REARM_RADIUS := 15.0
const CHOOSE_RADIUS := 2.4
const CLIPS := ["idle", "walk", "run", "turn", "jump"]
const HORSES: Array = [
	[Vector3(-13.0, 0, 1213.5), PI, "horse_stand"],
	[Vector3(-13.0, 0, 1230.0), PI, "horse_stand"],
	[Vector3(-7.0, 0, 1209.0), 0.3, "horse_graze"],
	[Vector3(-6.5, 0, 1231.0), -0.5, "horse_graze"],
	[Vector3(-9.0, 0, 1234.0), -PI * 0.5, "horse_walk"],
	[Vector3(-20.95, 0, 1215.5), 0.0, "horse_stand"],
	[Vector3(-19.05, 0, 1216.4), PI, "horse_stand"],
	[Vector3(-11.5, 0, 1207.14), -PI * 0.5, "horse_graze"],
]
const DUDE_PATH: Array = [Vector3(-13.4, 0, 1221.0), Vector3(-13.4, 0, 1224.0)]
const ASSISTANT_PATH: Array = [Vector3(-7.5, 0, 1216.8), Vector3(-7.5, 0, 1220.0), Vector3(-10.0, 0, 1220.0), Vector3(-10.0, 0, 1216.8)]
const WALKING_HORSE := "PaddockWalker"
const WALKER_SPEED := 0.65
const WALKER_TURN := 3.2                      # seconds it takes to come about at each end of its 4 m lane
## At the left side of Dude's horse (it stands facing the rail, so its left is north).
const RIDE_MOUNT := Vector3(-12.78, 0.0, 1214.12)
## He backs the horse off the rail to BACKED_TO, then rides this line (x, z) round the yard and home onto the rail again.
const BACKED_TO := -11.5
const RIDE_LINE: Array = [Vector2(-11.5, 1213.5), Vector2(-11.0, 1216.0), Vector2(-11.7, 1219.5), Vector2(-11.4, 1223.0), Vector2(-9.6, 1226.0),
	Vector2(-7.2, 1226.6), Vector2(-5.9, 1224.6), Vector2(-6.0, 1221.6), Vector2(-7.6, 1219.0), Vector2(-7.8, 1216.6), Vector2(-7.7, 1214.6),
	Vector2(-9.0, 1213.5), Vector2(-11.0, 1213.5), Vector2(-13.0, 1213.5)]
const RIDE_AHEAD := 1.0                       # metres of line he looks along
const RIDE_TURN := deg_to_rad(60.0)
const SADDLE_TURN := deg_to_rad(70.0)          # past this off his chest the horse turns too
const SADDLE_TURN_RATE := deg_to_rad(38.0)
const RIDE_ROOT := Vector3(-0.17, 1.12, 0.05) # his own origin in the horse's space while he is up
const RIDE_SPEED := 0.80
const CLIP_BLEND := 0.25
const BACK_SPEED := 0.45
const DUDE_WALK := 0.95
const DUDE_STRIDE := 1.14                     # ground speed of his walk clip at speed_scale 1
## The supplied horse's nose is +X; people face +Z.
const HORSE_FORWARD_YAW := PI * 0.5
const TROUGH_POS := Vector3(-20.0, 0.0, 1216.4)
const TROUGH_WATER := 0.55
## The two horses that stand nose-on to the trough, one each side, and take turns to drink.
const DRINKERS: Array = [5, 6]
const DRINK_SECONDS := 10.0
const NECK_DOWN := 1.7                        # seconds to lower the head to the water
const NECK_UP := 0.95                         # and to bring it up again: inside the 1.2 s a mount takes
const SIP_EVERY := 1.8
const DRINK_REACH := 0.92                     # from the middle of the horse to its muzzle in the water
const HAY_STACK := Vector3(-5.6, 0.0, 1205.2)
const MANGER := Vector3(-11.5, 0.0, 1208.0)
## The BuilDeFi shelter stands behind the stables, open toward them; a gap in the west fence leads to it.
const SHELTER := Vector3(-28.8, 0.0, 1222.0)
const SHELTER_GATE := Vector2(1207.4, 1210.6)
const FOREST_KIT := "res://src/episode2/assets/woods/forest_kit.glb"
const BARK_TEX := "res://src/episode2/assets/woods/tex_woods_bark.jpg"
const BRANCH_TEX := "res://src/episode2/assets/woods/tex_woods_branch.png"
const FOLIAGE_SHADER := "res://src/episode2/art/ep2_foliage_wind.gdshader"
const TROUGH_SHADER := "res://src/episode2/art/water_river.gdshader"
const TREE_SPOTS: Array = [
	Vector2(-31, 1205), Vector2(-41, 1215), Vector2(-42, 1227), Vector2(-33, 1234),
	Vector2(-29, 1243), Vector2(-39, 1208), Vector2(-39, 1221), Vector2(-37, 1238),
	Vector2(-23, 1198), Vector2(-16, 1196), Vector2(-9, 1198), Vector2(-2, 1196),
	Vector2(-22, 1245), Vector2(-15, 1247), Vector2(-8, 1245), Vector2(-1, 1244),
	Vector2(-4, 1186), Vector2(2, 1237), Vector2(-12, 1186), Vector2(1, 1249),
	Vector2(-28, 1199), Vector2(-26, 1237), Vector2(-36, 1200), Vector2(-36, 1246),
]
const CONV_LINES: Dictionary = {
	"dude_ranch_01": ["DUDE", "Easy there, friend. Name's Dude."],
	"dude_ranch_02": ["DUDE", "These are my horses. I sell to folks with business; the Minister knows me."],
	"dude_ranch_03": ["DUDE", "Long road, huh? Here, one of Dude's Chill Buds, grown right here on the ranch. A gift for the trail. Stay chill."],
	"dude_ranch_04": ["DUDE", "Anything else? Two Chill Buds for one BTC, partner. Good little road companions."],
	"dude_ranch_05": ["DUDE", "Pleasure. Two fresh Chill Buds, tucked safe in your tabs. Enjoy the easy road."],
	"dude_ranch_06": ["DUDE", "No worries. Come back when your purse is heavier; the buds keep, and so does the welcome."],
	"dude_ranch_07": ["LIL BLUNT", "Name's Lil Blunt. Minister Mike Dean told me to get a horse here."],
	"dude_ranch_08": ["DUDE", "Mike Dean sent you? Then you're good folk. A saddled horse is two BTC."],
	"dude_ranch_09": ["LIL BLUNT", "Two BTC? That's a steep climb for a ride, Dude."],
	"dude_ranch_10": ["DUDE", "Fair haggle. Two even, no fooling. That's the friend price, and she's worth it."],
	"dude_ranch_11": ["DUDE", "Deal. Two BTC, square and easy. She's yours, partner. Treat her gentle."],
	"dude_ranch_12": ["DUDE", "Short on coin? Take her on credit until the auction. Two BTC later. Mike's people are good for it."],
	"dude_ranch_13": ["DUDE", "First go to Logan's Lake so your horse can drink and cool down in this heat. It's on the map."],
	"dude_ranch_14": ["DUDE", "Anything else, partner? Your horse is ready when you are. No hurry around here."],
	"dude_ranch_15": ["DUDE", "Remember: Logan's Lake first. Let her drink and cool down. It's right there on the map."],
	"dude_ranch_16": ["DUDE", "It's a long road to Logan's Lake, partner. My patch is just outside the east fence. Buy Chill Buds there, and they'll heal you on the way."],
	"dude_ranch_17": ["DUDE", "Well, that's rude, partner, walking off mid-sentence. Goodbye, then."],
}

var actors: Array[Ep2TownFolk] = []
var horses: Array[Node3D] = []
var _dead_horses: Dictionary = {}
var _brains: Array = []
var _horse_anims: Array = []
var _solids: Array = []
var _time: float = 0.0
var _horse_sound_left: float = 2.0
var _horse_sound_index: int = 0
var _talk_cd: float = 0.0
var _quiet: bool = false
var _distant_dt: float = 0.0
var ranch_trees: Array = []
var brush_strokes: int = 0
var hay_bales_moved: int = 0
var obstacles: Array = []                     # what stands still in the yard, for finding a way round it: [from, to, thickness]
var rider: Ep2DudeRider = null
var hand: Ep2StableHand = null
var sale: Ep2SaddleSale = null                # the saddle that goes with the sold horse
var work: Ep2WorkHorse = null                 # the horse he lends the Stockpile
var _sounds: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _referred: bool = false
var _greeted: bool = false
var _dude_gesture: Ep2NpcGesture = null
var _horse_deal_done: bool = false
var _deal_paid: int = 0
var _deal_credit: int = 0
var _horse_followup_said: bool = false
var _chosen_horse: int = RAIL                 # the horse Lil Blunt picked (E beside it); the ride to the lake takes this one's coat
const RAIL := 1
const LEAD_SPEED := 1.6                       # m/s, a horse led at a walk
var _rail_horse: int = RAIL                   # which horse stands at the rail now
var _leads: Dictionary = {}                   # horse index -> {"from", "to", "yaw", "t", "dur", "clip"}
var _auto_armed: bool = true                  # Dude greets on sight once per approach; re-armed when Lil Blunt has gone well away
var _bud_packs_sold: int = 0
var _patch_root: Node3D = null
var _patch_ready: bool = false
var _patch_told: bool = false
var _ranch_props: Array = []
var _conv_active: bool = false
var _conv_queue: Array = []
var _conv_current: Dictionary = {}
var _conv_wait: float = 0.0
var _ride_state: String = ""
var _ride_next: float = 62.0
var _ride_line: PackedVector2Array = PackedVector2Array()
var _ride_along: float = -1.0                 # metres of the line covered; below 0 he is still backing off the rail
var _ride_mount_t: float = 0.0                # Ep2DudeRider's clock
var _ride_sway: float = 0.0
var _ride_turning: float = 0.0
var _dude_waited: float = 0.0
var _taken: int = -1                          # the horse Lil Blunt rode away on
var _far_for: float = 0.0
var _ride_from_yaw: float = 0.0
var _last_player: Vector3 = Vector3.ZERO
var _ride_from: Vector3 = Vector3.ZERO
var _ride_distance: float = 0.0
var _drink_next: float = 16.0
var _drink_left: float = 0.0
var _drink_horse: int = 5
var _drink_cycle: int = 0
var _necks: Dictionary = {}                   # drinker index -> Ep2HorseTroughNeck
var _ripples: Ep2WaterRipples


static func build(parent: Node3D, props: Array, walls: Array) -> Ep2StableYard:
	var yard := Ep2StableYard.new()
	Ep2Slice.hold()
	build_sliced(parent, props, walls, yard)
	Ep2Slice.release()
	return yard


static func build_sliced(parent: Node3D, props: Array, walls: Array, yard: Ep2StableYard) -> void:
	yard.name = "StableYard"
	parent.add_child(yard)
	yard._rng.seed = 771027
	yard._build_set(walls)
	if Ep2Slice.due(): await Ep2Slice.next()
	yard._build_ranch_props(props, walls)
	await Ep2Slice.warm(FOREST_KIT)
	yard._build_trees(props)
	await Ep2Slice.warm(Ep2TownLife.HORSE)
	await yard._build_horses(props)
	if ResourceLoader.exists(DUDE) and ResourceLoader.exists(ASSISTANT):
		await Ep2Slice.warm(DUDE)
		yard._build_actor("Dude", DUDE, 1.84, DUDE_PATH, DUDE_WALK, 9.0, props)
		await Ep2Slice.warm(ASSISTANT)
		yard._build_actor("StableAssistant", ASSISTANT, 1.72, ASSISTANT_PATH, 0.8, 3.0, props)
	if yard.actors.size() == 2 and not yard.horses.is_empty():
		for f in yard.actors: f.clip_blend = CLIP_BLEND
		yard.actors[0].walk_clip_speed = DUDE_STRIDE
		yard.actors[0].max_turn_deg_s = 240.0
		if Ep2Slice.due(): await Ep2Slice.next()
		yard.rider = Ep2DudeRider.saddle_up(yard, yard.actors[0], yard.horses[0])
		if Ep2Slice.due(): await Ep2Slice.next()
		yard.hand = Ep2StableHand.hire(yard, yard.actors[1])
		if Ep2Slice.due(): await Ep2Slice.next()
		yard.sale = Ep2SaddleSale.open(yard, props)
		yard.work = Ep2WorkHorse.open(yard, walls)


func _part(parent: Node3D, label: String, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.material_override = mat
	n.position = at
	parent.add_child(n)
	return n


func _build_ranch_props(props: Array, walls: Array) -> void:
	var wood: StandardMaterial3D = _wood()
	var trough := Node3D.new()
	trough.name = "WaterTrough"
	trough.position = TROUGH_POS
	add_child(trough)
	_part(trough, "TroughBottom", Vector3(0, 0.18, 0), Vector3(0.95, 0.16, 3.0), wood)
	for sx in [-1.0, 1.0]:
		_part(trough, "TroughSide", Vector3(sx * 0.43, 0.48, 0), Vector3(0.12, 0.60, 3.0), wood)
		_part(trough, "TroughEnd", Vector3(0, 0.48, sx * 1.44), Vector3(0.95, 0.60, 0.12), wood)
	var water := MeshInstance3D.new()
	water.name = "TroughWater"
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.76, 2.74)
	water.mesh = plane
	water.position.y = TROUGH_WATER
	if ResourceLoader.exists(TROUGH_SHADER):
		var shader_mat := ShaderMaterial.new()
		shader_mat.shader = load(TROUGH_SHADER)
		water.material_override = shader_mat
	else:
		var water_mat := StandardMaterial3D.new()
		water_mat.albedo_color = Color(0.20, 0.38, 0.42, 0.88)
		water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		water_mat.roughness = 0.22
		water.material_override = water_mat
	trough.add_child(water)
	_ripples = Ep2WaterRipples.new()
	_ripples.name = "TroughRipples"
	add_child(_ripples)
	_solid(trough, 1.0, 0.8, props)
	obstacles.append([Vector2(TROUGH_POS.x, TROUGH_POS.z - 1.3), Vector2(TROUGH_POS.x, TROUGH_POS.z + 1.3), 0.48])
	var stack := Node3D.new()
	stack.name = "HayStack"
	stack.position = HAY_STACK
	add_child(stack)
	_solid(stack, 0.62, 0.9, props)
	obstacles.append([Vector2(HAY_STACK.x - 0.6, HAY_STACK.z), Vector2(HAY_STACK.x + 0.6, HAY_STACK.z), 0.2])
	if Ep2StableKit.ready():
		var feeder: MeshInstance3D = Ep2StableKit.piece("Feeder")
		feeder.name = "HayFeeder"
		feeder.position = MANGER
		add_child(feeder)
	_block_line(Vector2(MANGER.x - 1.0, MANGER.z), Vector2(MANGER.x + 1.0, MANGER.z), 0.36, 0.6, walls)
	_patch_root = Ep2BudPatch.build(self)
	_ranch_props = props
	_solid(_patch_root, 1.25, 0.6, props)


## Something long and low he cannot walk through: a wall down each side of the line `a`-`b`, `thick` either way.
func _block_line(a: Vector2, b: Vector2, thick: float, height: float, walls: Array) -> void:
	obstacles.append([a, b, thick])
	var off: Vector2 = (b - a).normalized().orthogonal() * thick * 0.6
	for side in [-1.0, 1.0]: walls.append([a + off * side, b + off * side])
	var body := StaticBody3D.new()
	body.name = "YardBlock"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(a.distance_to(b) + thick, height, thick * 2.0)
	shape.shape = box
	body.add_child(shape)
	var mid: Vector2 = (a + b) * 0.5
	body.position = Vector3(mid.x, height * 0.5, mid.y)
	body.rotation.y = -atan2(b.y - a.y, b.x - a.x)
	add_child(body)


func _build_trees(props: Array) -> void:
	var trunk: Mesh = null
	var crown: Mesh = null
	if ResourceLoader.exists(FOREST_KIT):
		var root: Node = (load(FOREST_KIT) as PackedScene).instantiate()
		for piece in ["Trunk", "Crown"]:
			var mi: MeshInstance3D = root.find_child(piece, true, false) as MeshInstance3D
			if mi != null and mi.mesh != null:
				if piece == "Trunk": trunk = mi.mesh
				else: crown = mi.mesh
		root.free()
	var kit: bool = trunk != null and crown != null
	if not kit:
		var tm := CylinderMesh.new()
		tm.top_radius = 0.72
		tm.bottom_radius = 1.0
		tm.height = 1.0
		tm.radial_segments = 7
		trunk = tm
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 1.0
		cm.height = 1.0
		cm.radial_segments = 8
		crown = cm
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.50, 0.35, 0.24)
	bark.roughness = 0.96
	if ResourceLoader.exists(BARK_TEX):
		bark.albedo_texture = load(BARK_TEX)
		bark.uv1_triplanar = true
		bark.uv1_world_triplanar = true
		bark.uv1_scale = Vector3(0.42, 0.36, 0.42)
	var leaves: Material = null
	if ResourceLoader.exists(FOLIAGE_SHADER):
		var wind := ShaderMaterial.new()
		wind.shader = load(FOLIAGE_SHADER)
		if ResourceLoader.exists(BRANCH_TEX): wind.set_shader_parameter("albedo_tex", load(BRANCH_TEX))
		wind.set_shader_parameter("tint", Color(1.05, 1.15, 0.98))
		wind.set_shader_parameter("sway", 0.32)
		wind.set_shader_parameter("speed", 0.9)
		wind.set_shader_parameter("bend_height", 12.0)
		wind.set_shader_parameter("flutter", 0.035)
		leaves = wind
	else:
		var plain := StandardMaterial3D.new()
		plain.albedo_color = Color(0.15, 0.31, 0.12)
		plain.roughness = 0.95
		leaves = plain
	var trunks: Array = []
	var crowns: Array = []
	for i in TREE_SPOTS.size():
		var p: Vector2 = TREE_SPOTS[i]
		if ACCESS_CLEAR.grow(2.0).has_point(p): continue
		var h: float = 10.0 + fposmod(float(i) * 3.7, 8.0)
		var radius: float = 0.23 + 0.035 * float(i % 4)
		var yaw: float = fposmod(float(i) * 2.399963, TAU)
		if kit:
			trunks.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(radius, h, radius)), Vector3(p.x, -0.1, p.y)))
			var cs: float = h / 40.0 * 1.35
			crowns.append(Transform3D(Basis(Vector3.UP, yaw + 0.8) * Basis.from_scale(Vector3.ONE * cs), Vector3(p.x, h - 40.5 * cs, p.y)))
		else:
			trunks.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(radius, h, radius)), Vector3(p.x, h * 0.5, p.y)))
			crowns.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(2.3, 5.5, 2.3)), Vector3(p.x, h * 0.72, p.y)))
		ranch_trees.append({"pos": p, "radius": radius + 0.25, "height": h})
		props.append([p, radius + 0.25])
		obstacles.append([p, p, radius + 0.1])
	_tree_multi(trunk, trunks, bark, "RanchTrunks")
	_tree_multi(crown, crowns, leaves, "RanchCrowns")


func _tree_multi(mesh: Mesh, transforms: Array, mat: Material, label: String) -> void:
	if transforms.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size(): mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = label
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.visibility_range_end = 0.0
	add_child(mmi)


func _wood() -> StandardMaterial3D:
	return Ep2GoldTown._tex_mat("tex_siding.jpg", Color(0.51, 0.40, 0.27), 0.7)


func _box(label: String, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.material_override = mat
	n.position = at
	add_child(n)
	return n


func _wall(a: Vector2, b: Vector2, walls: Array, visual: bool = true) -> void:
	walls.append([a, b])
	obstacles.append([a, b, 0.09])
	var mid: Vector2 = (a + b) * 0.5
	var body := StaticBody3D.new()
	body.name = "StableFenceCollision"
	body.position = Vector3(mid.x, 0.65, mid.y)
	body.rotation.y = -atan2(b.y - a.y, b.x - a.x)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(a.distance_to(b), 1.3, 0.12)
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	if not visual: return
	var steps: int = maxi(1, int(ceil(a.distance_to(b) / 2.4)))
	var mat: Material = _wood()
	for i in steps + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(steps))
		_box("PaddockPost", Vector3(p.x, 0.65, p.y), Vector3(0.14, 1.3, 0.14), mat)
	for y in [0.5, 1.0]:
		var rail := _box("PaddockRail", Vector3(mid.x, y, mid.y), Vector3(a.distance_to(b), 0.12, 0.09), mat)
		rail.rotation.y = body.rotation.y


func _build_set(walls: Array) -> void:
	if Ep2StableKit.ready():
		var barn: MeshInstance3D = Ep2StableKit.piece("Barn")
		barn.position = STABLE_POS + Vector3(-3.5, 0, 0)
		add_child(barn)
		_build_shelter(walls)
	else:
		var facade := Sprite3D.new()
		facade.name = "StableFacade"
		facade.texture = load("res://src/assets/sprites/sprite_prop_stable.png")
		facade.pixel_size = 20.0 / 1348.0
		facade.position = STABLE_POS + Vector3(0, 131.0 * facade.pixel_size, 0)
		facade.rotation.y = PI * 0.5
		facade.shaded = true
		facade.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		add_child(facade)
	# The barn is solid; its owner works outside the doors.
	for edge in [[Vector2(-23, 1218.8), Vector2(-16, 1218.8)], [Vector2(-16, 1218.8), Vector2(-16, 1225.2)],
		[Vector2(-16, 1225.2), Vector2(-23, 1225.2)], [Vector2(-23, 1225.2), Vector2(-23, 1218.8)]]:
		_wall(edge[0], edge[1], walls, false)
	# East gate is six metres wide and thirteen metres off the quad's approach road.
	for edge in [[Vector2(-24, 1204), Vector2(-4, 1204)], [Vector2(-24, 1240), Vector2(-4, 1240)],
		[Vector2(-24, 1204), Vector2(-24, SHELTER_GATE.x)], [Vector2(-24, SHELTER_GATE.y), Vector2(-24, 1240)], [Vector2(-4, 1204), Vector2(-4, 1218)], [Vector2(-4, 1224), Vector2(-4, 1240)],
		[Vector2(-14.6, 1212), Vector2(-14.6, 1215)], [Vector2(-14.6, 1228.5), Vector2(-14.6, 1231.5)]]:
		_wall(edge[0], edge[1], walls)
	var sign := Label3D.new()
	sign.name = "StableSign"
	sign.text = "STABLES"
	sign.font_size = 44
	sign.pixel_size = 0.014
	sign.position = STABLE_POS + (Vector3(0.53, 3.86, 0) if Ep2StableKit.ready() else Vector3(0.1, 3.45, 0))
	sign.modulate = Color(0.96, 0.88, 0.70)
	sign.outline_modulate = Color(0.16, 0.09, 0.05)
	sign.outline_size = 10
	sign.rotation.y = PI * 0.5
	add_child(sign)


## The BuilDeFi shelter: solid walls, posts and rails; its open bays can be walked into.
func _build_shelter(walls: Array) -> void:
	var shed: MeshInstance3D = Ep2StableKit.piece("Shelter")
	shed.name = "BuilDeFiShelter"
	shed.position = SHELTER
	add_child(shed)
	var c := Vector2(SHELTER.x, SHELTER.z)
	for line in [[Vector2(-2.4, -5.0), Vector2(-2.4, 5.0), 0.12, 2.8], [Vector2(-2.4, -5.0), Vector2(2.5, -5.0), 0.12, 2.8],
		[Vector2(-2.4, 5.0), Vector2(2.5, 5.0), 0.12, 2.8], [Vector2(-2.4, -1.67), Vector2(1.1, -1.67), 0.10, 1.5],
		[Vector2(2.5, -1.75), Vector2(2.5, -1.58), 0.16, 3.0], [Vector2(2.5, 1.58), Vector2(2.5, 1.75), 0.16, 3.0],
		[Vector2(-1.75, -4.1), Vector2(-1.75, -2.6), 0.20, 1.1], [Vector2(-1.88, 0.98), Vector2(-1.88, 1.12), 0.30, 0.9],
		[Vector2(-2.0, 2.0), Vector2(-2.0, 4.1), 0.22, 0.95]]:
		_block_line(c + (line[0] as Vector2), c + (line[1] as Vector2), line[2], line[3], walls)


func _solid(node: Node3D, radius: float, height: float, props: Array) -> void:
	var row: Array = [Vector2(node.position.x, node.position.z), radius]
	props.append(row)
	_solids.append([node, row])
	var body := StaticBody3D.new()
	body.name = "YardBody"
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = maxf(height, radius * 2.0)
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	body.add_child(shape)
	node.add_child(body)


static func configure_clips(ap: AnimationPlayer) -> void:
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for key in ap.get_animation_list():
		var n: String = str(key).to_lower()
		ap.get_animation(key).loop_mode = Animation.LOOP_LINEAR if n.begins_with("idle") or n.begins_with("walk") or n.begins_with("run") else Animation.LOOP_NONE


func _build_actor(label: String, path: String, height: float, route: Array, speed: float, wait: float, props: Array) -> void:
	var folk := Ep2TownFolk.new()
	folk.name = label
	folk.looping_clips.assign(["idle", "walk", "run"])
	folk.procedural_bob = false
	folk.clip_blend = 0.18
	folk.walk_clip = "walk"
	folk.walk_clip_speed = speed
	add_child(folk)
	if not folk.setup(path, height):
		folk.queue_free()
		return
	if label == "Dude": Ep2SeamLight.apply(folk)
	folk.place(route[0])
	folk.face_yaw(PI * 0.5)
	folk.rotation.y = PI * 0.5
	configure_clips(folk.anim_player())
	_install_poses(folk)
	if label == "Dude":
		_dude_gesture = Ep2NpcGesture.install(folk, {
			"ChillBuds": Ep2NpcGesture.marker(self, "ChillBuds", Ep2BudPatch.POS + Vector3(0.0, 0.8, 0.0)),
			"RailHorse": Ep2NpcGesture.marker(self, "RailHorse", (HORSES[RAIL][0] as Vector3) + Vector3(0.0, 1.3, 0.0)),
			"LogansLake": Ep2NpcGesture.marker(self, "LogansLake", Ep2LakeRoad.ORIGIN + Vector3(73.0, 1.8, -22.0))})
	folk.hold_clip("idle")
	folk.anim_player().seek(0.7 + actors.size() * 2.1, true)
	actors.append(folk)
	_brains.append({"route": route, "index": 0, "wait": wait, "rest": wait, "speed": speed})
	_solid(folk, 0.37, height, props)


func _install_poses(folk: Ep2TownFolk) -> void:
	var ap: AnimationPlayer = folk.anim_player()
	if ap == null or folk.model == null: return
	for node in folk.model.find_children("*", "Skeleton3D", true, false):
		var skel: Skeleton3D = node
		var relative: Transform3D = folk.model.global_transform.affine_inverse() * skel.global_transform
		var inverse: Basis = relative.basis.inverse()
		var fwd: Vector3 = (inverse * Vector3.BACK).normalized()
		var up: Vector3 = (inverse * Vector3.UP).normalized()
		var unit: float = maxf(0.0001, folk.model.global_transform.basis.get_scale().y * relative.basis.get_scale().y)
		RANCH_POSE.install_ride(ap, skel, fwd, up, unit)
		RANCH_POSE.install_brush(ap, skel, fwd, up, unit)
		RANCH_POSE.install_carry(ap, skel, fwd, up, unit)
		return


func _build_horses(props: Array) -> void:
	if not ResourceLoader.exists(Ep2TownLife.HORSE): return
	var scene: PackedScene = load(Ep2TownLife.HORSE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 241024
	for i in HORSES.size():
		if Ep2Slice.due(): await Ep2Slice.next()
		var horse: Node3D = scene.instantiate()
		horse.name = WALKING_HORSE if i == 4 else "StableHorse%d" % i
		Ep2HorseCoat.apply(horse, str(Ep2HorseCoat.YARD_ORDER[i % Ep2HorseCoat.YARD_ORDER.size()]))
		if i > 0: Ep2HorseTack.bridle(horse)
		horse.position = HORSES[i][0]
		horse.rotation.y = float(HORSES[i][1])
		add_child(horse)
		horses.append(horse)
		if i in DRINKERS:
			var neck: Ep2HorseTroughNeck = Ep2HorseTroughNeck.fit(horse)
			if neck != null: _necks[i] = neck
		var ap: AnimationPlayer = horse.find_children("*", "AnimationPlayer", true, false)[0]
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var clip: String = HORSES[i][2]
		ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		ap.play(clip)
		ap.speed_scale = WALKER_SPEED / Ep2HorseFrame.WALK_MPS if clip == "horse_walk" else 1.0
		var phase: float = rng.randf_range(0.0, ap.get_animation(clip).length)
		ap.seek(phase, true)
		_horse_anims.append(ap)
		var health := Ep2CreatureHealth.attach(horse, Ep2ArmoryState.HORSE_WOUNDS_MAX)
		health.died.connect(_on_horse_died.bind(i))
		horse.add_to_group(Ep2CreatureHealth.HORSE_GROUP)
		_solid(horse, 0.95, 1.8, props)
		if ("yard:" + horse.name) in GameManager.ep2_dead_horses:
			health.take_hit(Ep2ArmoryState.HORSE_WOUNDS_MAX)     # shot dead before the reload: it is still lying where it fell


## A yard horse took its third wound. It goes down where it stands and stops being a wall: its prop row leaves the town survey and
## its collider is gone, so nothing invisible is left in its place. Dude gets off if it was the horse under him.
func _on_horse_died(_at: Vector3, index: int) -> void:
	if index < 0 or index >= horses.size():
		return
	var horse: Node3D = horses[index]
	if not is_instance_valid(horse):
		return
	_dead_horses[horse.get_instance_id()] = true
	horse.set_meta("law_dead", true)
	GameManager.note_dead_horse("yard:" + horse.name)
	var pain: Node = PAIN.of(horse)
	if pain != null:
		pain.drop()
	if index < _horse_anims.size():
		(_horse_anims[index] as AnimationPlayer).speed_scale = 0.0
	# Dude's seat is worked out from this same horse, so he comes off before it starts to go over.
	if index == 0 and _ride_state in ["mount", "ride", "dismount"]:
		_dismount_dead_horse(horse)
	Ep2CreatureHealth.topple(horse, Ep2TownLife.DEAD_ROLL, 0.0, Ep2TownLife.DEAD_LYING_Y)
	_remove_solid(horse)
	if work != null: work.horse_died(index)
	if index == _drink_horse:
		_drink_left = 0.0
		_drink_next = _time + 22.0


const PAIN := preload("res://src/episode2/actors/ep2_horse_pain.gd")

## Shot and still on its feet: it runs from `from` inside what the town's ground lets it, unless somebody has it in hand.
func horse_shot(horse: Node3D, pain: Node, from: Vector3, open: Callable) -> void:
	var i: int = horses.find(horse)
	if i < 0 or pain == null or not _horse_alive(i):
		return
	_sfx3d("horse_whinny", horse.position + Vector3(0, 1.5, 0), -1.0, 60.0)
	var held: bool = (i == 0 and _ride_state != "") or i == _rail_horse or (work != null and work.has(i))
	if not held:
		if i == _drink_horse:
			_drink_left = 0.0
		pain.bolt(from, open, 16.0, 5.0)


## True while `horse` is running from a shot, or has run and stands where it stopped.
func _bolted(horse: Node3D) -> bool:
	var pain: Node = PAIN.of(horse)
	return pain != null and pain.flight != 0


func rows_of(horse: Node3D) -> Array:
	return _solids.filter(func(e: Array) -> bool: return e[0] == horse).map(func(e: Array) -> Array: return e[1])


func _remove_solid(node: Node3D) -> void:
	for entry in _solids.duplicate():
		if entry[0] == node:
			_ranch_props.erase(entry[1])
			_solids.erase(entry)
	var body: Node = node.get_node_or_null("YardBody")
	if body != null:
		body.queue_free()


func _dismount_dead_horse(horse: Node3D) -> void:
	_ride_state = ""
	_ride_next = _time + 30.0
	_ride_mount_t = 0.0
	if actors.is_empty():
		return
	var dude: Ep2TownFolk = actors[0]
	dude.stop()
	dude.hold_clip("idle")
	# Beside the fallen horse on the yard's own ground (the shot's hit point is world space and at body height).
	dude.position = Vector3(horse.position.x + 1.8, 0.0, horse.position.z + 1.1)
	dude.facing = 0.0
	dude.rotation.y = 0.0


## True when Dude is at the yard and free to talk, on his feet or in the saddle.
func can_talk(player: Vector3, radius: float = TALK_RADIUS) -> bool:
	if is_dude_riding(): radius = maxf(radius, MOUNTED_TALK_RADIUS)
	return not _quiet and not _conv_active and actors.size() == 2 and _gap_to_dude(player) <= radius


## How far Lil Blunt is from Dude over the ground, whether Dude stands or sits on his horse.
func _gap_to_dude(player: Vector3) -> float:
	return Vector2(player.x - actors[0].position.x, player.z - actors[0].position.z).length()


## Start or continue Dude's yard-owned conversation. Chambers only present the
## emitted lines; every purchase and story flag remains here across handoff.
func try_talk(player: Vector3, radius: float = TALK_RADIUS) -> bool:
	if not can_talk(player, radius) or _talk_cd > 0.0: return false
	_talk_cd = 0.35
	_auto_armed = false
	if not is_dude_riding():
		actors[0].stop()
		actors[0].face_point(player)
	var lines: Array = []
	if _referred and not _horse_deal_done:
		_greeted = true
		lines.append(_line("dude_ranch_07"))
		lines.append(_line("dude_ranch_08"))
		lines.append(_line("dude_ranch_09"))
		lines.append(_line("dude_ranch_11" if _tender_for(HORSE_PRICE) != "" else "dude_ranch_12", "horse_deal"))
		lines.append(_line("dude_ranch_13"))
		if not GameManager.dude_free_bud_claimed:
			lines.append(_line("dude_ranch_03", "free_bud"))
		lines.append(_line("dude_ranch_16", "tell_patch"))
	elif not _greeted:
		_greeted = true
		lines.append(_line("dude_ranch_01"))
		lines.append(_line("dude_ranch_02"))
		if not GameManager.dude_free_bud_claimed:
			lines.append(_line("dude_ranch_03", "free_bud"))
	elif _horse_deal_done and not _horse_followup_said:
		_horse_followup_said = true
		lines.append(_line("dude_ranch_15"))
		if not _patch_told:
			lines.append(_line("dude_ranch_16", "tell_patch"))
	else:
		lines.append(_line("dude_ranch_04"))
		lines.append(_line("dude_ranch_05" if _tender_for(BUD_PRICE) != "" else "dude_ranch_06", "buy_buds" if _tender_for(BUD_PRICE) != "" else ""))
	_begin_conversation(lines)
	return true


## Mike Dean's second-visit referral unlocks the horse negotiation, never a new
## protocol product or a staking mechanic.
func set_referred(on: bool) -> void:
	_referred = on


func announce_patch() -> void:
	if _patch_told or _conv_active or actors.is_empty():
		return
	_begin_conversation([_line("dude_ranch_16", "tell_patch")])


## Buy two Chill Buds for one face in the first affordable Armory tender.
func buy_buds() -> bool:
	if _charge(BUD_PRICE) != BUD_PRICE: return false
	GameManager.add_chill_buds(BUD_PACK)
	_bud_packs_sold += 1
	return true


## True while a yard conversation still has captions to present.
func conversation_active() -> bool:
	return _conv_active


## True during the mount, ridden loop and dismount performance.
## Where Dude is right now (a shot horse is brought to him: ep2-npc-reality-awareness).
func dude_position() -> Vector3:
	return (actors[0] as Node3D).global_position if not actors.is_empty() and is_instance_valid(actors[0]) else Vector3.INF


func is_dude_riding() -> bool:
	return _ride_state in ["mount", "ride", "dismount"]


func _line(id: String, action: String = "") -> Dictionary:
	var row: Array = CONV_LINES[id]
	var who: String = str(row[0])
	return {"id": id, "who": who, "text": str(row[1]), "voice": DUDE_VOICE if who == "DUDE" else LIL_BLUNT_VOICE, "action": action}


func _begin_conversation(lines: Array) -> void:
	_conv_queue = lines.duplicate(true)
	_conv_current.clear()
	_conv_wait = 0.0
	_conv_active = not _conv_queue.is_empty()
	if _conv_active: _emit_next_line()


func _emit_next_line() -> void:
	if _conv_queue.is_empty():
		_conv_active = false
		_conv_current.clear()
		return
	_conv_current = (_conv_queue.pop_front() as Dictionary).duplicate(true)
	_perform_conversation_action(str(_conv_current.get("action", "")))
	_conv_wait = _line_seconds(str(_conv_current["id"]), str(_conv_current["text"]))
	if _dude_gesture != null and str(_conv_current["who"]) == "DUDE": _dude_gesture.play_line(str(_conv_current["id"]))
	conversation_line.emit(str(_conv_current["who"]), str(_conv_current["text"]), str(_conv_current["id"]), str(_conv_current["voice"]))
	voice_line_requested.emit(str(_conv_current["id"]), str(_conv_current["voice"]))


func _line_seconds(id: String, text: String) -> float:
	return Ep2Speech.pace(id, text)


func _perform_conversation_action(action: String) -> void:
	match action:
		"free_bud":
			GameManager.claim_dude_free_bud()
		"buy_buds":
			buy_buds()
		"tell_patch":
			_patch_told = true
			if not actors.is_empty() and not is_dude_riding():
				actors[0].stop()
				actors[0].face_point(Ep2BudPatch.POS)
		"horse_deal":
			if _horse_deal_done: return
			var paid: int = _charge(HORSE_PRICE)
			_deal_paid = paid
			_deal_credit = 0 if paid == HORSE_PRICE else HORSE_PRICE
			if _deal_credit > 0: GameManager.record_dude_credit(_deal_credit)
			_horse_deal_done = true
			_greeted = true
			if sale != null: sale.agree()
			horse_bought.emit(_deal_paid, _deal_credit)


## The first tender that covers `amount` BTC at its own worth (Ep2ArmoryState.TOKENS_PER_BTC: two BTC is sixty ETH).
func _tender_for(amount: int) -> String:
	for token_variant in Ep2ArmoryState.ARMORY_TENDER:
		var token: String = str(token_variant)
		if GameManager.purse_balance(token) >= Ep2ArmoryState.price_in(amount, token): return token
	return ""


## Charge `amount` BTC worth; returns the BTC worth paid (0 when nothing could pay).
func _charge(amount: int) -> int:
	var token: String = _tender_for(amount)
	if token == "" or not GameManager.purse_spend(token, Ep2ArmoryState.price_in(amount, token)): return 0
	return amount


## Dude greets Lil Blunt as soon as he sees him (called by the chamber each tick while talking is allowed). Only the story talks start by
## themselves - the greeting, the horse deal, the follow-up - never the Chill Bud menu, which stays an [E] choice.
func try_auto_greet(player: Vector3) -> bool:
	if not _auto_armed or _conv_active or actors.size() != 2:
		return false
	var story_talk: bool = (not _greeted) or (_referred and not _horse_deal_done) or (_horse_deal_done and not _horse_followup_said)
	if not story_talk:
		return false
	return try_talk(player, GREET_RADIUS)


## Lil Blunt walked off mid-sentence before the horse was paid for: Dude cuts the talk short with one rude-and-goodbye line.
func _check_walked_off(player: Vector3) -> void:
	var gap: float = _gap_to_dude(player)
	if gap > REARM_RADIUS:
		_auto_armed = true
	if not _conv_active or _horse_deal_done or _conv_queue.is_empty() or str(_conv_current.get("id", "")) == "dude_ranch_17":
		return
	if gap > LEAVE_RADIUS:
		_conv_queue = [_line("dude_ranch_17")]
		_emit_next_line()


## The horse nearest to Lil Blunt (index) within CHOOSE_RADIUS, or -1. A downed horse is not for sale.
func nearest_horse(player: Vector3) -> int:
	var best: int = -1
	var best_d: float = CHOOSE_RADIUS
	for i in horses.size():
		if not _horse_alive(i) or (i == 0 and is_dude_riding()) or work != null and work.has(i):
			continue
		var d: float = player.distance_to(horses[i].global_position)
		if d < best_d:
			best_d = d
			best = i
	return best


## The horse he can get on now, whatever Dude is doing; -1 beside none, or beside Dude's own.
func mount_candidate(player: Vector3) -> int:
	var i: int = nearest_horse(player)
	if sale != null and sale.coming(): return -1            # paid for, and Dude is on his way with its saddle
	return i if i > 0 else -1


## He swings up onto horse `i` where it stands: it is the ridden horse from now on (the trail hides it under him).
func mount_here(i: int) -> void:
	if i <= 0 or i >= horses.size():
		return
	_leads.clear()
	_chosen_horse = i
	_rail_horse = i
	_taken = i
	if i == _drink_horse and _drink_left > 0.0:
		_drink_left = 0.0
		_drink_next = _time + 22.0
	_play_horse(i, "horse_stand", 1.0)
	horse_chosen.emit(i, Ep2HorseCoat.coat_of(horses[i]))


## A rebuilt copy of the yard (the trail's own departure town) marks the horse he rode off on, where it stands (no lead, no swap).
func mark_ridden(i: int) -> void:
	if i <= 0 or i >= horses.size():
		return
	_leads.clear()
	_chosen_horse = i
	_rail_horse = i
	_taken = i
	if sale != null: sale.gone()
	if work != null: work.settle()


## Lil Blunt has ridden this one away (or is on it now).
func is_taken(i: int) -> bool:
	return i == _taken


func rail_horse() -> Node3D:
	return horses[_rail_horse] if _rail_horse >= 0 and _rail_horse < horses.size() else null


func rail_index() -> int:
	return _rail_horse


## No horse is ever being led about: whatever he walks up to is ready.
func mount_ready() -> bool:
	return _leads.is_empty()


func _lead_to(index: int, to: Vector3, yaw: float, clip: String, instant: bool) -> void:
	var h: Node3D = horses[index]
	var flat: Vector3 = Vector3(to.x - h.position.x, 0.0, to.z - h.position.z)
	if instant or flat.length() < 0.05:
		h.position = to
		h.rotation.y = yaw
		_play_horse(index, clip, 1.0)
		_move_solid(h)
		_leads.erase(index)
		return
	_leads[index] = {"from": h.position, "to": to, "yaw": yaw, "t": 0.0, "dur": flat.length() / LEAD_SPEED, "clip": clip}
	h.rotation.y = atan2(-flat.z, flat.x)          # the yard horse model faces its local +X
	_play_horse(index, "horse_walk", LEAD_SPEED / Ep2HorseFrame.WALK_MPS)


func _tick_leads(delta: float) -> void:
	for index in _leads.keys():
		var l: Dictionary = _leads[index]
		if not _horse_alive(int(index)):
			_leads.erase(index)
			continue
		var h: Node3D = horses[int(index)]
		l["t"] = float(l["t"]) + delta
		var k: float = clampf(float(l["t"]) / maxf(float(l["dur"]), 0.001), 0.0, 1.0)
		h.position = (l["from"] as Vector3).lerp(l["to"] as Vector3, k)
		if k >= 1.0:
			h.rotation.y = float(l["yaw"])
			_play_horse(int(index), str(l["clip"]), 1.0)
			_move_solid(h)
			_leads.erase(index)


func _move_solid(node: Node3D) -> void:
	for entry in _solids:
		if entry[0] == node:
			(entry[1] as Array)[0] = Vector2(node.position.x, node.position.z)


func chosen_coat() -> String:
	return Ep2HorseCoat.coat_of(horses[_chosen_horse]) if _chosen_horse >= 0 and _chosen_horse < horses.size() else "brown"


func chosen_index() -> int:
	return _chosen_horse


func _tick_conversation(delta: float, quiet: bool) -> void:
	if quiet or not _conv_active: return
	_conv_wait = maxf(0.0, _conv_wait - delta)
	if _conv_wait > 0.0: return
	# the line that closes the deal is said with the saddle held out between them
	if sale != null and not _conv_queue.is_empty() and str(_conv_queue[0].get("action", "")) == "horse_deal" and not sale.ready_to_close(delta): return
	_emit_next_line()


func step(delta: float, player: Vector3, quiet: bool = false) -> void:
	if delta <= 0.0: return
	_quiet = quiet
	_talk_cd = maxf(0, _talk_cd - delta)
	prepare_patch_step()
	if work != null: work.step(delta, player)
	# Offscreen routines tick at2Hz; nearby people and animals retain full rate.
	_distant_dt += delta
	if player.distance_to(STABLE_POS) > 150.0 and _distant_dt < 0.5: return
	var dt: float = _distant_dt
	_distant_dt = 0.0
	if not quiet: _time += dt
	if not quiet and not actors.is_empty():
		_check_walked_off(player)
	_last_player = player
	_tick_conversation(dt, quiet)
	_tick_dude(dt, player, quiet)
	if not quiet: _tick_walking_horse()
	if not _leads.is_empty(): _tick_leads(dt)
	_tick_drink(dt, quiet)
	if not quiet and player.distance_to(STABLE_POS) < 65.0 and not horses.is_empty():
		_horse_sound_left -= dt
		if _horse_sound_left <= 0.0:
			var i: int = _horse_sound_index % horses.size()
			for _try in horses.size():
				if _horse_alive(i):
					break
				i = (i + 1) % horses.size()
			if _horse_alive(i):
				_sfx3d("horse_whinny" if _horse_sound_index % 3 == 0 else "horse_snort", horses[i].position + Vector3(0,1.5,0), -4.0, 55.0)
			_horse_sound_index += 1
			_horse_sound_left = 9.0 + float((_horse_sound_index * 7) % 8)
	for i in _horse_anims.size():
		if work != null and work.away() and work.has(i): continue      # out of the yard it moves in its own time
		(_horse_anims[i] as AnimationPlayer).advance(dt if not quiet else 0.0)
	# hands, feet and seat go on last, over where the horses have moved to
	var seen: bool = player.distance_to(STABLE_POS) < 90.0
	if hand != null:
		hand.step(dt, player, quiet, seen)
		_far_for = 0.0 if player.distance_to(STABLE_POS) < 140.0 else _far_for + dt
		if _far_for > 60.0: hand.resupply()
	elif actors.size() > 1: _tick_routine(1, 0.0 if quiet else dt)
	_seat_dude(dt if not quiet else 0.0, seen)
	if sale != null: sale.pose(seen)
	if work != null and (sale == null or not sale.dude_hands_full()): work.pose(dt if not quiet else 0.0, seen)
	for entry in _solids:
		var p: Vector3 = (entry[0] as Node3D).position
		(entry[1] as Array)[0] = Vector2(p.x, p.z)


## The woods can spend prebuild steps here. Live ticks retry if the extras pack arrives late.
func prepare_patch_step() -> void:
	if _patch_ready or _patch_root == null:
		return
	if not Ep2BudPatch.upgrade_step(_patch_root):
		return
	_patch_ready = true
	for row in Ep2BudPatch.PLANTS:
		if bool(row["tree"]):
			var trunk := Node3D.new()
			trunk.name = "PatchTreeTrunk"
			add_child(trunk)
			trunk.position = _patch_root.position + (row["at"] as Vector3)
			_solid(trunk, 0.34, 3.0, _ranch_props)


func _advance_folk(folk: Ep2TownFolk, delta: float) -> void:
	folk.step(delta)
	if folk.anim_player() != null: folk.anim_player().advance(delta)


func _tick_routine(index: int, delta: float) -> void:
	var folk: Ep2TownFolk = actors[index]
	var brain: Dictionary = _brains[index]
	brain["wait"] = float(brain["wait"]) - delta
	if not folk.is_walking() and float(brain["wait"]) <= 0.0:
		brain["index"] = (int(brain["index"]) + 1) % (brain["route"] as Array).size()
		folk.walk_to(brain["route"][brain["index"]], float(brain["speed"]))
		brain["wait"] = float(brain["rest"]) + 4.0
	_advance_folk(folk, delta)


## Somebody of the town calling on Dude (world), INF when nobody is: he stands and faces them, unless Lil Blunt is talking to him.
var caller: Vector3 = Vector3.INF


func _tick_dude(delta: float, player: Vector3, quiet: bool) -> void:
	if actors.is_empty(): return
	var dude: Ep2TownFolk = actors[0]
	if quiet:
		if _ride_state in ["", "to_horse"]:
			dude.stop()
			_advance_folk(dude, delta)
		return
	if sale != null and sale.tick(delta, player):
		if work != null: work.drop()
		return
	if work != null and work.tick_dude(delta, player): return
	if _ride_state in ["", "to_horse"] and (_conv_active or caller == Vector3.INF and player.distance_to(dude.position) < 3.0):
		if _ride_state == "to_horse":
			_ride_state = ""
			_ride_next = _time + 12.0
		dude.stop()
		dude.face_point(player)
		_advance_folk(dude, delta)
		return
	if _ride_state == "" and caller != Vector3.INF:
		dude.stop()
		dude.face_point(caller)
		_advance_folk(dude, delta)
		return
	match _ride_state:
		"":
			if _time >= _ride_next and rider != null and _horse_alive(0) and player.distance_to(dude.position) > 5.0:
				_ride_state = "to_horse"
				dude.hold_clip("idle")
				_walk_dude(rider.stand())
				_advance_folk(dude, delta)
			else:
				_tick_routine(0, delta)
		"to_horse":
			if dude.position.distance_to(rider.stand()) < 0.12: _begin_mount()
			elif not dude.is_walking():
				_dude_waited += delta
				if _dude_waited > 1.2: _walk_dude(rider.stand())
				_advance_folk(dude, delta)
			else:
				if hand != null and hand.crosses(dude, hand.folk.position, 0.55):
					dude.stop()
					_dude_waited = 0.0
				_advance_folk(dude, delta)
		"mount", "dismount":
			_tick_mount(dude, delta, player)
		"ride":
			if _conv_active: _tick_saddle_talk(delta, player)
			else: _tick_ride(delta, player)
			dude.anim_player().advance(delta)


## Dude to `to`, round whatever stands in between.
func _walk_dude(to: Vector3) -> void:
	_dude_waited = 0.0
	var points: Array = hand.plan(actors[0].position, to, Vector3.INF, 0) if hand != null else [to]
	actors[0].walk_path(points, DUDE_WALK)


func _begin_mount() -> void:
	if not _horse_alive(0) or rider == null:
		_ride_state = ""
		return
	var dude: Ep2TownFolk = actors[0]
	dude.stop()
	_ride_state = "mount"
	_ride_mount_t = -Ep2DudeRider.CHECK
	_ride_from = dude.position
	_ride_from_yaw = dude.rotation.y
	dude.hold_clip("idle")
	dude.play_clip("idle")
	_play_horse(0, "horse_stand", 1.0)


func _seat_position() -> Vector3:
	return horses[0].position + Basis(Vector3.UP, horses[0].rotation.y) * RIDE_ROOT


## Up into the saddle, or the same movement run backward to get down: one clock, so every hand and foot is where the last frame left it.
func _tick_mount(dude: Ep2TownFolk, delta: float, player: Vector3) -> void:
	var up: bool = _ride_state == "mount"
	# He waits with a foot in the stirrup rather than step down onto somebody.
	var landing: bool = not up and _ride_mount_t > 1.4 and _ride_mount_t - delta <= 1.4
	if not (landing and player.distance_to(rider.stand()) < 1.6):
		_ride_mount_t += delta if up else -delta
	dude._t += delta
	dude.anim_player().advance(delta)
	if up and _ride_mount_t >= Ep2DudeRider.SECONDS:
		_ride_mount_t = Ep2DudeRider.SECONDS
		dude.hold_clip(RANCH_POSE.RIDE)
		dude.play_clip(RANCH_POSE.RIDE)
		_ride_state = "ride"
		if horses[0].position.distance_to(HORSES[0][0]) < 0.3: _ride_along = -1.0      # else he got down on the way: on from there
		_ride_distance = 0.0
	elif not up and _ride_mount_t <= -Ep2DudeRider.LET_GO:
		var at: Vector3 = dude.position
		dude.place(at)
		dude.position.y = dude.sole_fix()
		dude.facing = dude.rotation.y
		_ride_state = ""
		_ride_next = _time + _rng.randf_range(60.0, 90.0)
		_brains[0]["wait"] = 2.0


## Everything of Dude's that touches the horse, after the horse has moved.
func _seat_dude(delta: float, seen: bool) -> void:
	if rider == null: return
	var dude: Ep2TownFolk = actors[0]
	var clock: float = _ride_mount_t
	var weight: float = 1.0
	match _ride_state:
		"mount":
			weight = smoothstep(-Ep2DudeRider.CHECK, -Ep2DudeRider.CHECK + 0.55, clock)
			var root: Vector3 = rider.root_at(clock, _seat_position())
			dude.position = _ride_from.lerp(root, weight) if clock < 0.0 else root
			if clock < 1.32: dude.position.y = _ride_from.y
			dude.rotation.y = lerp_angle(_ride_from_yaw, rider.yaw_at(clock), weight)
		"dismount":
			weight = smoothstep(-Ep2DudeRider.LET_GO, 0.0, clock)
			clock = maxf(clock, 0.0)
			dude.position = rider.root_at(clock, _seat_position())
			dude.position.y = maxf(dude.position.y, dude.sole_fix())
			dude.rotation.y = rider.yaw_at(clock)
		"ride":
			dude.position = _seat_position()
			dude.rotation.y = rider.yaw_at(clock)
		_:
			weight = 0.0
	var walking: bool = _ride_state == "ride" and (_horse_anims[0] as AnimationPlayer).current_animation == "horse_walk"
	_ride_sway = move_toward(_ride_sway, 1.0 if walking else 0.0, delta * 1.6)
	if _dude_gesture != null:
		_dude_gesture.mounted = _ride_state == "ride"
		_dude_gesture.occupied = _ride_state in ["mount", "dismount"] or sale != null and sale.dude_hands_full() or work != null and work.hands_full()
	rider.attend = move_toward(rider.attend, 1.0 if _conv_active and _ride_state == "ride" else 0.0, delta / 0.7)
	rider.attend_at = _last_player
	if weight > 0.0:
		dude.facing = dude.rotation.y
		if seen and delta > 0.0:
			var ap: AnimationPlayer = _horse_anims[0]
			rider.pose(clock, weight, TAU * ap.current_animation_position / maxf(ap.current_animation_length, 0.01), _ride_sway, _ride_turning)
	if seen: rider.draw_reins(smoothstep(2.6, 3.05, clock) if weight > 0.0 else 0.0)


func _ride_course() -> PackedVector2Array:
	if _ride_line.is_empty():
		var curve := Curve2D.new()
		for i in RIDE_LINE.size():
			var before: Vector2 = RIDE_LINE[maxi(i - 1, 0)]
			var after: Vector2 = RIDE_LINE[mini(i + 1, RIDE_LINE.size() - 1)]
			var pull: Vector2 = (after - before) / 6.0
			curve.add_point(RIDE_LINE[i], -pull, pull)
		curve.bake_interval = 0.1
		_ride_line = curve.get_baked_points()
	return _ride_line


## The horse is steered: it walks where it faces and turns no faster than a horse does. It backs off the rail, follows the line round
## the yard, and stops where it started.
func _tick_ride(delta: float, player: Vector3) -> void:
	var horse: Node3D = horses[0]
	var home: Vector3 = HORSES[0][0]
	var home_yaw: float = float(HORSES[0][1])
	var nose: Vector3 = Basis(Vector3.UP, horse.rotation.y).x
	var line: PackedVector2Array = _ride_course()
	var length: float = (line.size() - 1) * 0.1
	var at: Vector3 = horse.position
	var yaw: float = horse.rotation.y
	var speed: float = 0.0
	if _ride_along < 0.0:
		at -= nose * BACK_SPEED * delta
		speed = -BACK_SPEED
		if at.x >= BACKED_TO: _ride_along = 0.0
	elif _ride_along >= length - 0.12:
		# on his mark: the last hand's breadth and degrees come square with the final steps
		at = horse.position.move_toward(home, 0.25 * delta)
		yaw = rotate_toward(yaw, home_yaw, deg_to_rad(20.0) * delta)
		if at.distance_to(home) < 0.004 and absf(wrapf(yaw - home_yaw, -PI, PI)) < 0.004:
			horse.position = home
			horse.rotation.y = home_yaw
			_begin_dismount()
			return
		speed = 0.35
	else:
		var here := Vector2(at.x, at.z)
		var i: int = int(_ride_along / 0.1)
		while i < line.size() - 1 and line[i + 1].distance_to(here) <= line[i].distance_to(here): i += 1
		_ride_along = maxf(_ride_along, i * 0.1)
		var ahead: int = i + int(RIDE_AHEAD / 0.1)
		var carrot: Vector2 = line[mini(ahead, line.size() - 1)]
		if ahead >= line.size(): carrot += (line[-1] - line[-2]).normalized() * (ahead - line.size() + 1) * 0.1
		var want: float = atan2(-(carrot.y - here.y), carrot.x - here.x)
		var err: float = wrapf(want - yaw, -PI, PI)
		var turn: float = clampf(err * 2.4, -RIDE_TURN, RIDE_TURN)
		_ride_turning = lerpf(_ride_turning, turn, minf(1.0, delta * 4.0))
		yaw += clampf(turn * delta, -absf(err), absf(err))
		speed = RIDE_SPEED * clampf(cos(err), 0.35, 1.0)
		at += Basis(Vector3.UP, yaw).x * speed * delta
	if _ride_blocked(at, player):
		_play_horse(0, "horse_stand", 1.0)
		_ride_turning = move_toward(_ride_turning, 0.0, delta)
		return
	_play_horse(0, "horse_walk", speed / Ep2HorseFrame.WALK_MPS)
	_ride_distance += at.distance_to(horse.position)
	horse.position = at
	horse.rotation.y = yaw


## He reins in to talk. If Lil Blunt is behind his shoulder the horse steps round on the spot, where there is room for it.
func _tick_saddle_talk(delta: float, player: Vector3) -> void:
	var horse: Node3D = horses[0]
	_ride_turning = move_toward(_ride_turning, 0.0, delta)
	var to: Vector3 = player - horse.position
	var off: float = wrapf(atan2(to.x, to.z) - (horse.rotation.y + HORSE_FORWARD_YAW), -PI, PI)
	var over: float = absf(off) - SADDLE_TURN
	if over <= 0.0 or not _room_to_turn(player):
		_play_horse(0, "horse_stand", 1.0)
		return
	horse.rotation.y += signf(off) * minf(over, SADDLE_TURN_RATE * delta)
	_play_horse(0, "horse_walk", 0.6)


func _room_to_turn(player: Vector3) -> bool:
	var at: Vector3 = horses[0].position
	if _ride_along < 0.0 or _ride_along >= (_ride_course().size() - 1) * 0.1 - 1.5 or player.distance_to(at) < 2.0: return false
	if actors.size() > 1 and actors[1].position.distance_to(at) < 2.2: return false
	for i in range(1, horses.size()):
		if horses[i].visible and horses[i].position.distance_to(at) < 2.6: return false
	return at.x > -22.9 + 0.8 and at.x < -5.1 and at.z > 1206.4 and at.z < 1237.6 \
		and not (at.x > -24.4 and at.x < -14.6 and at.z > 1217.4 and at.z < 1226.6)


func _ride_blocked(candidate: Vector3, player: Vector3) -> bool:
	if player.distance_to(candidate) < 2.6 or player.distance_to(horses[0].position) < 2.2: return true
	if actors.size() > 1 and actors[1].position.distance_to(candidate) < 2.0:
		# only for a man in front of him or beside: he does not wait for one he has passed
		if (actors[1].position - candidate).dot(Basis(Vector3.UP, horses[0].rotation.y).x) > -0.4: return true
	for i in range(1, horses.size()):
		if horses[i].visible and horses[i].position.distance_to(candidate) < 1.85: return true
	if candidate.x < -22.9 or candidate.x > -5.1 or candidate.z < 1205.1 or candidate.z > 1238.9: return true
	# The barn footprint, expanded by the horse's shoulder.
	if candidate.x > -23.7 and candidate.x < -15.3 and candidate.z > 1218.1 and candidate.z < 1225.9: return true
	return false


func _begin_dismount() -> void:
	_play_horse(0, "horse_stand", 1.0)
	_ride_state = "dismount"
	_ride_mount_t = Ep2DudeRider.SECONDS
	_ride_turning = 0.0
	actors[0].hold_clip("idle")
	actors[0].play_clip("idle")


func _play_horse(index: int, clip: String, speed: float, blend: float = 0.3) -> void:
	if index < 0 or index >= _horse_anims.size(): return
	if not _horse_alive(index): return
	var ap: AnimationPlayer = _horse_anims[index]
	if not ap.has_animation(clip): return
	ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if ap.current_animation != clip or not ap.is_playing(): ap.play(clip, blend if ap.is_playing() and blend > 0.0 else -1.0)
	ap.speed_scale = speed


func _horse_alive(index: int) -> bool:
	if index < 0 or index >= horses.size():
		return false
	var horse: Node3D = horses[index]
	return is_instance_valid(horse) and not _dead_horses.has(horse.get_instance_id())


func _tick_walking_horse() -> void:
	for horse in horses:
		if horse.name != WALKING_HORSE: continue
		if _dead_horses.has(horse.get_instance_id()): return
		var walker: int = horses.find(horse)
		if walker == _rail_horse or _leads.has(walker) or walker == _chosen_horse or _bolted(horse): return     # led to the rail: it stands there now
		# up the lane, about, down the lane, about
		var leg: float = 4.0 / WALKER_SPEED + WALKER_TURN
		var t: float = fposmod(_time, leg * 2.0)
		var out: bool = t < leg
		var into: float = fposmod(t, leg)
		var k: float = minf(into * WALKER_SPEED / 4.0, 1.0)
		horse.position.z = 1233.0 + 4.0 * (k if out else 1.0 - k)
		var about: float = smoothstep(0.0, 1.0, (into - 4.0 / WALKER_SPEED) / WALKER_TURN)
		horse.rotation.y = (-PI * 0.5 if out else PI * 0.5) + PI * about
		return


func _tick_drink(delta: float, quiet: bool) -> void:
	if quiet or horses.size() < 8: return
	for i in _necks: _tick_neck(int(i), delta)
	if _drink_left > 0.0:
		_drink_left -= delta
		if _drink_left <= 0.0:
			_drink_next = _time + 9.0 + float(_drink_cycle % 3) * 3.0
		return
	if _time < _drink_next: return
	_drink_cycle += 1
	var pick: int = DRINKERS[_drink_cycle % 2]
	if not _can_drink(pick):
		pick = DRINKERS[(_drink_cycle + 1) % 2]
	if not _can_drink(pick):
		return
	_drink_horse = pick
	_drink_left = DRINK_SECONDS


func _can_drink(i: int) -> bool:
	return _horse_alive(i) and i != _rail_horse and not is_taken(i) and not _leads.has(i) and not _bolted(horses[i])


## Head down while it is this horse's turn, up when it is over, mounted or shot; each swallow rings the water.
func _tick_neck(i: int, delta: float) -> void:
	var neck: Ep2HorseTroughNeck = _necks[i]
	var drinking: bool = i == _drink_horse and _drink_left > NECK_UP and _can_drink(i)
	neck.weight = move_toward(neck.weight, 1.0 if drinking else 0.0, delta / (NECK_DOWN if drinking else NECK_UP))
	if neck.weight < 1.0:
		neck.clock = 0.0
		return
	var before: int = int(neck.clock / SIP_EVERY)
	var first: bool = neck.clock == 0.0
	neck.clock += delta
	if first: _sfx3d("water_trough", TROUGH_POS + Vector3(0, 0.6, 0), -19.0, 20.0)
	if first or int(neck.clock / SIP_EVERY) != before:
		_ripples.water_y = to_global(TROUGH_POS).y + TROUGH_WATER
		_ripples.touch(horses[i].to_global(Vector3(DRINK_REACH, 0.0, 0.0)), 0.3)


func _sound(id: String) -> AudioStream:
	if _sounds.has(id): return _sounds[id]
	var stream: AudioStream = null
	for pattern in ["res://src/assets/sounds/%s.ogg", "res://src/assets/sounds/%s.mp3", "res://src/assets/sounds/%s.wav",
		"res://src/episode2/assets/audio/%s.wav", "res://src/episode2/assets/audio/%s.mp3", "res://src/episode2/assets/audio/%s.ogg",
		"res://src/episode2/extras/audio/horse/falls/%s.wav"]:
		var path: String = (pattern as String) % id
		if ResourceLoader.exists(path):
			stream = load(path)
			break
	_sounds[id] = stream
	return stream


func _sfx3d(id: String, at: Vector3, db: float, max_distance: float) -> void:
	var stream: AudioStream = _sound(id)
	if stream == null: return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = "SFX"
	player.volume_db = db
	player.unit_size = 4.0
	player.max_distance = max_distance
	add_child(player)
	player.position = at
	player.play()
	player.finished.connect(player.queue_free)


## Serialize the live yard for the woods-to-town handoff, including an in-flight
## conversation, referral/sale state, chores and the riding performance.
func snapshot() -> Dictionary:
	var people: Array = []
	for i in actors.size():
		var f: Ep2TownFolk = actors[i]
		people.append({"pos": f.position, "sole_fix": f.sole_fix(), "facing": f.facing, "walking": f.is_walking(), "goal": f._goal,
			"clip": f.current_clip(), "phase": f.anim_player().current_animation_position,
			"index": _brains[i]["index"], "wait": _brains[i]["wait"]})
	var horse_state: Array = []
	for i in horses.size():
		if _leads.has(i):          # a horse being led is saved where it is going, so a load never leaves it mid-yard
			var l: Dictionary = _leads[i]
			horse_state.append({"pos": l["to"], "yaw": l["yaw"], "clip": l["clip"], "speed": 1.0})
			continue
		if work != null and work.has(i):      # the save knows whether it is out; anywhere else it is on its own ground
			horse_state.append({"pos": HORSES[i][0], "yaw": HORSES[i][1], "clip": HORSES[i][2], "speed": 1.0})
			continue
		horse_state.append({"pos": horses[i].position, "yaw": horses[i].rotation.y,
			"clip": (_horse_anims[i] as AnimationPlayer).current_animation,
			"speed": (_horse_anims[i] as AnimationPlayer).speed_scale})
	return {"time": _time, "talk_cd": _talk_cd, "people": people,
		"horse_phases": _horse_anims.map(func(ap): return ap.current_animation_position), "horse_state": horse_state,
		"patch_told": _patch_told, "greeted": _greeted, "referred": _referred, "horse_deal_done": _horse_deal_done,
		"deal_paid": _deal_paid, "deal_credit": _deal_credit, "horse_followup": _horse_followup_said,
		"bud_packs_sold": _bud_packs_sold, "chosen_horse": _chosen_horse, "rail_horse": _rail_horse, "auto_armed": _auto_armed,
		"conversation": {"active": _conv_active, "queue": _conv_queue.duplicate(true), "current": _conv_current.duplicate(true), "wait": _conv_wait},
		"ride": {"state": _ride_state, "next": _ride_next, "along": _ride_along, "sway": _ride_sway, "turning": _ride_turning,
			"mount_t": _ride_mount_t, "from": _ride_from, "from_yaw": _ride_from_yaw, "distance": _ride_distance},
		"chore": {"hand": hand.snapshot() if hand != null else {}, "brush_strokes": brush_strokes, "bales": hay_bales_moved}, "taken": _taken,
		"saddle": sale.snapshot() if sale != null else {},
		"drink": {"next": _drink_next, "left": _drink_left, "horse": _drink_horse, "cycle": _drink_cycle,
			"necks": DRINKERS.map(func(i): return [_necks[i].weight, _necks[i].clock] if _necks.has(i) else [0.0, 0.0])}, "rng_state": _rng.state}


## Restore a same-build yard without replaying captions or repeating a grant or
## debit. The current caption simply finishes its remaining reading time.
func restore(data: Dictionary) -> void:
	_time = float(data.get("time", 0.0))
	_talk_cd = float(data.get("talk_cd", 0.0))
	_patch_told = bool(data.get("patch_told", false))
	_greeted = bool(data.get("greeted", false))
	_referred = bool(data.get("referred", false))
	_horse_deal_done = bool(data.get("horse_deal_done", false))
	_deal_paid = int(data.get("deal_paid", 0))
	_deal_credit = int(data.get("deal_credit", 0))
	_horse_followup_said = bool(data.get("horse_followup", false))
	_bud_packs_sold = int(data.get("bud_packs_sold", 0))
	_chosen_horse = int(data.get("chosen_horse", RAIL))
	if _chosen_horse <= 0: _chosen_horse = RAIL
	_rail_horse = int(data.get("rail_horse", RAIL))
	_taken = int(data.get("taken", -1))
	_leads.clear()
	_auto_armed = bool(data.get("auto_armed", true))
	_rng.state = int(data.get("rng_state", _rng.state))
	var conversation: Dictionary = data.get("conversation", {})
	_conv_active = bool(conversation.get("active", false))
	_conv_queue = (conversation.get("queue", []) as Array).duplicate(true)
	_conv_current = (conversation.get("current", {}) as Dictionary).duplicate(true)
	_conv_wait = float(conversation.get("wait", 0.0))
	var people: Array = data.get("people", [])
	for i in mini(actors.size(), people.size()):
		var row: Dictionary = people[i]
		var f: Ep2TownFolk = actors[i]
		f.place(row.get("pos", DUDE_PATH[0] if i == 0 else ASSISTANT_PATH[0]))
		f.carry_sole_fix(float(row.get("sole_fix", 0.0)))
		f.face_yaw(float(row.get("facing", PI * 0.5)))
		f.rotation.y = f.facing
		_brains[i]["index"] = int(row.get("index", 0))
		_brains[i]["wait"] = float(row.get("wait", 0.0))
		if row.get("walking", false): f.walk_to(row["goal"], float(_brains[i]["speed"]))
		f.step(0.0)
		f.clip_blend = 0.0
		f.play_clip(str(row.get("clip", "idle")))
		f.anim_player().seek(float(row.get("phase", 0.0)), true)
	var horse_state: Array = data.get("horse_state", [])
	for i in mini(horse_state.size(), horses.size()):
		var row: Dictionary = horse_state[i]
		horses[i].position = row.get("pos", HORSES[i][0])
		horses[i].rotation.y = float(row.get("yaw", float(HORSES[i][1])))
		_play_horse(i, str(row.get("clip", str(HORSES[i][2]))), float(row.get("speed", 1.0)), 0.0)
		_move_solid(horses[i])
	var phases: Array = data.get("horse_phases", [])
	for i in mini(phases.size(), _horse_anims.size()):
		(_horse_anims[i] as AnimationPlayer).seek(float(phases[i]), true)
	_rail_horse = _chosen_horse                                # G7: the horse he picked is the one he rides, where it stands
	_tick_walking_horse()
	var ride: Dictionary = data.get("ride", {})
	_ride_state = str(ride.get("state", ""))
	_ride_next = float(ride.get("next", 62.0))
	_ride_along = float(ride.get("along", -1.0))
	_ride_sway = float(ride.get("sway", 0.0))
	_ride_turning = float(ride.get("turning", 0.0))
	_ride_mount_t = float(ride.get("mount_t", 0.0))
	_ride_from = ride.get("from", Vector3.ZERO)
	_ride_from_yaw = float(ride.get("from_yaw", 0.0))
	_ride_distance = float(ride.get("distance", 0.0))
	if _ride_state != "" and (rider == null or not _horse_alive(0)): _ride_state = ""
	if _ride_state != "":
		var dude: Ep2TownFolk = actors[0]
		dude.stop()
		dude.hold_clip(RANCH_POSE.RIDE if _ride_state == "ride" else "idle")
		dude.play_clip(RANCH_POSE.RIDE if _ride_state == "ride" else "idle")
		dude.anim_player().seek(float((people[0] as Dictionary).get("phase", 0.0)) if not people.is_empty() else 0.0, true)
		if _ride_state == "to_horse": _walk_dude(rider.stand())
		_seat_dude(0.0001, true)
	var chore: Dictionary = data.get("chore", {})
	brush_strokes = int(chore.get("brush_strokes", 0))
	hay_bales_moved = int(chore.get("bales", 0))
	if hand != null: hand.restore(chore.get("hand", {}))
	if sale != null: sale.restore(data.get("saddle", {}))
	if work != null: work.settle()
	for f in actors: f.clip_blend = CLIP_BLEND
	var drink: Dictionary = data.get("drink", {})
	_drink_next = float(drink.get("next", 16.0))
	_drink_left = float(drink.get("left", 0.0))
	_drink_horse = int(drink.get("horse", 5))
	_drink_cycle = int(drink.get("cycle", 0))
	var bent: Array = drink.get("necks", [])
	for k in mini(bent.size(), DRINKERS.size()):
		if not _necks.has(DRINKERS[k]): continue
		_necks[DRINKERS[k]].weight = float(bent[k][0])
		_necks[DRINKERS[k]].clock = float(bent[k][1])
	for entry in _solids:
		var p: Vector3 = (entry[0] as Node3D).position
		(entry[1] as Array)[0] = Vector2(p.x, p.z)
