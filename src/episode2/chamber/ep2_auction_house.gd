class_name Ep2AuctionHouse
extends Node3D
## THE AUCTION HOUSE (founder brief PROMPT_AUCTION_HOUSE_RENEGADE_JACK_HAMMER_2026-11-08): the Gold Rush Auction as a public Wild West
## night - CAD hall and stage (tools/ep2_cad/auction_house_cad.py -> extras/town/auction_house.glb, dressed by Ep2Pbr's tileable sets),
## Renegade calling the week's lot from the block, women serving the floor, and the FIRST touch of Jack Hammer: seen, recognised, flees.
## Built INSIDE AuctionRoadChamber, so lake -> road -> grounds -> hall is one space: no door trigger, no swap, no teleport.
## Local frame: origin = the porch's front edge (road s = AuctionRoadChamber.PORCH_S), +z = the road's forward (into the hall), +x = right.
## The collision numbers mirror the CAD script's (W, D, DOOR_W, SIDE_DOOR_*, STAGE_*): change both together.
## Phases: "" outside -> "calls" (inside: Renegade works the room) -> "jack" (recognition) -> "steal" (the pot, heist.gd) -> "flee" -> "after" -> "left" (out the front).

signal phase_changed(phase: String)

const KIT := "res://src/episode2/extras/town/auction_house.glb"
const RENEGADE := Ep2Extras.RENEGADE                # the founder's Drive GLB, shared with the cast record (Ep2JackHammer): authored clips
const JACK := "res://src/episode2/extras/people/jack_hammer.glb"
const DUDE := "res://src/episode2/assets/town/dude_stable_owner.glb"
const POSTER := "res://src/episode2/extras/town/posters/poster_jack_hammer.png"
const AUDIO := "res://src/episode2/extras/audio/town/"
const PEOPLE := "res://src/episode2/extras/people/"
const W := 22.0
const Z0 := 2.0                                     # the front wall; the hall runs to Z0 + 30
const Z1 := 32.0
const DOOR_W := 3.2
const SIDE_DOOR_Z := 26.0
const SIDE_DOOR_W := 1.4
const STAGE_Z0 := 24.0
const STAGE_Z1 := 31.6
const STAGE_X := 6.5
const STAGE_H := 1.1
const STAGE_RISER := STAGE_H / 4.0
const XAUT_PROTOCOL_URL := "https://mine4gold.app"
## New Fixes C9 (founder 2026-11-29: "place the band on the stage where the XAUT is and the XAUT on the opposite side of the stage"):
## the crate moves to the stage's other (left) half, mirrored; the band plays on the right half where it stood.
const XAUT_CRATE_POS := Vector3(-3.2, STAGE_H, 27.2)
const XAUT_INTERACT_RANGE := 1.75
const XAUT_OPEN_COOLDOWN_MS := 1500
const RAIL_Z := 12.0
const RAIL_GAP := 1.6
const BLEACH := Rect2(8.2, 6.0, 2.6, 12.0)          # x from 8.2 to the wall, z 6..18 (mirrored on the left)
const RADIUS := 0.35
const JACK_MARK := Vector3(-8.4, 0, 21.4)
const RENEGADE_MARK := Vector3(0.45, STAGE_H, 25.3)       # beside the rostrum, not behind it: the whole host reads from the floor
const HITCH := Vector3(-6.5, 0, -15.0)              # the hitching rail, beside the road short of the porch
const VISITOR_DIR := "res://src/episode2/extras/auction/visitors/"
## [model, centre (house-local), yaw]. Not a parade line: each sits a little off square. The gate is at z -44, the porch at z 0.
const VISITORS := [
	["visitor_royal_palace", Vector3(17.0, 0, -11.0), 0.06],
	["visitor_royal_coach", Vector3(9.0, 0, -24.5), -0.08],
	["visitor_common_pair", Vector3(9.2, 0, -35.0), 0.12],
	["visitor_common_single", Vector3(-10.5, 0, -8.0), 0.1],
	["visitor_common_single", Vector3(-10.4, 0, -35.5), -0.14],
]
## Footprint half-extents (x, z) of each carriage body as built (tools/ep2_blender/build_visitor_carriages.py, 2026-11-23); each horse is its own solid.
const VISITOR_HALF := {"visitor_royal_palace": Vector2(1.9, 3.2), "visitor_royal_coach": Vector2(1.15, 2.4),
	"visitor_common_pair": Vector2(1.05, 2.0), "visitor_common_single": Vector2(0.95, 2.0)}
## Each rig's team (founder brief 2026-11-23 option 5): coats in hitch order, and whether it wears the royal harness (black + gilt, plumes).
const VISITOR_TEAM := {"visitor_royal_palace": [["white", "white", "white", "white"], true],
	"visitor_royal_coach": [["black", "black", "black", "black"], true],
	"visitor_common_pair": [["brown", "palomino"], false], "visitor_common_single": [["brown", "palomino"], false]}
const HALL_POOL := 2.6                             # chandelier pool energy; the stage keeps 2.4 over a 9 m pool plus the 6.0 key, so the block stays brightest
const HALL_WARM := Color(1.0, 0.76, 0.5)            # lamplight, a little less orange than the porch so faces read
const MURMUR_OFF := -40.0                           # before he is in the hall
const MURMUR_BED := -13.0                           # settled: under the auctioneer and the night bed
const MURMUR_SWELL := 6.0                           # dB added at the top of a swell
const MURMUR_HUSH := -24.0                          # Jack runs: the room holds its breath
const TIED_COATS := ["white", "black"]              # the two at the rail; the player's road horse keeps its stable coat
const CALL_GAP := 5.8
const CALLS := [
	"RENEGADE: Welcome, claim holders, to the Gold Rush Auction! Seven days, one pool - every ounce of GOLD you forfeit buys your share of this week's XAUT. Pro-rata, no favourites!",
	"RENEGADE: Paper at the door, paddles on the floor! Your license gets you a number - your GOLD gets you the weight. The whole mine is bidding this week!",
	"RENEGADE: Do I hear forfeit? I hear forfeit! Paddle forty-one, paddle eighty-eight - real gold in a real box, settled when the week closes!",
]
const JACK_LINES := [
	"LIL BLUNT: Eye patch, long coat... that's the face on the Sheriff's poster. Jack Hammer.",
	"JACK HAMMER: Keep staring, little man. I only came to hear what's shipping out after the sale.",
	"RENEGADE: Well now - the man on my own claim board, standing right under it! Somebody fetch the Sheriff!",
]
const FLEE_LINE := "JACK HAMMER: Another day, auctioneer."
const PRESSURE_LINE := "RENEGADE: Lead in my hall?! There he goes - the one-eyed gent's running!"
const AFTER_LINES := [
	"LIL BLUNT: The whole pot - Bitcoin AND gold - and they're riding for the rail line. 'What's shipping'... he's after the claim shipment next.",
	"RENEGADE: Ladies and gentlemen - THAT is the kind of excitement GOLD buys! Back to the week's lot!",
]
const DOOR_LINE := "DOORMAN: Evening. License? ...Mike Dean's seal - you're good. Take a number inside, they're calling the week's lot."
const BIDDERS := [["townsman_clerk", -3.0, 16.0], ["townsman_oldtimer", 3.4, 16.1], ["townsman_grandfather", -4.8, 19.6],
	["townsman_bald_worker", 4.4, 19.5], ["townsman_rancher", -5.6, 15.9], ["townsman_youth", 5.6, 19.4]]
const WATCHERS := [["townsman_oldtimer", -5.0, 11.2, 0.0], ["townsman_clerk", 4.6, 11.3, 0.0], ["townswoman_grandma", 9.4, 9.5, 0.9],
	["townsman_grandfather", -10.2, 14.0, 1.35], ["townsman_bald_worker", 10.2, 15.5, 1.35]]
const SERVERS := [
	# 2026-11-29: up the aisle and round the clerk bidder at (-3, 16) - her old legs ran straight through him
	["townsgirl_bob", [Vector3(-2, 0, 4), Vector3(0, 0, 11), Vector3(-1.4, 0, 16.6), Vector3(-3.9, 0, 17.7), Vector3(-1.4, 0, 16.6), Vector3(0, 0, 11)], "Talk"],
	# 2026-11-29: out and back between the right-hand bidders - her old legs crossed the bald bidder and cut back through the oldtimer
	["townsgirl_braided", [Vector3(5, 0, 8), Vector3(0.8, 0, 12.6), Vector3(1.9, 0, 18.0), Vector3(3.6, 0, 21.0), Vector3(7.4, 0, 22.6), Vector3(3.6, 0, 21.0),
		Vector3(1.9, 0, 18.0), Vector3(0.8, 0, 12.6)], "Talk"],
	["townswoman_lady", [Vector3(-7.4, 0, 23.0), Vector3(-9.3, 0, 23.7)], "Observe"],         # 2026-11-29: was through the bass player (0.44 m)
	["townswoman_dressmaker", [Vector3(-4.2, 0.12, 0.55), Vector3(4.2, 0.12, 0.55)], "Greet"],   # 2026-11-29: 0.75 m clear of the doorman, not 0.4
]

