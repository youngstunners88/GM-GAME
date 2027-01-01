class_name Ep2GrandHotel
extends Node3D

const PIECE := "Bldg_F"
const PROPS_GLB := "res://src/episode2/extras/town/grand_hotel_props.glb"
const AUDIO := "res://src/episode2/extras/audio/town/"
const PEOPLE := "res://src/episode2/extras/people/"
## The price of a night (BTC) - Q-J4 default.
const ROOM_BTC := 2
const HOST_BTC := 1
const ALL_HOSTS := 3
const HOST_NAMES := ["Garnet", "Peacock", "Violet"]
## Shared with the dedicated --hotel-refit geometry. 14 going treads, then the 15th riser to the landing.
const REFIT_GLB := "res://src/episode2/extras/town/grand_hotel_refit.glb"
const POSTER_ART := "res://src/episode2/extras/town/grand_hotel_lexy.jpg"
const FLOOR_UP := 3.6
const STAIR_AT := Vector3(2.95, 0.0, -1.25)
const STAIR_X := Vector2(2.10, 3.86)
const STAIR_Z := Vector2(-4.64, STAIR_AT.z)
const STAIR_RISERS := 15
const STAIR_GOING := (STAIR_Z.y - STAIR_Z.x) / float(STAIR_RISERS - 1)
const WELL_FRONT_Z := -2.24
const PARTITION_Z := -6.0
const DOOR_A_X := -1.9                            # Room 1, the parlour: open but for a night
const DOOR_B_X := 2.95                            # Room 2 (his, once paid)
const DOOR_HALF := 0.46
const PARLOUR_DOOR_OPEN := -PI * 0.465             # Room 1's leaf swung into the parlour off its right-hand jamb, its face to the doorway
const PARLOUR_DOOR_PROUD := 0.09                  # its hinge stands this far off the partition's middle while open: clear of the wall
const IW := 3.86                                  # the walls' inner faces (x = +-IW, z = -0.14 .. -8.86)
const DESK_AT := Vector3(-1.3, 0.0, -6.6)         # Hotel_Desk (2.4 x 0.7, key board behind)
const CUSTOMER := Vector3(-1.3, 0.0, -5.75)       # where a guest stands at the desk
const LOUNGE_AT := Vector3(-2.7, 0.0, -2.4)
## The three upper windows he circled (x of each window's middle): tall sashes, sill at SILL_Y (0.83 m over the floor), middle at WINDOW_Y.
## Each woman stands a step back from hers, showing from the waist up.
const WINDOWS: Array = [-2.9, 0.0, 2.9]
const WOMAN_Z := -0.3
## A low carpeted window step under each woman (a window seat's riser): with it she leans on the sill with her head and shoulders in the
## open sash, so from the street she reads as a person at the window, not a head at its bottom edge.
const WINDOW_STEP := 0.22
const SILL_Y := 4.425
const WINDOW_Y := 5.375
## [model, height, plume tint, holds a fan]
const WOMEN: Array = [
	["townswoman_lady", 1.66, Color(0.86, 0.12, 0.30), true],
	["townswoman_dressmaker", 1.64, Color(0.48, 0.16, 0.66), false],
	["townswoman_lady", 1.64, Color(0.10, 0.62, 0.60), false],
]
## The approved Meshy window cast carries its own hair and costume silhouettes. All three are
## mounted together; the shipped fallback art stays usable if the streamed cast is incomplete.
const WINDOW_CAST: Array[String] = ["hotel_window_garnet", "hotel_window_peacock", "hotel_window_violet"]
const CAST_Z := -0.42
const DOORMAN_AT := Vector3(1.3, 0.44, 0.75)
const CLERK_MODEL := "hotel_receptionist"
const CLERK_HEIGHT := 1.68
const CLERK_AT := Vector3(-1.0, 0.0, -7.3)
## Room 2's furniture (GLB groups in PROPS_GLB), local positions and yaw. The room is x 0.06..3.86, z -6.06..-8.86, its door at x 2.95:
## the bed's head against the back wall, the washstand, the lamp on it, the trunk and a chair along the wall between the rooms, and a
## clear way from the door round the bed's foot to its side (BED_SPOT).
const ROOM_PROPS: Array = [
	["Bed", Vector3(2.6, FLOOR_UP, -7.83), 0.0],
	["Washstand", Vector3(0.4, FLOOR_UP, -7.3), PI * 0.5],
	["Lamp", Vector3(0.4, FLOOR_UP + 0.82, -7.62), 0.0],
	["Trunk", Vector3(0.55, FLOOR_UP, -8.4), PI * 0.5],
	["Chair", Vector3(0.55, FLOOR_UP, -6.4), PI * 0.5],
]
## The bed stands a little lower than the kit's, so whoever sits on its side has her feet near the floor.
const BED_SCALE := Vector3(1.0, 0.87, 1.0)
const QUILT_TOP := 0.67 * 0.87
const MATTRESS_MID := Vector3(2.6, FLOOR_UP + QUILT_TOP * 0.5, -7.83)      # the bed down to the floor, as a skirt meets it
const MATTRESS_HALF := Vector3(0.725, QUILT_TOP * 0.5, 1.0)
## Their footprints for collision: [local position, radius].
const ROOM_SOLIDS: Array = [
	[Vector3(2.6, 0, -7.38), 0.72], [Vector3(2.6, 0, -8.3), 0.72], [Vector3(0.4, 0, -7.3), 0.5], [Vector3(0.55, 0, -8.4), 0.5],
	[Vector3(0.55, 0, -6.4), 0.3],
]
const BED_SPOT := Vector3(1.45, FLOOR_UP, -7.5)   # where he stands to lie down (the bed's side)
## Noticing him: within this of a window, out front (local z > 0), and looking at the building (his view within NOTICE_CONE of it).
const NOTICE_R := 25.0
const NOTICE_CONE := deg_to_rad(55.0)
const CALL_COOLDOWN := Vector2(9.0, 15.0)         # one woman's gap between calls (random in this range)
const ANY_CALL_GAP := 2.6                         # at least this between any two women's calls
const TRACK_R := 32.0
const WOMAN_LINES: Array = [
	["hotel_w0_a", "hotel_w0_b", "hotel_w0_c"],
	["hotel_w1_a", "hotel_w1_b", "hotel_w1_c"],
	["hotel_w2_a", "hotel_w2_b", "hotel_w2_c"],
]
## What each says when he comes up the stairs to her floor: once per visit upstairs, another line each visit.
const WOMAN_UP_LINES: Array = [
	["hotel_w0_up", "hotel_w0_up_2", "hotel_w0_up_3", "hotel_w0_up_4"],
	["hotel_w1_up", "hotel_w1_up_2", "hotel_w1_up_3", "hotel_w1_up_4"],
	["hotel_w2_up", "hotel_w2_up_2", "hotel_w2_up_3", "hotel_w2_up_4"],
]
## What the one who is handed the Bitcoin says as she puts it away.
const WOMAN_PAID_LINES: Array = ["hotel_w0_paid", "hotel_w1_paid", "hotel_w2_paid"]
## What the one nearest the pillows says as she pats the bed.
const WOMAN_PAT_LINES: Array = ["hotel_w0_pat", "hotel_w1_pat", "hotel_w2_pat"]
const PAT_AGAIN := 11.0                           # s before she pats it again
const LATE_GUEST := 25.0                          # s the first waits on the bed for the others before she asks him all the same
const PAT_HEARD := 2.6                            # s of her invitation before his coming to the bed counts as an answer
const CLERK_GREET := "hotel_clerk_greet"
const CLERK_GREETS: Array = [CLERK_GREET, "hotel_clerk_greet_2", "hotel_clerk_greet_3"]
const CLERK_PAID := "hotel_clerk_paid"
const CLERK_SHORT := "hotel_clerk_short"
const DOORMAN_LINE := "hotel_doorman"
## What the doorman says as a guest comes up to the door, and as he walks out (each list turns over, visit by visit).
const DOOR_WELCOMES: Array = [DOORMAN_LINE, "hotel_doorman_again"]
const DOOR_FAREWELLS: Array = ["hotel_doorman_bye", "hotel_doorman_bye_again"]
## He welcomes a guest who has stepped onto the porch this close to the doorway's middle, and may do so again once the guest has gone off.
const DOOR_GREET_R := 2.3
const DOOR_FORGET_R := 6.0
const DOOR_LINE_WAIT := 5.0                       # a door line held back by another speaker is dropped after this
## The receptionist and the doorman carry over the room: a wide unit size, and a cap that keeps their loud masters under 0 dBFS.
const HOUSE_VOICE_UNIT := 10.0
const HOUSE_VOICE_MAX_DB := 2.0
const HOUSE_HEARD_M := 14.0

