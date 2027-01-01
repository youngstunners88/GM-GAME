class_name Ep2TownPeople
extends RefCounted
signal greeted(person_id: String, actor: Ep2TownFolk, count: int)
signal cold_greeted(person_id: String, actor: Ep2TownFolk)
## Independent deterministic ambient brains. All thirteen supplied public figures; the jail prisoner is story-controlled.
## No wall-clock timers, external AI, quest dialogue, combat targets or unbounded wandering.
const GREET_R := 3.6
const GREET_COOLDOWN := 24.0
const COLD_CLEARANCE := 2.5
const COLD_SPEAKERS := ["clerk", "oldtimer", "rancher", "grandma", "youth"]
const BODY_R := 0.31
const LOOPING_CLIPS := ["Idle", "Walk", "Observe", "Rest", "Talk", "Inspect", "Alert", "Play", "Cheer", "Clap", "DanceA", "DanceB"]
## The celebration after the draw (celebrate()): the ring's radius round Lil Blunt, how far people come from to join, the room kept round
## the fallen stranger, the cheering and the dancing (seconds), and the grace before a stray celebrant simply carries on.
const CEL_STATES := ["cel_go", "cel_cheer", "cel_dance"]
const BRAWL := preload("res://src/episode2/actors/ep2_town_brawl.gd")
const CEL_R := 4.6
const CEL_REACH := 26.0
const CEL_PAIR_GAP := 1.25                # metres between dance partners' ring spots
const CEL_RUSH := 1.7                     # they hurry over to him (their own walk, played quicker)
const CEL_AVOID := 3.2
const CHEER_S := 9.0
const DANCE_S := 16.0
const CEL_GRACE := 12.0
## The children (and the youth) PLAY in their town: tag-style hops, a jump rope - their own clip from the Meshy cast.
const PLAYERS := ["boy", "braided_girl", "bob_girl", "youth"]
## walk_speed: the Meshy walk clip's own ground speed (m/s, measured by tools/meshy/townfolk_batch.py foot FK) - stride matching.
const ROSTER: Array = [
	{"id": "clerk", "file": "townsman_clerk.glb", "h": 1.76, "walk_speed": 0.648, "route": [Vector2(-2.6, 1408.5), Vector2(-2.6, 1423.0), Vector2(-2.6, 1437.0)], "speed": 0.95, "pause": [3.0, 8.0]},
	{"id": "oldtimer", "file": "townsman_oldtimer.glb", "h": 1.69, "walk_speed": 0.510, "route": [Vector2(2.6, 1424.0), Vector2(2.6, 1437.0), Vector2(1.2, 1444.0)], "speed": 0.78, "pause": [5.0, 12.0]},
	{"id": "rancher", "file": "townsman_rancher.glb", "h": 1.84, "walk_speed": 0.671, "route": [Vector2(2.9, 1431.0), Vector2(0.4, 1421.0), Vector2(2.9, 1431.0), Vector2(-0.8, 1436.0)], "speed": 1.05, "pause": [6.0, 14.0]},
	{"id": "dressmaker", "file": "townswoman_dressmaker.glb", "h": 1.66, "walk_speed": 1.344, "route": [Vector2(1.0, 1409.5), Vector2(1.0, 1427.0), Vector2(1.0, 1445.0)], "speed": 0.88, "pause": [2.5, 6.0]},
	{"id": "lady", "file": "townswoman_lady.glb", "h": 1.72, "walk_speed": 1.379, "route": [Vector2(-0.6, 1444.0), Vector2(-0.6, 1428.0), Vector2(-0.6, 1411.0)], "speed": 0.82, "pause": [4.0, 9.0]},
	{"id": "bald_worker", "file": "townsman_bald_worker.glb", "h": 1.8, "walk_speed": 1.266, "speed": 0.99, "route": [Vector2(-2.0, 1410), Vector2(2.0, 1412)], "pause": [4.0, 10.0]},
	{"id": "grandma", "file": "townswoman_grandma.glb", "h": 1.57, "walk_speed": 0.551, "speed": 0.68, "route": [Vector2(-2.0, 1413), Vector2(2.0, 1415)], "pause": [4.0, 10.0]},
	{"id": "grandfather", "file": "townsman_grandfather.glb", "h": 1.73, "walk_speed": 0.524, "speed": 0.73, "route": [Vector2(-2.0, 1416), Vector2(2.0, 1418)], "pause": [4.0, 10.0]},
	{"id": "grandmother", "file": "townswoman_grandmother.glb", "h": 1.59, "walk_speed": 0.495, "speed": 0.7, "route": [Vector2(-2.0, 1419), Vector2(2.0, 1421)], "pause": [4.0, 10.0]},
	{"id": "youth", "file": "townsman_youth.glb", "h": 1.67, "walk_speed": 1.167, "speed": 1.12, "route": [Vector2(-2.0, 1422), Vector2(2.0, 1424)], "pause": [4.0, 10.0]},
	{"id": "boy", "file": "townsboy.glb", "h": 1.36, "walk_speed": 0.956, "speed": 1.16, "route": [Vector2(-2.0, 1425), Vector2(2.0, 1427)], "pause": [4.0, 10.0]},
	{"id": "braided_girl", "file": "townsgirl_braided.glb", "h": 1.34, "walk_speed": 0.752, "speed": 1.02, "route": [Vector2(-2.0, 1428), Vector2(2.0, 1430)], "pause": [4.0, 10.0]},
	{"id": "bob_girl", "file": "townsgirl_bob.glb", "h": 1.28, "walk_speed": 1.084, "speed": 0.98, "route": [Vector2(-2.0, 1431), Vector2(2.0, 1433)], "pause": [4.0, 10.0]},
]

const PROFILES := {
	"clerk": {"social": 0.72, "rest": 0.45, "interests": ["saloon", "office", "notice"], "label": "Pianist", "temperament": "observant"},
	"oldtimer": {"social": 0.38, "rest": 0.90, "interests": ["rest_south", "horses", "notice"], "label": "Old-timer", "temperament": "reserved"},
	"rancher": {"social": 0.54, "rest": 0.30, "interests": ["horses", "water", "yard"], "label": "Rancher", "temperament": "practical"},
	"dressmaker": {"social": 0.67, "rest": 0.32, "interests": ["shop", "market", "office"], "label": "Dressmaker", "temperament": "busy"},
	"lady": {"social": 0.78, "rest": 0.40, "interests": ["market", "notice", "saloon"], "label": "Market visitor", "temperament": "outgoing"},
	"bald_worker": {"social": 0.42, "rest": 0.30, "interests": ["yard", "water", "office"], "label": "Worker", "temperament": "industrious"},
	"grandma": {"social": 0.80, "rest": 0.85, "interests": ["rest_south", "market", "notice"], "label": "Grandmother", "temperament": "welcoming"},
	"grandfather": {"social": 0.48, "rest": 0.82, "interests": ["rest_north", "horses", "saloon"], "label": "Grandfather", "temperament": "unhurried"},
	"grandmother": {"social": 0.64, "rest": 0.87, "interests": ["rest_north", "shop", "market"], "label": "Elder companion", "temperament": "companionable"},
	"youth": {"social": 0.61, "rest": 0.18, "interests": ["yard", "notice", "market"], "label": "Young townsman", "temperament": "curious"},
	"boy": {"social": 0.74, "rest": 0.24, "interests": ["water", "market", "rest_south"], "label": "Boy", "temperament": "energetic"},
	"braided_girl": {"social": 0.58, "rest": 0.30, "interests": ["shop", "market", "rest_north"], "label": "Braided girl", "temperament": "inquisitive"},
	"bob_girl": {"social": 0.45, "rest": 0.38, "interests": ["rest_south", "shop", "water"], "label": "Bob-haired girl", "temperament": "watchful"},
}
## Ground-level destinations beside the town's actual institutions. No invented enterable shops or raised-porch walking.
const PLACES := {
	"office": Vector2(-3.2, 1409), "saloon": Vector2(-3.2, 1424),
	"shop": Vector2(3.0, 1412), "market": Vector2(3.0, 1436),
	"notice": Vector2(-3.0, 1437), "horses": Vector2(2.6, 1428),
	"water": Vector2(-2.8, 1444), "yard": Vector2(-13.0, 1457),
	"rest_south": Vector2(-2.6, 1401), "rest_north": Vector2(3.0, 1450),
}
const REST_PLACES := ["rest_south", "rest_north"]     # in the order of Ep2GoldTown.REST_BENCHES
const REST_SITTERS := ["grandma", "grandfather", "grandmother", "oldtimer"]
const SHELTERS := [Vector2(-3.2, 1401), Vector2(3.2, 1401), Vector2(-3.2, 1450), Vector2(3.2, 1450), Vector2(-15, 1456)]
const ACTIVITIES := ["work", "errand", "rest", "observe", "social", "play"]
const SHOP_STATES := ["shop_queue", "shop_in", "shop_buy", "shop_leave_wait", "shop_out"]
## Traffic: one person at a time walks between the street and their place inside ("door:<piece>" reservation), so nobody passes
## through anybody in a doorway or an aisle; each visitor waits at their own spot along the front ("slot:<piece>#k", 1.3 m apart).
const SLOT_OFFSETS := [0.0, -1.3, 1.3, -2.6, 2.6]
const BALCONY_REGULARS := ["grandfather", "oldtimer"]
const TABLE_REGULARS := ["bald_worker", "grandmother"]
const DRINK_VARIANTS := {"SitIdle": "SitDrink", "SitLaugh": "SitDrink", "SitSmoke": "SitDrink",
	"StandIdle": "StandDrink", "StandLaugh": "StandDrink", "StandSmoke": "StandDrink"}
const GLASS := "res://src/episode2/assets/whiskey_glass.glb"
const SHOP_CHANCE := 0.55                # share of errands that become a shop visit when a counter is free
const PARCEL_SECONDS := 40.0
const SHOP_GROUND_SLACK := 0.05   # a shop floor sampled a few mm below zero is still the floor

class Person:
	var external_owner: String = ""
	var id: String = ""
	var folk: Ep2TownFolk
	var route: Array = []
	var speed: float = 1.0
	var pause_range := Vector2(3, 8)
	var state: String = "pause"
	var timer: float = 1.0
	var greet_cd: float = 0.0
	var greets: int = 0
	var walked_m: float = 0.0
	var rng := RandomNumberGenerator.new()
	var profile: Dictionary = {}
	var activity: String = "observe"
	var destination: String = ""
	var waypoints: Array[Vector2] = []
	var recent: Array[String] = []
	var visits: Dictionary = {}
	var memories: Dictionary = {}
	var choices: int = 0
	var blocked: float = 0.0
	var recoveries: int = 0
	var social_cd: float = 0.0
	var partner: String = ""
	var fear: float = 0.0
	var threat := Vector2.ZERO
	var activity_time: float = 0.0
	var safety := Vector2.ZERO
	var shop: String = ""            # the walk-in shop (Bldg_A / B / C) this person is visiting, "" when outdoors
	var parcel_t: float = 0.0        # seconds left carrying what they bought
	var seat: int = -1                 # saloon place (Ep2GoldTown.saloon_seats() index), -1 = not in the saloon
	var slot: int = -1                 # their waiting spot along the shop front (SLOT_OFFSETS index), -1 = none
	var drink_seed: int = 0            # this person's own sip timing (Ep2DrinkPose.install_variant), from their id
	var drink_clock: float = 0.0       # seconds since their last laugh or clink in the saloon (ambient only, not saved)
	var drink_beats: int = 0
	var laugh_t: float = 0.0           # seconds left of a laugh before the sip comes back
	var drink_events: Array[Dictionary] = []   # {"kind": "laugh" | "clink", "at", "female", "variant"} for the soundscape
	var bench: int = -1                 # the street bench (Ep2GoldTown.REST_BENCHES) they are going to or sitting on
	var bench_at: String = ""           # "" | turn | down | sat | up
	var bench_t: float = 0.0
	var cel_wait: float = 0.0           # celebration: seconds before they move, the next move, the next shout, the dance
	var cel_beat_t: float = 0.0
	var cel_voice_t: float = 0.0
	var cel_dance_at: float = -1.0
	var cel_dance_left: float = 0.0
	var cel_dancer: bool = false
	var cel_leave: float = 0.0
	var cel_face: Vector3 = Vector3.ZERO
	var cel_fetched: bool = false

