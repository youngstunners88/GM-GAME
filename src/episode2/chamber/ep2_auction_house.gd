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
## The back door (founder 2026-12-03: "in the robbery panic the people run out the BACK of the hall, not the front doors"): in the back
## wall's right-hand corner, between the stage's right steps (x <= 8.1) and the right wall - the far side from Jack's side door, his crew's
## OUT_WAY and the surrey (all on the left). Mirrors tools/ep2_cad/auction_house_cad.py BACK_DOOR_*.
const BACK_DOOR_X := 9.2
const BACK_DOOR_W := 1.4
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
## FIX THE SHIT F11 (founder 2026-12-06: "Jack Hammer is just standing there"): he is not in the hall when the player walks in. A little
## into the first call he comes in by the side door (where his wagon waits), walks along the wall to his mark under the claim board and
## watches the pot; on the third call ("paddle forty-one, paddle eighty-eight") he bids, and the auctioneer points him out. Then the
## recognition, his nod to the crew on the auctioneer's "fetch the Sheriff", and the steal.
const JACK_OUTSIDE := Vector3(-12.6, 0.0, 26.0)     # out of the side door (the wall is x -11), where the wagon waits
const JACK_WAY_IN := [Vector3(-10.25, 0.12, 25.7), Vector3(-10.2, 0.12, 22.9), Vector3(-8.4, 0.12, 21.4)]
const JACK_ENTERS_AT := 2.5                         # seconds into the first call
const JACK_IN_SPEED := 1.25                         # an unhurried stroll: he means to be seen bidding
const POT_AT := Vector3(-3.0, STAGE_H, 24.3)        # what he watches between moves (heist.gd POT gold_box)
## Real bidding (F11: "everyone in it is a complete failure"): on these calls paddles go up one at a time, the auctioneer turns and points
## at each bid, and the people beside a bidder turn to look at him. [seconds into the call, bidder index (BIDDERS order) or "jack"].
## Only the opening welcome gets the room's applause (_react); the after-line gets it again.
const BIDS := {1: [[2.0, 1], [4.6, 3]], 2: [[2.4, 0], [3.7, "jack"]]}
const BID_LOOK := 2.4                               # seconds the neighbours look at a bidder before turning back to the block
const BID_NEAR := 3.6                               # who turns to look (metres); Jack's bid turns heads further off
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
	# F11: was townsgirl_braided, whose own Walk holds an arm out 5 poses in 12 (folk_clip_audit.gd). The grandma walks, idles and talks
	# clean, and her twin (the bleacher watcher at 9.4, 9.5) is 4.6 m from the nearest point of this round (the dressmaker would be 1.9 m)
	["townswoman_grandma", [Vector3(5, 0, 8), Vector3(0.8, 0, 12.6), Vector3(1.9, 0, 18.0), Vector3(3.6, 0, 21.0), Vector3(7.4, 0, 22.6), Vector3(3.6, 0, 21.0),
		Vector3(1.9, 0, 18.0), Vector3(0.8, 0, 12.6)], "Talk"],
	["townswoman_lady", [Vector3(-7.4, 0, 23.0), Vector3(-9.3, 0, 23.7)], "Observe"],         # 2026-11-29: was through the bass player (0.44 m)
	["townswoman_dressmaker", [Vector3(-4.2, 0.12, 0.55), Vector3(4.2, 0.12, 0.55)], "Greet"],   # 2026-11-29: 0.75 m clear of the doorman, not 0.4
]