## The band (founder 2026-11-16; New Fixes C9 2026-11-29: on the STAGE, on its right half where the XAUt crate stood): five in an arc, the
## woman who sings at the front nearest the room (2.3 m behind the lip's fire jets, spectacle.gd JET_Z 24.3), the upright bass at the back
## by the curtain; clear of the right-hand steps' landing (x > 5.2, z < 26), the brazier (5.7, 24.55),
## the lectern and the heist's pot (front left). [model, x, z, instrument piece ("" = none), hand bone, prop offset, prop rotation].
const BAND := [
	[Ep2Extras.BAND_LEAD, 2.7, 26.6, "", "", Vector3.ZERO, Vector3.ZERO],
	[Ep2Extras.BAND_FIDDLE, 4.2, 27.4, "Auc_Fiddle", "LeftHand", Vector3(0, 0.04, 0.02), Vector3(-70, 0, 20)],
	[Ep2Extras.BAND_GUITAR, 5.3, 28.9, "Auc_Banjo", "LeftHand", Vector3(0, 0.04, 0.03), Vector3(0, 0, 110)],
	[Ep2Extras.BAND_BASS, 3.9, 30.4, "Auc_Bass", "LeftHand", Vector3(0, 0.0, 0.08), Vector3(0, 0, 180)],
	[Ep2Extras.BAND_HARMONICA, 2.4, 29.0, "Auc_Harmonica", "RightHand", Vector3(0, 0.05, 0.03), Vector3(0, 90, 0)],
]
const BAND_Y := STAGE_H + 0.02                       # they stand on the stage's boards
const BAND_PLAY := "res://src/episode2/extras/auction/band_play.gd"
const SPECTACLE := "res://src/episode2/extras/auction/spectacle.gd"
const CROWD_EXTRAS := "res://src/episode2/extras/auction/crowd_extras.gd"   # five more people in the hall (MPFB2, streamed)
## The heist (founder brief 2026-11-29): Jack and his crew take the week's pot - GOLD and Bitcoin - and leave on a surrey. Streamed, by path.
const HEIST := "res://src/episode2/extras/auction/heist.gd"
const GRAND_DRESS := "res://src/episode2/extras/auction/grand_dress.gd"   # drapes, skirt, runner, pennants (brief 2026-11-29)
const CROWD_MORE := "res://src/episode2/extras/auction/crowd_more.gd"
const SEATED := "res://src/episode2/extras/auction/seated.gd"           # New Fixes C11: an audience on the benches and bleachers (streamed)   # twenty more townsfolk: a full house (brief 2026-11-29)
## Two landmark oaks flanking the grounds' gate (z -44), staggered, clear of the lit road in, the tents, the visitor rigs and the heist's
## road out. [house-local trunk position, seed, size]. Procedural (extras/auction/oak/auction_oak.gd), streamed.
const OAK := "res://src/episode2/extras/auction/oak/auction_oak.gd"
const OAKS := [[Vector3(-18.5, 0, -49.0), 1129, 1.0], [Vector3(19.5, 0, -39.5), 2611, 0.9]]
const BAND_KIND := {"Auc_Fiddle": "fiddle", "Auc_Banjo": "banjo", "Auc_Bass": "bass", "Auc_Harmonica": "harmonica"}
const BAND_FACE := Vector3(2.0, 0, 12.0)            # they play to the room, not to the block
const SCONCES := [[-1, 4.0], [-1, 12.0], [1, 4.0], [1, 12.0], [1, 20.0], [1, 28.0], [-1, 28.6]]      # [wall side, z]
const DESK := Vector3(5.4, 0.12, 1.3)               # the license-check desk on the porch, past the hostess's walk

var built: bool = false
var phase: String = ""
var renegade: Ep2TownFolk
var jack: Ep2TownFolk
var say: Callable = Callable()                      # (text, seconds): the room's HUD speech
var _step: int = 0
var _kit: Node3D
var _rects: Array = []                              # Rect2 solids in (x, z), un-expanded
var _stage_surfaces: Dictionary = {}                # solid footprint -> top height
var _xaut_crate: Node3D
var _xaut_next_open_ms: int = 0
var _folk: Array = []                               # every shootable person but Jack
var _crowd: Array = []                              # bidders + watchers (react to the calls)
var _sitters: Array = []                            # C11: [folk, seat, stand point] - seated audience (in _folk, not the answering _crowd)
var _servers: Array = []                            # [folk, route, index, wait, pause clip]
var _doorman: Ep2TownFolk
var _band: Array = []                               # the five players (empty until all five GLBs are in the pack)
var _murmur: AudioStreamPlayer3D
## The grand-event layer (GM logos, braziers, flame jets, gold): null until the streamed script is in.
var grand: Node3D
var heist: Node3D                                   # extras/auction/heist.gd once the pack is in (null: the old flee on foot)
var dress: Node3D                                   # grand_dress.gd once the pack is in
var oaks: Array = []                                # the gate's landmark oaks (auction_oak.gd)
var _swell: float = 0.0                             # 1 just after a call or on arrival, decays to 0
var _tied: Array = []                               # the horses at the hitching rail
var visitors: Array = []                            # the parked visitor carriages (_visitors)
var _arrival: Ep2TownFolk
var _t: float = 0.0
var _line: int = -1
var _door_said: bool = false
var _side_door: Node3D
var _door_swing: float = 0.0
var _cheer: AudioStreamPlayer3D
var _bell: AudioStreamPlayer3D
var _gallop: AudioStreamPlayer3D
## 2026-11-29 heist upgrade. U3: Lil Blunt's cue and a marker in the side doorway pull the player to where he can watch the getaway (no camera
## cut: an FPS never takes the view away). U4: a robbery, not a call - the near floor backs off and ducks, a few run for the front doors,
## the band stops, the servers drop their trays. U7: people out of the player's view or beyond ANIM_LOD_FAR hold their pose instead of
## animating (web/phone cost with ~50 skinned people in the hall).
const BLUNT_CUE := "LIL BLUNT: The side door - they've got a wagon waiting out there!"
const BLUNT_CUE_AT := 2.4                           # seconds into the flee: after Hammer's own line
const EXIT_CUE_AT := Vector3(-10.45, 2.75, SIDE_DOOR_Z)
const ANIM_LOD_FAR := 25.0
const ANIM_LOD_CONE := 0.2                          # cos of ~78 deg off the view: wider than the camera's half-fov, so nobody freezes in view
const CROWD_DRAW_FAR := 60.0                        # the hall's people are not drawn past this (they are seen only through the doors)
const PANIC_BACK := [2.2, 1.6, 1.0, 0.5]
const PANIC_RUNNERS := 3
var anim_lod: bool = true
var anim_lod_held: int = 0                          # gate-readable: people holding their pose on the last LOD pass
var panic: Dictionary = {}                          # gate-readable: "backed", "runners", "trays", "band_stopped"
var _exit_cue: Node3D
var _cue_said: bool = false
var _lod_t: float = 0.0
var _trays: Array = []                              # [tray, its hand attachment, local transform] dropped in the panic


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _kit != null:
		_kit.free()                                 # the template stays out of the tree (the room moves between parents when prebuilt)


## One slice per call (the room's build steps, or its _tick when the streamed pack mounts late). True once everything is up.
func build_next() -> bool:
	if built or not Ep2Extras.has(KIT):
		return built
	match _step:
		0: _shell()
		1: _furnish()
		2: _people()
	_step += 1
	built = _step >= 3
	if built:
		reset()
	return built


## Back to the start of the visit (a retry / a resumed road): Jack at the claim board, Renegade at the block, the floor at work.
func reset() -> void:
	phase = ""
	_t = 0.0
	_line = -1
	_door_said = false
	_door_swing = 0.0
	if _side_door != null:
		_side_door.rotation.y = 0.0
	if jack != null:
		jack.visible = true
		jack.walk_clip = "Walk"
		jack.place(JACK_MARK)
		jack.face_point(RENEGADE_MARK)
		jack.hold_clip("Idle")
	if renegade != null:
		renegade.place(RENEGADE_MARK)
		renegade.face_point(Vector3(0, 0, 10))
		renegade.hold_clip("Idle")
	if heist != null:
		heist.call("reset")
	_cue_said = false
	panic.clear()
	if _exit_cue != null:
		_exit_cue.visible = false
	for t in _trays:
		var tray: Node3D = t[0]
		if is_instance_valid(tray) and is_instance_valid(t[1]):
			tray.get_parent().remove_child(tray)
			(t[1] as Node).add_child(tray)
			tray.transform = t[2]
	_trays.clear()
	_band_playing(true)