var hold_remarks: bool = false          # someone with a story line has the floor: no cold remark over him
var people: Array = []
var navigation := Ep2TownNavigation.new()
var reservations: Dictionary = {}
var elapsed: float = 0.0
var _seed: int = 4101
var _configured: bool = false
var _mode: String = "normal" # normal | quiet | duel
var _cel: Dictionary = {}     # the celebration after the draw while it runs (celebrate()); empty otherwise
var _story_was_duel: bool = false
var brawl := BRAWL.new()      # two men who fall out, and everyone who reacts to it
var quarrels: bool = false    # men may fall out on their own (the town on foot, nobody else speaking)
## Radius around the player that people keep clear of (0.68 on foot; the woods ride raises it for the quad).
var player_clearance: float = 0.68
var keep_clear: Dictionary = {}
const KEEP_BODY := 0.45                  # a standing man's own room (shoulder half-width plus a little)
const KEEP_BUSY := 1.25                  # a kneeling, praying, talking or working man: room to be left alone
const KEEP_MARGIN := 0.15                # walkers aim this far outside a circle when they go round it

func configure_space(info: Dictionary) -> void:
	await navigation.configure(info)
	_configured = true

func build(parent: Node3D, seed_value: int = 4101) -> int:
	Ep2Slice.hold()
	begin_build(parent, seed_value)
	add_roster(parent, 0, ROSTER.size())
	Ep2Slice.release()
	return finish_build()


func begin_build(parent: Node3D, seed_value: int = 4101) -> void:
	# Safe repeated build: retire only this controller's instances.
	for p in people:
		if is_instance_valid(p.folk):
			p.folk.get_parent().remove_child(p.folk)
			p.folk.queue_free()
	people.clear()
	reservations.clear()
	elapsed = 0.0
	_seed = seed_value
	brawl.setup(seed_value)
	if not _configured:
		# Compatibility fixtures pass no info; derive the same town collision using a temporary holder.
		var geometry := Node3D.new()
		parent.add_child(geometry)
		configure_space(Ep2GoldTown.build(geometry, true))
		parent.remove_child(geometry)
		geometry.queue_free()


func add_roster(parent: Node3D, first: int, end: int) -> void:
	for index in range(first, end):
		var row: Dictionary = ROSTER[index]
		var path: String = Ep2Extras.PEOPLE_DIR + str(row["file"])
		if not Ep2Extras.has(path): continue
		await Ep2Slice.warm(path)
		var p := Person.new()
		p.id = str(row["id"])
		p.rng.seed = _seed + int(p.id.hash())
		p.drink_seed = absi(int(p.id.hash())) % 100003 + 7919
		p.profile = PROFILES[p.id].duplicate(true)
		p.folk = Ep2TownFolk.new()
		p.folk.ground_fn = Ep2GoldTown.ground_y
		p.folk.name = "Person_" + p.id
		p.folk.clip_blend = 0.18
		p.folk.looping_clips.assign(LOOPING_CLIPS)
		p.folk.arrival_radius = 0.003
		parent.add_child(p.folk)
		if not p.folk.setup(path, float(row["h"])):
			p.folk.queue_free()
			continue
		p.folk.walk_clip_speed = float(row.get("walk_speed", 0.0))
		p.folk.procedural_bob = p.folk.walk_clip_speed <= 0.0
		p.route = row["route"]
		p.speed = float(row["speed"])
		p.pause_range = Vector2(float(row["pause"][0]), float(row["pause"][1]))
		# Spread people across their first interest and avoid overlapping starts.
		var origin: Vector2 = PLACES[p.profile["interests"][people.size() % 3]]
		var pos: Vector2 = navigation.closest(origin + Vector2(p.rng.randf_range(-1.3, 1.3), p.rng.randf_range(-1.8, 1.8)))
		for attempt in 40:
			if _body_clear(pos, p, Vector3(100, 0, 1300)): break
			pos = navigation.closest(origin + Vector2(p.rng.randf_range(-2.2, 2.2), p.rng.randf_range(-4, 4)))
		p.folk.place(Vector3(pos.x, 0, pos.y))
		p.folk.face_yaw(p.rng.randf() * TAU)
		p.timer = p.rng.randf_range(0.5, 8.0)
		p.social_cd = p.rng.randf_range(5, 20)
		people.append(p)


func finish_build() -> int:
	_seat_regulars()
	return people.size()

## The balcony regulars take their seats (called at the end of build(); a restore() may later put them elsewhere).
func _seat_regulars() -> void:
	var seats: Array = Ep2GoldTown.saloon_seats()
	var k: int = 0
	for i in seats.size():
		if str(seats[i]["kind"]) != "balcony" or k >= BALCONY_REGULARS.size() or Ep2GoldTown.shop_spots("Bldg_Saloon").is_empty():
			continue
		var p: Person = person(BALCONY_REGULARS[k])
		k += 1
		if p == null:
			continue
		p.shop = "Bldg_Saloon"
		p.seat = i
		p.destination = "shop:Bldg_Saloon#%d" % i
		reservations[p.destination] = p.id
		p.activity = "rest"
		p.folk.use_height = true
		p.state = "shop_buy"
		_start_drinking(p, Ep2GoldTown.shop_spots("Bldg_Saloon"))
		p.timer = 30.0
	# the table regulars take the table chairs (one aisle-side chair per table), in roster order
	var t: int = 0
	for i in seats.size():
		if str(seats[i]["kind"]) != "table" or t >= TABLE_REGULARS.size() or Ep2GoldTown.shop_spots("Bldg_Saloon").is_empty():
			continue
		var p: Person = person(TABLE_REGULARS[t])
		t += 1
		if p == null:
			continue
		p.shop = "Bldg_Saloon"
		p.seat = i
		p.destination = "shop:Bldg_Saloon#%d" % i
		reservations[p.destination] = p.id
		p.activity = "rest"
		p.folk.use_height = true
		p.state = "shop_buy"
		_start_drinking(p, Ep2GoldTown.shop_spots("Bldg_Saloon"))
		p.timer = 30.0
		p.drink_clock = float(t) * 2.7                  # their first laugh or clink lands seconds apart, not together


func set_context(mode: String) -> void:
	if mode not in ["normal", "quiet", "duel"]: mode = "normal"
	if _mode == mode: return
	_mode = mode
	if mode != "normal":
		brawl.stop(self, mode)
	if mode == "duel":
		_story_was_duel = true
		for p in people:
			_release(p)
			p.folk.stop()
			p.partner = ""
			_seek_safety(p, Vector2(0, 1425), true)
	elif _story_was_duel:
		_story_was_duel = false
		for p in people:
			if p.state in CEL_STATES:
				continue                                # the celebration after the draw keeps its own clock
			p.fear = maxf(p.fear, 3.0)
			p.timer = p.rng.randf_range(2, 5)

func notify_danger(where: Vector3, radius: float = 24.0, kind: String = "shot") -> void:
	var w2 := Vector2(where.x, where.z)
	var heard: Array = []                                  # [distance, person] within this kind's earshot, for the startle and voices
	if brawl.phase != "" and brawl.centre.distance_to(w2) < maxf(radius, float(REACT_R.get(kind, 18.0))) + 6.0:
		brawl.stop(self, "danger")
	for p in people:
		var d: float = _pos(p).distance_to(w2)
		if d > maxf(radius, float(REACT_R.get(kind, 18.0))) or p.folk.dead: continue
		if d <= float(REACT_R.get(kind, 18.0)): heard.append([d, p])
		if d > radius: continue
		p.threat = w2
		p.fear = p.rng.randf_range(12, 20)
		p.memories["last_danger"] = elapsed
		if p.state != "shelter" and _mode != "duel": _seek_safety(p, p.threat, false)
	if _mode != "duel":
		_react(where, kind, heard)


const REACT_R: Dictionary = {"shot": 18.0, "glass": 14.0, "kill": 30.0}
const MAX_VOICES := 3
const VOICE_COOLDOWN := 6.0
## Who cries out how: young women and girls, women, old women; men shout or gasp; old men a frightened cry. The boy stays a gasp-free
## startle (no child voice was recorded).
const ELDERS: Array[String] = ["oldtimer", "grandfather", "grandma", "grandmother"]
const GIRLS: Array[String] = ["braided_girl", "bob_girl"]
## The second voice of a kind in one bang takes its neighbour, so a pair never sounds like one recording played twice.
const VOICE_ALT: Dictionary = {"cry_elder": "gasp_m", "scream_f_2": "scream_f_1", "scream_f_1": "scream_f_3", "scream_f_3": "scream_f_2",
	"shout_m_1": "shout_m_2", "shout_m_2": "shout_m_1", "gasp_m": "shout_m_1"}
var _startle_left: Dictionary = {}                     # person id -> seconds still held in place by a startle
var _last_voice: Dictionary = {}                       # person id -> elapsed when they last cried out
## Every voice the crowd raised, newest last: {"id", "who", "kind", "delay", "at"} (tests and the P3-E audio log read it; capped).
var voice_log: Array = []
var _event_at: float = -1.0                            # bangs in the same tick (the shot AND the glass it broke) are one event
var _event_voices: int = 0


## The back-lot miners and the depot workers (all men) cry out by the same rules: the nearest man in earshot shouts once, nobody
## twice inside six seconds. `last` is the caller's own instance-id -> seconds map. Returns the voice id, or "" when nobody shouts.
static func shout_from(folks: Array, where: Vector3, kind: String, last: Dictionary) -> String:
	var now: float = Time.get_ticks_msec() / 1000.0
	var best: Node3D = null
	var best_d: float = float(REACT_R.get(kind, 18.0))
	for f in folks:
		if f == null or not is_instance_valid(f): continue
		var d: float = Vector2((f as Node3D).position.x - where.x, (f as Node3D).position.z - where.z).length()
		if d < best_d and now - float(last.get((f as Node3D).get_instance_id(), -INF)) >= VOICE_COOLDOWN:
			best = f
			best_d = d
	if best == null: return ""
	last[best.get_instance_id()] = now
	var id: String = "shout_m_1" if best.get_instance_id() % 2 == 0 else "shout_m_2"
	var am: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("AudioManager") if Engine.get_main_loop() is SceneTree else null
	if am != null:
		am.call("sfx_at", StringName(id), best.global_position + Vector3(0, 1.55, 0) if best.is_inside_tree() else best.position, best, 0.0,
			lerpf(0.2, 0.4, best_d / float(REACT_R.get(kind, 18.0))))
	return id


func voice_for(p: Person, kind: String, rank: int) -> String:
	if p.id == "boy": return ""
	if sex_of(p.id) == "f":
		if p.id in GIRLS: return "scream_f_1"
		return "scream_f_3" if p.id in ELDERS else "scream_f_2"
	if p.id in ELDERS: return "cry_elder"
	if kind == "shot" and rank > 0: return "gasp_m"
	return "shout_m_1" if (p.id.hash() + rank) % 2 == 0 else "shout_m_2"


func _react(where: Vector3, kind: String, heard: Array) -> void:
	if heard.is_empty(): return
	heard.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var reach: float = float(REACT_R.get(kind, 18.0))
	for h in heard:
		var p: Person = h[1]
		# indoors (a shop, the saloon) they still jump; someone seated flinches in the chair without swivelling round
		var seated: bool = p.seat >= 0 or p.folk.use_height or is_on_bench(p)
		var delay: float = lerpf(0.2, 0.4, clampf(float(h[0]) / reach, 0.0, 1.0))
		p.folk.startle(where, delay, not seated)
		_startle_left[p.id] = [delay + 0.45, Vector3(where.x, 0.0, where.z), seated]
	# voices: nearest first, at most three, at least one woman when a woman heard it, nobody twice inside six seconds
	var callers: Array = []
	for h in heard:
		var p: Person = h[1]
		if elapsed - float(_last_voice.get(p.id, -INF)) < VOICE_COOLDOWN or voice_for(p, kind, 0) == "": continue
		callers.append(p)
	if _event_at != elapsed:
		_event_at = elapsed
		_event_voices = 0
	var budget: int = MAX_VOICES - _event_voices
	if budget <= 0: return
	var picked: Array = callers.slice(0, budget)
	var has_woman: bool = picked.any(func(p: Person) -> bool: return sex_of(p.id) == "f")
	if not has_woman:
		for p in callers.slice(budget):
			if sex_of(p.id) == "f":
				if picked.size() >= budget: picked[budget - 1] = p
				else: picked.append(p)
				break
	var am: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("AudioManager") if Engine.get_main_loop() is SceneTree else null
	var used: Array[String] = []
	for rank in picked.size():
		var p: Person = picked[rank]
		var id: String = voice_for(p, kind, rank)
		if id in used:                                  # two people never cry out with the very same take in one bang
			id = str(VOICE_ALT.get(id, id))
		used.append(id)
		var delay: float = (float(_startle_left[p.id][0]) - 0.45 if _startle_left.has(p.id) else 0.2) + p.rng.randf_range(0.0, 0.35)
		_last_voice[p.id] = elapsed
		_event_voices += 1
		voice_log.append({"id": id, "who": p.id, "kind": kind, "delay": delay, "at": elapsed})
		if voice_log.size() > 48: voice_log.pop_front()
		if am != null:
			am.call("sfx_at", StringName(id), p.folk.global_position + Vector3(0, 1.55, 0) if p.folk.is_inside_tree() else p.folk.position,
				p.folk, 0.0, delay)