const PARLOUR_GIRLS: Array = [
	# [model, name, height, local position, yaw]
	["hotel_scarlett", "Scarlett", 1.68, Vector3(-1.55, FLOOR_UP, -7.45), -0.15],   # framed in the doorway, seen from the corridor
	["hotel_daisy", "Daisy", 1.64, Vector3(-3.1, FLOOR_UP, -7.25), 0.7],
]
## Per girl: the spot she strolls to and back from, and the speed she strolls at.
const GIRL_STROLL: Array = [
	[Vector3(-0.95, FLOOR_UP, -7.0), 0.72],
	[Vector3(-2.75, FLOOR_UP, -6.8), 0.8],
]
const LADY_PACE := 0.85                                 # m/s the women's walk is built for
const GIRL_IDLE_GAP := Vector2(6.0, 11.0)               # s between one girl's idle variations
const GIRL_STROLL_GAP := Vector2(11.0, 19.0)            # s between her strolls
const GIRL_ROOM := 0.95                                 # m kept between a stroll's end and Lil Blunt
const GIRL_TURN_START := deg_to_rad(38.0)               # further round than a turned head: she steps
const GIRL_TURN_DONE := deg_to_rad(6.0)
const SETTEE_AT := Vector3(-2.3, FLOOR_UP, -8.05)
const WAKE_AT := Vector3(-3.35, FLOOR_UP, -6.5)         # where he stands after the moment in the parlour, clear of the doorway
const NIGHT_STAND := Vector3(-2.35, FLOOR_UP, -7.2)     # where he watches the parlour's door shut on them
const DAISY_WAKES := Vector3(-2.35, FLOOR_UP, -6.95)
const COMPANY_SPOT := Vector3(-1.9, FLOOR_UP, -6.45)    # just inside Room 1's door
const PARLOUR_HELLO_R := 3.2                            # how near Room 1's door the girls notice him upstairs
const SCARLETT_HELLO := "hotel_scarlett_hello"
const SCARLETT_HELLOS: Array = [SCARLETT_HELLO, "hotel_scarlett_hello_2", "hotel_scarlett_hello_3"]
const DAISY_HELLO := "hotel_daisy_hello"
const DAISY_HELLOS: Array = [DAISY_HELLO, "hotel_daisy_hello_2", "hotel_daisy_hello_3"]
const SCARLETT_OFFER := "hotel_scarlett_offer"
const SCARLETT_OFFERS: Array = [SCARLETT_OFFER, "hotel_scarlett_offer_2", "hotel_scarlett_offer_3"]
const SCARLETT_SHORT := "hotel_scarlett_short"
const DAISY_PAID := "hotel_daisy_paid"
const DAISY_AFTER := "hotel_daisy_after"
const SCARLETT_AFTER := "hotel_scarlett_after"
const SCARLETT_AFTERS: Array = [SCARLETT_AFTER, "hotel_scarlett_after_2", "hotel_scarlett_after_3"]
## The receptionist's reveal when the deal came after Rich's (the line is the only place the game says what the girls' favour is).
const CLERK_SECRET := "hotel_clerk_secret"

## Set by the town: whose head Lil Blunt's own remarks come from, and the way round what stands in the street.
var town: Node = null
var street: Callable
var bath: Ep2BathTrip = Ep2BathTrip.new()
var _pat_wait: float = 0.0
var _pat_since: float = -1.0                      # s since she first patted the bed, -1 before
var _alone_t: float = 0.0
var _called_ladies: bool = false

signal company_revealed_here(rounds: int)
signal foreground_call_started

var women: Array = []                             # [{folk, look, window, cd, gesture}]
var doorman: Ep2TownFolk = null
var clerk: Ep2TownFolk = null
var door_b: Node3D = null
var door_a: Node3D = null
## Nights paid and not yet slept (a night is ROOM_BTC); the room's door stands open while one is paid or he is inside.
var invited: Array[int] = []
## One Ep2HotelGuest per window woman: the walk to Room 2 with whoever he chose, and back.
var guests: Array = []
var nights_paid: int = 0
var nights_slept: int = 0
var calls_made: int = 0
var level: int = 0                                # 0 the street / lobby, 1 the upper floor (the stair decides)
var _xf: Transform3D = Transform3D.IDENTITY
var _inv: Transform3D = Transform3D.IDENTITY
var _pending: Array = []
var _door_open: float = 0.0
var _night_in: String = ""                         # the room a night is on in: "A" (parlour), "B" (Room 2) or ""
var _night_shut: float = 0.0                       # how far that room's door has been shut on the night, 0..1
var _parlour_shut: float = 0.0                     # 0 = Room 1's door standing open in the doorway, 1 = shut
var _voice_left: float = 0.0                       # s of whatever line was spoken last in the house
var _lamp_nodes: Array = []                        # [light, its energy] upstairs: what goes out for a night
var _any_call: float = 0.0
var _call_voice_left: float = 0.0
var _door_side: int = 0
var _door_look: Ep2HeadTrack = null
var window_cast_ready: bool = false
var _stair_x: float = STAIR_X.x
var _stair_span: Vector2 = STAIR_Z
var _well_front: float = WELL_FRONT_Z
var _old_stairs: bool = false
var door_arrivals: int = 0
var door_departures: int = 0
var _clerk_greeted: bool = false
var _clerk_look: Ep2HeadTrack = null
var _clerk_talk: float = 0.0                       # seconds of the receptionist's current line left
var _door_welcomed: bool = false
var _door_due: Array = []                          # [line id, seconds it may still wait]
var _look_yaw: float = 0.0
var _listener: Vector3 = Vector3.INF               # where Lil Blunt was at the last tick
var _rng := RandomNumberGenerator.new()
var _audio: AudioStreamPlayer3D = null
var _bell: AudioStreamPlayer3D = null
var _desk_voice: AudioStreamPlayer3D = null
var _door_voice: AudioStreamPlayer3D = null
var _up_called: Array[int] = []  # each host gets one call per visit
## Ids of the spoken lines played so far, oldest first (tests and captures read it).
var lines_said: Array = []
var _to_wash: Array = []                            # the window women who go to the bathhouse once the light is back
## Scarlett and Daisy ([{folk, name, voice}]), the armory state the deal is written to (set by the town), their queued lines.
var girls: Array = []
var armory: Ep2ArmoryState = null
var _heard: Dictionary = {}                        # lines heard per pool, before the town binds the run's own record
var _say_queue: Array = []
var _say_t: float = 0.0
var _parlour_hello: bool = false                  # they said hello this visit upstairs
var _offer_said: bool = false
var _was_upstairs_after_deal: bool = false
var _upper_walls: Array = []
var _ground_walls: Array = []


## Add the hotel's room furniture, room doors and lamps to `parent`; null when the streamed kit is not the one drawn (the fallback kit's
## Bldg_F is still the shut RESERVE front). `props_out` gets the lobby's collision circles (the street's prop list).
static func can_build(kit: Node3D) -> bool:
	return kit != null and kit.find_child("GHotel_Upper", true, false) != null and not Ep2GoldTown.entry(PIECE).is_empty()


static func build(parent: Node3D, kit: Node3D, props_out: Array) -> Ep2GrandHotel:
	if not can_build(kit):
		return null
	var h := Ep2GrandHotel.new()
	Ep2Slice.hold()
	build_sliced(parent, kit, props_out, h)
	Ep2Slice.release()
	return h


## The same build into `h`, pausing between its parts.
static func build_sliced(parent: Node3D, kit: Node3D, props_out: Array, h: Ep2GrandHotel) -> void:
	h.name = "GrandHotel"
	h._xf = Ep2GoldTown.building_xform(Ep2GoldTown.entry(PIECE))
	h._inv = h._xf.affine_inverse()
	parent.add_child(h)
	h.transform = h._xf
	h._rng.seed = 1214
	var fit: Node3D
	await Ep2Slice.warm(REFIT_GLB)
	if ResourceLoader.exists(REFIT_GLB):
		fit = (load(REFIT_GLB) as PackedScene).instantiate() as Node3D
	else:
		# A stale local extras pack still gets the original playable hotel.
		h._old_stairs = true
		h._stair_x = 2.35
		h._stair_span = Vector2(-5.3, -0.90)
		h._well_front = -1.89
		fit = (kit.find_child("GHotel_Upper", true, false) as Node3D).duplicate() as Node3D
		var old := kit.find_child("Hotel_Stairs", true, false) as Node3D
		if old != null:
			var steps := old.duplicate() as Node3D
			steps.position = Vector3(2.95, 0.0, h._stair_span.y)
			fit.add_child(steps)
	fit.name = "StairsAndLanding"
	h.add_child(fit)
	Ep2GoldTown._texture_dark_wood(fit)
	var planks: StandardMaterial3D = Ep2GoldTown._tex_mat("", Color(0.67, 0.51, 0.36), 1.4, Ep2GoldTown.TIMBER_TEX)
	for node in fit.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		for i in mesh_node.mesh.get_surface_count():
			var mat: Material = mesh_node.mesh.surface_get_material(i)
			if mat != null and mat.resource_name == "Planks":
				mesh_node.set_surface_override_material(i, planks)
	if not h._old_stairs:
		h._runners()
		for x in [DOOR_A_X, DOOR_B_X]:
			var plaque := Label3D.new()
			plaque.text = "1  PARLOUR" if x == DOOR_A_X else "2  GUEST ROOM"
			plaque.position = Vector3(x, FLOOR_UP + 2.365, -5.872)
			plaque.font_size = 62
			plaque.pixel_size = 0.00165
			plaque.outline_size = 0
			plaque.modulate = Color("301a12")
			h.add_child(plaque)
	if Ep2Slice.due(): await Ep2Slice.next()
	h._hang_lexy()
	if Ep2Slice.due(): await Ep2Slice.next()
	var door_src: Node3D = kit.find_child("GHotel_Door", true, false) as Node3D
	if Ep2Slice.due(): await Ep2Slice.next()
	var leaf_a: Node3D = door_src if door_src != null else _plain_leaf()
	h.door_a = h._hinge(leaf_a, DOOR_A_X, true)
	h._swing_parlour(0.0)
	if door_src == null:
		leaf_a.free()
	else:
		h.door_b = h._hinge(door_src, DOOR_B_X, true)
	await Ep2Slice.warm(PROPS_GLB)
	h._furnish_room()
	if Ep2Slice.due(): await Ep2Slice.next()
	h._furnish_parlour(kit)
	if Ep2Slice.due(): await Ep2Slice.next()
	h._window_steps()
	h._lamps()
	h._build_walls()
	for c in [[DESK_AT + Vector3(-0.75, 0, 0), 0.45], [DESK_AT + Vector3(0.0, 0, 0), 0.45], [DESK_AT + Vector3(0.75, 0, 0), 0.45],
			[LOUNGE_AT, 0.85], [DOORMAN_AT, 0.36], [CLERK_AT, 0.36]]:
		var w: Vector3 = h._xf * (c[0] as Vector3)
		props_out.append([Vector2(w.x, w.z), float(c[1])])