## The band (founder 2026-11-16; New Fixes C9 2026-11-29: on the STAGE, on its right half where the XAUt crate stood): five in an arc, the
## woman who sings at the front nearest the room (2.3 m behind the lip's fire jets, spectacle.gd JET_Z 24.3), the upright bass at the back
## by the curtain; clear of the right-hand steps' landing (x > 5.2, z < 26), the brazier (5.7, 24.55),
## the lectern and the heist's pot (front left). [model, x, z, instrument piece ("" = none), hand bone, prop offset, prop rotation].
## FIX THE SHIT F11 (founder 2026-12-06: "The band is hideous and incoherent"): cut to the three who read as playing - the woman who sings, the
## banjo and the upright bass, an old-time trio. Measured and seen 2026-12-08 (auction_house_shot c10): with no finger bones on these Tripo
## rigs the fiddler held two flat palms in front of his face with the bow across his nose, and the harmonica player a diamond of hands over
## his face; neither can be made right with these rigs. Their rows (and BAND_KIND / band_play.gd's "fiddle" and "harmonica") stay in the
## code, so a fiddler on a rig with fingers is one row away:
##   [Ep2Extras.BAND_FIDDLE, 4.2, 27.4, "Auc_Fiddle", "LeftHand", Vector3(0, 0.04, 0.02), Vector3(-70, 0, 20)]
##   [Ep2Extras.BAND_HARMONICA, 2.4, 29.0, "Auc_Harmonica", "RightHand", Vector3(0, 0.05, 0.03), Vector3(0, 90, 0)]
## The trio closes up round the singer: the banjo at her right shoulder, the bass behind them by the curtain.
const BAND := [
	[Ep2Extras.BAND_LEAD, 2.7, 26.6, "", "", Vector3.ZERO, Vector3.ZERO],
	[Ep2Extras.BAND_GUITAR, 4.5, 27.7, "Auc_Banjo", "LeftHand", Vector3(0, 0.04, 0.03), Vector3(0, 0, 110)],
	[Ep2Extras.BAND_BASS, 3.6, 29.6, "Auc_Bass", "LeftHand", Vector3(0, 0.0, 0.08), Vector3(0, 0, 180)],
]
const BAND_SIZE := 3
const BAND_Y := STAGE_H + 0.02                       # they stand on the stage's boards
const BAND_PLAY := "res://src/episode2/extras/auction/band_play.gd"
const SPECTACLE := "res://src/episode2/extras/auction/spectacle.gd"
const CROWD_EXTRAS := "res://src/episode2/extras/auction/crowd_extras.gd"   # five more people in the hall (MPFB2, streamed)
## The heist (founder brief 2026-11-29): Jack and his crew take the week's pot - GOLD and Bitcoin - and leave on a surrey. Streamed, by path.
const HEIST := "res://src/episode2/extras/auction/heist.gd"
const GRAND_DRESS := "res://src/episode2/extras/auction/grand_dress.gd"   # drapes, skirt, runner, pennants (brief 2026-11-29)
const CROWD_MORE := "res://src/episode2/extras/auction/crowd_more.gd"
const NEW_PEOPLE := "res://src/episode2/extras/auction/new_people.gd"   # founder 2026-12-16: 13 kept GLBs + 7 created rich people
const AUCTION_CHATTER := "res://src/episode2/extras/auction/auction_chatter.gd"   # their ambient positional chatter
const SEATED := "res://src/episode2/extras/auction/seated.gd"           # New Fixes C11: an audience on the benches and bleachers (streamed)   # twenty more townsfolk: a full house (brief 2026-11-29)
## Two landmark oaks flanking the grounds' gate (z -44), staggered, clear of the lit road in, the tents, the visitor rigs and the heist's
## road out. [house-local trunk position, seed, size]. Procedural (extras/auction/oak/auction_oak.gd), streamed.
const OAK := "res://src/episode2/extras/auction/oak/auction_oak.gd"
const OAKS := [[Vector3(-20.0, 0, -49.0), 1129, 1.18], [Vector3(19.5, 0, -39.5), 2611, 0.9]]   # M7 CI: the far oak (10 m further back) a size up so both read huge from the road
const BAND_KIND := {"Auc_Fiddle": "fiddle", "Auc_Banjo": "banjo", "Auc_Bass": "bass", "Auc_Harmonica": "harmonica"}
const BAND_FACE := Vector3(2.0, 0, 12.0)            # they play to the room, not to the block
const SCONCES := [[-1, 4.0], [-1, 12.0], [1, 4.0], [1, 12.0], [1, 20.0], [1, 28.0], [-1, 28.6]]      # [wall side, z]
const DESK := Vector3(5.4, 0.12, 1.3)               # the license-check desk on the porch, past the hostess's walk
## F11 (founder 2026-12-06: "everyone in it is a complete failure"): standing clips that hold an arm straight out at shoulder height or stand
## in a crouch, measured over 12 poses of every hall clip (tools/ep2_shots/folk_clip_audit.gd; a good idle bends the knee 16-38 deg on these
## rigs): townsman_grandfather Idle arm out 9/12 + knee 73 (the "invisible cane"), townsboy Idle arm out 9/12, townsgirl_braided Idle arm out
## 7/12 + knee 98, townsman_rancher Idle knee 63 and townsman_bald_worker Idle knee 51 (the crouched crewmen and bidders). Each stands on a
## clean clip of its own in the hall instead (arms 0/12, knee <= 41). Gate: tests/ep2_hall_people_test.
const STAND_FIX := {"townsman_grandfather": {"idle": "observe"}, "townsboy": {"idle": "rest"}, "townsgirl_braided": {"idle": "inspect"},
	"townsman_rancher": {"idle": "observe"}, "townsman_bald_worker": {"idle": "observe"}}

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
var _chatter: Node3D = null                         # extras/auction/auction_chatter.gd once the new rich crowd is built
var _crowd: Array = []                              # bidders + watchers (react to the calls)
var _sitters: Array = []                            # C11: [folk, seat, stand point] - seated audience (in _folk, not the answering _crowd)
var _servers: Array = []                            # [folk, route, index, wait, pause clip]
var _doorman: Ep2TownFolk
var _band: Array = []                               # the players (BAND: the trio; empty until all their GLBs are in the pack)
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
var _talk_left: float = 0.0                         # seconds until the line being spoken has finished (F2)
var _door_said: bool = false
## F11: Jack's entrance: "out" (not yet in the hall), "door" (coming through the side door), "in" (at his mark, or moving on the pot).
var jack_entry: String = "out"
var _entry_t: float = 0.0
var _bid_queue: Array = []                          # [seconds until, bidder folk or jack]
var _look_back: Array = []                          # [folk, seconds until he turns back to the block]
var jack_bid: bool = false                          # gate-readable: Jack raised his hand on a call
var bids_log: Array = []                            # gate-readable: [phase seconds, bidder name, the auctioneer pointed at him]
var _side_door: Node3D
var _door_swing: float = 0.0
var _cheer: AudioStreamPlayer3D
var _bell: AudioStreamPlayer3D
var _gallop: AudioStreamPlayer3D
## 2026-11-29 heist upgrade. U3: Lil Blunt's cue and a marker in the side doorway pull the player to where he can watch the getaway (no camera
## cut: an FPS never takes the view away). U4: a robbery, not a call - the near floor backs off and ducks, a few run out the back door,
## the band stops, the servers drop their trays. U7: people out of the player's view or beyond ANIM_LOD_FAR hold their pose instead of
## animating (web/phone cost with ~50 skinned people in the hall).
const BLUNT_CUE := "LIL BLUNT: The side door - they've got a wagon waiting out there!"
const BLUNT_CUE_AT := 2.4                           # seconds into the flee: after Hammer's own line
const EXIT_CUE_AT := Vector3(-10.45, 2.75, SIDE_DOOR_Z)
const ANIM_LOD_FAR := 25.0
const ANIM_LOD_CONE := 0.2                          # cos of ~78 deg off the view: wider than the camera's half-fov, so nobody freezes in view
const CROWD_DRAW_FAR := 60.0                        # the hall's people are not drawn past this (they are seen only through the doors)
const YARD_DRAW_FAR := 260.0                        # people outside in the yard: past this a man is ~3 px tall at 720p
const PANIC_BACK := [2.2, 1.6, 1.0, 0.5]
const PANIC_RUNNERS := 3
const RUN_SPEED := 3.0
const RUN_CLEAR := 0.55                             # a runner's way passes nobody standing closer than this
const RUN_APART := 0.8                              # nor another runner at the same moment (two never meet in the doorway)
const RUN_WALL := 0.25                              # nor brushes a bench, the stage steps or a wall closer than this
## The runners' way out (house-local): a gap between the benches (x), a lane across the front of the stage (z), up the corridor beside the
## right-hand steps (x) and out of the back door, then away from the hall behind it, clear of the cook fire (17, 27) and the pennant (14, 35).
const RUN_GAPS := [5.1, 2.1, 7.9]
const RUN_LANES := [21.6, 22.4, 23.1]
const RUN_CORRIDOR := [9.3, 9.7, 8.9]
const RUN_AWAY := [Vector3(BACK_DOOR_X, 0.0, Z1 + 1.4), Vector3(9.0, 0.0, Z1 + 3.4), Vector3(7.0, 0.0, Z1 + 12.0), Vector3(4.0, 0.0, Z1 + 28.0)]
var anim_lod: bool = true
var anim_lod_held: int = 0                          # gate-readable: people holding their pose on the last LOD pass
var panic: Dictionary = {}                          # gate-readable: "backed", "runners", "trays", "band_stopped"
var _exit_cue: Node3D
var _cue_said: bool = false
var _lod_t: float = 0.0
var _trays: Array = []                              # [tray, its hand attachment, local transform] dropped in the panic
var _runners: Array = []                            # [folk, home position, home yaw, walk clip, clip, the solid at home, his way out]
var _back_door: Node3D
var _back_door_rect: Rect2                          # the closed leaf's solid; gone once it is open
var _back_swing: float = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _kit != null:
		_kit.free()                                 # the template stays out of the tree (the room moves between parents when prebuilt)