func step(delta: float, player_world: Vector3) -> void:
	if delta <= 0.0 or not is_finite(delta): return
	# Bounded substeps prevent collision tunnelling after a browser hitch.
	var remaining: float = minf(delta, 0.5)
	while remaining > 0.00001:
		var dt: float = minf(remaining, 0.05)
		elapsed += dt
		_tick_celebration(dt)
		brawl.step(self, dt, player_world)
		for p in people: _step_one(p, dt, player_world)
		remaining -= dt


func celebrate(centre: Vector3, avoid: Vector3, cheer_s: float = CHEER_S, dance_s: float = DANCE_S) -> int:
	var c2 := Vector2(centre.x, centre.z)
	brawl.stop(self, "celebration")
	var joined: Array = people.filter(func(p: Person) -> bool:
		return p.external_owner=="" and p.state not in SHOP_STATES and not p.folk.use_height and _pos(p).distance_to(c2) < CEL_REACH)
	# grown-up neighbours round him are partners (k, k+1) on adjacent loose spots, the children after them; only some couples dance,
	# and each person keeps their own clock
	joined.sort_custom(func(a: Person, b: Person) -> bool:
		var ka: bool = _is_child(a)
		var kb: bool = _is_child(b)
		if ka != kb:
			return kb
		return (_pos(a) - c2).angle() < (_pos(b) - c2).angle())
	var grown: int = joined.filter(func(q: Person) -> bool: return not _is_child(q)).size()
	var avoid2 := Vector2(avoid.x, avoid.z)
	var n: int = joined.size()
	var mates: Dictionary = {}
	var pairs: int = 0
	for k in range(0, grown - 1, 2):
		mates[joined[k].id] = joined[k + 1].id
		mates[joined[k + 1].id] = joined[k].id
		pairs += 1
	var slots: int = maxi(1, int(ceil(float(n) / 2.0)))
	var base: float = (_pos(joined[0]) - c2).angle() if n > 0 else 0.0
	var dancing_pairs: int = 0
	for k in n:
		var p: Person = joined[k]
		var r: RandomNumberGenerator = p.rng
		var ang: float = base + TAU * float(k >> 1) / float(slots) + r.randf_range(-0.22, 0.22)
		var tangent := Vector2(-sin(ang), cos(ang))
		var side: float = (-0.5 if k % 2 == 0 else 0.5) if mates.has(p.id) else 0.0
		var radius: float = CEL_R + r.randf_range(-1.3, 2.6)
		var spot: Vector2 = c2 + Vector2(cos(ang), sin(ang)) * radius + tangent * side * CEL_PAIR_GAP
		if mates.has(p.id) and k % 2 == 1:
			var lead: Person = joined[k - 1]
			spot = lead.safety + tangent * CEL_PAIR_GAP                        # beside the partner, whatever their radius
		spot = navigation.closest(spot)
		if spot.distance_to(avoid2) < CEL_AVOID:
			spot = navigation.closest(avoid2 + (spot - avoid2).normalized() * CEL_AVOID)
		_release(p)
		p.partner = ""
		p.fear = 0.0
		p.cel_dancer = false
		if mates.has(p.id) and k % 2 == 0:
			p.cel_dancer = dancing_pairs < 2 or r.randf() < 0.55
			if p.cel_dancer:
				dancing_pairs += 1
		elif mates.has(p.id):
			p.cel_dancer = joined[k - 1].cel_dancer
		var stays: bool = not p.cel_dancer and _pos(p).distance_to(c2) > CEL_R + 3.0 and r.randf() < 0.3
		if stays:
			spot = _pos(p)                                                    # cheers from where they stand
		p.safety = spot                                    # (the ring spot; restored as a plain pause - see snapshot())
		if stays:
			p.waypoints.clear()
		else:
			p.waypoints = navigation.path(_pos(p), spot)
		p.state = "cel_go"
		p.cel_wait = r.randf_range(0.15, 2.3)              # a beat to take in what just happened, each their own
		p.cel_beat_t = 0.0
		p.cel_voice_t = r.randf_range(0.4, 4.5)
		p.cel_dance_left = 0.0
		p.cel_fetched = false
		p.cel_dance_at = cheer_s + r.randf_range(0.2, 1.4)
		p.cel_leave = cheer_s + dance_s * r.randf_range(0.55, 1.15) + r.randf_range(-3.0, 7.0) + CEL_GRACE * 0.5
		p.timer = p.cel_leave + CEL_GRACE
		p.folk.hold_clip("Alert" if _has_clip(p, "Alert") else "Observe")
		p.folk.face_point(Vector3(avoid.x, 0.0, avoid.z))
	# partners share a dance start and a leaving time, so a couple begins and ends together
	for id in mates.keys():
		var q: Person = person(id)
		var m: Person = person(str(mates[id]))
		if q != null and m != null and q.id < m.id:
			m.cel_dance_at = q.cel_dance_at
			m.cel_leave = q.cel_leave
			m.timer = q.timer
	_cel = {"centre": c2, "avoid": avoid2, "t": 0.0, "cheer": cheer_s, "dance": dance_s, "phase": "cheer", "mates": mates}
	return n


func _is_child(p: Person) -> bool:
	return p.id in PLAYERS and p.id != "youth"


func is_celebrating() -> bool:
	return not _cel.is_empty()


## "cheer" | "dance" | "" - where the celebration is.
func celebration_phase() -> String:
	return str(_cel.get("phase", ""))


## The partner planned for `id` in the celebration ("" = none, the odd one out).
func celebration_mate(id: String) -> String:
	return str(_cel.get("mates", {}).get(id, ""))


func _join_cheer(p: Person) -> void:
	p.folk.stop()
	p.waypoints.clear()
	p.state = "cel_cheer"
	p.cel_beat_t = 0.0
	_next_cel_move(p, Vector3.INF, true)


## Plays a looping clip at this person's own speed and from a random point in it, so no two people move in step.
func _cel_clip(p: Person, clip: String, speed: float) -> void:
	p.folk.hold_clip(clip)
	var anim: AnimationPlayer = p.folk.anim_player()
	if anim != null and anim.current_animation != "":
		anim.speed_scale = speed
		anim.seek(p.rng.randf() * maxf(anim.current_animation_length - 0.05, 0.0), true)


## The next thing this person does while the street celebrates: cheer, clap, wave at him, turn and talk to a neighbour, look at the
## body, a little jig, the children play. Each lasts its own time.
func _next_cel_move(p: Person, player: Vector3, first: bool = false) -> void:
	var r: RandomNumberGenerator = p.rng
	var kid: bool = _is_child(p)
	var cheering: bool = str(_cel.get("phase", "")) != "dance"
	var roll: float = r.randf() * (0.68 if first else 1.0)
	var clip: String
	var look: String = "him"
	# Cheer, clap, wave, talk, look at the body: the cheer phase is mostly cheering and clapping.
	var w: Array = [0.5, 0.84, 0.91, 0.96] if cheering else [0.38, 0.68, 0.77, 0.87]
	if kid and not first and _has_clip(p, "Play") and roll < 0.4:
		clip = "Play"
		look = "free"
	elif roll < w[0]:
		clip = "Cheer"
	elif roll < w[1]:
		clip = "Clap"
	elif roll < w[2]:
		clip = "Greet"
	elif roll < w[3]:
		clip = "Talk"
		look = "neighbour"
	elif roll < 0.93 or cheering:
		clip = "Observe"
		look = "body"
	elif str(_cel.get("phase", "")) == "dance" or kid:
		clip = "DanceA" if r.randf() < 0.5 else "DanceB"
		look = "free"
	else:
		clip = "Cheer"
	if not _has_clip(p, clip):
		clip = "Cheer" if _has_clip(p, "Cheer") else ("Clap" if _has_clip(p, "Clap") else "Greet")
	_cel_clip(p, clip, r.randf_range(0.82, 1.22))
	p.cel_beat_t = r.randf_range(1.3, 4.2) if clip in ["Cheer", "Clap"] else r.randf_range(1.8, 3.6)
	var c2: Vector2 = _cel.get("centre", _pos(p))
	var target := Vector3(c2.x, 0.0, c2.y)
	match look:
		"body":
			var a2: Vector2 = _cel.get("avoid", c2)
			target = Vector3(a2.x, 0.0, a2.y)
		"neighbour":
			var best: Person = null
			var bd: float = 4.5
			for q in people:
				if q != p and q.state in CEL_STATES and _pos(q).distance_to(_pos(p)) < bd:
					bd = _pos(q).distance_to(_pos(p))
					best = q
			if best != null:
				target = best.folk.position
		"free":
			var yaw: float = p.folk.rotation.y + r.randf_range(-1.2, 1.2)
			target = p.folk.position + Vector3(sin(yaw), 0.0, cos(yaw)) * 3.0
		_:
			if player != Vector3.INF and r.randf() < 0.7:
				target = Vector3(player.x, 0.0, player.z)
	p.cel_face = target
	p.folk.face_point(target)


## A couple starts together, on the same frame (the two partners of one CMU salsa take stay in step), facing each other: the lower id
## leads (DanceA). Nothing happens until both have reached the ring. True when the couple is dancing.
func _start_dance(p: Person) -> bool:
	var mate: Person = person(celebration_mate(p.id))
	if mate == null or mate.state not in ["cel_cheer", "cel_dance"] or p.state not in ["cel_cheer", "cel_dance"]:
		return false
	if mate.state != "cel_dance" and _pos(p).distance_to(_pos(mate)) > CEL_PAIR_GAP + 0.6:
		if mate.cel_fetched:                             # could not reach each other: they stay apart and cheer
			p.cel_dancer = false
			mate.cel_dancer = false
			return true
		var away: Vector2 = (_pos(mate) - _pos(p)).normalized() if _pos(mate) != _pos(p) else Vector2.RIGHT
		mate.cel_fetched = true                          # the partner walks over to the lead before they dance
		mate.state = "cel_go"
		mate.cel_wait = 0.0
		mate.waypoints = navigation.path(_pos(mate), _pos(p) + away * CEL_PAIR_GAP)
		return false
	var speed: float = p.rng.randf_range(0.9, 1.12)
	var length: float = p.rng.randf_range(8.0, 15.0)
	var offset: float = -1.0
	for pair in [[p, mate], [mate, p]]:
		var a: Person = pair[0]
		var b: Person = pair[1]
		if a.state == "cel_dance":
			continue
		a.state = "cel_dance"
		a.partner = b.id
		a.cel_dance_left = length
		var clip: String = "DanceA" if a.id < b.id else "DanceB"
		a.folk.hold_clip(clip if _has_clip(a, clip) else ("Clap" if _has_clip(a, "Clap") else "Greet"))
		var anim: AnimationPlayer = a.folk.anim_player()
		if anim != null and anim.current_animation != "":
			anim.speed_scale = speed
			if offset < 0.0:
				offset = p.rng.randf() * maxf(anim.current_animation_length - 0.05, 0.0)
			anim.seek(minf(offset, anim.current_animation_length - 0.05), true)
		a.folk.face_point(b.folk.position)
	return true


const CEL_WALK_MAX := 6.0


func _step_celebration(p: Person, dt: float, player: Vector3) -> void:
	match p.state:
		"cel_go":
			if p.cel_wait > 0.0:
				p.cel_wait -= dt
				return
			p.cel_wait -= dt                             # below zero it counts the walk; past CEL_WALK_MAX they cheer where they are
			if (p.waypoints.is_empty() and not p.folk.is_walking()) or p.cel_wait < -CEL_WALK_MAX:
				_join_cheer(p)
				return
			_move(p, dt, player)
			if p.state == "pause":                       # boxed in on the way: cheer where they stand
				_join_cheer(p)
		"cel_cheer":
			p.cel_beat_t -= dt
			if p.cel_beat_t <= 0.0:
				_next_cel_move(p, player)
			if p.cel_dancer and float(_cel.get("t", 0.0)) >= p.cel_dance_at and p.cel_dance_at > 0.0:
				if _start_dance(p):
					p.cel_dance_at = -1.0
			_cel_voice(p, dt)
		"cel_dance":
			var mate: Person = person(p.partner) if p.partner != "" else null
			if mate != null:
				p.folk.face_point(mate.folk.position)
			p.cel_dance_left -= dt
			if p.cel_dance_left <= 0.0:
				p.state = "cel_cheer"                    # the couple laughs it off and goes back to cheering
				p.partner = ""
				_next_cel_move(p, player)
			_cel_voice(p, dt * 0.5)
	if _cel.is_empty() or float(_cel.get("t", 0.0)) >= p.cel_leave:
		_end_celebration_for(p)