func _kit_piece(piece: String, pos: Vector3, yaw: float = 0.0, parent: Node3D = self) -> Node3D:
	var src: Node3D = _kit.find_child(piece, true, false) as Node3D if _kit != null else null
	if src == null:
		return null
	var n: Node3D = src.duplicate() as Node3D
	n.transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	Ep2Pbr.dress(n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		for si in m.mesh.get_surface_count():
			var mat: Material = m.mesh.surface_get_material(si)
			if mat != null and mat.resource_name == "Glow":
				m.set_surface_override_material(si, _lamplit_glass())
	parent.add_child(n)
	return n


## Window glass lit from inside: warm, not blown to white under the filmic curve (the kit's emission 3.0 clips).
func _lamplit_glass() -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.55, 0.32, 0.14)
	g.emission_enabled = true
	g.emission = Color(1.0, 0.58, 0.24)
	g.emission_energy_multiplier = 0.9
	g.roughness = 0.3
	return g


func _solid(cx: float, cz: float, hx: float, hz: float) -> void:
	_rects.append(Rect2(cx - hx, cz - hz, hx * 2.0, hz * 2.0))


func _label(text: String, pos: Vector3, yaw: float, size: int, color: Color = Color(0.98, 0.84, 0.46)) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.008
	l.modulate = color
	l.outline_modulate = Color(0.12, 0.06, 0.02)
	l.position = pos
	l.rotation.y = yaw
	add_child(l)


func _light(pos: Vector3, energy: float, rng: float, color: Color = Color(1.0, 0.68, 0.36)) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_energy = energy
	o.omni_range = rng
	o.light_color = color
	add_child(o)
	return o


func _sound(file: String, pos: Vector3, loop: bool, unit: float, db: float = 0.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.position = pos
	p.bus = "SFX"
	p.unit_size = unit
	p.max_distance = 160.0
	p.volume_db = db
	if Ep2Extras.has(AUDIO + file):
		var s: AudioStream = (load(AUDIO + file) as AudioStream).duplicate()
		if loop and s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		p.stream = s
	add_child(p)
	if loop and p.stream != null:
		p.autoplay = true
		p.play()
	return p


## The hall, the stage, the signage and the light: what the road already sees from the gate.
func _shell() -> void:
	_kit = (load(KIT) as PackedScene).instantiate() as Node3D
	_kit_piece("Auc_Building", Vector3.ZERO)
	_kit_piece("Auc_Stage", Vector3.ZERO)
	_xaut_crate = _kit_piece("Auc_Strongbox", XAUT_CRATE_POS, -0.3)              # mirrored with it (C9): angled to the room
	if _xaut_crate != null:
		_solid(XAUT_CRATE_POS.x, XAUT_CRATE_POS.z, 0.56, 0.45)
	_label("XAUT", XAUT_CRATE_POS + Vector3(0, 0.32, -0.34), PI - 0.3, 28)
	_dress_c11()
	_label("AUCTION HOUSE", Vector3(0, 10.55, Z0 - 0.2), PI, 150)
	var banner: MeshInstance3D = MeshInstance3D.new()
	var quad := BoxMesh.new()
	quad.size = Vector3(7.0, 0.95, 0.04)
	banner.mesh = quad
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.45, 0.06, 0.05)
	cloth.roughness = 0.9
	banner.material_override = cloth
	banner.position = Vector3(0, 7.85, Z0 - 0.16)
	add_child(banner)
	_label("GOLD RUSH AUCTION", Vector3(0, 7.85, Z0 - 0.2), PI, 72)
	_label("THIS WEEK'S CLAIM", Vector3(0, 6.5, STAGE_Z0 - 0.4), PI, 64)
	# the stage key from the truss and two chandelier pools; the porch lamps; the windows glow by their own emission
	var key := SpotLight3D.new()
	key.position = Vector3(0, 6.9, 17.0)
	key.light_color = Color(1.0, 0.8, 0.52)
	key.light_energy = 6.0
	key.spot_range = 22.0
	key.spot_angle = 34.0
	key.shadow_enabled = true
	add_child(key)
	key.look_at_from_position(key.position, RENEGADE_MARK + Vector3(0, 1.2, 0), Vector3.UP)
	# 2026-11-17 light pass: the two chandelier pools carry the room now (was 1.3 / 1.1: the floor read as silhouettes). Same places, no new lights.
	_light(Vector3(0, 6.0, 9.0), HALL_POOL, 17.0, HALL_WARM)
	_light(Vector3(0, 4.6, 25.0), 2.4, 9.0, Color(1.0, 0.74, 0.44))     # the stage's own pool: the block is the brightest place in the room
	var foot := MeshInstance3D.new()                                    # footlights: a row of oil-lamp flames along the stage lip
	var fm := BoxMesh.new()
	fm.size = Vector3(STAGE_X * 2.0 - 0.6, 0.06, 0.06)
	foot.mesh = fm
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color(1.0, 0.7, 0.35)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.66, 0.3)
	flame.emission_energy_multiplier = 1.6
	foot.material_override = flame
	foot.position = Vector3(0, STAGE_H + 0.05, STAGE_Z0 + 0.12)
	add_child(foot)
	_light(Vector3(0, 6.0, 18.5), HALL_POOL * 0.9, 16.0, HALL_WARM)
	for sx in [-1.0, 1.0]:
		_light(Vector3(sx * 5.0, 3.6, 0.9), 1.2, 7.5)
	# solids: front wall (door gap), side walls (Jack's door gap on the left), back wall, stage + steps, rail, bleachers, porch posts
	var hw: float = W * 0.5
	_solid(-(hw + DOOR_W * 0.5) * 0.5, Z0, (hw - DOOR_W * 0.5) * 0.5, 0.1)
	_solid((hw + DOOR_W * 0.5) * 0.5, Z0, (hw - DOOR_W * 0.5) * 0.5, 0.1)
	_solid(hw - 0.1, (Z0 + Z1) * 0.5, 0.1, (Z1 - Z0) * 0.5)
	var lo: float = SIDE_DOOR_Z - SIDE_DOOR_W * 0.5
	var hi: float = SIDE_DOOR_Z + SIDE_DOOR_W * 0.5
	_solid(-hw + 0.1, (Z0 + lo) * 0.5, 0.1, (lo - Z0) * 0.5)
	_solid(-hw + 0.1, (hi + Z1) * 0.5, 0.1, (Z1 - hi) * 0.5)
	_solid(0, Z1 - 0.1, hw, 0.1)
	var deck := Rect2(-STAGE_X, STAGE_Z0, STAGE_X * 2.0, STAGE_Z1 - STAGE_Z0)
	_stage_surfaces[deck] = STAGE_H
	# The CAD treads overlap so there is no gap between the three risers and the deck.
	for side in [-1.0, 1.0]:
		for k in 3:
			var cx: float = side * (STAGE_X + 0.45 + (2 - k) * 0.35)
			_stage_surfaces[Rect2(cx - 0.45, STAGE_Z0 + 0.4, 0.9, 1.6)] = STAGE_RISER * (k + 1)
	_rects.append_array(_stage_surfaces.keys())
	for i in 6:
		var x: float = -hw + 0.4 + i * (W - 0.8) / 5.0
		_solid(x, 0.25, 0.16, 0.16)
	_cheer = _sound("crowd_cheer.ogg", Vector3(0, 1.6, 17.0), false, 8.0, -4.0)
	_bell = _sound("town_draw_bell.ogg", RENEGADE_MARK + Vector3(0, 1.0, 0), false, 6.0, -6.0)
	_sound("town_saloon.ogg", Vector3(0, 2.0, 15.0), true, 7.0, -3.0)      # the night bed: heard faintly from the gate, full in the hall
	# the room's own voice (2026-11-17): the town's crowd loop under the night bed, low; it swells on arrival and at each call, hushes when Jack runs
	_murmur = _sound("town_people_loop.ogg", Vector3(0, 1.4, 16.0), true, 5.0, MURMUR_OFF)