## One slice per call (the room's build steps, or its _tick when the streamed pack mounts late). True once everything is up.
## J11 (founder 2026-12-14: "On the way back to Logan when he speaks the game is glitchy and pauses"): the hall is built while Logan
## gives his Day-88 line at the lake (the road is requested on that word). Its people were one slice - ~40 rigged folk, the band and the
## heist crew - and one slice runs inside one frame: 1.6-1.9 s frozen (tools/ep2_perf/prebuild_steps, auction_road step 10). The people
## are now a queue of small jobs, one per call, in the same order (the hall comes out the same, randf() calls included). The road gives
## the house BUILD_CALLS steps; anything left is finished by its _tick as before.
const SET_SLICES := ["_shell", "_furnish_room", "_crowd_extras", "_furnish_grounds", "_visitors", "_oaks"]
const JOB_SHARE_US := 3000
const BUILD_CALLS := 64                 # 6 set slices + ~48 people slices (54 measured) (spare calls do nothing; tests/ep2_logan_return_stall_test pins that it finishes inside them)
var _people_jobs: Array = []
var _people_started: bool = false

func build_next() -> bool:
	if built or not Ep2Extras.has(KIT):
		return built
	if _step < SET_SLICES.size():
		call(SET_SLICES[_step])
	else:
		if not _people_started:
			_people_started = true
			_people_jobs = _people_job_list()
		# cheap jobs (a seat spot that is skipped) share a call; one that makes a person ends it
		var t0: int = Time.get_ticks_usec()
		var kids: int = get_child_count()
		while not _people_jobs.is_empty():
			(_people_jobs.pop_front() as Callable).call()
			if get_child_count() != kids or Time.get_ticks_usec() - t0 > JOB_SHARE_US:
				break
	_step += 1
	built = _step >= SET_SLICES.size() and _people_started and _people_jobs.is_empty()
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
		jack.visible = false                          # F11: he is not in the hall yet; he comes in by the side door on the first call
		jack.walk_clip = "Walk"
		jack.place(JACK_OUTSIDE)
		jack.face_point(Vector3(-9.0, 0, 26.0))
		jack.hold_clip("Idle")
	jack_entry = "out"
	_entry_t = 0.0
	jack_bid = false
	bids_log.clear()
	_bid_queue.clear()
	_look_back.clear()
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
	for r in _runners:                                  # a retry: the people who ran are back where they stood
		var f: Ep2TownFolk = r[0]
		if not is_instance_valid(f):
			continue
		f.place(r[1])
		f.rotation.y = float(r[2])
		f.walk_clip = str(r[3])
		f.visible = true
		f.hold_clip(str(r[4]))
		if r[5] is Rect2 and not _rects.has(r[5]):
			_rects.append(r[5])
	_runners.clear()
	_close_back_door()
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