const CEL_VOICE_DIR := "res://src/episode2/extras/audio/town/celebration/"
const CEL_VOICE_M := ["cel_yeehaw_m_1", "cel_yeehaw_m_2", "cel_yeehaw_m_3", "cel_whoo_m_1", "cel_whoo_m_2", "cel_whistle_1", "cel_whistle_2",
	"cel_whistle_3", "cel_laugh_m_1", "cel_laugh_m_2", "cel_hat_clap_1"]
const CEL_VOICE_F := ["cel_whoo_f_1", "cel_whoo_f_2", "cel_whoo_f_3", "cel_laugh_f_1", "cel_laugh_f_2", "cel_whistle_2", "cel_hat_clap_2"]
const CEL_VOICE_KID := ["cel_kid_1", "cel_kid_2", "cel_whoo_f_3"]
var cel_voices: int = 0
var _cel_last_voice_ms: int = 0


## Now and then one of them shouts, whistles or laughs, from where they stand; never two on the same instant.
func _cel_voice(p: Person, dt: float) -> void:
	p.cel_voice_t -= dt
	if p.cel_voice_t > 0.0:
		return
	p.cel_voice_t = p.rng.randf_range(3.5, 11.0)
	if Time.get_ticks_msec() - _cel_last_voice_ms < 450 or not p.folk.is_inside_tree():
		p.cel_voice_t = p.rng.randf_range(0.5, 1.6)
		return
	var pool: Array = CEL_VOICE_KID if _is_child(p) else (CEL_VOICE_F if sex_of(p.id) == "f" else CEL_VOICE_M)
	var path: String = CEL_VOICE_DIR + str(pool[p.rng.randi_range(0, pool.size() - 1)]) + ".wav"
	if not ResourceLoader.exists(path):
		return
	var sp: AudioStreamPlayer3D = p.folk.get_node_or_null("CelVoice") as AudioStreamPlayer3D
	if sp == null:
		sp = AudioStreamPlayer3D.new()
		sp.name = "CelVoice"
		sp.bus = "SFX"
		sp.unit_size = 7.0
		sp.max_distance = 60.0
		sp.position = Vector3(0, 1.6, 0)
		p.folk.add_child(sp)
	sp.stream = load(path)
	sp.volume_db = p.rng.randf_range(-8.0, -2.0)
	sp.pitch_scale = p.rng.randf_range(0.93, 1.07)
	sp.play()
	_cel_last_voice_ms = Time.get_ticks_msec()
	cel_voices += 1


func _end_celebration_for(p: Person) -> void:
	p.state = "pause"
	p.partner = ""
	p.waypoints.clear()
	p.timer = p.rng.randf_range(1.0, 4.0)
	var anim: AnimationPlayer = p.folk.anim_player()
	if anim != null:
		anim.speed_scale = 1.0
	p.folk.hold_clip("Observe")


func _tick_celebration(dt: float) -> void:
	if _cel.is_empty():
		return
	_cel["t"] = float(_cel["t"]) + dt
	var t: float = _cel["t"]
	if str(_cel["phase"]) == "cheer" and t >= float(_cel["cheer"]):
		_cel["phase"] = "dance"
	elif str(_cel["phase"]) == "dance":
		# people drift back to their day one by one (their own timers); the moment is over when the last has gone
		var left: bool = false
		for p in people:
			if p.state in CEL_STATES:
				left = true
				break
		if not left or t >= float(_cel["cheer"]) + float(_cel["dance"]) * 1.3 + CEL_GRACE * 2.0:
			_cel = {}
			for p in people:
				if p.state in CEL_STATES:
					_end_celebration_for(p)

const BENCH_OUT := 0.02                 # m: how far in front of the bench's middle the hip joints rest, the back clear of the backrest
## Each elder's hip joints over the seat board: how deep the body is under them (measured on the drawn mesh, tests/ep2_seat_fit_test).
const BENCH_OVER := {"grandma": 0.10, "grandmother": 0.12, "grandfather": 0.12, "oldtimer": 0.115}


## Where they stand in front of bench `i`, their back to it: sitting down from here puts the hips on the board.
static func bench_mark(i: int) -> Vector2:
	var b: Vector2 = Ep2GoldTown.REST_BENCHES[i]
	return b + Vector2(-signf(b.x) * (Ep2SeatPose.HIPS_BACK + BENCH_OUT), 0.0)


static func bench_yaw(i: int) -> float:
	return PI * 0.5 if (Ep2GoldTown.REST_BENCHES[i] as Vector2).x < 0.0 else -PI * 0.5


func _can_sit(p: Person) -> bool:
	var ap: AnimationPlayer = p.folk.anim_player()
	if ap == null:
		return false
	return ap.has_animation(Ep2SeatPose.ON_BENCH + "SitIdle") or Ep2SeatPose.install(p.folk, Ep2GoldTown.BENCH_SEAT_Y,
		float(BENCH_OVER.get(p.id, Ep2SeatPose.HIPS_OVER_SEAT)), Ep2SeatPose.ON_BENCH)


func is_on_bench(p: Person) -> bool:
	return p.bench_at in ["down", "sat", "up"]


## A clip or a turn for somebody who may be sitting: on the bench they stay as they sit.
func _pose(p: Person, clip: String) -> void:
	if not is_on_bench(p):
		p.folk.hold_clip(clip)


func _face(p: Person, at: Vector3) -> void:
	if not is_on_bench(p):
		p.folk.face_point(at)


## On the bench at once (a restored save, a test).
func sit_now(p: Person, i: int) -> bool:
	if not _can_sit(p):
		return false
	var m: Vector2 = bench_mark(i)
	p.bench = i
	p.bench_at = "sat"
	p.folk.place(Vector3(m.x, 0.0, m.y))
	p.folk.face_yaw(bench_yaw(i))
	p.folk.rotation.y = p.folk.facing
	p.folk.hold_clip(Ep2SeatPose.ON_BENCH + "SitIdle")
	return true


func _leave_bench(p: Person) -> void:
	p.bench = -1
	p.bench_at = ""


## Turning, sitting down, sitting, getting up. True while the bench has them and nothing else may move them.
func _step_bench(p: Person, dt: float) -> bool:
	if p.bench_at == "":
		return false
	p.bench_t += dt
	var stays: bool = p.state in ["pause", "greet", "social"] and p.activity == "rest" and p.fear <= 0.0 and _mode != "duel" \
		and (p.timer > 0.0 or p.state != "pause")
	match p.bench_at:
		"turn":
			if not stays or p.state != "pause":
				_leave_bench(p)
				return false
			var m: Vector2 = bench_mark(p.bench)
			if p.folk.is_walking():                  # the last few centimetres onto the mark
				if p.bench_t > 3.0: p.folk.stop()
			elif _pos(p).distance_to(m) > 0.02 and p.bench_t < 2.0:
				p.folk.walk_to(Vector3(m.x, 0.0, m.y), minf(p.speed, 0.4))
			else:
				p.folk.face_yaw(bench_yaw(p.bench))
				if absf(wrapf(p.folk.rotation.y - p.folk.facing, -PI, PI)) < 0.03:
					p.bench_at = "down"
					p.bench_t = 0.0
					p.folk.hold_clip(Ep2SeatPose.ON_BENCH + "SitDown")
		"down":
			if p.bench_t >= Ep2SeatPose.MOVE_S:
				p.bench_at = "sat"
				p.folk.hold_clip(Ep2SeatPose.ON_BENCH + "SitIdle")
		"sat":
			if stays:
				return false                         # a greeting, a word with a neighbour: all of it from the seat
			p.bench_at = "up"
			p.bench_t = 0.0
			p.folk.hold_clip(Ep2SeatPose.ON_BENCH + "StandUp")
		"up":
			if p.bench_t >= Ep2SeatPose.MOVE_S:
				_leave_bench(p)
				p.folk.hold_clip("Alert" if p.state in ["flee", "shelter"] else "Observe")
				return false
	p.folk.step(dt)
	return true


func _step_one(p: Person, dt: float, player: Vector3) -> void:
	if p.folk.dead:
		p.folk.step(dt)
		return
	# The delivery owns ordinary movement; the existing crowd brain still owns
	# fleeing/cover when the draw or gunfire interrupts that errand.
	if p.external_owner!="" and p.state not in ["flee","shelter"]:return
	p.greet_cd = maxf(0, p.greet_cd - dt)
	p.social_cd = maxf(0, p.social_cd - dt)
	p.fear = maxf(0, p.fear - dt)
	p.timer = maxf(-1, p.timer - dt)
	p.activity_time += dt
	if _startle_left.has(p.id):
		# startled: rooted to the spot, facing the bang, flinching (Ep2TownFolk.startle) - then the flee already chosen takes over
		var left: float = float(_startle_left[p.id][0]) - dt
		if left > 0.0:
			_startle_left[p.id][0] = left
			if not bool(_startle_left[p.id][2]): p.folk.face_point(_startle_left[p.id][1])
			p.folk.step(dt)
			return
		_startle_left.erase(p.id)
	if _step_bench(p, dt):
		return
	if p.parcel_t > 0.0:
		p.parcel_t = maxf(0.0, p.parcel_t - dt)          # never below zero: a saved 0 must restore (restore() bounds it 0..PARCEL_SECONDS)
		if p.parcel_t <= 0.0: p.folk.drop_prop("Parcel")
	var before: Vector2 = _pos(p)
	if not keep_clear.is_empty() and p.state in ["pause", "social", "greet"] and not is_on_bench(p) and _make_room(p):
		p.folk.step(dt)
		return
	if _town_cold() and p.fear <= 0.0 and p.state not in SHOP_STATES and p.state not in CEL_STATES and p.state not in BRAWL.STATES:
		if not is_on_bench(p) and _cold_avoid(p, dt, player):
			return
		if not hold_remarks and p.id in COLD_SPEAKERS and p.state != "greet" and p.greet_cd <= 0.0 and _pos(p).distance_to(Vector2(player.x, player.z)) < GREET_R:
			_cold_greet(p, player)
	if p.state in CEL_STATES:
		_step_celebration(p, dt, player)
		if before.distance_to(_pos(p)) < 0.000001: p.folk.step(dt)
		return
	if p.state in BRAWL.STATES:
		brawl.step_person(self, p, dt, player)
		if before.distance_to(_pos(p)) < 0.000001: p.folk.step(dt)
		return
	if p.state == "flee" and p.fear <= 0 and _mode != "duel":
		p.folk.stop()
		p.state = "pause"
		p.timer = p.rng.randf_range(1, 3)
	if p.state in ["walk", "flee"]:
		_move(p, dt, player)
		if p.state == "walk" and _mode == "normal" and p.fear <= 0 and _near_player(p, player): _greet(p, player)
	elif p.state in SHOP_STATES:
		_step_shop(p, dt)
		return
	elif p.state == "shelter":
		p.folk.face_point(Vector3(p.threat.x, 0, p.threat.y))
		if _mode != "duel" and p.fear <= 0 and p.timer <= 0:
			p.state = "pause"
			p.timer = p.rng.randf_range(1, 4)
			p.folk.hold_clip("Observe")
	elif p.state == "greet":
		_face(p, player)
		if p.timer <= 0:
			p.state = "pause"
			p.timer = p.rng.randf_range(1, 3)
			_pose(p, "Observe")
	elif p.state == "social":
		var other: Person = person(p.partner)
		if other != null: _face(p, other.folk.position)
		if p.timer <= 0 or other == null or other.state != "social":
			p.partner = ""
			p.state = "pause"
			p.timer = p.rng.randf_range(2, 5)
			_pose(p, "Idle")
	else:
		if p.external_owner!="":
			p.folk.step(dt)
			return
		if _mode == "normal" and p.fear <= 0 and _near_player(p, player):
			_greet(p, player)
		elif p.timer <= 0 and _mode != "duel":
			_choose(p)
		elif _mode == "normal" and p.social_cd <= 0 and p.fear <= 0:
			_try_social(p)
	if before.distance_to(_pos(p)) < 0.000001: p.folk.step(dt)

func _pos(p: Person) -> Vector2:
	return Vector2(p.folk.position.x, p.folk.position.z)

func person(id: String) -> Person:
	for p in people:
		if p.id == id: return p
	return null

func _near_player(p: Person, player: Vector3) -> bool:
	if _town_cold():
		return false
	return p.greet_cd <= 0 and absf(player.y) < 3.0 and _pos(p).distance_to(Vector2(player.x, player.z)) < GREET_R