## Block, claim board and Jack's poster, the rail and side seating, the floor's benches, chandeliers, bunting, the grounds.
func _furnish() -> void:
	_kit_piece("Auc_Lectern", Vector3(-0.85, STAGE_H, 25.5))
	_kit_piece("Auc_ClaimBoard", Vector3(-W * 0.5 + 0.22, 0.9, 19.4), -PI * 0.5)
	_label("THIS WEEK'S CLAIM\nSEVEN DAYS · ONE POOL\nGOLD IN · XAUT OUT, PRO-RATA\nNUMBERS TAKEN AT THE DOOR", Vector3(-W * 0.5 + 0.36, 3.05, 19.4), PI * 0.5, 30)
	if ResourceLoader.exists(POSTER):
		var poster := Sprite3D.new()
		poster.texture = load(POSTER)
		poster.pixel_size = 0.7 / maxf(float(poster.texture.get_width()), 1.0)
		poster.position = Vector3(-W * 0.5 + 0.24, 1.9, 22.3)
		poster.rotation.y = PI * 0.5
		add_child(poster)
	for side in [-1.0, 1.0]:
		for i in 6:
			_kit_piece("Auc_Rail", Vector3(side * (2.1 + i), 0.12, RAIL_Z))
		for k in 3:
			_kit_piece("Auc_Bleacher", Vector3(side * (BLEACH.position.x + 0.4), 0.0, BLEACH.position.y + 2.0 + 4.0 * k), 0.0 if side > 0 else PI)
		_solid(side * 4.9, RAIL_Z, 3.3, 0.08)                # bays from the aisle gap (1.6) to the seating (8.2)
		_solid(side * (BLEACH.position.x + BLEACH.size.x * 0.5), BLEACH.position.y + BLEACH.size.y * 0.5, BLEACH.size.x * 0.5, BLEACH.size.y * 0.5)
		for z in [15.2, 18.6]:
			for x in [3.6, 6.6]:
				var bench: Node3D = Ep2KitProps.instance("Twn_Bench")
				if bench != null:
					bench.position = Vector3(side * x, 0.12, z)
					add_child(bench)
					_solid(side * x, z, 0.95, 0.3)
	for z in [9.0, 18.5]:
		var ch: Node3D = Ep2KitProps.instance("Twn_Chandelier")
		if ch != null:
			ch.position = Vector3(0, 6.9, z)
			add_child(ch)
	for x in [-7.0, -3.0, 1.0, 5.0]:
		_kit_piece("Auc_Bunting", Vector3(x + 1.0, 4.05, -0.05))
	# 2026-11-16 interior pass: wall lanterns between the windows (their own flame, no new lights) and the check desk on the porch
	for row in SCONCES:
		_kit_piece("Auc_Sconce", Vector3(float(row[0]) * (W * 0.5 - 0.22), 3.3, float(row[1])), 0.0 if int(row[0]) < 0 else PI)
	# Founder 2026-11-17: a grand event - the GM logo over the block and on both walls, fire, gold (streamed script).
	if ResourceLoader.exists(SPECTACLE):
		grand = load(SPECTACLE).new()
		add_child(grand)
		grand.build(SCONCES, W * 0.5)
	if ResourceLoader.exists(GRAND_DRESS):
		dress = load(GRAND_DRESS).new()
		add_child(dress)
		dress.call("build")
	if ResourceLoader.exists(CROWD_EXTRAS): add_child(load(CROWD_EXTRAS).new())
	if _kit_piece("Auc_CheckDesk", DESK) != null:
		_solid(DESK.x, DESK.z, 0.5, 0.33)
	# the grounds: lamp posts pooling warm light up the last stretch of road, the hitching rail with two horses already tied
	for i in 6:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = -40.0 + i * 6.0
		_kit_piece("Auc_LampPost", Vector3(side * 4.6, 0, z), 0.0 if side < 0 else PI)
		_light(Vector3(side * 4.0, 2.5, z), 1.5, 7.0)
		_solid(side * 4.6, z, 0.12, 0.12)
	_kit_piece("Auc_HitchRail", HITCH, PI * 0.5)
	_solid(HITCH.x, HITCH.z, 0.12, 2.3)
	var horse_scene: PackedScene = load(LogansLakeChamber.HORSE_MODEL) if ResourceLoader.exists(LogansLakeChamber.HORSE_MODEL) else null
	var coat_i: int = 0
	for dz in [-3.0, 3.0]:
		if horse_scene == null:
			break
		var h: Node3D = Node3D.new()
		var m: Node3D = horse_scene.instantiate() as Node3D
		m.rotation.y = -PI * 0.5
		h.add_child(m)
		h.position = HITCH + Vector3(1.3, 0, dz)
		h.rotation.y = -PI * 0.5                    # nose to the rail
		add_child(h)
		h.name = "TiedHorse%d" % coat_i
		Ep2HorseCoat.apply(h, str(TIED_COATS[coat_i % TIED_COATS.size()]))      # founder 2026-11-16: not every horse brown
		coat_i += 1
		_tied.append(h)
		for ap in m.find_children("*", "AnimationPlayer", true, false):
			if (ap as AnimationPlayer).has_animation("horse_stand"):
				(ap as AnimationPlayer).play("horse_stand")
		_solid(h.position.x, h.position.z, 1.0, 0.45)
	_visitors()
	_oaks()


## The claim-night visitors' rigs parked on the grounds (founder brief 2026-11-20; rebuilt by hand 2026-11-23, "option 5": same slots and the
## same exuberant size, but real carriages - spoked wheels, springs, mouldings, gilt METAL, glass, velvet - and real horses). Each GLB is the
## carriage alone with Hitch_<i> empties; the rigged town horse is hitched on each in harness (Ep2CarriageLook) with its own idle.
## All of them sit clear of the lamp-lit road (|x| < 4.6) and the hitching rail; every body and every horse is a solid.
## The landmark oaks: big canopies at the gate so the grounds read as a place of weight from the road in (brief 2026-11-29). Trunks are solid.
func _oaks() -> void:
	if not Ep2Extras.has(OAK):
		return
	for row in OAKS:
		var oak: Node3D = load(OAK).new()
		oak.name = "LandmarkOak%d" % oaks.size()
		add_child(oak)
		oak.position = row[0]
		oak.rotation.y = float(row[1] % 628) / 100.0
		oak.call("build", int(row[1]), float(row[2]))
		var r: float = float(oak.get("trunk_diameter")) * 0.5
		_solid((row[0] as Vector3).x, (row[0] as Vector3).z, r, r)
		oaks.append(oak)


func _visitors() -> void:
	var lit := false
	var horse_scene: PackedScene = load(LogansLakeChamber.HORSE_MODEL) if ResourceLoader.exists(LogansLakeChamber.HORSE_MODEL) else null
	for v in VISITORS:
		var path: String = VISITOR_DIR + str(v[0]) + ".glb"
		if not ResourceLoader.exists(path):
			continue
		var scene: PackedScene = load(path)
		var rig: Node3D = scene.instantiate() as Node3D
		rig.name = "Visitor_%s_%d" % [v[0], visitors.size()]
		var pos: Vector3 = v[1]
		rig.transform = Transform3D(Basis(Vector3.UP, float(v[2])), pos)
		add_child(rig)
		visitors.append(rig)
		Ep2CarriageLook.dress(rig)
		var team: Array = VISITOR_TEAM[str(v[0])]
		var coats: Array = (team[0] as Array).duplicate()
		if visitors.size() % 2 == 0:
			coats.reverse()
		for h in Ep2CarriageLook.hitch_team(rig, horse_scene, coats, bool(team[1])):
			var at: Vector3 = rig.transform * (h as Node3D).position
			_solid(at.x, at.z, 0.45, 1.15)
		var half: Vector2 = VISITOR_HALF[str(v[0])]
		_solid(pos.x, pos.z, half.x, half.y)
		if str(v[0]) == "visitor_royal_palace" and not lit:
			lit = true
			_light(pos + Vector3(-4.0, 3.5, 0.0), 2.2, 11.0)       # the palace carriage catches the porch lamps' colour


func _person(model: String, pos: Vector3, height: float = 1.74) -> Ep2TownFolk:
	var f := Ep2TownFolk.new()
	f.looping_clips.assign(["Idle", "Walk", "Talk", "Observe", "Run", "Alert"])
	f.use_height = true
	add_child(f)
	f.setup(model if model.begins_with("res://") else PEOPLE + model + ".glb", height, Color(0.35, 0.3, 0.25))
	f.place(pos)
	return f