## Two gooseneck lanterns over a facade board, lighting its paint at dusk as a real sign is lit (the old Label3D glowed by itself; a painted
## board in the evening shade went dark - F12 capture). `width` the board's, `energy` the pair's light.
func _sign_lamps(board: Node3D, width: float, energy: float) -> void:
	if board == null:
		return
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.14, 0.13, 0.12)
	iron.metallic = 0.6
	iron.roughness = 0.6
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(1.0, 0.8, 0.5)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.72, 0.38)
	glass.emission_energy_multiplier = 2.0
	var h: float = 0.7 + width * 0.0                 # above the board's top edge
	for x in [-width * 0.3, width * 0.3]:
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.04, 0.04, 0.6)
		arm.mesh = am
		arm.material_override = iron
		arm.position = Vector3(x, h, 0.3)
		board.add_child(arm)
		var lamp := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.16, 0.2, 0.16)
		lamp.mesh = lm
		lamp.material_override = glass
		lamp.position = Vector3(x, h - 0.12, 0.6)
		board.add_child(lamp)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.74, 0.42)
		o.light_energy = energy
		o.omni_range = width * 0.55
		o.position = Vector3(x, h - 0.3, 0.75)
		board.add_child(o)


## A painted board (Ep2PaintedSign, F12): never a floating Label3D.
func _sign(key: String, width: float, pos: Vector3, yaw: float, hang: bool = false, chain: float = 0.5) -> Node3D:
	var b: Node3D = Ep2PaintedSign.board(key, width, hang, chain)
	if b != null:
		b.position = pos
		b.rotation.y = yaw
		add_child(b)
	return b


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
	_sign("XAUT", 0.5, XAUT_CRATE_POS + Vector3(0, 0.32, -0.34), PI - 0.3)
	_dress_c11()
	# F12 (founder 2026-12-06, image5): painted boards in the town's style, lit like the wood round them - the floating Label3D text and the
	# flat red cloth read as plastic. The header board on the facade; the second sign hangs on chains under it.
	_sign_lamps(_sign("AUCTIONHOUSE", 7.0, Vector3(0, 10.15, Z0 - 0.22), PI), 7.0, 3.0)     # under the false front's cornice, clear of it
	_sign_lamps(_sign("GOLDRUSH", 6.0, Vector3(0, 7.7, Z0 - 0.2), PI, true, 0.45), 6.0, 1.6)
	_sign("THISWEEK", 4.4, Vector3(0, 6.5, STAGE_Z0 - 0.4), PI)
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
	var bl: float = BACK_DOOR_X - BACK_DOOR_W * 0.5
	var br: float = BACK_DOOR_X + BACK_DOOR_W * 0.5
	_solid((-hw + bl) * 0.5, Z1 - 0.1, (bl + hw) * 0.5, 0.1)
	_solid((br + hw) * 0.5, Z1 - 0.1, (hw - br) * 0.5, 0.1)
	_back_door_rect = Rect2(bl, Z1 - 0.2, BACK_DOOR_W, 0.2)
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
	_furnish_room()
	_crowd_extras()
	_furnish_grounds()
	_visitors()
	_oaks()


## J11: the furniture in five slices (the room, its five extra people, the grounds, the visitors' carriages, the oaks), one per build_next call.
func _furnish_room() -> void:
	_kit_piece("Auc_Lectern", Vector3(-0.85, STAGE_H, 25.5))
	_kit_piece("Auc_ClaimBoard", Vector3(-W * 0.5 + 0.22, 0.9, 19.4), -PI * 0.5)
	_sign("NOTICE_CLAIM", 1.3, Vector3(-W * 0.5 + 0.36, 3.05, 19.4), PI * 0.5)        # the posted terms: ink on a pinned sheet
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
	if _kit_piece("Auc_CheckDesk", DESK) != null:
		_solid(DESK.x, DESK.z, 0.5, 0.33)


## Five more people in the hall (their own slice: J11).
func _crowd_extras() -> void:
	if ResourceLoader.exists(CROWD_EXTRAS): add_child(load(CROWD_EXTRAS).new())


func _furnish_grounds() -> void:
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
	if STAND_FIX.has(model):
		f.set_meta("clip_map", STAND_FIX[model])      # before setup(): its first clip is already the clean one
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


## Every person in the hall at once (any direct caller): the same jobs build_next runs one per frame.
func _people() -> void:
	_people_jobs = _people_job_list()
	while not _people_jobs.is_empty():
		(_people_jobs.pop_front() as Callable).call()