func _greet(p: Person, player: Vector3) -> void:
	p.folk.stop()
	_pose(p, "Greet" if float(p.profile["social"]) >= 0.5 else "Observe")
	_face(p, player)
	p.state = "greet"
	p.timer = 2.4 if float(p.profile["social"]) >= 0.5 else 1.5
	p.greet_cd = GREET_COOLDOWN + (1.0 - float(p.profile["social"])) * 20.0
	p.greets += 1
	p.memories["player_seen"] = elapsed
	greeted.emit(p.id, p.folk, p.greets)
	# The destination is retained; the next decision can resume the interrupted errand.

func _release(p: Person) -> void:
	if reservations.get(p.destination, "") == p.id: reservations.erase(p.destination)
	p.destination = ""
	if p.state not in SHOP_STATES:
		p.shop = ""                     # a shop trip abandoned on the way (blocked, danger, a new plan) is no trip

## A bounded delivery borrows an existing worker; it never duplicates a townsman.
func reserve_delivery(id: String, restoring: bool = false) -> Person:
	var p: Person=person(id)
	if p==null or p.folk.dead or p.external_owner!="":return null
	if not restoring and (_mode!="normal" or not _cel.is_empty() or p.state in SHOP_STATES or p.state in CEL_STATES or p.state in BRAWL.STATES or p.partner!="" or p.parcel_t>0):return null
	_release(p)
	_leave_bench(p)
	p.folk.stop()
	p.external_owner="road_farmer"
	if not (restoring and p.state in ["flee","shelter"]):
		p.state="pause"
		p.shop=""
		p.seat=-1
		p.slot=-1
		p.waypoints.clear()
	return p

func release_delivery(p: Person) -> void:
	if p==null or p.external_owner!="road_farmer":return
	p.external_owner=""
	if is_instance_valid(p.folk):
		p.folk.stop()
		p.folk.use_height=false
	p.state="pause"
	p.timer=3
	p.shop=""
	p.partner=""
	p.waypoints.clear()

func _choose(p: Person) -> void:
	_release(p)
	var best_score: float = -INF
	var chosen: String = "observe"
	var place: String = ""
	for activity in ACTIVITIES:
		var score: float = p.rng.randf_range(0, 0.65)
		if activity == "work": score += 0.65 if p.id in ["bald_worker", "rancher", "dressmaker", "clerk", "youth"] else 0.12
		if activity == "rest": score += float(p.profile["rest"]) * minf(1.0, p.walked_m / 18.0)
		if activity == "social": score += float(p.profile["social"]) * 0.6
		if activity == "play": score += 0.7 if p.id in PLAYERS else -3.0
		if activity in p.recent: score -= 0.7
		if activity == "social" and (_mode != "normal" or p.social_cd > 0): score -= 2.0
		if score > best_score:
			best_score = score
			chosen = activity
	var interests: Array = p.profile["interests"]
	var candidates: Array = interests.duplicate()
	if chosen == "rest": candidates = ["rest_south", "rest_north"]
	elif chosen in ["errand", "observe"]: candidates.append("notice")
	var available_interest: bool = false
	for candidate in candidates:
		if not reservations.has(candidate) and _pos(p).distance_to(navigation.closest(PLACES[candidate])) >= 2.0:
			available_interest = true
	# A popular market/notice spot can stay reserved for minutes. Take a useful
	# secondary errand instead of repeatedly "arriving" at the place already occupied.
	if not available_interest:
		for candidate in PLACES:
			if candidate not in candidates: candidates.append(candidate)
	var best_place: float = -INF
	for candidate in candidates:
		var owner: String = str(reservations.get(candidate, ""))
		if not owner.is_empty() and owner != p.id: continue
		var point: Vector2 = navigation.closest(PLACES[candidate])
		if _pos(p).distance_to(point) < 2.0: continue
		var score: float = p.rng.randf_range(0, 1) - float(p.visits.get(candidate, 0)) * .18
		if candidate in interests: score += 0.65
		if score > best_place:
			best_place = score
			place = candidate
	if chosen == "errand" and _start_shopping(p):
		return
	p.activity = chosen
	p.choices += 1
	p.activity_time = 0.0
	p.recent.append(chosen)
	if p.recent.size() > 3: p.recent.pop_front()
	if place.is_empty():
		p.state = "pause"
		p.timer = p.rng.randf_range(2, 4)
		_pose(p, "Observe")
		return
	p.destination = place
	reservations[place] = p.id
	var target: Vector2 = navigation.closest(PLACES[place])
	if chosen == "rest" and p.id in REST_SITTERS and place in REST_PLACES:
		target = navigation.closest(bench_mark(REST_PLACES.find(place)))
	p.waypoints = navigation.path(_pos(p), target)
	p.state = "walk"
	p.blocked = 0.0
	if p.waypoints.is_empty(): _arrive(p)

func _arrive(p: Person) -> void:
	if p.state == "cel_go":
		_join_cheer(p)
		return
	if p.state == "brawl_go":                            # his place beside the fight, not his errand's end
		p.folk.stop()
		p.waypoints.clear()
		return
	if p.destination.begins_with("shop:"):
		_enter_shop(p)
		return
	p.folk.stop()
	p.visits[p.destination] = int(p.visits.get(p.destination, 0)) + 1
	p.state = "pause"
	p.timer = p.rng.randf_range(5, 12)
	var clip: String = "Observe"
	if p.activity == "rest":
		clip = "Rest"
		p.timer *= 1.0 + float(p.profile["rest"])
	elif p.activity == "work": clip = "Inspect"
	elif p.activity == "play" and _has_clip(p, "Play"): clip = "Play"
	if clip == "Rest" and p.id in REST_SITTERS:
		var i: int = REST_PLACES.find(p.destination)
		if i >= 0 and _pos(p).distance_to(bench_mark(i)) < 0.6 and _can_sit(p):
			p.folk.hold_clip("Idle")
			p.timer += 4.0                               # turning and sitting down are not the rest
			p.bench = i
			p.bench_at = "turn"
			p.bench_t = 0.0
			return
		clip = "Observe"                                 # no bench here, or a body that cannot sit: they wait on their feet, never on the air
	_pose(p, clip)
	if not p.destination.is_empty():
		var target: Vector2 = PLACES[p.destination]
		# Face the institution/horse, rather than staring into the last path segment.
		p.folk.face_point(Vector3(target.x + (-4.0 if target.x < 0 else 4.0), 0, target.y))

## Turn an errand into a shop visit when a walk-in shop has room. False = no shop open / free / chosen (a normal errand runs).
func _start_shopping(p: Person) -> bool:
	if _mode != "normal" or p.rng.randf() > SHOP_CHANCE:
		return false
	var open: Array = []
	for piece in Ep2GoldTown.WALKIN_SHOPS:
		if Ep2GoldTown.shop_spots(str(piece)).is_empty():
			continue
		if str(piece) != "Bldg_Saloon" and reservations.has("shop:" + str(piece)):
			continue                                    # a shop serves one customer at a time
		if p.id in PLAYERS and str(piece) in ["Bldg_C", "Bldg_Saloon"]:
			continue                                    # the children go for candy at the general store, not to the assayer or the bar
		open.append(str(piece))
	if open.is_empty():
		return false
	var piece: String = open[p.rng.randi() % open.size()]
	if "saloon" in (p.profile.get("interests", []) as Array) and open.has("Bldg_Saloon") and p.rng.randf() < 0.6:
		piece = "Bldg_Saloon"                           # the saloon's regulars go for a drink more often than for groceries
	var key: String = "shop:" + piece
	var seat: int = -1
	if piece == "Bldg_Saloon":
		seat = _free_saloon_seat(p)
		if seat < 0:
			return false
		key = "shop:Bldg_Saloon#%d" % seat
	var slot: int = _free_slot(p, piece)
	if slot < 0:
		return false
	var out3: Vector3 = _slot_point(piece, slot)
	var target: Vector2 = navigation.closest(Vector2(out3.x, out3.z))
	var path: Array[Vector2] = navigation.path(_pos(p), target)
	if path.is_empty() and _pos(p).distance_to(target) > 1.0:
		return false
	p.activity = "errand"
	p.choices += 1
	p.activity_time = 0.0
	p.recent.append("errand")
	if p.recent.size() > 3: p.recent.pop_front()
	p.destination = key
	reservations[key] = p.id
	reservations["slot:%s#%d" % [piece, slot]] = p.id
	p.shop = piece
	p.seat = seat
	p.slot = slot
	p.waypoints = path
	p.state = "walk"
	p.blocked = 0.0
	if p.waypoints.is_empty(): _arrive(p)
	return true


## A free waiting spot along `piece`'s front for `p` (nobody standing there), or -1.
func _free_slot(p: Person, piece: String) -> int:
	for k in SLOT_OFFSETS.size():
		if reservations.has("slot:%s#%d" % [piece, k]):
			continue
		var w: Vector3 = _slot_point(piece, k)
		if navigation.is_clear(Vector2(w.x, w.z)) and _body_clear(Vector2(w.x, w.z), p, Vector3(100, 0, 1300)):
			return k
	return -1


func _slot_point(piece: String, k: int) -> Vector3:
	return Ep2GoldTown.local_to_world(piece, Vector3(float(SLOT_OFFSETS[k]), 0.0, Ep2GoldTown.PORCH_DEPTH + 1.1))


## At their spot in front of the shop: queue for the door.
func _enter_shop(p: Person) -> void:
	if Ep2GoldTown.shop_spots(p.shop).is_empty():
		_leave_shop_done(p)
		return
	p.visits["shop"] = int(p.visits.get("shop", 0)) + 1
	p.folk.stop()
	p.folk.hold_clip("Observe")
	p.state = "shop_queue"


## The way in: up onto the porch, through the door, then the place's own route (the aisle to a chair / the bar) or the counter.
func _legs_in(p: Person) -> Array:
	var spots: Dictionary = Ep2GoldTown.shop_spots(p.shop)
	var pts: Array = [spots["porch"], spots["door"]]
	if p.shop == "Bldg_Saloon" and p.seat >= 0:
		pts.append_array(Ep2GoldTown.saloon_seats()[p.seat]["route"])
	else:
		pts.append(spots["counter"])
	var legs: Array = []
	for w in pts:
		legs.append(Vector3((w as Vector3).x, Ep2GoldTown.shop_floor_y(p.shop, w), (w as Vector3).z))
	return legs


func _legs_out(p: Person) -> Array:
	var legs: Array = _legs_in(p)
	legs.reverse()
	legs.pop_front()                                     # they are standing on the last point already
	var w: Vector3 = _slot_point(p.shop, maxi(p.slot, 0))
	legs.append(Vector3(w.x, 0.0, w.z))
	return legs


func _door_key(p: Person) -> String:
	return "door:" + p.shop


func _take_door(p: Person) -> bool:
	var owner: String = str(reservations.get(_door_key(p), ""))
	if owner != "" and owner != p.id:
		return false
	reservations[_door_key(p)] = p.id
	return true


func _free_door(p: Person) -> void:
	if reservations.get(_door_key(p), "") == p.id:
		reservations.erase(_door_key(p))


func _step_shop(p: Person, dt: float) -> void:
	var spots: Dictionary = Ep2GoldTown.shop_spots(p.shop)
	if spots.is_empty():
		_leave_shop_done(p)
		return
	match p.state:
		"shop_queue":
			p.folk.face_point(spots["porch"])
			if _mode == "normal" and _take_door(p):
				p.folk.use_height = true
				p.folk.walk_path(_legs_in(p), minf(p.speed, 1.0))
				p.state = "shop_in"
		"shop_in":
			if not p.folk.is_walking():
				_free_door(p)
				p.state = "shop_buy"
				if p.shop == "Bldg_Saloon":
					_start_drinking(p, spots)
				else:
					p.timer = p.rng.randf_range(4.0, 8.0)
					p.folk.face_point(spots["face"])
					p.folk.hold_clip("Inspect")     # looking over the goods on the counter (no shopkeeper model yet: see STATUS)
		"shop_buy":
			p.folk.face_point(_face_point(p, spots))
			if p.id in BALCONY_REGULARS and p.seat >= 0 and str(Ep2GoldTown.saloon_seats()[p.seat]["kind"]) == "balcony":
				p.timer = maxf(p.timer, 30.0)          # the regulars stay up there all day
			if p.id in TABLE_REGULARS and p.seat >= 0 and str(Ep2GoldTown.saloon_seats()[p.seat]["kind"]) == "table":
				p.timer = maxf(p.timer, 30.0)          # and the table regulars keep their chairs
			if p.shop == "Bldg_Saloon":
				_tick_drinker(p, dt)
			if _mode == "duel":
				p.timer = maxf(p.timer, 1.0)            # nobody walks out into the street during the draw
			if p.timer <= 0.0:
				p.state = "shop_leave_wait"
		"shop_leave_wait":
			p.folk.face_point(_face_point(p, spots))
			if _mode != "duel" and _take_door(p):
				_stop_drinking(p)
				if str(Ep2GoldTown.WALKIN_SHOPS[p.shop][0]) == "general":
					p.folk.attach_prop(_parcel(), "RightHand", Vector3(0.0, -0.08, 0.06))
					p.parcel_t = PARCEL_SECONDS
					if _has_clip(p, "Carry"): p.folk.hold_clip("Carry")
				p.folk.walk_path(_legs_out(p), minf(p.speed, 1.0))
				p.state = "shop_out"
		"shop_out":
			if not p.folk.is_walking():
				_leave_shop_done(p)
	p.folk.step(dt)