## Lend Mixamo clips between two Tripo rigs with the same bone names (Renegade has no cheer/clap; Jack has no run). Rotation tracks only,
## so a different rest height never lifts or sinks the body. The clips go into this person's own player, never the source model's library.
static func lend(folk: Ep2TownFolk, src_path: String, clips: Dictionary) -> void:
	if folk.model == null or not ResourceLoader.exists(src_path):
		return
	var src: Node = (load(src_path) as PackedScene).instantiate()
	var found: Array = src.find_children("*", "AnimationPlayer", true, false)
	var sks: Array = folk.model.find_children("*", "Skeleton3D", true, false)
	var src_sks: Array = src.find_children("*", "Skeleton3D", true, false)
	if found.is_empty() or sks.is_empty() or src_sks.is_empty():
		src.free()
		return
	var from: String = str(src.get_path_to(src_sks[0])) + ":"
	var to: String = str(folk.model.get_path_to(sks[0])) + ":"
	var ap: AnimationPlayer = folk.anim_player()
	if ap == null:
		ap = AnimationPlayer.new()
		folk.model.add_child(ap)
		ap.root_node = NodePath("..")
	var lib: AnimationLibrary = ap.get_animation_library("lent") if ap.has_animation_library("lent") else AnimationLibrary.new()
	for dst in clips:
		var a: Animation = (found[0] as AnimationPlayer).get_animation(clips[dst])
		if a == null:
			continue
		a = a.duplicate(true)
		for t in range(a.get_track_count() - 1, -1, -1):
			var path: String = str(a.track_get_path(t))
			if a.track_get_type(t) != Animation.TYPE_ROTATION_3D or not path.begins_with(from):
				a.remove_track(t)
			else:
				a.track_set_path(t, NodePath(to + path.substr(from.length())))
		a.loop_mode = Animation.LOOP_LINEAR if dst in ["Idle", "Talk", "Run", "Walk"] else Animation.LOOP_NONE
		lib.add_animation(dst, a)
	if not ap.has_animation_library("lent"):
		ap.add_animation_library("lent", lib)
	src.free()
	folk._bind_clips()


func _people() -> void:
	renegade = _person(RENEGADE, RENEGADE_MARK, 1.82)
	renegade.name = "Renegade"
	renegade.turn_rate = 3.2                         # C10: a host turns with presence, not the 7/s whip (probe: 7.9 rad/s)
	lend(renegade, JACK, {"Cheer": "cheer", "Clap": "clap", "Agree": "agree"})   # his own Idle/Talk/Greet/Point; the floor-work gestures lent
	# Founder 2026-11-16: his arms folded into the torso. The same per-instance arm override that fixed Utah (gold_town.gd): this copy only.
	preload("res://src/episode2/actors/ep2_armory_pose.gd").install(renegade)
	jack = _person(JACK, JACK_MARK, 1.84)
	jack.name = "JackHammer"
	lend(jack, DUDE, {"Run": "run_001"})
	for row in BIDDERS:
		var f: Ep2TownFolk = _person(row[0], Vector3(row[1], 0.12, row[2]))
		f.face_point(RENEGADE_MARK)
		_attach(f, "Auc_Paddle", Vector3(0, 0.02, 0.04), Vector3(0, 0, 90))
		_crowd.append(f)
	for row in WATCHERS:
		var f: Ep2TownFolk = _person(row[0], Vector3(row[1], row[3] if row[3] > 0.0 else 0.12, row[2]))      # the floor, or a seating tier
		f.face_point(RENEGADE_MARK)
		_crowd.append(f)
	if Ep2Extras.has(CROWD_MORE):
		_crowd.append_array(load(CROWD_MORE).populate(self))
	for row in SERVERS:
		var route: Array = row[1]
		var f: Ep2TownFolk = _person(row[0], route[0] + Vector3(0, 0.12, 0), 1.68)
		if row[2] == "Talk":
			_attach(f, "Auc_Tray", Vector3(0.0, 0.08, 0.06), Vector3(0, 0, 90))
		_servers.append([f, route, 0, randf() * 2.0, row[2]])
	_doorman = _person(doorman_model(), Vector3(2.6, 0.12, 1.3), 1.84)
	_doorman.face_point(Vector3(0, 0, -20))
	_arrival = _person("townsman_youth", Vector3(-7.0, 0, -36.0))
	_arrival.walk_path([Vector3(-1.4, 0, -6.0), Vector3(-0.8, 0.12, 1.0), Vector3(-2.6, 0.12, 10.6)], 1.3)
	_folk = _crowd + [renegade, _doorman, _arrival]
	for s in _servers:
		_folk.append(s[0])
	if Ep2Extras.has(SEATED):                        # after everyone who stands or walks: each seat is checked against them
		_sitters = load(SEATED).populate(self)
		for row in _sitters:
			_folk.append(row[0])
	_build_band()
	_folk.append_array(_band)                           # stepped and shootable like everyone else, but not part of the answering crowd
	if Ep2Extras.has(HEIST):
		heist = load(HEIST).new()
		add_child(heist)
		heist.call("setup", self)
		_folk.append_array(heist.call("people"))      # his crew and his driver: people, stepped and shootable
	_side_door = Node3D.new()
	_side_door.position = Vector3(-W * 0.5 + 0.1, 0.12, SIDE_DOOR_Z - SIDE_DOOR_W * 0.5)
	add_child(_side_door)
	var leaf := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 2.45, SIDE_DOOR_W - 0.06)
	leaf.mesh = bm
	leaf.position = Vector3(0, 1.22, SIDE_DOOR_W * 0.5)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.22, 0.14, 0.08)
	leaf.material_override = wood
	_side_door.add_child(leaf)
	_gallop = _sound("horse_whinny.ogg", Vector3(-W * 0.5 - 12.0, 1.0, SIDE_DOOR_Z + 6.0), false, 10.0)
	_build_exit_cue()
	for f in _folk:
		for mi in (f as Node).find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visibility_range_end = CROWD_DRAW_FAR
			(mi as MeshInstance3D).visibility_range_end_margin = 4.0
			(mi as MeshInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


## The objective marker for the getaway (U3): a gold chevron over the side doorway, pointing down at it, drawn over the walls like any FPS
## waypoint. Emissive and unshaded - no light added (the Compatibility renderer's per-object light limit).
func _build_exit_cue() -> void:
	_exit_cue = Node3D.new()
	_exit_cue.name = "ExitCue"
	add_child(_exit_cue)
	_exit_cue.position = EXIT_CUE_AT
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.82, 0.32)
	m.no_depth_test = true
	m.render_priority = 10
	for side in [-1.0, 1.0]:
		var bar := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.05, 0.34, 0.07)
		bar.mesh = b
		bar.material_override = m
		bar.position = Vector3(0, 0, 0.1 * side)
		bar.rotation.x = 0.7 * side
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_exit_cue.add_child(bar)
	_exit_cue.visible = false


func exit_cue_shown() -> bool:
	return _exit_cue != null and _exit_cue.visible


## The hall's doorman: the founder's second checker once his GLB is in the pack, the rancher until then.
static func doorman_model() -> String:
	return Ep2Extras.CHECKER_B if ResourceLoader.exists(Ep2Extras.CHECKER_B) else "townsman_rancher"


## True when all five players' models are in the pack. A part-band (or stand-in faces) is never shown.
static func band_ready() -> bool:
	for row in BAND:
		if not ResourceLoader.exists(str(row[0])):
			return false
	return true


func _build_band() -> void:
	if not band_ready():
		return
	for row in BAND:
		var lead: bool = _band.is_empty()
		var f: Ep2TownFolk = _person(str(row[0]), Vector3(row[1], BAND_Y, row[2]), 1.66 if lead else 1.78)
		f.name = "Band%d" % _band.size()
		f.looping_clips.assign(["Idle", "Play", "Talk"])
		f.face_point(BAND_FACE)
		var lead_sings: bool = _band.is_empty() and f.anim_player() != null and f.anim_player().has_animation("Talk")
		f.hold_clip("Talk" if lead_sings else ("Play" if f.anim_player() != null and f.anim_player().has_animation("Play") else "Idle"))
		# Founder 2026-11-17: the instrumentalists really play - the body holds the instrument, both hands are on it.
		var kind: String = str(BAND_KIND.get(str(row[3]), "lead"))
		var piece: Node3D = _kit_copy(str(row[3])) if str(row[3]) != "" else null
		var bow_piece: Node3D = _kit_copy("Auc_FiddleBow") if kind == "fiddle" else null
		var play: Node = load(BAND_PLAY).new()
		play.name = "Plays"
		f.add_child(play)
		if not play.setup(f, kind, piece, bow_piece):
			play.queue_free()
			for extra in [piece, bow_piece]:
				if extra != null: extra.queue_free()
			if str(row[3]) != "":
				_attach(f, str(row[3]), row[5], row[6], str(row[4]))
		_band.append(f)
	# one soft warm pool on them; the block stays the brightest place in the room (stage pool 2.4, key 6.0)
	_light(Vector3(3.8, 3.6, 27.6), 0.8, 5.5, Color(1.0, 0.76, 0.5))       # over them on the stage (C9)