func _people_job_list() -> Array:
	var jobs: Array = []
	jobs.append(func() -> void:
		renegade = _person(RENEGADE, RENEGADE_MARK, 1.82)
		renegade.name = "Renegade"
		renegade.turn_rate = 3.2                         # C10: a host turns with presence, not the 7/s whip (probe: 7.9 rad/s)
		lend(renegade, JACK, {"Cheer": "cheer", "Clap": "clap", "Agree": "agree"})   # his own Idle/Talk/Greet/Point; the floor-work gestures lent
		# Founder 2026-11-16: his arms folded into the torso. The same per-instance arm override that fixed Utah (gold_town.gd): this copy only.
		preload("res://src/episode2/actors/ep2_armory_pose.gd").install(renegade))
	jobs.append(func() -> void:
		jack = _person(JACK, JACK_MARK, 1.84)
		jack.name = "JackHammer"
		lend(jack, DUDE, {"Run": "run_001"}))
	for row in BIDDERS:
		jobs.append(func() -> void:
			var f: Ep2TownFolk = _person(row[0], Vector3(row[1], 0.12, row[2]))
			f.face_point(RENEGADE_MARK)
			_attach(f, "Auc_Paddle", Vector3(0, 0.02, 0.04), Vector3(0, 0, 90))
			_crowd.append(f))
	for row in WATCHERS:
		jobs.append(func() -> void:
			var f: Ep2TownFolk = _person(row[0], Vector3(row[1], row[3] if row[3] > 0.0 else 0.12, row[2]))      # the floor, or a seating tier
			f.face_point(RENEGADE_MARK)
			_crowd.append(f))
	if Ep2Extras.has(CROWD_MORE):
		var more: Array = []
		jobs.append_array(load(CROWD_MORE).populate_steps(self, more))
		jobs.append(func() -> void: _crowd.append_array(more))
	if Ep2Extras.has(NEW_PEOPLE):
		var fresh: Array = []
		jobs.append_array(load(NEW_PEOPLE).populate_steps(self, fresh))
		jobs.append(func() -> void:
			_crowd.append_array(fresh)
			if Ep2Extras.has(AUCTION_CHATTER):
				_chatter = load(AUCTION_CHATTER).new()
				_chatter.name = "AuctionChatter"
				add_child(_chatter)
				_chatter.call("setup", fresh))
	for row in SERVERS:
		jobs.append(func() -> void:
			var route: Array = row[1]
			var f: Ep2TownFolk = _person(row[0], route[0] + Vector3(0, 0.12, 0), 1.68)
			if row[2] == "Talk":
				_attach(f, "Auc_Tray", Vector3(0.0, 0.08, 0.06), Vector3(0, 0, 90))
			_servers.append([f, route, 0, randf() * 2.0, row[2]]))
	jobs.append(func() -> void:
		_doorman = _person(doorman_model(), Vector3(2.6, 0.12, 1.3), 1.84)
		_doorman.face_point(Vector3(0, 0, -20)))
	jobs.append(func() -> void:
		_arrival = _person("townsman_youth", Vector3(-7.0, 0, -36.0))
		_arrival.walk_path([Vector3(-1.4, 0, -6.0), Vector3(-0.8, 0.12, 1.0), Vector3(-2.6, 0.12, 10.6)], 1.3))
	jobs.append(func() -> void:
		_folk = _crowd + [renegade, _doorman, _arrival]
		for s in _servers:
			_folk.append(s[0]))
	if Ep2Extras.has(SEATED):                            # after everyone who stands or walks: each seat is checked against them
		var sat: Array = []
		jobs.append_array(load(SEATED).populate_steps(self, sat))
		jobs.append(func() -> void:
			_sitters = sat
			for row in _sitters:
				_folk.append(row[0]))
	jobs.append(func() -> void:
		_build_band()
		_folk.append_array(_band))                          # stepped and shootable like everyone else, but not part of the answering crowd
	jobs.append(func() -> void:
		if Ep2Extras.has(HEIST):
			heist = load(HEIST).new()
			add_child(heist)
			# its own slices run next, one a frame, then his crew and his driver join the shootable people
			var after: Array = heist.call("setup_steps", self)
			after.append(func() -> void: _folk.append_array(heist.call("people")))
			_people_jobs = after + _people_jobs)
	jobs.append(_people_finish)
	return jobs


func _people_finish() -> void:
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
	_build_back_door()
	_gallop = _sound("horse_whinny.ogg", Vector3(-W * 0.5 - 12.0, 1.0, SIDE_DOOR_Z + 6.0), false, 10.0)
	_build_exit_cue()
	for f in _folk:
		# F9 (2026-12-09): the cut only hides people behind the hall's walls; anyone standing OUT in the yard is drawn from as far as he can
		# be seen riding in (the Compatibility renderer fades nothing, so a 60 m cut popped them in on the gate approach)
		var far: float = CROWD_DRAW_FAR if inside((f as Node3D).position) else YARD_DRAW_FAR
		for mi in (f as Node).find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visibility_range_end = far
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