func _leave_shop_done(p: Person) -> void:
	_free_door(p)
	p.folk.use_height = false
	p.folk.place(Vector3(p.folk.position.x, 0.0, p.folk.position.z))
	if reservations.get(p.destination, "") == p.id: reservations.erase(p.destination)
	if p.slot >= 0 and reservations.get("slot:%s#%d" % [p.shop, p.slot], "") == p.id: reservations.erase("slot:%s#%d" % [p.shop, p.slot])
	p.destination = ""
	p.shop = ""
	p.seat = -1
	p.slot = -1
	p.state = "pause"
	p.timer = p.rng.randf_range(2.0, 5.0)
	p.folk.hold_clip("Observe" if p.parcel_t <= 0.0 else ("Carry" if _has_clip(p, "Carry") else "Idle"))
	if _mode == "duel":
		_seek_safety(p, Vector2(0.0, p.folk.position.z), true)


## A free place in the saloon for a visitor: a table (aisle-side chair) or the bar. Balcony places belong to the regulars.
func _free_saloon_seat(p: Person) -> int:
	var seats: Array = Ep2GoldTown.saloon_seats()
	var free: Array = []
	for i in seats.size():
		if str(seats[i]["kind"]) != "balcony" and not reservations.has("shop:Bldg_Saloon#%d" % i):
			free.append(i)
	return int(free[p.rng.randi() % free.size()]) if not free.is_empty() else -1


func _face_point(p: Person, spots: Dictionary) -> Vector3:
	if p.shop == "Bldg_Saloon" and p.seat >= 0:
		return Ep2GoldTown.saloon_seats()[p.seat]["face"]
	return spots["face"]


## Sit down (or lean at the bar) with a whiskey: the drink clip is built from this person's own rig the first time it is needed.
func _start_drinking(p: Person, spots: Dictionary) -> void:
	var seated: bool = p.seat >= 0 and str(Ep2GoldTown.saloon_seats()[p.seat]["kind"]) == "table"   # the bar and the balcony rail: standing
	if p.seat >= 0:                                     # onto the chair / the place at the bar / the balcony rail, at its own height
		var seat: Dictionary = Ep2GoldTown.saloon_seats()[p.seat]
		var pos: Vector3 = seat["pos"]
		p.folk.place(Vector3(pos.x, float(seat["y"]), pos.z))
	p.folk.face_point(_face_point(p, spots))
	p.folk.rotation.y = p.folk.facing                   # sat (or set) down facing the table / bar / street, no slow swivel in place
	p.timer = p.rng.randf_range(35.0, 75.0)
	var clip: String = "SitDrink" if seated else "StandDrink"
	if _ensure_drink_clip(p, seated):
		p.folk.hold_clip(clip)
	else:
		p.folk.hold_clip("Rest" if seated else "Idle")
	if ResourceLoader.exists(GLASS):
		var holder: Node3D = Ep2GlassHold.tumbler(GLASS, Ep2GlassHold.GLASS_H)
		_let_go(p)
		p.folk.add_child(holder)                          # theirs, but not the skeleton's: what hangs there counts as body
		var box: AABB = Ep2GlassHold.aabb_of(holder)
		Ep2GlassHold.install(p.folk, holder, _glass_place(p), minf(box.size.x, box.size.z) * 0.5)


func _let_go(p: Person) -> void:
	for h in p.folk.model.find_children("GlassHold", "SkeletonModifier3D", true, false) if p.folk.model != null else []:
		(h as Ep2GlassHold).release()


## Where their glass stands, from their feet (right, up, in front): on the table, on the bar, or held over the balcony's rail.
func _glass_place(p: Person) -> Vector3:
	var kind: String = str(Ep2GoldTown.saloon_seats()[p.seat]["kind"]) if p.seat >= 0 else ""
	match kind:
		"table": return Vector3(0.13, Ep2DrinkPose.TABLE_TOP, 0.455)
		"bar": return Vector3(0.14, BAR_TOP - 0.06, 0.44)
	return Vector3(0.12, p.folk.height_m * 0.64, 0.36)

const BAR_TOP := 1.20


## Put `p` straight into saloon place `seat` with a drink (captures and tests).
func seat_drinker(p: Person, seat: int) -> void:
	p.shop = "Bldg_Saloon"
	p.seat = seat
	p.destination = "shop:Bldg_Saloon#%d" % seat
	reservations[p.destination] = p.id
	p.folk.use_height = true
	p.state = "shop_buy"
	_start_drinking(p, Ep2GoldTown.shop_spots("Bldg_Saloon"))


## Up from the chair to the step behind it, glass back on the table.
func _stop_drinking(p: Person) -> void:
	p.laugh_t = 0.0
	p.drink_clock = 0.0
	_let_go(p)
	if p.shop == "Bldg_Saloon" and p.seat >= 0 and str(Ep2GoldTown.saloon_seats()[p.seat]["kind"]) == "table":
		var back: Vector3 = Ep2GoldTown.saloon_seats()[p.seat]["approach"]
		p.folk.place(Vector3(back.x, 0.06, back.z))


## "f" for the roster's townswomen and townsgirls, "m" for everyone else (the bump grunts and street laughs pick a voice by it).
static func sex_of(id: String) -> String:
	for row in ROSTER:
		if str(row["id"]) == id:
			var file: String = str(row["file"])
			return "f" if file.contains("townswoman") or file.contains("townsgirl") else "m"
	return "m"


## "SitLaugh" / "StandDrink" ...: the drinker's own clip of that kind (seated at a table, else standing at the bar or the balcony rail).
func _drink_name(p: Person, kind: String) -> String:
	var seated: bool = p.seat >= 0 and str(Ep2GoldTown.saloon_seats()[p.seat]["kind"]) == "table"
	return ("Sit" if seated else "Stand") + kind


## A drinker's small life between sips: every 9-17 s (their own period) a laugh (their laugh clip, then back to the sip) or a clinked
## glass, each also queued as a sound event for Ep2TownSoundscape. Ambient only: nothing here is saved or changes a decision.
func _tick_drinker(p: Person, dt: float) -> void:
	if p.laugh_t > 0.0:
		p.laugh_t -= dt
		if p.laugh_t <= 0.0:
			p.folk.hold_clip(_drink_name(p, "Drink"))
	p.drink_clock += dt
	var period: float = 9.0 + float(p.drink_seed % 800) / 100.0
	if p.drink_clock < period or _mode == "duel":
		return
	p.drink_clock -= period
	p.drink_beats += 1
	var head: Vector3 = p.folk.position + Vector3(0.0, 1.2, 0.0)
	if p.drink_events.size() >= 8:
		p.drink_events.pop_front()                      # nobody is listening (a test, a quiet town): never grows
	if (p.drink_seed + p.drink_beats) % 3 == 0:
		p.drink_events.append({"kind": "clink", "at": head})
		return
	var laugh: String = _drink_name(p, "Laugh")
	var player: AnimationPlayer = p.folk.anim_player()
	if player != null and player.has_animation(laugh) and p.laugh_t <= 0.0:
		p.folk.hold_clip(laugh)
		p.laugh_t = player.get_animation(laugh).length
	p.drink_events.append({"kind": "laugh", "at": head, "female": sex_of(p.id) == "f", "variant": (p.drink_seed + p.drink_beats) % 3})


## The clip a snapshot records: a drinker's laugh / idle variant saves as their sip (restore() replays the sip).
func _snapshot_clip(p: Person) -> String:
	if p.bench_at != "":
		return "Rest" if p.bench_at in ["down", "sat"] else "Idle"
	return str(DRINK_VARIANTS.get(p.folk._base_clip, p.folk._base_clip))


func _ensure_drink_clip(p: Person, seated: bool) -> bool:
	var player: AnimationPlayer = p.folk.anim_player()
	if player == null or p.folk.model == null:
		return false
	var name: String = "SitDrink" if seated else "StandDrink"
	if player.has_animation(name):
		return true
	var skels: Array = p.folk.model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return false
	var skel: Skeleton3D = skels[0]
	var rel: Transform3D = p.folk.global_transform.affine_inverse() * skel.global_transform if p.folk.is_inside_tree() \
		else _relative(p.folk, skel)
	var b: Basis = rel.basis
	var inv: Basis = b.inverse()
	# their own sip: a seeded 5.0-8.5 s loop (plus idle / laugh / smoke clips), so two drinkers never share one rhythm
	return Ep2DrinkPose.install_variant(player, skel, (inv * Vector3(0, 0, 1)).normalized(), (inv * Vector3.UP).normalized(), b.get_scale().y,
		seated, p.drink_seed)


## A node's transform relative to an ancestor without the scene tree (tests build people off-tree).
static func _relative(ancestor: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D()
	var c: Node = n
	while c != null and c != ancestor:
		if c is Node3D:
			t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


## What he bought at the general store: a paper parcel tied with string.
func _parcel() -> Node3D:
	var root := Node3D.new()
	root.name = "Parcel"
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.26, 0.16, 0.2)
	box.mesh = bm
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.72, 0.58, 0.40)
	paper.roughness = 0.95
	box.material_override = paper
	root.add_child(box)
	var string := StandardMaterial3D.new()
	string.albedo_color = Color(0.85, 0.82, 0.74)
	for axis in [0, 1]:
		var band := MeshInstance3D.new()
		var b2 := BoxMesh.new()
		b2.size = Vector3(0.012, 0.165, 0.205) if axis == 0 else Vector3(0.265, 0.165, 0.012)
		band.mesh = b2
		band.material_override = string
		root.add_child(band)
	return root


## True when this person's model carries an authored clip `name` (importer prefixes tolerated, as Ep2TownFolk does).
func _has_clip(p: Person, name: String) -> bool:
	var anim: AnimationPlayer = p.folk.anim_player()
	if anim == null: return false
	var want: String = name.to_lower()
	for clip in anim.get_animation_list():
		var key: String = String(clip).to_lower()
		if key == want or key.ends_with("/" + want) or key.ends_with("|" + want): return true
	return false

func _town_cold() -> bool:
	return GameManager.town_standing == "cold"


## After a shooting, people give Lil Blunt a wide berth instead of walking up
## with their usual greeting. They still carry on with their own errands.
func _cold_avoid(p: Person, dt: float, player: Vector3) -> bool:
	var here: Vector2 = _pos(p)
	var away: Vector2 = here - Vector2(player.x, player.z)
	if away.length() >= COLD_CLEARANCE:
		return false
	if away.length() < 0.01:
		away = Vector2.RIGHT
	var candidate: Vector2 = here + away.normalized() * maxf(p.speed * 1.25 * dt, 0.015)
	if _body_clear(candidate, p, player, false) and navigation.segment_clear(here, candidate):
		p.folk.walk_to(Vector3(candidate.x, 0.0, candidate.y), p.speed * 1.25)
		p.folk.step(dt)
		p.folk.stop()
	return true


func _cold_greet(p: Person, player: Vector3) -> void:
	p.folk.stop()
	_pose(p, "Observe")
	_face(p, player)
	p.state = "greet"
	p.timer = 1.6
	p.greet_cd = GREET_COOLDOWN
	p.memories["player_seen"] = elapsed
	cold_greeted.emit(p.id, p.folk)


func _body_clear(point: Vector2, owner: Person, player: Vector3, respect_cold: bool = true) -> bool:
	if not navigation.is_clear(point): return false
	var clearance: float = maxf(player_clearance, COLD_CLEARANCE) if respect_cold and _town_cold() else player_clearance
	if absf(player.y) < 2.2 and point.distance_to(Vector2(player.x, player.z)) < clearance: return false
	for other in people:
		if other == owner or (other.folk.dead and not other.folk.visible): continue
		if point.distance_to(_pos(other)) < BODY_R * 2.0: return false
	if not keep_clear.is_empty():
		var here: Vector2 = _pos(owner) if owner != null else point
		for key in keep_clear:
			var c: Vector2 = keep_clear[key][0]
			var r: float = float(keep_clear[key][1]) + BODY_R
			# into the circle is refused; out of it (caught inside when it appeared) is always allowed
			if point.distance_to(c) < r and point.distance_to(c) <= here.distance_to(c): return false
	return true