## New Fixes C11 (founder 2026-11-29: "dress the empty space ... crates of lots, a clerk's table"). Kit pieces already in the pack, no new
## art: the lots waiting their turn upstage (iron-bound boxes, no XAUT label - the week's claim is the only labelled one), and the
## clerk's desk inside the door where the numbers are taken (the claim board: "NUMBERS TAKEN AT THE DOOR"), his lamp lit, his chair
## against the wall (extras/auction/seated.gd seats the clerk in it). Clear of the aisle, the runners' doors and Jack's ways.
const LOTS := [[Vector3(-5.4, STAGE_H, 30.55), 0.2], [Vector3(-4.55, STAGE_H, 30.9), -0.12], [Vector3(-6.15, STAGE_H, 29.95), 0.55]]
const CLERK_DESK := Vector3(-9.4, 0.12, 4.4)         # 1.8 m along the wall (z), the sitter's side to the wall (-x)
const CLERK_CHAIR := Vector3(-10.25, 0.12, 4.4)


func _dress_c11() -> void:
	for lot in LOTS:
		_kit_piece("Auc_Strongbox", lot[0], float(lot[1]))
	var desk: Node3D = Ep2KitProps.instance("Twn_Desk")
	if desk == null:
		return
	desk.position = CLERK_DESK
	desk.rotation.y = PI * 0.5
	add_child(desk)
	_solid(CLERK_DESK.x, CLERK_DESK.z, 0.47, 0.92)
	var chair: Node3D = Ep2KitProps.instance("Twn_DeskChair")
	if chair != null:
		chair.position = CLERK_CHAIR
		chair.rotation.y = PI * 0.5
		add_child(chair)
	var lamp: Node3D = Ep2KitProps.instance("Twn_DeskLamp")
	if lamp != null:
		lamp.position = CLERK_DESK + Vector3(0.1, 0.81, -0.62)
		add_child(lamp)                              # its own flame; no extra light (the web renderer's per-object light budget)


## A dressed copy of a kit piece, not yet parented (null when the kit lacks it).
func _kit_copy(piece: String) -> Node3D:
	var src: Node3D = _kit.find_child(piece, true, false) as Node3D
	if src == null:
		return null
	var p: Node3D = src.duplicate() as Node3D
	p.name = piece
	Ep2Pbr.dress(p)
	return p


func _attach(f: Ep2TownFolk, piece: String, pos: Vector3, rot: Vector3, bone: String = "RightHand") -> void:
	var src: Node3D = _kit.find_child(piece, true, false) as Node3D
	if src == null:
		return
	var p: Node3D = src.duplicate() as Node3D
	p.name = piece
	Ep2Pbr.dress(p)
	f.attach_prop(p, bone, pos, rot)


## True while the player is inside the hall's walls.
func inside(p: Vector3) -> bool:
	return p.z > Z0 + 0.3 and p.z < Z1 and absf(p.x) < W * 0.5


## Episode 2 uses a floor height under the player's feet, as at the town and lake porches.
func stage_floor(p: Vector3) -> float:
	var height := 0.0
	var feet := Vector2(p.x, p.z)
	for footprint: Rect2 in _stage_surfaces:
		if footprint.has_point(feet):
			height = maxf(height, _stage_surfaces[footprint])
	return height


func can_reach_xaut(p: Vector3) -> bool:
	return _xaut_crate != null and stage_floor(p) == STAGE_H \
		and absf(p.y - STAGE_H) <= 0.35 and p.distance_to(XAUT_CRATE_POS) <= XAUT_INTERACT_RANGE


func open_xaut() -> bool:
	if Time.get_ticks_msec() < _xaut_next_open_ms:
		return false
	var result: Error = OS.shell_open(XAUT_PROTOCOL_URL)
	_xaut_next_open_ms = Time.get_ticks_msec() + XAUT_OPEN_COOLDOWN_MS
	return result == OK


## Grounded feet can clear one riser. Airborne feet must already be above a surface to move over it.
func collide(p: Vector3, can_step: bool = false) -> Vector3:
	var clearance: float = p.y + (STAGE_RISER if can_step else 0.0) + 0.001
	for _pass in 2:
		for r: Rect2 in _rects:
			var height: float = _stage_surfaces.get(r, 0.0)
			if height > 0.0 and clearance >= height:
				continue
			# Keep stair collision close to each tread so it cannot block the adjacent tread.
			var rr: Rect2 = r.grow(0.001 if height > 0.0 and height < STAGE_H else RADIUS)
			if not rr.has_point(Vector2(p.x, p.z)):
				continue
			var dl: float = p.x - rr.position.x
			var dr: float = rr.end.x - p.x
			var dn: float = p.z - rr.position.y
			var df: float = rr.end.y - p.z
			var m: float = minf(minf(dl, dr), minf(dn, df))
			if m == dl: p.x = rr.position.x
			elif m == dr: p.x = rr.end.x
			elif m == dn: p.z = rr.position.y
			else: p.z = rr.end.y
	return p


## Any shot near the event is pressure: Jack does not wait to see where the next one goes.
func pressure() -> void:
	if built and phase in ["", "calls", "jack"]:
		_say(PRESSURE_LINE if renegade != null and not renegade.dead else FLEE_LINE, 3.5)
		if heist != null:
			_steal(true)                                # he does not wait for the floor: he snatches the pot at a run
		else:
			_flee()


## A round along (eye, dir) in local space: a person falls (COMMON-SENSE RULE); Jack is never killed here - the shot sends him running.
func shot(eye: Vector3, dir: Vector3) -> bool:
	if not built:
		return false
	for f in _folk + [jack]:
		var folk: Ep2TownFolk = f
		if folk == null or folk.dead or not folk.visible:
			continue
		var centre: Vector3 = folk.position + Vector3(0, 1.0, 0)
		var t: float = (centre - eye).dot(dir)
		if t > 0.0 and t < 120.0 and (eye + dir * t).distance_to(centre) < 0.45:
			if folk == jack:
				pressure()
			else:
				folk.fall_dead()
				pressure()
			return true
	return false


## The auctioneer speaks in his locked ElevenLabs voice (founder 2026-11-15: voice id X0KF3ROqwE8cLCsWuhs6, assets/town-audio.json "renegade"). A line
## whose take is in the town voice bank plays it, and the caption lasts as long as the take; a line with no take yet (generation needs the ElevenLabs key,
## assets/town-audio.json lines_pending_rerecord) is shown as text on its usual timing - never silent in a way the player cannot read.
func _say(text: String, seconds: float) -> void:
	var shown_for: float = seconds
	var parts: PackedStringArray = text.split(": ", true, 1)
	if parts.size() == 2 and parts[0] == "RENEGADE":
		var id: String = Ep2TownVoiceBank.id_for("renegade", parts[1])
		var take: AudioStream = Ep2TownVoiceBank.stream(id) if id != "" else null
		if take != null:
			AudioManager.play_voice(id, take)
			shown_for = take.get_length() + Ep2Speech.GAP
	if say.is_valid():
		say.call(text, shown_for)


## The crowd bed's level: off outside the hall's story, a settled murmur inside, +MURMUR_SWELL on a swell, hushed while Jack flees.
func murmur_target() -> float:
	if phase == "":
		return MURMUR_OFF
	if phase == "flee":
		return MURMUR_HUSH
	if phase == "steal":
		return MURMUR_BED + MURMUR_SWELL                # the floor erupts: the pot is going
	return MURMUR_BED + MURMUR_SWELL * _swell


func _tick_murmur(delta: float) -> void:
	_swell = maxf(0.0, _swell - delta / 3.5)            # a swell takes about 3.5 s to settle
	if _murmur != null:
		_murmur.volume_db = move_toward(_murmur.volume_db, murmur_target(), delta * 14.0)


func _set_phase(p: String) -> void:
	phase = p
	if p in ["calls", "after"]:
		_swell = 1.0
		if grand != null: grand.burst()                                    # arrival, and the room letting go once Jack is out the door
	_t = 0.0
	_line = -1
	phase_changed.emit(p)


## Jack and his crew move on the pot (heist.gd): the floor turns to them, scrambles back from the block, and the room hears it.
func _steal(fast: bool = false) -> void:
	if phase in ["steal", "flee", "after", "left"] or heist == null:
		return
	_set_phase("steal")
	heist.call("begin", fast)
	_sound("town_panic_00.ogg", Vector3(-2.5, 1.5, 21.0), false, 7.0).play()
	_panic()