## True when every player's model is in the pack. A part-band (or stand-in faces) is never shown.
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
	# F2 (2026-12-07): every speaker in the hall has a take now (Jack Hammer, the doorman, Lil Blunt), not only the auctioneer.
	# `say` (the road room's _caption) plays the take; without a room the hall plays it itself. The next scripted line waits for
	# this one to finish (_talk_left): the old fixed 3.9 s slots were shorter than the takes, and a new voice cuts the old one off.
	var id: String = Ep2Speech.line_id(text)
	var take: AudioStream = Ep2TownVoiceBank.stream(id) if id != "" else null
	_talk_left = maxf(_talk_left, take.get_length() + Ep2Speech.GAP if take != null else seconds)
	if say.is_valid():
		say.call(text, seconds)
		return
	if take != null:
		AudioManager.play_voice(id, take)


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
## ducks (the startle flinch), the rest step back; a few on the right of the floor run out of the back door; the band stops; the servers drop their trays.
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


## Up to PANIC_RUNNERS of the standing floor on the right half, behind the rail, nearest the back door first: each one whose whole way
## out of the back door (RUN_GAPS / RUN_LANES / RUN_CORRIDOR, then RUN_AWAY) is walked in time and passes no one standing, no solid and no
## runner already picked. Deterministic: the crowd's spots are fixed and every candidate way is tried, so the count does not hang on luck.
## Each runner's way is added to `taken` every 0.4 m, so the people who back off afterwards never step into it.
func _pick_runners(taken: Array) -> Array:
	var picked: Array = []
	var ways: Array = []
	var still: Array = taken.duplicate()              # where people stand now; runners are checked against each other in time instead
	var door := Vector2(BACK_DOOR_X, Z1)
	var pool: Array = []
	for f in _crowd:
		var folk: Ep2TownFolk = f
		if folk.dead or folk.position.y >= 0.5 or not inside(folk.position):
			continue
		if folk.position.x > 0.5 and folk.position.z > RAIL_Z + 0.5 and folk.position.z < RUN_LANES[0]:
			pool.append(folk)
	pool.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return Vector2(a.position.x, a.position.z).distance_to(door) < Vector2(b.position.x, b.position.z).distance_to(door))
	for f in pool:
		if picked.size() >= PANIC_RUNNERS:
			break
		var folk: Ep2TownFolk = f
		var way: Array = _run_way(folk, still, ways)
		if way.is_empty():
			continue
		still = still.filter(func(q: Vector3) -> bool: return Vector2(q.x - folk.position.x, q.z - folk.position.z).length() >= 0.05)
		var home: Rect2 = _own_solid(folk.position)
		_runners.append([folk, folk.position, folk.rotation.y, folk.walk_clip, str(folk._base_clip), home if home.has_area() else null, way])
		if home.has_area():
			_rects.erase(home)                       # the spot he stood on is free once he has gone
		folk.walk_clip = "Run" if folk.anim_player() != null and folk.anim_player().has_animation("Run") else "Walk"
		folk.walk_path(way, RUN_SPEED)
		ways.append([folk.position, way])
		var from: Vector3 = folk.position
		for w in way:
			var n: int = maxi(1, ceili(from.distance_to(w) / 0.4))
			for k in n:
				taken.append(from.lerp(w, float(k + 1) / float(n)))
			from = w
		picked.append(folk)
	return picked


## The first clear way out of the back for `folk`, or [] when every one is blocked.
func _run_way(folk: Ep2TownFolk, taken: Array, ways: Array) -> Array:
	var p: Vector3 = folk.position
	var y: float = p.y
	var gaps: Array = [p.x] + RUN_GAPS
	for gx in gaps:
		for lz in RUN_LANES:
			if float(lz) <= p.z + 0.3:
				continue
			for cx in RUN_CORRIDOR:
				var way: Array = []
				if absf(float(gx) - p.x) > 0.05:
					way.append(Vector3(float(gx), y, p.z))
				way.append_array([Vector3(float(gx), y, float(lz)), Vector3(float(cx), y, float(lz)), Vector3(float(cx), y, Z1 - 1.1),
					Vector3(BACK_DOOR_X, y, Z1 - 0.4)])
				way.append_array(RUN_AWAY)
				way[way.size() - 1] = (way[way.size() - 1] as Vector3) + Vector3(-2.5 * ways.size(), 0, 0)   # each his own way off
				if _way_clear(p, way, taken, ways):
					return way
	return []


## Walks `way` from `start` at RUN_SPEED in 0.15 m steps: nobody standing within RUN_CLEAR (bar his own spot), no solid within RUN_WALL
## (bar his own and the back door's leaf, which he opens), and no runner already on his way within RUN_APART at the same moment.
func _way_clear(start: Vector3, way: Array, taken: Array, ways: Array) -> bool:
	var own: Rect2 = _own_solid(start)
	var pts: Array = _way_samples(start, way)
	for i in pts.size():
		var q: Vector3 = pts[i]
		var q2 := Vector2(q.x, q.z)
		for t in taken:
			var t3: Vector3 = t
			if Vector2(t3.x - start.x, t3.z - start.z).length() < 0.05:
				continue
			if Vector2(t3.x, t3.z).distance_to(q2) < RUN_CLEAR:
				return false
		for r in _rects:
			var rr: Rect2 = r
			if rr == own or rr == _back_door_rect:
				continue
			if rr.grow(RUN_WALL).has_point(q2):
				return false
		for w in ways:
			var other: Array = _way_samples(w[0], w[1])
			if i >= other.size():
				continue                                 # he is off behind the hall and gone (_tick_back_door hides him)
			var o: Vector3 = other[i]
			if Vector2(o.x, o.z).distance_to(q2) < RUN_APART:
				return false
	return true