## Register (or move) one of the story cast as a body the crowd keeps clear of. `radius` is the room he needs: KEEP_BODY standing,
## KEEP_BUSY while he prays, talks or works. Call every tick while it holds; `clear_keep_clear` when he is gone.
func set_keep_clear(id: String, at: Vector3, radius: float = KEEP_BODY) -> void:
	keep_clear[id] = [Vector2(at.x, at.z), maxf(radius, 0.0)]


func clear_keep_clear(id: String) -> void:
	keep_clear.erase(id)


## The circle a walk from `here` toward `target` runs into first: [centre, radius incl. the walker's own body and a margin], or [].
func _keep_clear_hit(here: Vector2, target: Vector2) -> Array:
	var best: Array = []
	var best_along: float = INF
	var to_t: Vector2 = target - here
	var length: float = to_t.length()
	if length < 0.01: return best
	var dir: Vector2 = to_t / length
	for key in keep_clear:
		var c: Vector2 = keep_clear[key][0]
		var r: float = float(keep_clear[key][1]) + BODY_R + KEEP_MARGIN
		var rel: Vector2 = c - here
		var along: float = rel.dot(dir)
		if along < -r or along > length + r: continue
		if (rel - dir * clampf(along, 0.0, length)).length() >= r: continue
		if here.distance_to(c) < r - KEEP_MARGIN and along < 0.0: continue    # walking out of it: let him
		if along < best_along:
			best_along = along
			best = [c, r]
	if best.is_empty(): return best
	# circles that touch (Mike Dean kneeling by the fallen stranger) are gone round as one: steering round only the first would walk
	# straight into the second
	for pass_i in 2:
		for key in keep_clear:
			var c2: Vector2 = keep_clear[key][0]
			var r2: float = float(keep_clear[key][1]) + BODY_R + KEEP_MARGIN
			var gap: float = (best[0] as Vector2).distance_to(c2)
			if gap >= float(best[1]) + r2 or gap + r2 <= float(best[1]): continue
			if gap + float(best[1]) <= r2:
				best = [c2, r2]
				continue
			var r_all: float = (gap + float(best[1]) + r2) * 0.5
			best = [(best[0] as Vector2) + (c2 - (best[0] as Vector2)) / gap * (r_all - float(best[1])), r_all]
	return best


## Someone idling where one of the story cast now needs the room (the Minister kneels beside him) steps back out of it to its rim and
## watches him, the same short step-aside the quad gets (make_way). True when he moved.
func _make_room(p: Person) -> bool:
	var here: Vector2 = _pos(p)
	var inside: Array = _keep_clear_containing(here)
	if inside.is_empty(): return false
	var c: Vector2 = inside[0]
	var away: Vector2 = (here - c).normalized() if here.distance_to(c) > 0.01 else Vector2.RIGHT
	var spot: Vector2 = c + away * (float(inside[1]) + KEEP_MARGIN + 0.2)
	if not navigation.is_clear(spot):
		spot = navigation.closest(spot)
	_release(p)
	p.partner = ""
	p.threat = c
	p.safety = spot
	p.fear = maxf(p.fear, 2.0)
	p.waypoints.clear()
	p.waypoints.append(spot)
	p.state = "flee"
	p.folk.hold_clip("Observe")
	return true


## The keep-clear circle `point` stands in ([centre, radius incl. a body]), or [].
func _keep_clear_containing(point: Vector2) -> Array:
	for key in keep_clear:
		var c: Vector2 = keep_clear[key][0]
		var r: float = float(keep_clear[key][1]) + BODY_R
		if point.distance_to(c) < r:
			return [c, r]
	return []


## Where to head instead of `target` so the walk goes round the story cast rather than through them: the tangent point on the side the
## straight line already passes (or the walker's own passing side when it would hit dead centre). Walls win: a side the walls block is
## swapped for the other.
func _steer_round(p: Person, here: Vector2, target: Vector2) -> Vector2:
	var hit: Array = _keep_clear_hit(here, target)
	if hit.is_empty(): return target
	var c: Vector2 = hit[0]
	var r: float = hit[1]
	if target.distance_to(c) < r:
		return target                                    # the goal itself is inside: _move stops him at the rim instead
	var rel: Vector2 = c - here
	var dist: float = rel.length()
	var dir: Vector2 = (target - here).normalized()
	var cross: float = dir.x * rel.y - dir.y * rel.x  # > 0: the centre lies counter-clockwise of the line: pass it clockwise (s = +1)
	var side: float = signf(cross) if absf(cross) > 0.02 else (1.0 if int(p.id.hash()) % 2 == 0 else -1.0)
	for s in [side, -side]:
		var aim: Vector2
		if dist <= r + 0.02:
			# on the rim: walk along it, easing outward
			var out: Vector2 = (here - c).normalized()
			aim = here + Vector2(-out.y, out.x) * float(s) * 0.8 + out * 0.15
		else:
			var ang: float = asin(clampf(r / dist, 0.0, 1.0))
			var tangent: Vector2 = rel.normalized().rotated(-ang * float(s))
			aim = here + tangent * (sqrt(maxf(dist * dist - r * r, 0.0)) + 0.35)
		if navigation.segment_clear(here, here + (aim - here).normalized() * 0.4):
			return aim
	return target

func _move(p: Person, dt: float, player: Vector3) -> void:
	var here: Vector2 = _pos(p)
	# Consume reached nodes in the same tick so the walk clip never flickers to idle at corners.
	while not p.waypoints.is_empty() and here.distance_to(p.waypoints[0]) < 0.16:
		p.waypoints.pop_front()
	if p.waypoints.is_empty():
		if p.state == "flee":
			p.state = "shelter"
			p.timer = p.rng.randf_range(3, 6)
			p.folk.hold_clip("Alert")
		else: _arrive(p)
		return
	var target: Vector2 = p.waypoints[0]
	if not keep_clear.is_empty():
		# a waypoint where one of the story cast now stands (the Minister kneeling on the walking line) is skipped; a goal there is
		# reached at the rim of his room, never in it
		var inside: Array = _keep_clear_containing(target)
		if not inside.is_empty():
			if p.waypoints.size() > 1:
				p.waypoints.pop_front()
				target = p.waypoints[0]
			elif here.distance_to(inside[0]) < float(inside[1]) + 0.45:
				p.waypoints.clear()
				_arrive(p)
				return
		target = _steer_round(p, here, target)
	var direction: Vector2 = (target - here).normalized()
	var speed: float = p.speed * (1.45 if p.state in ["flee", "brawl_go"] else (CEL_RUSH if p.state == "cel_go" else 1.0))
	var distance: float = minf(speed * dt, here.distance_to(target))
	var candidate: Vector2 = here + direction * distance
	var moved: bool = _body_clear(candidate, p, player) and navigation.segment_clear(here, candidate)
	if not moved:
		# Stable individual passing side, then alternate: no accumulated force can push through a body or wall.
		var side: float = 1.0 if int(p.id.hash()) % 2 == 0 else -1.0
		for sign_value in [side, -side]:
			var tangent: Vector2 = Vector2(-direction.y, direction.x) * float(sign_value)
			candidate = here + (direction * 0.25 + tangent).normalized() * distance
			if _body_clear(candidate, p, player) and navigation.segment_clear(here, candidate):
				moved = true
				break
	if moved:
		p.folk.walk_to(Vector3(candidate.x, 0, candidate.y), speed)
		p.folk.step(dt)
		p.folk.stop()
		p.walked_m += here.distance_to(_pos(p))
		var progress: float = here.distance_to(target) - _pos(p).distance_to(target)
		p.blocked = p.blocked + dt if progress < distance * 0.15 else maxf(0, p.blocked - dt)
	else:
		p.folk.stop()
		p.blocked += dt
	if p.blocked > 2.5:
		p.recoveries += 1
		p.blocked = 0.0
		if p.state == "flee": _seek_safety(p, p.threat, _mode == "duel")
		else:
			_release(p)
			p.state = "pause"
			p.timer = p.rng.randf_range(0.8, 2.0)

func _try_social(p: Person) -> void:
	p.social_cd = p.rng.randf_range(8, 16)
	if p.rng.randf() > float(p.profile["social"]): return
	for other in people:
		if other == p or other.external_owner != "" or other.state != "pause" or other.fear > 0 or other.social_cd > 0: continue
		var distance: float = _pos(p).distance_to(_pos(other))
		if distance < 0.8 or distance > 2.7: continue
		if elapsed - float(p.memories.get(other.id, -100.0)) < 60.0: continue
		if not navigation.segment_clear(_pos(p), _pos(other)): continue
		var duration: float = p.rng.randf_range(3.5, 6.5)
		for pair in [[p, other], [other, p]]:
			var a: Person = pair[0]
			var b: Person = pair[1]
			a.state = "social"
			a.partner = b.id
			a.timer = duration
			a.social_cd = 35.0 + (1.0 - float(a.profile["social"])) * 35.0
			a.memories[b.id] = elapsed
			a.folk.stop()
			_pose(a, "Talk")
		return

func _seek_safety(p: Person, danger: Vector2, duel: bool) -> void:
	if p.state == "shop_queue":
		_leave_shop_done(p)                         # waiting in the street for the door: not indoors yet, take cover like anyone
		if p.state in ["flee", "shelter"]: return
	elif p.state in SHOP_STATES:
		return                                      # indoors (or on the way in/out): the shop is the safest place in town
	_release(p)
	p.partner = ""
	p.threat = danger
	var options: Array = []
	var shelters: Array = SHELTERS.duplicate()
	if duel:
		# Clear sideways to the street verge; do not funnel thirteen people to two distant end points.
		for z in [-2.4, -1.2, 0.0, 1.2, 2.4]:
			for x in [-4.2, 4.2]: shelters.append(Vector2(x, _pos(p).y + z))
	for shelter in shelters:
		var safe: Vector2 = navigation.closest(shelter)
		var score: float = -_pos(p).distance_to(safe) if duel else safe.distance_to(danger) - _pos(p).distance_to(safe) * 0.28 + p.rng.randf_range(0, 2)
		if duel and absf(safe.x) < 3.8 and safe.y > 1412 and safe.y < 1442: continue
		if not _body_clear(safe, p, Vector3(100, 0, 1300)): continue
		var reserved: bool = false
		for other in people:
			if other != p and other.state in ["flee", "shelter"] and other.safety.distance_to(safe) < 1.0: reserved = true
		if reserved: continue
		options.append([score, safe])
	options.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for option in options:
		var safe: Vector2 = option[1]
		var path: Array[Vector2] = navigation.path(_pos(p), safe)
		if path.is_empty(): continue
		p.safety = safe
		p.waypoints = path
		p.state = "flee"
		_pose(p, "Alert")
		return
	p.state = "shelter"
	p.safety = _pos(p)
	p.timer = 2.0
	p.folk.stop()
	_pose(p, "Alert")

## A vehicle (the quad rolling into town) is coming along `heading`: anyone standing in its path within `reach`
## metres steps sideways to the verge, then carries on with their own day once it has passed (short fear, no shelter).
func make_way(from: Vector3, heading: Vector2, reach: float = 14.0, half_width: float = 2.0) -> void:
	if heading.length_squared() < 0.0001 or _mode == "duel": return
	var fwd: Vector2 = heading.normalized()
	var side: Vector2 = Vector2(-fwd.y, fwd.x)
	var origin := Vector2(from.x, from.z)
	for p in people:
		if p.state == "flee": continue                # someone crouched in cover scoots aside too
		var rel: Vector2 = _pos(p) - origin
		var ahead: float = rel.dot(fwd)
		var lateral: float = rel.dot(side)
		if ahead < -1.0 or ahead > reach or absf(lateral) > half_width: continue
		var away: float = 1.0 if lateral >= 0.0 else -1.0
		var target: Vector2 = navigation.closest(_pos(p) + side * away * (half_width + 1.4 - absf(lateral)) + fwd * 0.6)
		var path: Array[Vector2] = navigation.path(_pos(p), target)
		if path.is_empty(): continue
		_release(p)
		p.partner = ""
		p.threat = origin
		p.safety = target
		p.fear = maxf(p.fear, 2.5)
		p.waypoints = path
		p.state = "flee"
		_pose(p, "Observe")

func duel_lane_clear() -> bool:
	for p in people:
		var q: Vector2 = _pos(p)
		if absf(q.x) < 3.5 and q.y > 1413 and q.y < 1441: return false
	return true