## A robbery in a full hall (U4): everyone turns to Jack; the bleachers watch on their feet; the floor nearest the block backs well off and
## ducks (the startle flinch), the rest step back; a few at the back run out of the front doors; the band stops; the servers drop their trays.
## Every new walk is checked against where everyone else stands and is going, so nobody walks through anybody (the gate samples it).
func _panic() -> void:
	var block := Vector3(-3.0, 0.0, 24.0)
	if not _sitters.is_empty():
		load(SEATED).stand_up(_sitters, jack.position)   # the audience gets to its feet where it sat (C11)
	var taken: Array = []                            # points people stand on or are walking to
	for f in _folk + [jack]:
		if f != null and not (f as Ep2TownFolk).dead:
			taken.append((f as Node3D).position)
	var runners: Array = _pick_runners(taken)
	var backed: int = 0
	var order: Array = _crowd.duplicate()
	order.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.position.distance_to(block) < b.position.distance_to(block))
	for f in order:
		var folk: Ep2TownFolk = f
		if folk.dead:
			continue
		folk.face_point(jack.position)
		folk.hold_clip("Alert")                       # held, not one frame (C10)
		if runners.has(folk) or folk.position.y > 0.5 or not inside(folk.position):
			continue                                     # running / on the bleachers / outside: they only turn
		var away: Vector3 = (folk.position - Vector3(block.x, folk.position.y, block.z)) * Vector3(1, 0, 1)
		var d: float = away.length()
		if d > 9.0 or d < 0.01:
			continue
		for back in (PANIC_BACK if d < 6.5 else [0.8, 0.5]):
			var to: Vector3 = collide(folk.position + away.normalized() * float(back))
			if _walk_clear(folk.position, to, taken, 0.62):
				taken.append(to)
				folk.walk_to(to, 1.9)
				folk.startle(jack.position, randf() * 0.3)   # the flinch first: a duck at the knees, then the step back
				backed += 1
				break
	for s in _servers:
		var server: Ep2TownFolk = s[0]
		if server.dead:
			continue
		server.stop()
		server.startle(jack.position, randf() * 0.2)
		var tray: Node3D = server.held_prop("Auc_Tray")
		if tray != null:
			var att: Node = tray.get_parent()
			var local: Transform3D = tray.transform
			var at: Vector3 = to_local(tray.global_position)
			att.remove_child(tray)
			add_child(tray)
			tray.transform = Transform3D(Basis(Vector3.UP, server.rotation.y + 0.6) * Basis.from_scale(tray.transform.basis.get_scale()),
				Vector3(at.x, (0.13 if inside(at) else 0.01), at.z) + Vector3(0.25, 0, 0.15))
			_trays.append([tray, att, local])
	_band_playing(false)
	panic = {"backed": backed, "runners": runners.size(), "trays": _trays.size(), "band_stopped": not _band.is_empty()}


## Up to PANIC_RUNNERS of the floor at the back of the hall whose way to the centre aisle and out of the front doors is clear of everyone.
func _pick_runners(taken: Array) -> Array:
	var picked: Array = []
	# Two passes (flake fix 2026-12-02: with the crowd where it happened to stand, the first pass alone sometimes found ONE clear runner):
	# first the people nearest the aisle on the main floor, then the rest of the floor with two more lanes. Every path is still checked
	# against everyone (_walk_clear), so a wider search never lets anybody run through anybody.
	var lanes: Array = [-0.55, 0.55, 0.0]
	for wide in [false, true]:
		if picked.size() >= PANIC_RUNNERS:
			break
		if wide:
			lanes.append_array([-1.1, 1.1])
		_pick_runners_pass(taken, picked, lanes, wide)
	return picked


func _pick_runners_pass(taken: Array, picked: Array, lanes: Array, wide: bool) -> void:
	var pool: Array = []
	for f in _crowd:
		var folk: Ep2TownFolk = f
		if folk.dead or picked.has(folk) or folk.position.y >= 0.5 or not inside(folk.position):
			continue
		var on_floor: bool = folk.position.z > 4.0 and folk.position.z < 16.5 and absf(folk.position.x) < 6.5
		var wider: bool = folk.position.z > 2.5 and folk.position.z < 19.0 and absf(folk.position.x) < 8.5
		if (on_floor and not wide) or (wide and wider and not on_floor):
			pool.append(folk)
	pool.sort_custom(func(a: Node3D, b: Node3D) -> bool: return absf(a.position.x) < absf(b.position.x))
	for folk in pool:
		if picked.size() >= PANIC_RUNNERS:
			break
		for lane in lanes:
			var y: float = (folk as Node3D).position.y
			var path: Array = [Vector3(float(lane), y, (folk as Node3D).position.z - 0.6), Vector3(float(lane), y, Z0 + 0.6),
				Vector3(float(lane) * 3.0, 0.0, Z0 - 5.0)]
			var ok: bool = true
			var from: Vector3 = (folk as Node3D).position
			for w in path:
				ok = ok and _walk_clear(from, w, taken, 0.55, folk)
				from = w
			if ok:
				lanes.erase(lane)
				(folk as Ep2TownFolk).walk_clip = "Run" if (folk as Ep2TownFolk).anim_player() != null and (folk as Ep2TownFolk).anim_player().has_animation("Run") else "Walk"
				(folk as Ep2TownFolk).walk_path(path, 3.0)
				taken.append_array(path)
				picked.append(folk)
				break