## A room door leaf on its hinge. `right_hinge`: hung on the +x jamb (Room 2's, beside the outer wall), so it swings into the room flat
## against that wall and leaves the way to the bed clear.
func _hinge(src: Node3D, door_x: float, right_hinge: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "RoomDoor_%s" % ("B" if door_x == DOOR_B_X else "A")
	pivot.position = Vector3(door_x + (DOOR_HALF - 0.01 if right_hinge else -DOOR_HALF + 0.01), FLOOR_UP, PARTITION_Z)
	add_child(pivot)
	var leaf: Node3D = src.duplicate() as Node3D
	leaf.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) if right_hinge else Transform3D.IDENTITY
	pivot.add_child(leaf)
	Ep2GoldTown._texture_dark_wood(leaf)
	return pivot


## A plank leaf for a kit without GHotel_Door: 0.88 x 2.08, its hinge at the origin.
static func _plain_leaf() -> Node3D:
	var root := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.30, 0.17, 0.09)
	wood.roughness = 0.8
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.88, 2.08, 0.05)
	m.mesh = box
	m.material_override = wood
	m.position = Vector3(0.45, 1.04, 0.0)
	root.add_child(m)
	return root


## Room 1's door: `shut` 0 = standing open into the parlour, 1 = shut in its frame.
func _swing_parlour(shut: float) -> void:
	door_a.rotation.y = PARLOUR_DOOR_OPEN * (1.0 - shut)
	door_a.position.z = PARTITION_Z - PARLOUR_DOOR_PROUD * (1.0 - shut)


func _furnish_room() -> void:
	if not ResourceLoader.exists(PROPS_GLB):
		return
	var src: Node3D = (load(PROPS_GLB) as PackedScene).instantiate() as Node3D
	for row in ROOM_PROPS:
		var g: Node3D = src.find_child(str(row[0]), true, false) as Node3D
		if g == null:
			continue
		var n: Node3D = g.duplicate() as Node3D
		n.name = "Room_" + str(row[0])
		n.transform = Transform3D(Basis(Vector3.UP, float(row[2])), row[1])
		if str(row[0]) == "Bed":
			n.scale = BED_SCALE
		add_child(n)
	# the plumes and the fan the women wear: kept, unparented, for _spawn_woman
	for k in ["Plume", "Fan"]:
		var g2: Node3D = src.find_child(k, true, false) as Node3D
		if g2 != null:
			var keep: Node3D = g2.duplicate() as Node3D
			keep.name = "Src_" + k
			keep.visible = false
			add_child(keep)
	src.free()


## Room 1, the girls' parlour: the lobby's settee piece again (rug, settee, side table) against its back wall, and a rosy lamp.
func _furnish_parlour(kit: Node3D) -> void:
	var lounge: Node3D = kit.find_child("Hotel_Lounge", true, false) as Node3D
	if lounge != null:
		var n: Node3D = lounge.duplicate() as Node3D
		n.name = "Parlour_Settee"
		n.transform = Transform3D(Basis.IDENTITY, SETTEE_AT)
		n.scale = Vector3(0.85, 1.0, 0.85)
		add_child(n)
	var o := OmniLight3D.new()
	o.name = "ParlourLamp"
	o.position = Vector3(-1.9, FLOOR_UP + 2.3, -7.4)
	o.omni_range = 4.2
	o.light_energy = 1.0
	o.light_color = Color(1.0, 0.6, 0.55)
	o.shadow_enabled = false
	add_child(o)
	_lamp_nodes.append([o, o.light_energy])


## Letterpress illustration and live type: use the same prices as the actual optional purchases.
func _hang_lexy() -> void:
	if not ResourceLoader.exists(POSTER_ART):
		return
	var poster := MeshInstance3D.new()
	poster.name = "LexyRates"
	poster.position = Vector3(0.91, 1.88, -8.805)
	var page := QuadMesh.new()
	page.size = Vector2(1.63 * 2.0 / 3.0, 1.63)
	poster.mesh = page
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load(POSTER_ART) as Texture2D
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	poster.material_override = paper
	poster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(poster)


func _runners() -> void:
	# Continue the stair carpet across the landing and along the gallery.
	var velvet := StandardMaterial3D.new()
	velvet.albedo_color = Color("782236")
	var braid := StandardMaterial3D.new()
	braid.albedo_color = Color("d5aa59")
	for strip in [Rect2(-2.4, -5.87, 5.82, 0.96), Rect2(-0.48, -4.91, 0.96, 3.04), Rect2(-3.42, -1.87, 6.84, 0.84)]:
		var center: Vector2 = strip.get_center()
		var horizontal: bool = strip.size.x > strip.size.y
		for side in [0, -1, 1]:
			var panel := MeshInstance3D.new()
			var cloth := PlaneMesh.new()
			cloth.size = strip.size
			panel.position = Vector3(center.x, FLOOR_UP + 0.009, center.y)
			if side != 0:
				var width: float = minf(strip.size.x, strip.size.y)
				var offset: float = side * (width * 0.5 - 0.045)
				cloth.size = Vector2(strip.size.x, 0.025) if horizontal else Vector2(0.025, strip.size.y)
				panel.position += Vector3(0, 0.004, offset) if horizontal else Vector3(offset, 0.004, 0)
			panel.mesh = cloth
			panel.material_override = velvet if side == 0 else braid
			add_child(panel)


func _window_steps() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.13, 0.10)
	m.roughness = 1.0
	for x in WINDOWS:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, WINDOW_STEP, 0.62)
		b.mesh = bm
		b.material_override = m
		b.position = Vector3(float(x), FLOOR_UP + WINDOW_STEP * 0.5, -0.14 - 0.31)
		b.name = "WindowStep"
		add_child(b)