func snapshot() -> Dictionary:
	var rows: Array = []
	for p in people:
		var path: Array = []
		for point in p.waypoints: path.append([point.x, point.y])
		# a shopper is saved where they are (in the shop, on the porch) with the legs still to walk, and restored exactly there
		var legs: Array = []
		if p.state in SHOP_STATES:
			if p.folk.is_walking(): legs.append([p.folk._goal.x, p.folk._goal.y, p.folk._goal.z])
			for g in p.folk._path: legs.append([(g as Vector3).x, (g as Vector3).y, (g as Vector3).z])
		# the celebration after the draw is a moment, not a routine: it saves as a plain pause where they stand (restore() knows that)
		# and so does a quarrel: whoever is in it is saved as standing there with nothing to do
		var moment: bool = p.state in CEL_STATES or p.state in BRAWL.STATES
		var quarrel: bool = p.state in BRAWL.STATES
		if moment:
			path = []
		rows.append({"id": p.id, "position": [_pos(p).x, _pos(p).y], "activity": p.activity, "destination": "" if quarrel else p.destination,
			"shop": "" if quarrel else p.shop, "seat": -1 if quarrel else p.seat, "slot": -1 if quarrel else p.slot, "height": p.folk.position.y if p.state in SHOP_STATES else 0.0, "shop_legs": legs, "parcel_t": p.parcel_t,
			"recent": p.recent.duplicate(), "visits": p.visits.duplicate(), "memories": p.memories.duplicate(),
			"greet_cd": p.greet_cd, "greets": p.greets, "walked_m": p.walked_m, "choices": p.choices,
			"rng_state": str(p.rng.state), "fear": p.fear, "social_cd": p.social_cd,
			"state": "pause" if moment else p.state, "timer": clampf(p.timer, -1.0, 4.0) if moment else p.timer,
			"waypoints": path, "partner": "" if moment else p.partner,
			"threat": [p.threat.x, p.threat.y], "safety": [p.safety.x, p.safety.y],
			"blocked": p.blocked, "recoveries": p.recoveries, "activity_time": p.activity_time,
			"clip": "Idle" if moment else _snapshot_clip(p)})
		if p.external_owner=="road_farmer" and p.state not in ["flee","shelter"]:
			# The trip saves its own 3D route. Represent its borrowed actor using
			# the existing shop schema so one interior carrier cannot invalidate
			# the entire crowd snapshot's outdoor navigation checks.
			var row: Dictionary=rows[-1]
			row.state="pause"
			row.destination=""
			row.shop=""
			row.slot=-1
			row.seat=-1
			row.partner=""
			row.waypoints=[]
			row.shop_legs=[]
			var local: Vector3=Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_A")).affine_inverse()*p.folk.position
			var footprint: Array=Ep2GoldTown.FOOTPRINT.Bldg_A
			if absf(local.x)<=float(footprint[0])*.5 and local.z>=-float(footprint[1]) and local.z<=Ep2GoldTown.PORCH_DEPTH+1.5:
				row.state="shop_buy"
				row.shop="Bldg_A"
				row.height=p.folk.position.y
	return {"version": 1, "elapsed": elapsed, "people": rows, "mode": _mode}

func _number(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= low and float(value) <= high

func _point(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _number(value[0], -10000, 10000) and _number(value[1], -10000, 10000)

func _vector(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))

func restore(data: Dictionary, replan_paths: bool = false) -> bool:
	if data.get("version") != 1 or not data.get("people") is Array: return false
	var rows: Array = data["people"]
	if rows.size() != people.size() or not _number(data.get("elapsed"), 0, 10000000): return false
	if data.get("mode") not in ["normal", "quiet", "duel"]: return false
	# Validate everything before touching actors, random streams or reservations.
	var replan: Dictionary = {}                     # id -> the last waypoint to plan to again (replan_paths only)
	var seen: Dictionary = {}
	var destinations: Dictionary = {}
	var positions: Array[Vector2] = []
	var heights: Array[float] = []
	for row in rows:
		if not row is Dictionary or not row.get("id") is String: return false
		var id: String = row["id"]
		if person(id) == null or seen.has(id): return false
		seen[id] = row
		if not _point(row.get("position")): return false
		var point: Vector2 = _vector(row["position"])
		var shop: Variant = row.get("shop", "")
		if not shop is String or (shop != "" and Ep2GoldTown.shop_spots(shop).is_empty()): return false
		var shopping: bool = row.get("state") in SHOP_STATES
		if shopping and shop == "": return false
		if not shopping and shop != "" and str(row.get("destination", "")).get_slice("#", 0) != "shop:" + str(shop): return false   # on the way there
		if shopping:                                  # indoors / on its porch: must be within that shop's own footprint
			var l: Vector3 = Ep2GoldTown.building_xform(Ep2GoldTown.entry(shop)).affine_inverse() * Vector3(point.x, 0, point.y)
			var fp: Array = Ep2GoldTown.FOOTPRINT[shop]
			if absf(l.x) > float(fp[0]) * 0.5 or l.z < -float(fp[1]) or l.z > Ep2GoldTown.PORCH_DEPTH + 1.5: return false
			if not _number(row.get("height", 0.0), -SHOP_GROUND_SLACK, Ep2GoldTown.BALCONY_Y + 0.1 if shop == "Bldg_Saloon" else 0.5): return false
			if not row.get("shop_legs") is Array or row["shop_legs"].size() > 3: return false
			for leg in row["shop_legs"]:
				if not leg is Array or leg.size() != 3: return false
				for c in leg:
					if not (c is int or c is float) or not is_finite(float(c)): return false
		elif not navigation.is_standing_clear(point): return false
		if not _number(row.get("parcel_t", 0.0), 0, PARCEL_SECONDS): return false
		var h: float = float(row.get("height", 0.0)) if shopping else 0.0
		for k in positions.size():
			if absf(heights[k] - h) < 1.0 and positions[k].distance_to(point) < 0.60: return false   # the balcony is above the porch
		positions.append(point)
		heights.append(h)
		if row.get("activity") not in ACTIVITIES: return false
		if row.get("state") not in ["pause", "walk", "flee", "shelter", "greet", "social"] + SHOP_STATES: return false
		if row.get("clip") not in ["Idle", "Observe", "Rest", "Talk", "Inspect", "Alert", "Greet", "Play", "Carry", "SitDrink", "StandDrink"]: return false
		var destination: Variant = row.get("destination")
		if not destination is String: return false
		if destination != "" and not PLACES.has(destination) \
				and not (destination.begins_with("shop:") and Ep2GoldTown.WALKIN_SHOPS.has(destination.trim_prefix("shop:").get_slice("#", 0))): return false
		var seat_v: Variant = row.get("seat", -1)
		if not (seat_v is int or seat_v is float) or int(seat_v) < -1 or int(seat_v) >= Ep2GoldTown.saloon_seats().size(): return false
		var slot_v: Variant = row.get("slot", -1)
		if not (slot_v is int or slot_v is float) or int(slot_v) < -1 or int(slot_v) >= SLOT_OFFSETS.size(): return false
		if destination != "":
			if destinations.has(destination): return false
			destinations[destination] = id
		if not row.get("partner") is String or (row["partner"] != "" and person(row["partner"]) == null): return false
		if not _point(row.get("threat")) or not _point(row.get("safety")): return false
		if not row.get("recent") is Array or row["recent"].size() > 3: return false
		for activity in row["recent"]:
			if activity not in ACTIVITIES: return false
		for key in ["visits", "memories"]:
			if not row.get(key) is Dictionary or row[key].size() > 32: return false
			for entry in row[key]:
				if not entry is String: return false
				if key == "visits" and not PLACES.has(entry): return false
				if key == "memories" and entry not in ["player_seen", "last_danger"] and person(entry) == null: return false
				if not _number(row[key][entry], 0, 10000000): return false
				if key == "memories" and float(row[key][entry]) > float(data["elapsed"]): return false
		for key in ["greet_cd", "social_cd", "fear", "timer", "blocked", "activity_time", "walked_m", "greets", "choices", "recoveries"]:
			if not _number(row.get(key), -1 if key == "timer" else 0, 10000000): return false
		for key in ["greet_cd", "social_cd", "fear", "timer", "blocked"]:
			if float(row[key]) > 120: return false
		var random_state: Variant = row.get("rng_state")
		if not random_state is String or random_state.length() > 20 or not random_state.is_valid_int(): return false
		if str(int(random_state)) != random_state: return false
		if not row.get("waypoints") is Array or row["waypoints"].size() > 128: return false
		var previous: Vector2 = point
		for waypoint in row["waypoints"]:
			if not _point(waypoint): return false
			var next: Vector2 = _vector(waypoint)
			if not navigation.segment_clear(previous, next):
				var goal: Vector2 = _vector(row["waypoints"][row["waypoints"].size() - 1])
				# the hand-over only: an end this town can stand on, reached by a path planned here; anything else is invalid
				if not replan_paths or not navigation.is_standing_clear(goal) or navigation.path(point, goal).is_empty(): return false
				replan[id] = goal
				break
			previous = next
	for row in rows:
		if row["state"] == "social":
			var partner: Dictionary = seen.get(row["partner"], {})
			if partner.get("state") != "social" or partner.get("partner") != row["id"]: return false
	reservations = destinations
	for row in rows:                                   # the visit's waiting spot and, for whoever is walking it, the door
		var shop_r: String = str(row.get("shop", ""))
		if shop_r == "": continue
		if int(row.get("slot", -1)) >= 0: reservations["slot:%s#%d" % [shop_r, int(row["slot"])]] = row["id"]
		if row.get("state") in ["shop_in", "shop_out"]: reservations["door:" + shop_r] = row["id"]
	elapsed = float(data["elapsed"])
	_mode = data["mode"]
	_story_was_duel = _mode == "duel"
	brawl.forget()
	for row in rows:
		var p: Person = person(row["id"])
		var point: Vector2 = _vector(row["position"])
		p.folk.place(Vector3(point.x, 0, point.y))
		p.activity = row["activity"]
		p.recent.assign(row["recent"])
		p.visits = row["visits"].duplicate()
		p.memories = row["memories"].duplicate()
		p.greet_cd = float(row["greet_cd"])
		p.social_cd = float(row["social_cd"])
		p.greets = int(row["greets"])
		p.choices = int(row["choices"])
		p.walked_m = float(row["walked_m"])
		p.rng.state = int(row["rng_state"])
		p.fear = float(row["fear"])
		p.state = row["state"]
		p.timer = float(row["timer"])
		p.destination = row["destination"]
		p.partner = row["partner"]
		p.threat = _vector(row["threat"])
		p.safety = _vector(row["safety"])
		p.blocked = float(row["blocked"])
		p.recoveries = int(row["recoveries"])
		p.activity_time = float(row["activity_time"])
		p.waypoints.clear()
		if replan.has(p.id):
			p.waypoints.assign(navigation.path(point, replan[p.id]))
		else:
			for waypoint in row["waypoints"]: p.waypoints.append(_vector(waypoint))
		_leave_bench(p)
		var on: int = REST_PLACES.find(p.destination) if row["clip"] == "Rest" and p.id in REST_SITTERS and p.activity == "rest" else -1
		if on < 0 or not sit_now(p, on):
			p.folk.hold_clip("Observe" if row["clip"] == "Rest" and p.id in REST_SITTERS else str(row["clip"]))
		# the shop visit: back in the shop at the saved height, the same legs still to walk, the parcel in hand if bought
		p.shop = str(row.get("shop", ""))
		p.folk.use_height = p.state in SHOP_STATES
		if p.folk.use_height:
			p.folk.place(Vector3(point.x, float(row.get("height", 0.0)), point.y))
			var legs: Array = []
			for leg in row.get("shop_legs", []): legs.append(Vector3(float(leg[0]), float(leg[1]), float(leg[2])))
			if not legs.is_empty(): p.folk.walk_path(legs, minf(p.speed, 1.0))
		p.seat = int(row.get("seat", -1))
		p.slot = int(row.get("slot", -1))
		_let_go(p)
		if p.state == "shop_buy" and p.shop == "Bldg_Saloon":
			var keep_timer: float = p.timer
			var keep_rng: int = p.rng.state
			_start_drinking(p, Ep2GoldTown.shop_spots(p.shop))
			p.folk.place(Vector3(point.x, float(row.get("height", 0.0)), point.y))
			p.timer = keep_timer
			p.rng.state = keep_rng
		p.folk.drop_prop("Parcel")
		p.parcel_t = float(row.get("parcel_t", 0.0))
		if p.parcel_t > 0.0: p.folk.attach_prop(_parcel(), "RightHand", Vector3(0.0, -0.08, 0.06))
	return true