func _way_samples(start: Vector3, way: Array) -> Array:
	var out: Array = [start]
	var from: Vector3 = start
	var carry: float = 0.0
	for w in way:
		var seg: float = from.distance_to(w)
		var d: float = 0.15 - carry
		while d <= seg:
			out.append(from.lerp(w, d / maxf(seg, 1e-6)))
			d += 0.15
		carry = seg - (d - 0.15)
		from = w
	return out


## The person-sized solid a crowd member stands in (crowd_more / crowd_extras put one at each spot), or an empty Rect2.
func _own_solid(p: Vector3) -> Rect2:
	for r in _rects:
		var rr: Rect2 = r
		if rr.size.x <= 0.7 and rr.size.y <= 0.7 and rr.get_center().distance_to(Vector2(p.x, p.z)) < 0.08:
			return rr
	return Rect2()


## The back door's leaf, hinged on its left post and shut until someone comes for it; it swings out (+z), as Jack's side door does.
func _build_back_door() -> void:
	_back_door = Node3D.new()
	_back_door.name = "BackDoor"
	_back_door.position = Vector3(BACK_DOOR_X - BACK_DOOR_W * 0.5, 0.12, Z1 - 0.1)
	add_child(_back_door)
	var leaf := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(BACK_DOOR_W - 0.06, 2.45, 0.06)
	leaf.mesh = bm
	leaf.position = Vector3(BACK_DOOR_W * 0.5, 1.22, 0)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.22, 0.14, 0.08)
	leaf.material_override = wood
	_back_door.add_child(leaf)
	_close_back_door()


func _close_back_door() -> void:
	_back_swing = 0.0
	if _back_door != null:
		_back_door.rotation.y = 0.0
	if _back_door_rect.has_area() and not _rects.has(_back_door_rect):
		_rects.append(_back_door_rect)


## Opens for a runner or for Lil Blunt walking up to it (a door, not a wall); people who ran are gone once they are well behind the hall.
func _tick_back_door(delta: float, p: Vector3) -> void:
	if _back_door == null:
		return
	var at := Vector3(BACK_DOOR_X, 0.0, Z1)
	var someone: bool = Vector2(p.x - at.x, p.z - at.z).length() < 1.6
	for r in _runners:
		var f: Ep2TownFolk = r[0]
		if not is_instance_valid(f) or f.dead:
			continue
		if Vector2(f.position.x - at.x, f.position.z - at.z).length() < 2.6:
			someone = true
		if f.visible and not f.is_walking() and f.position.z > Z1 + 10.0:
			f.visible = false
	if someone and _back_swing < 1.0:
		_back_swing = minf(1.0, _back_swing + delta * 3.0)
		_rects.erase(_back_door_rect)
	_back_door.rotation.y = -1.7 * _back_swing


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
	_talk_left = maxf(0.0, _talk_left - delta)
	for f in _folk + [jack]:
		if f != null:
			(f as Ep2TownFolk).step(delta)
	if heist != null:
		heist.call("tick", delta)                    # after the steps: seated riders and carried props win over the walk
	_tick_anim_lod(delta, p, fwd)
	_tick_exit_cue(delta, p)
	_tick_back_door(delta, p)
	_tick_servers(delta)
	_tick_jack_entry(delta)
	_tick_bids(delta)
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
			if due > _line and _line + 1 < CALLS.size() and _talk_left <= 0.0:
				_line += 1
				if not renegade.dead:
					_say(CALLS[_line], CALL_GAP - 0.3)
					renegade.face_point(Vector3(0, 0, 10))
					renegade.gesture(["Greet", "Point", "Cheer"][_line])
				if BIDS.has(_line):
					for b in BIDS[_line]:
						_bid_queue.append([float(b[0]), b[1]])
				else:
					_react()
			if jack_entry == "out" and _line >= 0 and _t > JACK_ENTERS_AT:
				_jack_enters()
			# F11: the recognition follows his bid (the auctioneer has just pointed him out), once every call is said
			if _line >= CALLS.size() - 1 and _talk_left <= 0.0 and _bid_queue.is_empty() and jack_entry == "in":
				_set_phase("jack")
		"jack":
			var due: int = int(_t / 3.9)
			if due > _line and _line + 1 < JACK_LINES.size() and _talk_left <= 0.0:
				_line += 1
				var text: String = JACK_LINES[_line]
				if not (text.begins_with("RENEGADE") and renegade.dead):
					_say(text, 3.7)
				if _line == 1:
					jack.face_point(p)
					jack.gesture("Talk")
				if _line == 2:
					renegade.gesture("Point")
					renegade.face_point(jack.position)
					_jack_cue()
			if _t > 3.9 * JACK_LINES.size() and _line >= JACK_LINES.size() - 1 and _talk_left <= 0.0:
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
			if due > _line and _line + 1 < AFTER_LINES.size() and _talk_left <= 0.0:
				_line += 1
				if not (AFTER_LINES[_line].begins_with("RENEGADE") and renegade.dead):
					_say(AFTER_LINES[_line], 4.0)
					if _line == 1:
						renegade.face_point(Vector3(0, 0, 10))
						renegade.gesture("Cheer")
						_react()
						if grand != null: grand.shower()
			if p.z < Z0 - 0.6 and _t > 1.0:
				_set_phase("left")
	# the new rich crowd's ambient chatter runs on the hall's own clock after the scripted lines for the frame
	if _chatter != null:
		_chatter.call("tick", delta, p)