## True when the straight walk from `a` to `b` passes no one in `taken` closer than `clear` metres (bar the walker's own spot at `a`).
func _walk_clear(a: Vector3, b: Vector3, taken: Array, clear: float, _who: Node = null) -> bool:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	for q in taken:
		var aq := Vector2((q as Vector3).x - a.x, (q as Vector3).z - a.z)
		if aq.length() < 0.05:
			continue
		var t: float = clampf(aq.dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		if (aq - ab * t).length() < clear:
			return false
	return true


func _band_playing(on: bool) -> void:
	for f in _band:
		var play: Node = (f as Node).get_node_or_null("Plays")
		if play != null and "playing" in play:
			play.set("playing", on)
		var ap: AnimationPlayer = (f as Ep2TownFolk).anim_player()
		if ap != null:
			if on and not ap.is_playing() and ap.current_animation != "":
				ap.play()
			elif not on and ap.is_playing():
				ap.pause()


func band_playing() -> bool:
	for f in _band:
		var ap: AnimationPlayer = (f as Ep2TownFolk).anim_player()
		if ap != null and ap.is_playing():
			return true
	return false


## Lil Blunt's interact over a dropped piece of the pot (U8): pick it up, or hand it back to Renegade at the block. "" = nothing here.
func loot_prompt(p: Vector3) -> String:
	if heist == null:
		return ""
	if bool(heist.call("can_return", p)):
		return "Return %s to Renegade" % str(heist.call("piece_name", heist.get("held_by_player")))
	var id: String = heist.call("loot_near", p)
	return ("Pick up %s" % str(heist.call("piece_name", id))) if id != "" else ""


func use_loot(p: Vector3) -> bool:
	if heist == null:
		return false
	if bool(heist.call("can_return", p)):
		return bool(heist.call("return_loot"))
	var id: String = heist.call("loot_near", p)
	return id != "" and bool(heist.call("pick_loot", id))


## Animation LOD (U7): a person out of the player's view, or past ANIM_LOD_FAR, holds his pose (the AnimationPlayer and the band's hand
## solver stop); in view he plays. The story's actors (Jack, Renegade, the crew, the driver) always play. Re-checked four times a second.
func _tick_anim_lod(delta: float, p: Vector3, fwd: Vector3) -> void:
	_lod_t -= delta
	if _lod_t > 0.0:
		return
	_lod_t = 0.25
	var look := Vector2(fwd.x, fwd.z).normalized()
	var keep: Array = [jack, renegade] + (heist.call("people") if heist != null else [])
	anim_lod_held = 0
	for f in _folk:
		var folk: Ep2TownFolk = f
		if folk == null or keep.has(folk):
			continue
		var ap: AnimationPlayer = folk.anim_player()
		if ap == null:
			continue
		var to := Vector2(folk.position.x - p.x, folk.position.z - p.z)
		var d: float = to.length()
		var seen: bool = not anim_lod or d < 3.0 or (d < ANIM_LOD_FAR and to.normalized().dot(look) > ANIM_LOD_CONE)
		if ap.active != seen:
			ap.active = seen
			var play: Node = folk.get_node_or_null("Plays")
			if play != null:
				play.process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
		if not seen:
			anim_lod_held += 1


func _flee() -> void:
	if phase in ["flee", "after", "left"] or jack == null:
		return
	_set_phase("flee")
	_door_swing = 0.0
	if heist != null:
		_say(FLEE_LINE, 2.5)
		_cue_said = false
		heist.call("flee")
		for f in _crowd:
			if not (f as Ep2TownFolk).dead:
				(f as Ep2TownFolk).face_point(jack.position)
				(f as Ep2TownFolk).hold_clip("Alert")      # held: play_clip alone lasted one frame (C10)
		return
	jack.walk_clip = "Run"
	jack.walk_path([Vector3(-9.8, 0.12, SIDE_DOOR_Z - 0.6), Vector3(-W * 0.5 - 1.5, 0.12, SIDE_DOOR_Z), Vector3(-W * 0.5 - 9.0, 0, SIDE_DOOR_Z + 9.0),
		Vector3(-W * 0.5 - 30.0, 0, SIDE_DOOR_Z + 30.0)], 5.2)
	for f in _crowd:
		if not (f as Ep2TownFolk).dead:
			(f as Ep2TownFolk).face_point(jack.position)
			(f as Ep2TownFolk).hold_clip("Alert")      # held: play_clip alone lasted one frame (C10)


## The room's frame: `p` the player (local), `fwd` his view direction (local).
func tick(delta: float, p: Vector3, fwd: Vector3) -> void:
	if not built:
		return
	_t += delta
	for f in _folk + [jack]:
		if f != null:
			(f as Ep2TownFolk).step(delta)
	if heist != null:
		heist.call("tick", delta)                    # after the steps: seated riders and carried props win over the walk
	_tick_anim_lod(delta, p, fwd)
	_tick_exit_cue(delta, p)
	_tick_servers(delta)
	_tick_reactions(delta)
	_tick_murmur(delta)
	if _arrival != null and not _arrival.is_walking() and not _arrival.dead:
		_arrival.face_point(RENEGADE_MARK)
	if not _door_said and _doorman != null and not _doorman.dead and p.distance_to(_doorman.position) < 4.0:
		_door_said = true
		_doorman.face_point(p)
		_doorman.play_clip("Talk")
		_say(DOOR_LINE, 4.5)
	match phase:
		"":
			if inside(p) and p.z > Z0 + 1.0:
				_set_phase("calls")
				if _bell.stream != null: _bell.play()
		"calls":
			var due: int = int(_t / CALL_GAP)
			if due > _line and due < CALLS.size():
				_line = due
				if not renegade.dead:
					_say(CALLS[_line], CALL_GAP - 0.3)
					renegade.gesture(["Greet", "Point", "Cheer"][_line])
				_react()
			var to_jack: Vector3 = jack.position + Vector3(0, 1.5, 0) - (p + Vector3(0, 1.5, 0))
			var seen: bool = to_jack.length() < 16.0 and to_jack.normalized().dot(fwd.normalized()) > 0.93
			if (_line >= 1 and seen) or _t > CALL_GAP * CALLS.size() + 1.5:
				_set_phase("jack")
		"jack":
			var due: int = int(_t / 3.9)
			if due > _line and due < JACK_LINES.size():
				_line = due
				var text: String = JACK_LINES[_line]
				if not (text.begins_with("RENEGADE") and renegade.dead):
					_say(text, 3.7)
				if _line == 1:
					jack.face_point(p)
					jack.gesture("Talk")
				if _line == 2:
					renegade.gesture("Point")
					renegade.face_point(jack.position)
			if _t > 3.9 * JACK_LINES.size():
				if heist != null:
					_steal()
				else:
					_say(FLEE_LINE, 2.5)
					_flee()
		"flee":
			_door_swing = minf(1.0, _door_swing + delta * 3.0) if jack.position.z > SIDE_DOOR_Z - 2.0 or jack.position.x < -9.0 else _door_swing
			_side_door.rotation.y = -1.9 * _door_swing
			if heist != null:
				if bool(heist.get("gone")):
					jack.visible = false
					_set_phase("after")
					_band_playing(true)
			elif not jack.is_walking():
				jack.visible = false
				if _gallop.stream != null: _gallop.play()
				_set_phase("after")
		"after":
			_side_door.rotation.y = lerpf(_side_door.rotation.y, -0.2, clampf(delta, 0.0, 1.0))
			var due: int = int(_t / 4.2)
			if due > _line and due < AFTER_LINES.size():
				_line = due
				if not (AFTER_LINES[_line].begins_with("RENEGADE") and renegade.dead):
					_say(AFTER_LINES[_line], 4.0)
					if _line == 1:
						renegade.face_point(Vector3(0, 0, 10))
						renegade.gesture("Cheer")
						_react()
						if grand != null: grand.shower()
			if p.z < Z0 - 0.6 and _t > 1.0:
				_set_phase("left")


## U3: once the crew are out of the side door, Lil Blunt says where they went and the doorway is marked until he is in it (or they are gone).
func _tick_exit_cue(_delta: float, p: Vector3) -> void:
	if _exit_cue == null:
		return
	var running: bool = heist != null and phase == "flee" and str(heist.get("phase")) in ["out", "ride"]
	if running and not _cue_said and _t > BLUNT_CUE_AT:
		_cue_said = true
		_say(BLUNT_CUE, 3.2)
	var at_door: bool = Vector2(p.x - EXIT_CUE_AT.x, p.z - EXIT_CUE_AT.z).length() < 1.8 or p.x < -W * 0.5
	_exit_cue.visible = running and _t > BLUNT_CUE_AT and not at_door
	if _exit_cue.visible:
		_exit_cue.position = EXIT_CUE_AT + Vector3(0, 0.12 * sin(_t * 4.0), 0)


## The floor answers the block: paddles up, applause. People, not a chorus line (founder 2026-11-14: "they cheer like robots"): each one
## answers in his own time (REACT_SPREAD), with his own choice of cheer, clap or a nod (REACT_WEIGHTS), a few only look on, and the room's one
## cheer recording is not struck again on top of itself (CHEER_COOLDOWN; between whoops the claps carry the reaction).
const REACT_SPREAD := 0.55
const REACT_WEIGHTS := [["Cheer", 0.34], ["Clap", 0.38], ["Agree", 0.18], ["", 0.10]]
const CHEER_COOLDOWN := 7.0
var _react_queue: Array = []                       # [folk, seconds until he moves, clip]
var _cheer_at: float = -INF
## How many times the cheer recording was started, and every [seconds after the call, clip] the floor was given (the gate reads these).
var cheers_played: int = 0
var react_log: Array = []


func _react() -> void:
	_swell = maxf(_swell, 0.7)
	if grand != null: grand.burst()
	if _cheer.stream != null and _t - _cheer_at >= CHEER_COOLDOWN:
		_cheer_at = _t
		cheers_played += 1
		_cheer.pitch_scale = randf_range(0.94, 1.06)
		_cheer.play()
	_react_queue.clear()
	react_log.clear()
	# each person gets his own slot in the spread (shuffled, jittered inside it): two never answer on the same frame by chance
	var answering: Array = _crowd.filter(func(f: Ep2TownFolk) -> bool: return not f.dead)
	answering.shuffle()
	for i in answering.size():
		var f: Ep2TownFolk = answering[i]
		var roll: float = randf()
		var clip: String = ""
		for w in REACT_WEIGHTS:
			roll -= float(w[1])
			if roll <= 0.0:
				clip = str(w[0])
				break
		var wait: float = (float(i) + 0.1 + randf() * 0.8) / float(answering.size()) * REACT_SPREAD
		react_log.append([wait, clip])
		if clip != "":
			_react_queue.append([f, wait, clip])


## Each person starts his own answer when his moment comes.
func _tick_reactions(delta: float) -> void:
	for i in range(_react_queue.size() - 1, -1, -1):
		var r: Array = _react_queue[i]
		r[1] = float(r[1]) - delta
		if float(r[1]) > 0.0:
			continue
		var f: Ep2TownFolk = r[0]
		_react_queue.remove_at(i)
		if is_instance_valid(f) and not f.dead and phase in ["calls", "jack", "after"]:
			if not f.gesture(str(r[2]), randf_range(0.9, 1.12)):
				f.gesture("Clap")


func _tick_servers(delta: float) -> void:
	if phase in ["steal", "flee"]:
		return                                          # they stand where the robbery caught them
	for s in _servers:
		var f: Ep2TownFolk = s[0]
		if f.dead:
			continue
		if f.is_walking():
			continue
		s[3] -= delta
		if s[3] > 0.0:
			if f.current_clip() != str(s[4]).to_lower():
				f.play_clip(s[4])
			continue
		var route: Array = s[1]
		s[2] = (int(s[2]) + 1) % route.size()
		f.walk_to(route[s[2]] + Vector3(0, 0.12, 0), 1.25)
		s[3] = 1.8 + randf() * 2.2