func _lamps() -> void:
	for l in [[Vector3(-0.6, 3.0, -4.0), 5.0, 1.1], [Vector3(-0.5, FLOOR_UP + 2.6, -2.6), 5.5, 1.25], [Vector3(1.9, FLOOR_UP + 2.4, -7.4), 3.6, 0.9]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.omni_range = float(l[1])
		o.light_energy = float(l[2])
		o.light_color = Color(1.0, 0.78, 0.5)
		o.shadow_enabled = false
		add_child(o)
		if o.position.y > FLOOR_UP:
			_lamp_nodes.append([o, o.light_energy])


# --- where he walks ----------------------------------------------------------------------------------------------------------------

## Local segments (Vector2 x, z pairs) -> world [Vector2, Vector2].
func _seg(a: Vector2, b: Vector2) -> Array:
	var wa: Vector3 = _xf * Vector3(a.x, 0.0, a.y)
	var wb: Vector3 = _xf * Vector3(b.x, 0.0, b.y)
	return [Vector2(wa.x, wa.z), Vector2(wb.x, wb.z)]


func _build_walls() -> void:
	# the street storey: the stair's side and the back of the space under it (the building's own walls are the town's)
	_ground_walls = [_seg(Vector2(_stair_x, _stair_span.y - 0.14), Vector2(_stair_x, _stair_span.x)), _seg(Vector2(_stair_x, _stair_span.x), Vector2(IW, _stair_span.x))]
	# the upper storey: four outer walls (no door: the front is the windows' wall), the gallery rail round the well, the partition with its
	# doors (Room 2's gap is added while its door is shut; Room 1, the parlour, stands open), the wall between the rooms
	_upper_walls = [
		_seg(Vector2(-IW, -0.14), Vector2(IW, -0.14)), _seg(Vector2(-IW, -0.14), Vector2(-IW, -8.86)), _seg(Vector2(IW, -0.14), Vector2(IW, -8.86)),
		_seg(Vector2(-IW, -8.86), Vector2(IW, -8.86)),
		_seg(Vector2(_stair_x, _well_front), Vector2(IW, _well_front)), _seg(Vector2(_stair_x, _well_front), Vector2(_stair_x, _stair_span.x)),
		_seg(Vector2(-IW, PARTITION_Z), Vector2(DOOR_A_X - DOOR_HALF, PARTITION_Z)),     # Room 1's doorway is open (the parlour)
		_seg(Vector2(DOOR_A_X + DOOR_HALF, PARTITION_Z), Vector2(DOOR_B_X - DOOR_HALF, PARTITION_Z)),
		_seg(Vector2(DOOR_B_X + DOOR_HALF, PARTITION_Z), Vector2(IW, PARTITION_Z)),
		_seg(Vector2(0.0, PARTITION_Z), Vector2(0.0, -8.86)),
		_seg(Vector2(DOOR_A_X + DOOR_HALF - 0.01, PARTITION_Z), Vector2(DOOR_A_X + DOOR_HALF - 0.01, PARTITION_Z - PARLOUR_DOOR_PROUD)),
		_seg(Vector2(DOOR_A_X + DOOR_HALF - 0.01, PARTITION_Z - PARLOUR_DOOR_PROUD),      # Room 1's open leaf
			Vector2(DOOR_A_X + DOOR_HALF - 0.01 - 0.88 * cos(-PARLOUR_DOOR_OPEN), PARTITION_Z - PARLOUR_DOOR_PROUD - 0.88 * sin(-PARLOUR_DOOR_OPEN))),
	]


func local_of(world: Vector3) -> Vector3:
	return _inv * world


func world_of(local: Vector3) -> Vector3:
	return _xf * local


## On the stair's strip (either storey): x between the gallery side and the outer wall, z between the first tread and the landing.
func on_stair(world: Vector3) -> bool:
	var l: Vector3 = _inv * world
	if level == 1 and l.z > _well_front:
		return false  # solid gallery above the low treads
	return l.x > _stair_x and l.x < IW and l.z < _stair_span.y and l.z > _stair_span.x


## Ground follows the stair pitch (not a series of camera pops). Within one riser of the actual tread,
## reaching full height at the landing; the first rise is eased in over the bottom tread.
static func stair_y(local_z: float) -> float:
	var stride: float = (STAIR_Z.y - local_z) / STAIR_GOING
	var tread: float = stride + minf(stride, 0.5)
	# Match each tread centre. Ease the final half-step up to the landing without an edge jump.
	if stride > float(STAIR_RISERS) - 1.5:
		tread = lerpf(float(STAIR_RISERS - 1), float(STAIR_RISERS), (stride - (float(STAIR_RISERS) - 1.5)) * 2.0)
	return clampf(tread / float(STAIR_RISERS), 0.0, 1.0) * FLOOR_UP


## True while `world` is inside the hotel's walls (either storey).
func inside(world: Vector3) -> bool:
	var l: Vector3 = _inv * world
	return absf(l.x) < IW + 0.05 and l.z < 0.05 and l.z > -8.9


## What his boots stand on at `world`, given the storey he is on, and the storey he is on after this step.
func floor_y(world: Vector3) -> float:
	var l: Vector3 = _inv * world
	if on_stair(world):
		var y: float = clampf(0.23 + (-1.2 - l.z) / 0.3 * 0.25, 0.0, FLOOR_UP) if _old_stairs else stair_y(l.z)
		level = 1 if y > 1.8 else 0
		return y
	if level == 1 and inside(world):
		return FLOOR_UP
	level = 0
	return 0.0


func upstairs() -> bool:
	return level == 1


## Push a body of radius r out of the upper storey's walls and furniture (the town's ground walls do not reach up here).
func collide_up(p: Vector3, r: float = 0.3) -> Vector3:
	var walls: Array = _upper_walls.duplicate()
	if _door_open < 0.6:
		walls.append(_seg(Vector2(DOOR_B_X - DOOR_HALF, PARTITION_Z), Vector2(DOOR_B_X + DOOR_HALF, PARTITION_Z)))
	var props: Array = []
	var st: Vector3 = _xf * (SETTEE_AT + Vector3(0, 0, -0.25))
	props.append([Vector2(st.x, st.z), 0.75])
	for g in girls:
		var gp: Vector3 = (g.folk as Node3D).global_position
		if absf(gp.y - p.y) > 1.5:
			continue                                        # she is out, or down in the lobby
		props.append([Vector2(gp.x, gp.z), 0.34])
	for row in ROOM_SOLIDS:
		var w: Vector3 = _xf * (row[0] as Vector3)
		props.append([Vector2(w.x, w.z), float(row[1])])
	for wm in women:
		var fp: Vector3 = (wm.folk as Node3D).global_position
		props.append([Vector2(fp.x, fp.z), 0.34])
	var c: Vector2 = Ep2GoldTown.collide(Vector2(p.x, p.z), r, walls, props)
	return Vector3(c.x, p.y, c.y)


## The street storey's extra walls (the stair's side, the space under it): added to the town's own collision while he is downstairs.
func collide_ground(p: Vector3, r: float = 0.3) -> Vector3:
	var l: Vector3 = _inv * p
	if l.z > 0.6 or l.z < -9.2 or absf(l.x) > IW + 0.6:
		return p
	var c: Vector2 = Ep2GoldTown.collide(Vector2(p.x, p.z), r, _ground_walls, [])
	return Vector3(c.x, p.y, c.y)


# --- the people ---------------------------------------------------------------------------------------------------------------------

## Queue the women, the doorman and the receptionist; tick() makes one a frame (no stall while the town builds).
func start_people() -> void:
	window_cast_ready = WINDOW_CAST.all(func(id): return ResourceLoader.exists(PEOPLE + id + ".glb"))
	if not _pending.is_empty() or not women.is_empty():
		return
	for i in WOMEN.size():
		_pending.append(["woman", i])
	_pending.append(["doorman", 0])
	_pending.append(["clerk", 0])
	for i in PARLOUR_GIRLS.size():
		_pending.append(["girl", i])
	_audio = AudioStreamPlayer3D.new()
	_audio.unit_size = 9.0
	_audio.max_distance = 60.0
	_audio.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(_audio)
	_bell = AudioStreamPlayer3D.new()
	_bell.unit_size = 4.0
	_bell.position = DESK_AT + Vector3(0.55, 1.15, 0.12)
	_bell.bus = _audio.bus
	add_child(_bell)
	_desk_voice = _voice_player(CLERK_AT + Vector3(0, 1.5, 0), HOUSE_VOICE_UNIT)
	_door_voice = _voice_player(DOORMAN_AT + Vector3(0, 1.6, 0), HOUSE_VOICE_UNIT)
	for p in [_desk_voice, _door_voice]:
		(p as AudioStreamPlayer3D).max_db = HOUSE_VOICE_MAX_DB


func _voice_player(at: Vector3, unit: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.unit_size = unit
	p.max_distance = 40.0
	p.position = at
	p.bus = _audio.bus
	add_child(p)
	return p


## Play a recorded line from `player` with the music down under it. False (and nothing played) when the take is not in the bank yet.
func _speak(player: AudioStreamPlayer3D, id: String) -> bool:
	var take: AudioStream = Ep2TownVoiceBank.stream(id)
	if take == null or player == null:
		return false
	var house: bool = player == _desk_voice or player == _door_voice
	if player == _audio or house:
		_hold_street_dialogue(take.get_length())
	var away: float = _listener.distance_to(player.global_position) if player.is_inside_tree() and _listener.is_finite() else 0.0
	Ep2Speech.play_3d(player, take, away, HOUSE_HEARD_M if house else Ep2Speech.HEARD_M,
		AudioManager.VOICE_DUCK_DB if house else Ep2Speech.TOWN_TALK_DUCK_DB)
	_voice_left = maxf(_voice_left, take.get_length())
	if player == _desk_voice:
		_clerk_talk = take.get_length()
	lines_said.append(id)
	return true


## The next line of `pool` for this run: every visit moves on, and only a pool he has heard all of starts over.
func _fresh(pool: Array) -> String:
	var heard: Dictionary = armory.hotel_heard if armory != null else _heard
	var key: String = str(pool[0])
	var n: int = int(heard.get(key, 0))
	heard[key] = n + 1
	for step in pool.size():                       # a line whose take is not mounted yet is passed over
		var id: String = str(pool[(n + step) % pool.size()])
		if Ep2TownVoiceBank.stream(id) != null:
			return id
	return key


func _hold_street_dialogue(seconds: float) -> void:
	_call_voice_left = maxf(_call_voice_left, seconds + 0.4)
	foreground_call_started.emit()   # interrupt outdoor speech before submitting the hotel take


func owns_dialogue_space(player: Vector3) -> bool:
	return inside(player) or _call_voice_left > 0.0


## Make everyone queued right now (tests and captures).
func spawn_all() -> void:
	while not _pending.is_empty():
		_spawn_next()


## Makes one waiting person; false when everyone stands.
func spawn_pending() -> bool:
	if _pending.is_empty():
		return false
	_spawn_next()
	return true


func _spawn_next() -> void:
	var job: Array = _pending.pop_front()
	match str(job[0]):
		"woman":
			_spawn_woman(int(job[1]))
		"doorman":
			var source: String = Ep2Extras.doorman_model()
			var fallback: bool = not source.begins_with("res://")
			doorman = _person(PEOPLE + source + ".glb" if fallback else source, DOORMAN_AT, 1.82)
			doorman.name = "Doorman"
			doorman.procedural_bob = false
			doorman.rotation.y = -1.15
			doorman.face_yaw(-1.15)
			_plant_doorman(fallback)
			for sk in doorman.find_children("*", "Skeleton3D", true, false):
				_door_look = Ep2HeadTrack.new()
				_door_look.max_yaw = deg_to_rad(51.0)
				_door_look.head_bone_name = _track_bone(sk as Skeleton3D, "head")
				_door_look.neck_bone_name = _track_bone(sk as Skeleton3D, "neck")
				sk.add_child(_door_look)
				break
		"clerk":
			var own: bool = ResourceLoader.exists(PEOPLE + CLERK_MODEL + ".glb")
			clerk = _person(PEOPLE + (CLERK_MODEL if own else "townswoman_grandmother") + ".glb", CLERK_AT, CLERK_HEIGHT)
			clerk.name = "Receptionist"
			clerk.face_yaw(0.0)
			if own:
				clerk.procedural_bob = false
				_keep_gestures_in_window(clerk)            # small, planted gestures: she stands between the desk and the key board
			_clerk_look = Ep2HeadTrack.new()
			for sk in clerk.find_children("*", "Skeleton3D", true, false):
				(sk as Skeleton3D).add_child(_clerk_look)
				break
		"girl":
			_spawn_girl(int(job[1]))


## The auction source has a Mixamo prefix; leave all other users of the shared head modifier unchanged.
static func _track_bone(skeleton: Skeleton3D, joint: String) -> String:
	for k in skeleton.get_bone_count():
		var label: String = skeleton.get_bone_name(k)
		var simple: String = label.to_lower().replace("mixamorig", "").replace(":", "").replace("_", "")
		if simple == joint:
			return label
	return joint.capitalize()


## The checker's imported clips include lower body travel even when the world node never moves.
## Copy the two house clips and hold root, hips and legs in one shared stance. Leave spine, shoulders,
## hands and expression animated. Never edit the shared resources used by the auction's checker.
func _plant_doorman(fallback: bool) -> void:
	var player: AnimationPlayer = doorman._anim
	if player == null:
		return
	var stand: Animation = player.get_animation("Observe" if fallback else "Idle")
	if stand == null or not player.has_animation("Greet"):
		return
	var lib := AnimationLibrary.new()
	for row in [["AtPost", stand], ["DoorSalute", player.get_animation("Greet")]]:
		lib.add_animation(row[0], _post_clip(stand, row[1] as Animation, row[0] == "AtPost"))
	player.add_animation_library("hotel", lib)
	doorman.set_meta("clip_map", {"idle": "AtPost", "greet": "DoorSalute"})
	doorman._clip = ""
	doorman.play_clip("Idle")


## Imported tracks can be compressed and immutable even after duplicate(). Rebuild the clip
## with our own keys: a fixed stance beneath the torso, bounded movement above it.
static func _post_clip(stand: Animation, source: Animation, loop: bool, gesture_scale: float = 1.0) -> Animation:
	var motion := Animation.new()
	motion.length = source.length
	motion.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for t in source.get_track_count():
		var path: NodePath = source.track_get_path(t)
		var type: Animation.TrackType = source.track_get_type(t)
		var track: int = motion.add_track(type)
		motion.track_set_path(track, path)
		motion.track_set_interpolation_type(track, source.track_get_interpolation_type(t))
		var names: PackedStringArray = str(path.get_concatenated_subnames()).to_lower().split(":")
		var bone: String = names[-1] if not names.is_empty() else ""
		var planted: bool = bone.ends_with("root") or bone.ends_with("hips") or "leg" in bone or "foot" in bone or "toe" in bone
		var rest: int = stand.find_track(path, type)
		var neutral: Variant = stand.track_get_key_value(rest, 0) if rest >= 0 and stand.track_get_key_count(rest) > 0 else null
		if planted:
			if neutral != null:
				motion.track_insert_key(track, 0.0, neutral)
			elif source.track_get_key_count(t) > 0:
				motion.track_insert_key(track, 0.0, source.track_get_key_value(t, 0))
			continue
		var arm: bool = "arm" in bone or "hand" in bone or "shoulder" in bone
		var amount: float = gesture_scale if arm or gesture_scale == 1.0 else gesture_scale * 0.61
		# Imported greeting capture can have a sharp wrist pose between adjacent keys.
		# Resample the compressed rotation over a short window, then ease from/to neutral
		# so the sill gesture blends smoothly into idle at both ends.
		if not loop and gesture_scale < 1.0 and type == Animation.TYPE_ROTATION_3D and neutral is Quaternion:
			var frames: int = maxi(2, ceili(source.length * 30.0))
			for j in range(frames + 1):
				var time: float = source.length * float(j) / float(frames)
				var edge: float = smoothstep(0.0, 0.3, minf(time, source.length - time))
				var before: Quaternion = source.rotation_track_interpolate(t, maxf(0.0, time - 0.14))
				var now: Quaternion = source.rotation_track_interpolate(t, time)
				var after: Quaternion = source.rotation_track_interpolate(t, minf(source.length, time + 0.14))
				var softened: Quaternion = before.slerp(after, 0.5).slerp(now, 0.35)
				motion.rotation_track_insert_key(track, time, (neutral as Quaternion).slerp(softened, amount * edge))
			continue
		for k in source.track_get_key_count(t):
			var value: Variant = source.track_get_key_value(t, k)
			if amount < 1.0 and neutral != null:
				if typeof(value) == TYPE_QUATERNION:
					value = (neutral as Quaternion).slerp(value as Quaternion, amount)
				elif typeof(value) == TYPE_VECTOR3:
					value = (neutral as Vector3).lerp(value as Vector3, amount)
			motion.track_insert_key(track, source.track_get_key_time(t, k), value)
	return motion


func _keep_gestures_in_window(folk: Ep2TownFolk) -> void:
	var player: AnimationPlayer = folk._anim
	if player == null or not player.has_animation("Idle") or not player.has_animation("Greet") or not player.has_animation("Talk"):
		return
	var stand: Animation = player.get_animation("Idle")
	var lib := AnimationLibrary.new()
	lib.add_animation("SillIdle", _post_clip(stand, stand, true, 0.64))
	lib.add_animation("SillWave", _post_clip(stand, player.get_animation("Greet"), false, 0.42))
	lib.add_animation("SillTalk", _post_clip(stand, player.get_animation("Talk"), true, 0.48))
	player.add_animation_library("window", lib)
	folk.set_meta("clip_map", {"idle": "SillIdle", "greet": "SillWave", "talk": "SillTalk"})
	folk._clip = ""
	folk.play_clip("Idle")


## Her own stand, gestures and walk; `model` is one of the five women's.
static func teach(f: Ep2TownFolk, model: String) -> bool:
	return Ep2LadyMoves.install(f, way_of(model), LADY_PACE)


static func way_of(model: String) -> String:
	return model.trim_prefix("hotel_window_").trim_prefix("hotel_")


## The five women's models.
static func ladies() -> Array:
	return WINDOW_CAST + PARLOUR_GIRLS.map(func(row: Array) -> String: return row[0])


func _spawn_girl(i: int) -> void:
	var row: Array = PARLOUR_GIRLS[i]
	var f: Ep2TownFolk = _person(PEOPLE + str(row[0]) + ".glb", row[3], float(row[2]))
	f.name = str(row[1])
	f.face_yaw(float(row[4]))
	f.clip_blend = 0.35
	f.procedural_bob = false
	f.turn_rate = 3.5
	f.max_turn_deg_s = 100.0
	teach(f, str(row[0]))
	f.play_clip("Idle")
	var player: AnimationPlayer = f.anim_player()
	if player != null and player.current_animation != "":
		player.seek(player.current_animation_length * 0.45 * float(i), true)      # the two never move in step
	var look := Ep2HeadTrack.new()
	look.name = "HeadTrack"
	look.steady = 0.75
	for sk in f.find_children("*", "Skeleton3D", true, false):
		(sk as Skeleton3D).add_child(look)
		break
	girls.append({"folk": f, "name": str(row[1]), "look": look, "voice": _voice_player((row[3] as Vector3) + Vector3(0, 1.5, 0), 4.0),
		"spots": [row[3], GIRL_STROLL[i][0]], "at": 0, "pace": float(GIRL_STROLL[i][1]), "home_yaw": float(row[4]), "turning": false, "talk_left": 0.0,
		"idle_in": 3.0 + 3.5 * float(i), "stroll_in": 8.0 + 6.0 * float(i)})


func _person(path: String, at: Vector3, height: float) -> Ep2TownFolk:
	var f := Ep2TownFolk.new()
	f.looping_clips.assign(["Idle", "Talk", "Observe", "DanceA", "DanceB"])
	f.use_height = true
	add_child(f)
	f.setup(path, height, Color(0.45, 0.25, 0.3))
	f.place(at)
	return f


func _spawn_woman(i: int) -> void:
	var row: Array = WOMEN[i]
	var asset: String = WINDOW_CAST[i] if window_cast_ready else str(row[0])
	var window_z: float = CAST_Z if window_cast_ready else WOMAN_Z
	var f: Ep2TownFolk = _person(PEOPLE + asset + ".glb", Vector3(float(WINDOWS[i]), FLOOR_UP + WINDOW_STEP, window_z), float(row[1]))
	if window_cast_ready:
		f.procedural_bob = false
		f.clip_blend = 0.24
		f.turn_rate = 3.2
		f.max_turn_deg_s = 95.0
		teach(f, asset)
	f.name = "WindowWoman%d" % i
	f.face_yaw(0.0)                                  # out of the window, toward the street
	var look := Ep2HeadTrack.new()
	look.name = "HeadTrack"
	for sk in f.find_children("*", "Skeleton3D", true, false):
		(sk as Skeleton3D).add_child(look)
		break
	var plume_src: Node3D = find_child("Src_Plume", false, false) as Node3D
	if plume_src != null and not window_cast_ready:
		var plume: Node3D = plume_src.duplicate() as Node3D
		plume.name = "Plume"
		plume.visible = true
		_tint(plume, row[2])
		f.attach_prop(plume, "Head", Vector3(0.05, 0.12, -0.02), Vector3(0, 0, -18))
	if bool(row[3]) and not window_cast_ready:
		var fan_src: Node3D = find_child("Src_Fan", false, false) as Node3D
		if fan_src != null:
			var fan: Node3D = fan_src.duplicate() as Node3D
			fan.name = "Fan"
			fan.visible = true
			_tint(fan, (row[2] as Color).lightened(0.35))
			f.attach_prop(fan, "RightHand", Vector3(0.0, 0.08, 0.04), Vector3(0, 90, 0))
	guests.append(Ep2HotelGuest.new(f, i))
	women.append({"folk": f, "look": look, "window": i, "asset": asset, "cd": 1.5 + 1.7 * float(i), "noticed": false, "said": 0})


static func _tint(n: Node3D, c: Color) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		(mi as MeshInstance3D).material_override = m


## Every frame (the town chamber): one queued person made, the women watch and call, the doorman and the clerk greet, the door swings.
func tick(delta: float, player: Vector3, look_yaw: float, story_busy: bool = false) -> void:
	spawn_pending()
	_any_call = maxf(0.0, _any_call - delta)
	_call_voice_left = maxf(0.0, _call_voice_left - delta)
	_voice_left = maxf(0.0, _voice_left - delta)
	_listener = player + Vector3(0, 1.6, 0)
	_look_yaw = look_yaw
	var l: Vector3 = _inv * player
	var eye: Vector3 = player + Vector3(0, 1.6, 0)
	var view := Vector3(sin(look_yaw), 0.0, cos(look_yaw))      # his view (interlude_base: forward = (sin, 0, cos) of the look yaw)
	if not (level == 1 and inside(player)):
		_up_called.clear()
	_tick_guests(delta, l)
	_tick_invitation(delta, l)
	bath.step(delta, l)
	for wm in women:
		var f: Ep2TownFolk = wm.folk
		if not (guests[int(wm.window)] as Ep2HotelGuest).is_home():
			var near_her: bool = level == 1 and inside(player)
			(wm.look as Ep2HeadTrack).tracking = near_her and not f.is_walking() and f.position.distance_to(l) < 4.0
			(wm.look as Ep2HeadTrack).target_world = eye
			(wm.look as Ep2HeadTrack).body_forward = f.global_transform.basis.z
			f.step(delta)
			continue
		var win: Vector3 = _xf * Vector3(float(WINDOWS[int(wm.window)]), WINDOW_Y, 0.0)
		var d: float = win.distance_to(eye)
		var look: Ep2HeadTrack = wm.look
		var up_here: bool = level == 1 and inside(player)
		look.tracking = d < TRACK_R and (l.z > -0.2 or up_here)
		look.target_world = eye
		look.body_forward = f.global_transform.basis.z
		if up_here:
			f.face_point(l)                       # he came up: she turns round from the window to him
		else:
			f.face_yaw(0.0)
		Ep2LadyMoves.step_round(f)
		wm.cd = maxf(0.0, float(wm.cd) - delta)
		var to_win: Vector3 = (win - eye)
		var flat := Vector3(to_win.x, 0.0, to_win.z)
		var seen: bool = flat.length() > 0.1 and view.angle_to(flat.normalized()) < NOTICE_CONE
		var notices: bool = d < NOTICE_R and ((l.z > Ep2GoldTown.PORCH_DEPTH and seen) or up_here)
		var may_call: bool = not story_busy and _any_call <= 0.0 and _call_voice_left <= 0.0
		var parlour_near: bool = up_here and Vector2(l.x - DOOR_A_X, l.z - PARTITION_Z).length() < PARLOUR_HELLO_R
		if (up_here and not parlour_near and l.z > PARTITION_Z and may_call
				and _say_t <= 0.0 and _say_queue.is_empty()
				and not invited.has(wm.window) and not _up_called.has(wm.window)):
			_up_called.append(wm.window)
			_any_call = ANY_CALL_GAP
			f.gesture("Greet")
			_audio.position = Vector3(float(WINDOWS[int(wm.window)]), FLOOR_UP + 1.6, WOMAN_Z)
			var hello: String = _fresh(WOMAN_UP_LINES[int(wm.window)])
			if _speak(_audio, hello) and not _called_ladies:
				_called_ladies = Ep2LbSays.say(town, "hotel_lb_ladies", Ep2TownVoiceBank.stream(hello).get_length() + 0.2)
		elif not up_here and notices and float(wm.cd) <= 0.0 and may_call:
			_call(wm)
		f.step(delta)
	if doorman != null:
		_tick_doorman(delta, l, eye)
	if clerk != null:
		_tick_clerk(delta, player, l, eye)
	_tick_parlour(delta, player, l)
	# Room 2's door: open while a night is paid or he is in the room (never shuts him in)
	var in_room: bool = level == 1 and l.z < PARTITION_Z and l.x > 0.0 and inside(player)
	var leaving: bool = guests.any(func(g: Ep2HotelGuest) -> bool: return g.stage >= Ep2HotelGuest.Stage.RISE and g.folk.position.z < PARTITION_Z + 0.3 and g.folk.position.x > 0.0)
	var want: float = 1.0 if nights_paid > 0 or in_room or leaving else 0.0
	if _night_in == "B":
		_door_open = 1.0 - _night_shut
	else:
		_door_open = move_toward(_door_open, want, delta / 0.9)
	_parlour_shut = _night_shut if _night_in == "A" else move_toward(_parlour_shut, 0.0, delta / 0.9)
	if door_a != null:
		_swing_parlour(smoothstep(0.0, 1.0, _parlour_shut))
	if door_b != null:
		door_b.rotation.y = -deg_to_rad(100.0) * (_door_open * _door_open * (3.0 - 2.0 * _door_open))   # into the room, against the wall


## The receptionist turns to whoever is in the lobby and welcomes him once a visit, after the doorman has finished. Her hands keep
## talking until her line is over.
func _tick_clerk(delta: float, player: Vector3, l: Vector3, eye: Vector3) -> void:
	var in_lobby: bool = level == 0 and inside(player)
	if in_lobby:
		clerk.face_point(l)
	else:
		clerk.face_yaw(0.0)
	_clerk_look.tracking = in_lobby
	_clerk_look.target_world = eye
	_clerk_look.body_forward = clerk.global_transform.basis.z
	_clerk_talk = maxf(0.0, _clerk_talk - delta)
	if in_lobby and not _clerk_greeted:
		if _call_voice_left <= 0.0 and _door_due.is_empty():
			_clerk_greeted = clerk.gesture("Greet")
			if _clerk_greeted:
				_speak(_desk_voice, _fresh(CLERK_GREETS))
	elif not inside(player):
		_clerk_greeted = false
	if _clerk_talk > 0.6 and clerk._gesture_left <= 0.0:
		clerk.gesture("Talk")
	clerk.step(delta)


## A guest is welcomed as he steps onto the porch by the door (or as he crosses the sill, from any angle) and sent off as he walks out:
## once each per visit, however long he lingers. Passing by in the street is no visit.
func _tick_doorman(delta: float, l: Vector3, eye: Vector3) -> void:
	var from_door: float = Vector2(l.x, l.z).length()
	var near: bool = level == 0 and from_door < DOOR_GREET_R * 1.8
	if _door_look != null:
		_door_look.tracking = near
		_door_look.target_world = eye
		_door_look.body_forward = doorman.global_transform.basis.z
	if level == 0:
		var side: int = 0
		if l.z > 0.51:
			side = 1
		elif l.z < -0.23 and l.z > -8.9 and absf(l.x) < IW:
			side = -1
		if side == -1 and _door_side == 1:
			_welcome()
		elif side == 1 and _door_side == -1 and from_door < DOOR_FORGET_R:
			door_departures += 1
			_door_welcomed = true                      # leaving is not a new visit: he has to go off first
			doorman.gesture("Greet", 1.18)
			_door_says(str(DOOR_FAREWELLS[(door_departures - 1) % DOOR_FAREWELLS.size()]))
		elif side == 1 and from_door < DOOR_GREET_R and l.z < Ep2GoldTown.PORCH_DEPTH:
			_welcome()
		if side == 1 and from_door > DOOR_FORGET_R:
			_door_welcomed = false
		if side != 0:
			_door_side = side
	if not _door_due.is_empty():
		_door_due[1] = float(_door_due[1]) - delta
		if _call_voice_left <= 0.0 and _clerk_talk <= 0.0:
			_speak(_door_voice, str(_door_due[0]))
			_door_due.clear()
		elif float(_door_due[1]) <= 0.0:
			_door_due.clear()
	doorman.step(delta)


func _welcome() -> void:
	if _door_welcomed:
		return
	_door_welcomed = true
	door_arrivals += 1
	doorman.gesture("Greet", 0.94)
	_door_says(str(DOOR_WELCOMES[(door_arrivals - 1) % DOOR_WELCOMES.size()]))


## His line, as soon as nobody else in the house is speaking. A woman's call from the window gives way to him at once.
func _door_says(id: String) -> void:
	if _audio != null and _audio.playing:
		_audio.stop()
		_call_voice_left = 0.0
	_door_due = [id, DOOR_LINE_WAIT]


## One woman calls to him: a wave, a cheer or a clap, with a spoken line (her first call always, then about two calls in three) or a
## wolf whistle / blown kiss. Lines rotate so she does not repeat herself back to back.
func _call(wm: Dictionary) -> void:
	var f: Ep2TownFolk = wm.folk
	var pick: int = _rng.randi_range(0, 3)
	if window_cast_ready:
		f.gesture(["Greet", "Kiss", "Beckon", "Shift"][pick], 0.92 + 0.05 * float(wm.window), 0.3)
	else:
		f.gesture(["Greet", "Greet", "Cheer", "Clap"][pick])
	if _audio != null:
		_audio.position = Vector3(float(WINDOWS[int(wm.window)]), WINDOW_Y, 0.2)
	var spoke: bool = false
	if _audio != null and (int(wm.get("said", 0)) == 0 or _rng.randf() < 0.66):
		var pool: Array = WOMAN_LINES[int(wm.window)]
		var n: int = int(wm.get("said", 0))
		spoke = _speak(_audio, str(pool[n % pool.size()]))
		if spoke:
			wm.said = n + 1
	var snd: String = "hotel_kiss.wav" if pick == 1 else "hotel_whistle_%d.wav" % int(wm.window)
	if not spoke and _audio != null and ResourceLoader.exists(AUDIO + snd):
		var take: AudioStream = load(AUDIO + snd)
		_hold_street_dialogue(take.get_length())
		_audio.stream = take
		_audio.play()
	wm.cd = _rng.randf_range(CALL_COOLDOWN.x, CALL_COOLDOWN.y)
	_any_call = ANY_CALL_GAP
	calls_made += 1


# --- the room -------------------------------------------------------------------------------------------------------------------------

func at_desk(player: Vector3) -> bool:
	return level == 0 and (_inv * player).distance_to(CUSTOMER) < 1.3


func at_bed(player: Vector3) -> bool:
	return level == 1 and (_inv * player).distance_to(BED_SPOT) < 1.25


func _host_choice(player: Vector3) -> int:
	var l := local_of(player)
	if level != 1 or not inside(player) or on_stair(player):
		return -1
	for wm in women:
		var i := int(wm.window)
		if Vector2(l.x - WINDOWS[i], l.z - CAST_Z).length() < 1.4 and (guests[i] as Ep2HotelGuest).is_home():
			return i
	if women.size() == ALL_HOSTS and (invited.size() == ALL_HOSTS or guests.any(func(g: Ep2HotelGuest) -> bool: return g.is_home())) and Vector2(l.x, l.z + 2.85).length() < 1.0:
		return ALL_HOSTS
	return -1


func guest_names() -> String:
	if invited.size() == ALL_HOSTS:
		return "all three"
	var names := PackedStringArray()
	for i in invited:
		names.append(HOST_NAMES[i])
	return " & ".join(names)


func try_invite(player: Vector3) -> String:
	var choice := _host_choice(player)
	if choice < 0:
		return ""
	if nights_paid == 0:
		return "Book Room 2 downstairs first"
	if invited.has(choice) or invited.size() == ALL_HOSTS:
		return "Spend the night with %s in Room 2" % guest_names()
	if invited.is_empty() and not GameManager.purse_spend("btc", HOST_BTC):
		return "You need %d BTC for company tonight" % HOST_BTC
	var paying: bool = invited.is_empty()
	var chosen: Array = [choice]
	if choice == ALL_HOSTS:                        # the one nearest him takes the coin, the others come along
		chosen = range(ALL_HOSTS).filter(func(i: int) -> bool: return not invited.has(i) and (guests[i] as Ep2HotelGuest).is_home())
		var l: Vector3 = local_of(player)
		chosen.sort_custom(func(a: int, b: int) -> bool: return absf(l.x - WINDOWS[a]) < absf(l.x - WINDOWS[b]))
	for i in chosen:
		var takes_coin: bool = paying and i == chosen[0]
		(guests[i] as Ep2HotelGuest).choose(invited.size(), _his_hand() if takes_coin else Vector3.INF,
			Ep2NpcGesture.KEEPSAKE_S * float(paying) + Ep2HotelGuest.STAGGER * float(invited.size()), self)
		if takes_coin:
			_audio.position = Vector3(float(WINDOWS[i]), FLOOR_UP + 1.6, WOMAN_Z)
			_speak(_audio, str(WOMAN_PAID_LINES[i]))
		invited.append(i)
	return "Tonight with %s • Room 2 • %d BTC total" % [guest_names(), HOST_BTC]


## Lil Blunt's hand as he holds the coin out, in hotel space.
func _his_hand() -> Vector3:
	var ahead := Vector3(sin(_look_yaw), 0.0, cos(_look_yaw))
	var right := Vector3(-ahead.z, 0.0, ahead.x)
	return _inv * (_listener + right * Ep2HotelGuest.COIN_FROM.x + Vector3.UP * Ep2HotelGuest.COIN_FROM.y + ahead * Ep2HotelGuest.COIN_FROM.z)


## The chosen women on their way to Room 2, on its bed, or going back to their windows.
func _tick_guests(delta: float, l: Vector3) -> void:
	for g in guests:
		if (g as Ep2HotelGuest).is_home():
			continue
		var others: Array = []
		for o in guests:
			if (o as Ep2HotelGuest).stage == Ep2HotelGuest.Stage.BATH and bath.leg_of(o.folk) > Ep2BathTrip.Leg.SAYS:
				others.append((o as Ep2HotelGuest).folk.position)
		for o in guests:
			var first: bool = (o as Ep2HotelGuest).seat < (g as Ep2HotelGuest).seat      # going in, the first leads; coming out, the last
			if o != g and (o as Ep2HotelGuest).is_on_her_way() and first != ((g as Ep2HotelGuest).stage == Ep2HotelGuest.Stage.RETURN):
				others.append((o as Ep2HotelGuest).folk.position)
		(g as Ep2HotelGuest).tick(delta, l, others)


## All she and the others wait for is him: the first of them pats the bed, tells him not to be shy, and pats it again if he dawdles.
func _tick_invitation(delta: float, l: Vector3) -> void:
	var in_room: bool = level == 1 and l.x > 0.0 and l.z < PARTITION_Z + 0.35
	var seated: int = invited.filter(func(i: int) -> bool: return (guests[i] as Ep2HotelGuest).is_seated()).size()
	_alone_t = _alone_t + delta if seated > 0 else 0.0
	if invited.is_empty() or nights_paid <= 0 or seated == 0 or not (guests[invited[0]] as Ep2HotelGuest).is_seated() \
			or seated < invited.size() and _alone_t < LATE_GUEST:
		_pat_since = -1.0
		_pat_wait = 0.4
		return
	if _pat_since >= 0.0:
		_pat_since += delta
	_pat_wait = maxf(0.0, _pat_wait - delta)
	if not in_room or _pat_wait > 0.0:
		return
	var first: Ep2HotelGuest = guests[invited[0]]
	if not first.pat():
		return
	_pat_wait = PAT_AGAIN
	if _pat_since < 0.0:
		_pat_since = 0.0
		_audio.position = first.folk.position + Vector3.UP * 0.9
		var id: String = WOMAN_PAT_LINES[invited[0]]
		if _speak(_audio, id):
			Ep2LbSays.say(town, "hotel_lb_shy", Ep2TownVoiceBank.stream(id).get_length() + 0.15, true)


## He has come to the bed after she asked him to: the night begins by itself.
func night_begins(player: Vector3) -> bool:
	return _pat_since > PAT_HEARD and at_bed(player) and not invited.is_empty() and nights_paid > 0


## The prompt for where he stands ("" when there is nothing to do here).
func prompt(player: Vector3) -> String:
	if at_desk(player):
		return "Room 2 is yours - upstairs" if nights_paid > 0 else "Book Room 2 • %d BTC a night [E]" % ROOM_BTC
	if at_bed(player) and nights_paid > 0:
		return "Sleep the night [E]" if invited.is_empty() else "Spend the night with %s [E]" % guest_names()
	var choice := _host_choice(player)
	if choice >= 0:
		if nights_paid == 0:
			return "Book Room 2 at the desk downstairs first"
		if invited.has(choice) or invited.size() == ALL_HOSTS:
			return "Tonight with %s • Use the bed in Room 2" % guest_names()
		var who: String = "all three" if choice == ALL_HOSTS else HOST_NAMES[choice]
		return "Invite %s • %s [E]" % [who, "%d BTC tonight" % HOST_BTC if invited.is_empty() else "included"]
	if level == 1 and inside(player) and not on_stair(player) and local_of(player).z > -5.15 and invited.is_empty():
		return "Approach one host or invite all three from the gallery" if nights_paid > 0 else "Book Room 2 downstairs for company"
	if at_parlour(player) and armory != null and not armory.company_deal:
		return "A moment with Scarlett & Daisy - 0.5 BTC [E]"
	return ""


## [E] at the desk: pay for a night. Returns "" when not at the desk, else what happened: "paid", "short" (not enough BTC: nothing taken)
## or "already" (a night is paid and not slept yet: nothing taken).
func try_rent(player: Vector3) -> String:
	if not at_desk(player):
		return ""
	if nights_paid > 0:
		return "already"
	_clerk_greeted = true                              # straight to business: her price speech would come after the deal
	if not GameManager.purse_spend("btc", ROOM_BTC):
		if clerk != null:
			clerk.gesture("Talk")
		_speak(_desk_voice, CLERK_SHORT)
		return "short"
	nights_paid += 1
	if _bell != null and ResourceLoader.exists(AUDIO + "hotel_bell.wav"):
		_bell.stream = load(AUDIO + "hotel_bell.wav")
		_bell.play()
	if clerk != null:
		clerk.gesture("Greet")
	_speak(_desk_voice, CLERK_PAID)
	return "paid"


## [E] at the bed with a night paid: the night is used. True when he slept (the caller heals and saves).
func try_sleep(player: Vector3) -> bool:
	if not at_bed(player) or nights_paid <= 0:
		return false
	nights_paid -= 1
	nights_slept += 1
	_to_wash = invited.duplicate() if Ep2ShopFit.ready() else []
	invited.clear()
	for g in guests:
		var chosen: bool = _to_wash.has((g as Ep2HotelGuest).window)
		(g as Ep2HotelGuest).dismiss(chosen)
		if chosen:
			(g as Ep2HotelGuest).set_messy(true)
	return true


## The morning: whoever he chose goes over to the bathhouse, the one sitting nearest Room 2's door first, and home to her window after.
func chosen_go_to_wash() -> void:
	var party: Array = []
	for i in _to_wash:
		party.append(guests[i])
	_to_wash = []
	party.sort_custom(func(a: Ep2HotelGuest, b: Ep2HotelGuest) -> bool: return a.seat > b.seat)
	bath.send(self, party.map(func(g: Ep2HotelGuest) -> Dictionary:
		return {"folk": g.folk, "own_out": g.bath_way_out(), "own_back": g.bath_way_back(), "pace": Ep2HotelGuest.PACE, "line": "",
			"ready": func() -> bool: return g.stage == Ep2HotelGuest.Stage.BATH,
			"washed": func() -> void: g.set_messy(false), "arrived": g.at_home}), street)


# --- the parlour -------------------------------------------------------------------------------------------------------------------

## Queue a girl's (or the desk's) line; one voice at a time, a breath between.
func _queue_line(player: AudioStreamPlayer3D, id: String, folk: Ep2TownFolk = null, gesture: String = "") -> void:
	_say_queue.append([player, id, folk, gesture])


func _girl(name: String) -> Dictionary:
	for g in girls:
		if str(g.name) == name:
			return g
	return {}


func _girl_says(name: String, id: String, gesture: String = "Talk") -> void:
	var g: Dictionary = _girl(name)
	if g.is_empty():
		return
	_queue_line(g.voice, id, g.folk, gesture)


func in_parlour(player: Vector3) -> bool:
	var l: Vector3 = _inv * player
	return level == 1 and inside(player) and l.z < PARTITION_Z and l.x < 0.0


## In Room 1's doorway or inside it: where [E] is the girls' offer.
func at_parlour(player: Vector3) -> bool:
	return level == 1 and ((_inv * player).distance_to(COMPANY_SPOT) < 1.25 or in_parlour(player))


func _tick_parlour(delta: float, player: Vector3, l: Vector3) -> void:
	var upstairs_here: bool = level == 1 and inside(player)
	_say_t = maxf(0.0, _say_t - delta)
	if upstairs_here and _say_t <= 0.0 and not _say_queue.is_empty():
		# Scarlett and Daisy have priority over a carry-over window call in the gallery.
		if _audio != null:
			_audio.stop()
		var job: Array = _say_queue.pop_front()
		var take: AudioStream = Ep2TownVoiceBank.stream(str(job[1]))
		_speak(job[0], str(job[1]))
		_say_t = (take.get_length() + 0.35) if take != null else 2.2
		if job[2] != null:
			for g in girls:
				if g.folk == job[2]:
					g.talk_left = _say_t - 0.35
			(job[2] as Ep2TownFolk).stop()
			(job[2] as Ep2TownFolk).gesture(str(job[3]), 1.0, 0.35)      # her hands move with her own line, not while the other one speaks
	var door_d: float = Vector2(l.x - DOOR_A_X, l.z - PARTITION_Z).length()
	for g in girls:
		var f: Ep2TownFolk = g.folk
		var look: Ep2HeadTrack = g.look
		if bath.leg_of(f) > Ep2BathTrip.Leg.SAYS:
			look.tracking = false
			(g.voice as Node3D).position = f.position + Vector3.UP * 1.5
			f.step(delta)
			continue
		look.tracking = upstairs_here and door_d < 6.0
		look.target_world = player + Vector3(0, 1.6, 0)
		look.body_forward = f.global_transform.basis.z
		_girl_life(g, delta, l, upstairs_here and door_d < PARLOUR_HELLO_R + 1.0)
		f.step(delta)
	if not upstairs_here:
		_parlour_hello = false
		_offer_said = false
		_say_queue.clear()                             # what the girls had left to say stays upstairs: never heard late, downstairs
		_say_t = 0.0
		for g in girls:
			var voice: AudioStreamPlayer3D = g.voice
			g.talk_left = 0.0
			if voice.playing:
				voice.stop()
	elif door_d < PARLOUR_HELLO_R and not _parlour_hello and not girls_away():
		_parlour_hello = true
		if armory != null and armory.company_deal:
			_girl_says("Scarlett", _fresh(SCARLETT_AFTERS), "Greet")
		else:
			_girl_says("Scarlett", _fresh(SCARLETT_HELLOS), "Greet")
			_girl_says("Daisy", _fresh(DAISY_HELLOS), "Greet")
	if upstairs_here and at_parlour(player) and not girls_away() and not _offer_said and (armory == null or not armory.company_deal):
		_offer_said = true
		_girl_says("Scarlett", _fresh(SCARLETT_OFFERS))
	# the receptionist's reveal: the deal came after Rich's, and he is crossing the lobby on his way out
	if armory != null and armory.company_deal:
		if upstairs_here:
			_was_upstairs_after_deal = true
		elif _was_upstairs_after_deal and level == 0 and inside(player) and l.z > -3.2 and armory.company_after_rich \
				and not armory.company_revealed:
			_was_upstairs_after_deal = false
			armory.company_revealed = true
			var rounds: int = armory.grant_company_owned()
			if clerk != null:
				clerk.face_point(l)
				clerk.gesture("Talk")
			_speak(_desk_voice, CLERK_SECRET)          # the desk has its own voice: at once, never behind the girls' queue
			company_revealed_here.emit(rounds)


## One girl between lines: she steps round to face him, talks with her hands while her line plays, varies her stand, and strolls to her
## other spot when nobody is in the way.
func _girl_life(g: Dictionary, delta: float, l: Vector3, near: bool) -> void:
	var f: Ep2TownFolk = g.folk
	(g.voice as Node3D).position = f.position + Vector3(0, 1.5, 0)
	g.talk_left = maxf(0.0, float(g.talk_left) - delta)
	if f.is_walking():
		if Vector2(l.x - f.position.x, l.z - f.position.z).length() < GIRL_ROOM * 0.8 and near:
			f.stop()                                   # he stepped into her way
		return
	var speaking: bool = float(g.talk_left) > 0.0
	var free: bool = f._gesture_left <= 0.0
	var want: float = atan2(l.x - f.position.x, l.z - f.position.z) if near else float(g.home_yaw)
	var off: float = absf(wrapf(want - f.rotation.y, -PI, PI))
	if g.turning:
		f.face_yaw(want)
		if off < GIRL_TURN_DONE:
			g.turning = false
			f.hold_clip("Idle")
	elif off > GIRL_TURN_START and free:
		g.turning = true
		f.hold_clip("StepRound")
	else:
		f.face_yaw(f.rotation.y)
	if speaking and free and not g.turning:
		f.gesture("Talk", 1.0, 0.35)
	g.idle_in = float(g.idle_in) - delta
	g.stroll_in = float(g.stroll_in) - delta
	if speaking or not free or g.turning or not _say_queue.is_empty() or bath.has(f):
		return
	if float(g.stroll_in) <= 0.0:
		g.stroll_in = _rng.randf_range(GIRL_STROLL_GAP.x, GIRL_STROLL_GAP.y)
		var next: int = 1 - int(g.at)
		var to: Vector3 = g.spots[next]
		if Vector2(l.x - to.x, l.z - to.z).length() > GIRL_ROOM and Vector2(l.x - f.position.x, l.z - f.position.z).length() > GIRL_ROOM:
			g.at = next
			g.idle_in = maxf(float(g.idle_in), 3.0)
			f.walk_to(to, float(g.pace))
	elif float(g.idle_in) <= 0.0:
		g.idle_in = _rng.randf_range(GIRL_IDLE_GAP.x, GIRL_IDLE_GAP.y)
		f.gesture("Shift", 1.0, 0.45)


## [E] in the parlour's doorway: pay the girls for a moment of their company. `seen_rich`: he has already been to Rich & Utah's.
## "" when not there; "paid" (the caller runs the moment and saves), "short" (nothing taken), "done" (the deal is already made).
func try_company(player: Vector3, seen_rich: bool) -> String:
	if not at_parlour(player) or armory == null:
		return ""
	if armory.company_deal:
		return "done"
	if not armory.make_company_deal(seen_rich):
		_girl_says("Scarlett", SCARLETT_SHORT)
		return "short"
	_say_queue.clear()
	_girl_says("Daisy", DAISY_PAID, "Greet")
	return "paid"


# --- company behind a shut door (Ep2HotelNight) -------------------------------------------------------------------------------------------

## What the night needs of the room it is in ("A" the parlour, "B" Room 2).
func night_room(which: String) -> Dictionary:
	_night_in = which
	_night_shut = 0.0
	return {"quiet": quiet, "door": func(k: float) -> void: _night_shut = k, "lamps": _dim}


func night_door() -> Vector3:
	return world_of(Vector3(DOOR_A_X if _night_in == "A" else DOOR_B_X, FLOOR_UP + 1.25, PARTITION_Z))


## Day: the door is opened again.
func night_over() -> void:
	_night_in = ""


## Nobody in the house, and not he either, is speaking or about to.
func quiet() -> bool:
	return _voice_left <= 0.0 and _say_queue.is_empty() and not Ep2LbSays.busy(town)


## The girls hold their next line for `seconds`: somebody else has the word.
func hold_talk(seconds: float) -> void:
	_say_t = maxf(_say_t, seconds)


func _dim(k: float) -> void:
	for row in _lamp_nodes:
		(row[0] as OmniLight3D).light_energy = float(row[1]) * k


## In the dark of the parlour: who stands where when the light is back.
func wake_girls() -> void:
	_say_queue.clear()
	_say_t = 0.0
	for g in girls:
		var f: Ep2TownFolk = g.folk
		f.stop()
		f.place(DAISY_WAKES if str(g.name) == "Daisy" else (g.spots[0] as Vector3))
		f.face_point(WAKE_AT)
		f.rotation.y = f.facing
		g.at = 0


## After the moment: Daisy says where they are off to, and both go over to the bathhouse and come back.
func girls_go_to_wash() -> void:
	_girl_says("Daisy", DAISY_AFTER, "Greet")
	var party: Array = []
	var head: Array = [Vector3(-1.95, FLOOR_UP, -6.75), Vector3(-1.9, FLOOR_UP, -5.5), Vector3(0.4, FLOOR_UP, -5.35)]
	for name in ["Daisy", "Scarlett"]:
		var g: Dictionary = _girl(name)
		if g.is_empty() or bath.has(g.folk):
			continue
		var out: Array = head.duplicate()
		if name == "Scarlett":
			out.push_front(Vector3(-2.05, FLOOR_UP, -7.15))          # round the open leaf
		var back: Array = out.duplicate()
		back.reverse()
		back.append(g.spots[0])
		party.append({"folk": g.folk, "name": name, "own_out": out, "own_back": back, "pace": Ep2BathTrip.PACE,
			"line": Ep2BathTrip.LINE if name == "Daisy" else "", "ready": Callable(), "washed": Callable(),
			"arrived": func() -> void: g.at = 0})
	bath.send(self, party, street)


func girls_away() -> bool:
	return girls.any(func(g): return bath.leg_of(g.folk) > Ep2BathTrip.Leg.SAYS)


func door_b_open() -> float:
	return _door_open