## F11: Jack comes in by the side door: the door swings open, he walks in along the wall to his mark under the claim board.
func _jack_enters() -> void:
	if jack == null or jack.dead or jack_entry != "out":
		return
	jack_entry = "door"
	_entry_t = 0.0
	jack.visible = true
	jack.walk_clip = "Walk"
	jack.walk_path(JACK_WAY_IN.duplicate(), JACK_IN_SPEED)


## Where he still has to walk to be in the hall (a shot before he is in: he comes through the door at a run, straight on to the pot).
func jack_way_in() -> Array:
	if jack_entry == "in":
		return []
	if jack_entry == "out":
		jack_entry = "door"
		_entry_t = 0.0
		jack.visible = true
		return JACK_WAY_IN.slice(0, 2)
	return [JACK_WAY_IN[1]] if jack.position.z > (JACK_WAY_IN[1] as Vector3).z + 0.3 else []


func _tick_jack_entry(delta: float) -> void:
	if jack_entry != "door" or _side_door == null:
		return
	_entry_t += delta
	# the leaf swings open as he reaches it and shuts behind him once he is along the wall
	var through: bool = jack.position.z < SIDE_DOOR_Z - 1.6
	_door_swing = clampf(_door_swing + (-delta * 1.6 if through else delta * 3.0), 0.0, 1.0)
	_side_door.rotation.y = -1.9 * _door_swing
	if through and _door_swing <= 0.0 and not jack.is_walking():
		jack_entry = "in"
		if phase in ["", "calls"]:
			jack.face_point(POT_AT)                   # he watches the pot, not the auctioneer
	elif not jack.is_walking() and phase in ["", "calls"] and through:
		jack.face_point(POT_AT)


## A bid: the paddle (or Jack's hand) goes up, the auctioneer turns and points at the bidder, the people beside him look round.
func _bid(who: Ep2TownFolk) -> void:
	if who == null or who.dead or not who.visible:
		return
	var is_jack: bool = who == jack
	who.face_point(RENEGADE_MARK)
	if not who.gesture("Greet"):
		who.gesture("Point")
	var pointed: bool = false
	if renegade != null and not renegade.dead:
		renegade.face_point(who.position)
		pointed = renegade.gesture("Point")
	for f in _crowd:
		var folk: Ep2TownFolk = f
		if folk == who or folk.dead or folk.is_walking():
			continue
		if folk.position.distance_to(who.position) < (BID_NEAR * 1.6 if is_jack else BID_NEAR):
			folk.face_point(who.position)
			_look_back.append([folk, BID_LOOK + randf() * 0.6])
	if is_jack:
		jack_bid = true
		_swell = maxf(_swell, 0.5)                    # a murmur: the one-eyed gent is bidding
		_look_back.append([jack, 2.0])               # then back to watching the pot
	bids_log.append([snappedf(_t, 0.01), str(who.name), pointed])


func _tick_bids(delta: float) -> void:
	for i in range(_bid_queue.size() - 1, -1, -1):
		var b: Array = _bid_queue[i]
		b[0] = float(b[0]) - delta
		if float(b[0]) > 0.0:
			continue
		_bid_queue.remove_at(i)
		if phase != "calls":
			continue
		var who: Ep2TownFolk = jack if str(b[1]) == "jack" else (_crowd[int(b[1])] if int(b[1]) < _crowd.size() else null)
		if who == jack and jack_entry != "in":
			_bid_queue.append([0.4, "jack"])        # still on his way in: he bids from his mark
			continue
		_bid(who)
	for i in range(_look_back.size() - 1, -1, -1):
		var l: Array = _look_back[i]
		l[1] = float(l[1]) - delta
		if float(l[1]) > 0.0:
			continue
		_look_back.remove_at(i)
		var f: Ep2TownFolk = l[0]
		if not is_instance_valid(f) or f.dead or f.is_walking() or phase not in ["calls", "jack"] or (f == jack and phase != "calls"):
			continue
		f.face_point(POT_AT if f == jack else RENEGADE_MARK)
	if phase == "calls" and renegade != null and not renegade.dead and _bid_queue.is_empty() and _look_back.is_empty() \
			and renegade.facing != atan2(0.0 - renegade.position.x, 10.0 - renegade.position.z):
		renegade.face_point(Vector3(0, 0, 10))       # back to the whole room once the bids are taken


## F11: on the auctioneer's "fetch the Sheriff" Jack turns to his nearest man and points at the block: the crew's cue (heist.gd waits for it).
func _jack_cue() -> void:
	if jack == null or jack.dead or heist == null:
		return
	var crew: Array = heist.get("crew")
	if crew.is_empty():
		return
	jack.face_point((crew[0] as Node3D).position)
	jack.gesture("Point")


## U3: once the crew are out of the side door, Lil Blunt says where they went and the doorway is marked until he is in it (or they are gone).
func _tick_exit_cue(_delta: float, p: Vector3) -> void:
	if _exit_cue == null:
		return
	var running: bool = heist != null and phase == "flee" and str(heist.get("phase")) in ["out", "ride"]
	if running and not _cue_said and _t > BLUNT_CUE_AT and _talk_left <= 0.0:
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
