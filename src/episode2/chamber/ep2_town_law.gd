class_name Ep2TownLaw
extends Node3D
const IMPACTS := preload("res://src/episode2/fx/ep2_impacts.gd")

signal arrest_state_changed(state: String)
signal fine_charged(amount: int, paid: int, debt: int)

const CELL_SECONDS := 120.0
const FINE_QUIET_SECONDS := 3.0
const HORSE_FINE_BTC := 1
const COW_FINE_BTC := 7
const COW_FINE_GAP := 8.0                    # s: one bill per cow per burst
const COW_LINE := "HEY! Put that iron DOWN! You shot a COW! That's SEVEN Bitcoin, Blunt, or the same in Ether!"
const TRAIN_LINE := "HEY! You shot the GoldMine train! That's TEN Bitcoin, Blunt, and if you ain't got it, you'll owe it!"
const BACKSHOT_LINE := "IN THE BACK?! You green little snake! No trial, no talk. You're going to JAIL!"
const PATCHED_LINE := "Doc patched him up. He still wants his draw, and this time you face him like a man."
const BLOOD_SCRIPT := "res://src/episode2/fx/ep2_blood_fx.gd"
const SOUND_DIR := "res://src/episode2/extras/audio/town/"
const BAM_MODEL := "res://src/episode2/extras/jail/bam_bankman_free.glb"
const ARREST_LINE := "Drop it, Blunt. You just shot a man in my town."
const RELEASE_LINE := "Your irons stay with me while you're in my town. Take your pick and walk soft."
const FINE_LINE := "That damage comes out of your purse, Blunt. BTC, on the barrelhead."

const CELL_LINES: Array = [
	["BAM", "Name's Bam. Bam Bankman Free. The last part is doing a lot of work."],
	["LIL BLUNT", "Easy, Bam. Lil Blunt. You look like you've had a year."],
	["BAM", "Let's just say the books didn't balance. I'd sooner leave it there."],
	["LIL BLUNT", "That's enough for me. No man owes me his worst day."],
	["BAM", "I used to call every dip an opportunity. Then the floor learned my name."],
	["LIL BLUNT", "Floor's an honest teacher. Still, a man can get back up."],
	["BAM", "I told folks I was building a future. Turned out I was renting their patience."],
	["LIL BLUNT", "Well. You can sit quiet with me. That's a fair trade."],
	["BAM", "You're kind, little man. Next coin I earn, I'm counting it twice."],
	["LIL BLUNT", "Count it slow, Bam. And walk softer than you talk."],
]
const CELL_LINE_TIMES: Array = [4.0, 16.0, 28.0, 40.0, 52.0, 64.0, 76.0, 88.0, 100.0, 112.0]
const SHERIFF_COLD_LINES: Array = [
	["SHERIFF", "Walk soft, Blunt. My town remembers."],
	["SHERIFF", "You're still welcome at my office. The easy trust has to be earned back."],
]
const MINISTER_COLD_LINES: Array = [
	["MIKE DEAN", "I'll pray for the man you hurt, and for the temper that did it."],
	["MIKE DEAN", "Kindness costs nothing, son. Try spending a little more of it."],
]
const COLD_PEOPLE_LINES: Dictionary = {
	"clerk": ["CLERK", "Papers are in order. Your manners are another matter."],
	"oldtimer": ["OLDTIMER", "I've seen quicker tempers than yours end in the same cell."],
	"rancher": ["RANCHER", "Keep your barrel off my horses and your distance from me."],
	"grandma": ["GRANDMA", "You sit with your thoughts, dear. I'll keep my welcome for later."],
	"youth": ["YOUTH", "That was your one warning shot with us. Don't ask for another."],
}

const CELL_PLAYER_LOCAL := Vector3(1.65, 0.0, -5.80)
const CELL_BAM_LOCAL := Vector3(2.55, 0.0, -6.10)
const CELL_GATE_LOCAL := Vector3(1.65, 0.0, -4.75)
const CELL_VISIT_LOCAL := Vector3(1.65, 0.0, -4.00)
const CELL_GUARD_LOCAL := Vector3(1.65, 0.0, -3.20)
const CELL_BOUNDS := Rect2(0.75, -6.90, 2.45, 2.00)

var law_state: String = "idle"
var facade_holes: int = 0
var broken_windows: int = 0
var horse_hits: int = 0
var cow_hits: int = 0
var cow_fines: int = 0
var sentences: int = 0
var last_fine_tender: String = "btc"
var _cow_billed: Dictionary = {}             # cow instance id -> time of the last bill
var _sentenced: bool = false                 # serving for the back-shot: the release hands the duel back
var person_hits: int = 0
var damage_marks: int = 0
var fines_charged: int = 0
var last_fine: int = 0
var last_debt: int = 0
var blood_events: int = 0
var release_count: int = 0
var wounded_cast: Array = []
var caption_log: Array = []
var cell_captioned: Array = []
var cell_line_times: Array = []
var last_shot: Dictionary = {}
var retaliation := preload("res://src/episode2/actors/ep2_protected_retaliation.gd").new()

var _host: Node = null
var _visuals: Node3D = null
## The look of the town's glass (P3-B): transparent panes, jagged breaks, shards. The law keeps the rules (fines, counts).
var glass: Ep2TownGlass = null
const GOODS := preload("res://src/episode2/chamber/ep2_town_goods.gd")
var goods: Node3D = null                     # the loose things: bottles, lamps, furniture
var _people: Ep2TownPeople = null
var _sheriff: Ep2TownFolk = null
var _minister: Ep2TownFolk = null
var _cast: Array = []
var _horses: Array = []
var donkey_hits: int = 0                                    # rounds into the farmer's donkey (it startles; never killed)
var _buildings: Array = []
var _effects: Array = []
var _bam: Ep2TownFolk = null
var _gate: Node3D = null
var _cell_t: float = 0.0
var _cell_hush: float = 0.0                       # cell seconds nobody speaks in: the Sheriff is still finishing
var _cell_line_i: int = 0
var _approach_repath: float = 0.0
var _release_stage: int = 0
var _time: float = 0.0
var _fine_pending: bool = false
var _fine_quiet: float = 0.0
var _bill_holes: int = 0
var _bill_windows: int = 0
var _bill_horses: int = 0
var _cold_cd: float = 0.0
var _cold_cast_done: Dictionary = {}
var _blood: Script = null
var _blood_checked: bool = false
static var _crack_tex: ImageTexture = null


## Bind the law to the real chamber and scan its built town. Called once after
## the chamber's people step, and refresh_targets() again after stable restore.
func setup(chamber: Node) -> void:
	_host = chamber
	_visuals = _host.get("_visuals") as Node3D
	await _build_building_tests()
	await GOODS.warm(_visuals)
	if Ep2Slice.due(): await Ep2Slice.next()
	_gather_goods()
	refresh_targets()
	await Ep2Slice.warm(BAM_MODEL)
	_build_cell_folk()
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_cell_gate()


var _goods_waiting: int = 0                  # props whose kit had not arrived when the goods were gathered

func _gather_goods() -> void:
	if goods != null:
		remove_child(goods)
		goods.queue_free()
	_goods_waiting = Ep2KitProps.pending_count()
	goods = GOODS.new()
	add_child(goods)
	var col: Variant = _host.get("_town_col")
	goods.setup(_visuals, col.get("walls", []) if col is Dictionary else [], col.get("props", []) if col is Dictionary else [],
		func() -> Array: return _host.call("_town_bodies", null, false) if _host.has_method("_town_bodies") else [])


## Refresh roster/cast/horse references without retaining freed actors.
func refresh_targets() -> void:
	_people = _host.get("_people") as Ep2TownPeople
	_cast.clear()
	_horses.clear()
	_sheriff = _host.get("_sheriff") as Ep2TownFolk
	_minister = _host.get("_minister") as Ep2TownFolk
	_add_cast("sheriff", _sheriff, "story", 1.78)
	_add_cast("minister", _minister, "story", 1.65)
	_add_cast("bartender", _host.get("_bartender") as Ep2TownFolk, "story", 1.76)
	_add_cast("rich", _host.get("_rich") as Ep2TownFolk, "story", 1.86)
	_add_cast("utah", _host.get("_utah") as Ep2TownFolk, "story", 1.74)
	_add_cast("opponent", _host.get("_opp") as Ep2TownFolk, "person", 1.84)
	_add_cast("accomplice", _host.get("_accomplice") as Ep2TownFolk, "story", 1.74)
	_add_cast("inferno", _host.get("_bull") as Node3D, "bull", 2.90)
	if _visuals != null:
		var logan: Node3D = _visuals.find_child("Logan", true, false) as Node3D
		_add_cast("logan", logan, "story", 1.80)
	var keepers: Variant = _host.get("_shopkeepers")
	if keepers is Array:
		for row in keepers:
			if str(row[0]) == "Bldg_A": _add_cast("store_clerk", row[1], "story", row[1].height_m)
	_refresh_stable_cast()
	_refresh_horses()


func _add_cast(id: String, node: Node3D, kind: String, height: float) -> void:
	if node != null:
		_cast.append({"id": id, "node": node, "kind": kind, "height": height})


func _refresh_stable_cast() -> void:
	var yard: Node = _host.get("_stable_yard") as Node
	if yard == null and _visuals != null:
		yard = _visuals.find_child("StableYard", true, false)
	if yard == null:
		return
	var actors: Variant = yard.get("actors")
	if actors is Dictionary:
		for key in actors:
			_add_stable_actor(str(key), actors[key])
	elif actors is Array:
		for i in actors.size():
			_add_stable_actor("stable_%d" % i, actors[i])


func _add_stable_actor(id: String, actor: Variant) -> void:
	if actor is Ep2TownFolk:
		if actor.name == "Dude": id = "dude"
		if actor.name == "StableAssistant": id = "stable_assistant"
		_add_cast(id, actor as Ep2TownFolk, "story", (actor as Ep2TownFolk).height_m)
	elif actor is Node3D:
		_add_cast(id, actor as Node3D, "story", 1.80)
	elif actor is Dictionary and actor.get("folk") is Ep2TownFolk:
		var folk: Ep2TownFolk = actor["folk"]
		_add_cast(id, folk, "story", folk.height_m)


func _refresh_horses() -> void:
	if _visuals == null:
		return
	var seen: Dictionary = {}
	# Every horse that can die is in the group, whatever it is called (Dude's yard has "StableHorse*" and "PaddockWalker").
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group(Ep2CreatureHealth.HORSE_GROUP):
			var horse: Node3D = node as Node3D
			if _visuals.is_ancestor_of(horse):
				seen[horse.get_instance_id()] = true
				_horses.append(horse)
	for node in _visuals.find_children("Horse*", "Node3D", true, false):
		var horse: Node3D = node
		if _inside_grouped_horse(horse):
			continue                                 # the model's own "HorseRig": the horse is its parent, which holds the health
		var parent_name: String = String(horse.get_parent().name) if horse.get_parent() != null else ""
		if parent_name == "TownLife" or "Stable" in parent_name or "Paddock" in parent_name or "Horses" in parent_name:
			if not seen.has(horse.get_instance_id()):
				seen[horse.get_instance_id()] = true
				_horses.append(horse)


func _inside_grouped_horse(node: Node) -> bool:
	var up: Node = node.get_parent()
	while up != null and up != _visuals:
		if up.is_in_group(Ep2CreatureHealth.HORSE_GROUP):
			return true
		up = up.get_parent()
	return false


## Resolve one first-person round. In the live draw the opponent is deliberately
## omitted: gold_town.gd handles him through its original win path.
func player_shot(eye: Vector3, direction: Vector3, in_draw: bool = false) -> Dictionary:
	if direction.length_squared() < 1e-8:
		return {"kind": "miss"}
	var hit: Dictionary = trace(eye, direction.normalized(), in_draw)
	last_shot = hit
	_resolve_hit(hit, direction.normalized())
	if str(hit.get("kind", "")) == "miss" and not hit.has("protected"):
		_mark_street(eye, direction.normalized(), float(hit.get("t", 160.0)), 1.0)
	return hit


func melee_swing(eye: Vector3, direction: Vector3, reach: float) -> Dictionary:
	if direction.length_squared() < 1e-8:
		return {"kind": "miss"}
	var d: Vector3 = direction.normalized()
	var hit: Dictionary = trace(eye, d, false)
	if str(hit.get("kind", "miss")) == "miss" or float(hit.get("t", INF)) > reach:
		_mark_street(eye, d, reach, 1.7)
		return {"kind": "miss"}
	last_shot = hit
	if str(hit["kind"]) == "facade":
		facade_gouges += 1
		var host: Ep2Interlude = _host as Ep2Interlude
		IMPACTS.chip(_fx_root(), hit["point"], hit["normal"], "axe", host._swing_force(d) if host != null else Vector3.ZERO)
		_play_sound("wood_splinter.wav", hit["point"], -2.0)
		_note_offence()
	else:
		_resolve_hit(hit, d)
	return hit


var facade_gouges: int = 0                   # pickaxe gouges in town timber (evidence)
var street_marks: int = 0                    # rounds and swings the street took (evidence)


func _mark_street(eye: Vector3, d: Vector3, reach: float, scale: float) -> void:
	var p: Variant = IMPACTS.ground_point(eye, d, 0.0, reach)
	if p != null and IMPACTS.hit(_fx_root(), p, Vector3.UP, "sand", scale) != null:
		street_marks += 1


func _fx_root() -> Node3D:
	if _host != null and _host.has_method("attempt_fx_root"):
		return _host.attempt_fx_root()
	return _visuals


## Resolve a Gatling round only if its bore leaves the yard toward the street.
## Ordinary demonstration fire into the plates and bales remains consequence-free.
func gatling_round(origin: Vector3, direction: Vector3, _yard_hit: Dictionary = {}) -> void:
	var xf: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Armory"))
	var local_dir: Vector3 = (xf.basis.inverse() * direction).normalized()
	var ahead: Vector3 = origin + direction.normalized() * 30.0
	var streetward: bool = local_dir.x < -0.12 or (absf(ahead.x) < 12.0 and ahead.z > 1390.0 and ahead.z < 1495.0)
	if not streetward:
		return
	if _people != null:
		_people.notify_danger(origin, 32.0)
	player_shot(origin, direction, false)


## Return the nearest target along a normalized ray. People/cast/horses are
## capsules, facades are planes, and a window is tested before its front face.
func trace(eye: Vector3, direction: Vector3, in_draw: bool = false) -> Dictionary:
	var best: Dictionary = {"kind": "miss", "t": 160.0, "point": eye + direction * 160.0}
	var best_t: float = 160.0
	var protected_t: float = INF
	if _people != null:
		for person in _people.people:
			var folk: Ep2TownFolk = person.folk
			if folk == null or not folk.visible:
				continue
			var t: float = _corpse_ray(eye,direction,folk) if folk.dead else _person_ray(eye, direction, folk, 0.34)
			if t < best_t:
				best_t = t
				best = {"kind": "corpse" if folk.dead else "person", "id": person.id, "folk": folk, "t": t, "point": eye + direction * t}
	var yard: Node = _yard()
	if yard != null:
		var man: Dictionary = yard.trace_round(eye, direction, best_t)
		if not man.is_empty():
			best = man
			best_t = float(man["t"])
	for entry in _cast:
		var node: Node3D = entry["node"]
		if not is_instance_valid(node) or not node.visible:
			continue
		var id: String = str(entry["id"])
		if in_draw and id == "opponent":
			continue
		var kind: String = str(entry["kind"])
		if node is Ep2TownFolk and (node as Ep2TownFolk).dead:
			var corpse_t: float = _corpse_ray(eye,direction,node)
			if corpse_t < best_t:
				best_t = corpse_t
				best = {"kind":"corpse","folk":node,"t":corpse_t,"point":eye+direction*corpse_t}
			continue
		var height: float = float(entry["height"])
		var a: Vector3 = node.global_position + Vector3(0.0, 0.25, 0.0)
		var b: Vector3 = node.global_position + Vector3(0.0, height, 0.0)
		var t: float = _ray_capsule(eye, direction, a, b, 0.40 if kind == "bull" else 0.36)
		if kind == "bull":
			protected_t = minf(protected_t, t)
			continue
		if t < best_t:
			best_t = t
			best = {"kind": kind, "id": id, "folk": node, "t": t, "point": eye + direction * t}
	for horse in _horses:
		if not is_instance_valid(horse) or not horse.visible:
			continue
		var centre: Vector3 = horse.global_transform * Vector3(0.0, 1.05, 0.0)
		var axis: Vector3 = horse.global_transform.basis.x.normalized()
		var t: float = _ray_capsule(eye, direction, centre - axis * 0.92, centre + axis * 0.92, 0.61)
		if t < best_t:
			best_t = t
			best = {"kind": "horse", "node": horse, "t": t, "point": eye + direction * t}
	# the farmer's donkey (Ep2FarmerTrip parks it at the trough below the Armory): a round lands in it, it is never killed
	var cart: Ep2RoadCart = _visuals.get_node_or_null("DonkeyCart") as Ep2RoadCart if _visuals != null else null
	if cart != null and cart.visible:
		var donkey_t: float = cart.ray_distance(eye, direction)
		if donkey_t >= 0.0 and donkey_t < best_t:
			best_t = donkey_t
			best = {"kind": "donkey", "node": cart, "t": donkey_t, "point": eye + direction * donkey_t}
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group(Ep2UfoAbduction.COW_GROUP):
			var cow: Node3D = node as Node3D
			if not cow.is_visible_in_tree() or not _visuals.is_ancestor_of(cow):
				continue
			var mid: Vector3 = cow.global_position + Vector3(0.0, 1.0, 0.0)
			var along: Vector3 = cow.global_transform.basis.x.normalized() * 0.8
			var t: float = _ray_capsule(eye, direction, mid - along, mid + along, 0.55)
			if t < best_t:
				best_t = t
				best = {"kind": "cow", "node": cow, "t": t, "point": eye + direction * t}
	if goods != null and Ep2KitProps.pending_count() < _goods_waiting:
		_gather_goods()
	if goods != null:
		var thing: Dictionary = goods.trace(eye, direction, best_t)
		if not thing.is_empty():
			best_t = float(thing["t"])
			best = thing
	var structural: Dictionary = _trace_buildings(eye, direction, best_t)
	if not structural.is_empty():
		best = structural
		best_t = float(structural["t"])
	if protected_t < best_t:
		return {"kind": "miss", "t": protected_t, "point": eye + direction * protected_t, "protected": "inferno"}
	return best


## The Stockpile's crew, asked for on every round: they are built after the law.
func _yard() -> Node:
	var yard: Variant = _host.get("_stockpile") if _host != null else null
	return yard if is_instance_valid(yard) and (yard as Node).has_method("trace_round") else null


func _person_ray(eye: Vector3, direction: Vector3, folk: Ep2TownFolk, radius: float) -> float:
	var a: Vector3 = folk.global_position + Vector3(0.0, 0.22, 0.0)
	var b: Vector3 = folk.global_position + Vector3(0.0, folk.height_m, 0.0)
	return _ray_capsule(eye, direction, a, b, radius)


func _ray_capsule(eye: Vector3, direction: Vector3, a: Vector3, b: Vector3, radius: float) -> float:
	var best: float = INF
	for i in 7:
		var centre: Vector3 = a.lerp(b, float(i) / 6.0)
		best = minf(best, _ray_sphere(eye, direction, centre, radius))
	return best


func _ray_sphere(eye: Vector3, direction: Vector3, centre: Vector3, radius: float) -> float:
	var oc: Vector3 = eye - centre
	var b: float = oc.dot(direction)
	var c: float = oc.length_squared() - radius * radius
	var disc: float = b * b - c
	if disc < 0.0:
		return INF
	var root: float = sqrt(disc)
	var t: float = -b - root
	if t < 0.02:
		t = -b + root
	return t if t >= 0.02 else INF


func _corpse_ray(eye: Vector3, direction: Vector3, folk: Ep2TownFolk) -> float:
	if folk.model == null: return INF
	var pose: Transform3D = folk.global_transform * Transform3D(folk.model.basis.orthonormalized(),folk.model.position)
	return _ray_capsule(eye,direction,pose * Vector3(0,0.25,0),pose * Vector3(0,1.6,0),0.34)

func _resolve_hit(hit: Dictionary, direction: Vector3) -> void:
	if retaliation.active: return
	if str(hit.get("kind", "")) == "story" and retaliation.begin(_host, str(hit.get("id", "")), hit.get("folk")):
		return
	if str(hit.get("id", "")) == "opponent" and str(hit.get("kind", "")) == "person" and bool(_host.call("_duel_pending")):
		_sentence(hit, direction)
		return
	match str(hit.get("kind", "miss")):
		"cow":
			_hit_cow(hit, direction)
		"corpse":
			_blood_wound(hit["folk"], hit["point"], direction, 0.8)
		"person":
			_kill_person(hit, direction)
		"hand":
			_hit_hand(hit, direction)
		"story":
			_wound_story(hit, direction)
		"horse":
			_hit_horse(hit, direction)
		"donkey":
			(hit["node"] as Ep2RoadCart).startle()             # head up, shies, the farmer turns on the shooter
			_play_sound("horse_whinny.wav", hit["point"], -3.0)
			donkey_hits += 1
			if _people != null:
				_people.notify_danger(hit["point"], 20.0)
		"goods":
			_hit_goods(hit, direction)
		"facade":
			_hit_facade(hit, direction)
		"window":
			_hit_window(hit, direction)


func _kill_person(hit: Dictionary, direction: Vector3) -> void:
	var folk: Ep2TownFolk = hit["folk"]
	if folk == null or folk.dead:
		return
	person_hits += 1
	_blood_wound(folk, hit["point"], direction, 0.72)
	folk.corpse_pool = false                          # the town law pours its own pool below
	folk.fall_dead()
	_blood_pool(folk.global_position, 0.62, 5.0)
	_play_sound("body_thud.wav", folk.global_position, -8.0)
	if str(hit.get("id", "")) != "opponent" and _host is Ep2Interlude:
		_host.person_died.emit("town_" + str(hit.get("id", "")), folk, false)
	if _people != null:
		_people.notify_danger(folk.global_position, 32.0, "kill")
	GameManager.set_town_standing("cold")
	_begin_arrest()


## A man of the Stockpile: the first round wounds him unless it is in the head, the next one kills him. Either way it is the cell.
func _hit_hand(hit: Dictionary, direction: Vector3) -> void:
	var man: Node3D = hit["folk"]
	var was_dead: bool = man.down == "dead"
	_blood_spurt(hit["point"], direction, 0.6)
	var killed: bool = hit["yard"].take_round(hit, direction)
	if was_dead:
		return
	person_hits += 1
	if killed:
		_play_sound("body_thud.wav", man.global_position, -8.0)
	if _people != null:
		_people.notify_danger(man.global_position, 32.0, "kill")
	GameManager.set_town_standing("cold")
	_begin_arrest()


func _wound_story(hit: Dictionary, direction: Vector3) -> void:
	var folk: Ep2TownFolk = hit["folk"]
	if folk == null or folk.dead:
		return
	person_hits += 1
	if not wounded_cast.has(str(hit["id"])):
		wounded_cast.append(str(hit["id"]))
	folk.set_meta("law_wounded", true)
	folk.kick()
	_blood_wound(folk, hit["point"], direction, 0.6)
	if _people != null:
		_people.notify_danger(folk.global_position, 32.0, "kill")
	GameManager.set_town_standing("cold")
	_begin_arrest()


func _hit_horse(hit: Dictionary, direction: Vector3) -> void:
	var horse: Node3D = hit["node"]
	var health := Ep2CreatureHealth.of(horse)
	if health != null and not health.is_alive():
		_blood_wound(horse, hit["point"], direction, 0.4, false)        # a body already down: no second fine, no second death
		return
	horse.set_meta("law_wounded", true)
	horse_hits += 1
	_bill_horses += 1
	var killed: bool = health.take_hit(1, hit["point"]) if health != null else false
	_blood_wound(horse, hit["point"], direction, 0.72 if killed else 0.55)
	if health != null and not killed:
		_horse_runs(horse, hit["point"], direction, health.hp)
	_note_offence()


const PAIN := preload("res://src/episode2/actors/ep2_horse_pain.gd")
const HORSE_ROOM := 0.8                       # m a running horse keeps off walls, props and people

## A horse hit and still standing is in pain and gets away from the gun as far as its keeper (the street, the yard) lets it.
func _horse_runs(horse: Node3D, at: Vector3, direction: Vector3, lives: int) -> void:
	var col: Variant = _host.get("_town_col")
	var walls: Array = col.get("walls", []) if col is Dictionary else []
	run_from_shot(horse, at, direction, lives, walls, col.get("props", []) if col is Dictionary else [], _people)


static func run_from_shot(horse: Node3D, at: Vector3, direction: Vector3, lives: int, walls: Array, props: Array, people: Ep2TownPeople) -> void:
	var pain: Node = PAIN.hurt(horse, at, lives)
	var keeper: Node = horse.get_parent()
	if pain == null or not keeper.has_method("horse_shot"):
		return
	var own: Array = keeper.rows_of(horse)
	var others: Array = props.filter(func(row: Array) -> bool: return not own.any(func(r: Array) -> bool: return is_same(r, row)))
	var open := func(p: Vector3) -> bool:
		var spot := Vector2(p.x, p.z)
		if Ep2GoldTown.ground_y(p) > 0.05 or p.z > Ep2GoldTown.RIVER_Z - Ep2GoldTown.RIVER_W * 0.5 - 6.0:
			return false
		if Ep2GoldTown.collide(spot, HORSE_ROOM, walls, others).distance_squared_to(spot) > 1e-6:
			return false
		if people != null:
			for person in people.people:
				var folk: Ep2TownFolk = person.folk
				if folk != null and folk.visible and not folk.dead and Vector2(folk.position.x - p.x, folk.position.z - p.z).length() < HORSE_ROOM + 0.35:
					return false
		return true
	keeper.horse_shot(horse, pain, at - direction * 8.0, open)


func _hit_cow(hit: Dictionary, direction: Vector3) -> void:
	var cow: Node3D = hit["node"]
	cow_hits += 1
	_blood_wound(cow, hit["point"], direction, 0.4)
	(cow.get_parent() as Ep2UfoAbduction).hit_cow(cow)
	if _people != null:
		_people.notify_danger(hit["point"], 24.0)
	if _time - float(_cow_billed.get(cow.get_instance_id(), -INF)) < COW_FINE_GAP:
		return
	_cow_billed[cow.get_instance_id()] = _time
	_charge_cow()


## 7 BTC, or the same in ETH when the BTC purse is short and the ETH purse covers it; otherwise BTC on the books.
func _charge_cow() -> void:
	var tender: String = "btc"
	var in_eth: int = Ep2ArmoryState.price_in(COW_FINE_BTC, "eth")
	if GameManager.purse_balance("btc") < COW_FINE_BTC and GameManager.purse_balance("eth") >= in_eth:
		tender = "eth"
	var amount: int = in_eth if tender == "eth" else COW_FINE_BTC
	var paid: int = mini(amount, maxi(0, GameManager.purse_balance(tender)))
	if paid > 0:
		GameManager.purse_spend(tender, paid)
	var debt: int = amount - paid
	if debt > 0:
		GameManager.add_town_debt_btc(debt)
	cow_fines += 1
	last_fine = amount
	last_debt = debt
	last_fine_tender = tender
	_line("SHERIFF", COW_LINE)
	_host.call("_law_cow_fine", amount, tender, debt)
	fine_charged.emit(amount, paid, debt)


## A round in the stranger before the draw: no walk to the jail, he is in the cell at once.
func _sentence(hit: Dictionary, direction: Vector3) -> void:
	var folk: Ep2TownFolk = hit["folk"]
	if folk == null or folk.dead or law_state != "idle":
		return
	person_hits += 1
	sentences += 1
	_sentenced = true
	_blood_wound(folk, hit["point"], direction, 0.72)
	folk.corpse_pool = false
	folk.fall_dead()
	if _people != null:
		_people.notify_danger(folk.global_position, 32.0, "kill")
	GameManager.set_town_standing("cold")
	_host.call("_law_arrest_started")
	_line("SHERIFF", BACKSHOT_LINE)
	_host.call("_law_sentenced")
	if _bam != null:
		_bam.visible = true
	_host.set("_player_pos", _world(CELL_PLAYER_LOCAL))
	if _sheriff != null:
		_sheriff.place(_world(CELL_GUARD_LOCAL))
		_sheriff.face_point(_world(CELL_PLAYER_LOCAL))
	_enter_cell()
	_cell_hush = Ep2TownVoiceBank.seconds(Ep2TownVoiceBank.id_for("sheriff", BACKSHOT_LINE)) + 0.6


func _hit_facade(hit: Dictionary, _direction: Vector3) -> void:
	facade_holes += 1
	_bill_holes += 1
	IMPACTS.chip(_fx_root(), hit["point"], hit["normal"], (_host as Ep2Interlude)._blow_kind() if _host is Ep2Interlude else "round")
	damage_marks += 1
	_play_sound("wood_splinter.wav", hit["point"], -4.0)
	_note_offence()


## Bottles, lamps, tins and furniture: broken where they were hit, and paid for like the holes in a wall.
func _hit_goods(hit: Dictionary, direction: Vector3) -> void:
	var host: Ep2Interlude = _host as Ep2Interlude
	var kind: String = host._blow_kind() if host != null else "round"
	var force: Vector3 = host._swing_force(direction) if kind == "axe" else direction
	var feet: float = float(host._ground_y) if host != null else 0.0
	var at: Vector3 = hit["point"]
	var heard: Dictionary = goods.strike(hit, force, kind, _fx_root(), minf(maxf(feet, 0.0), at.y))
	_bill_holes += int(heard.get("bill", 1))
	if heard.get("glass", false):
		AudioManager.sfx_at([&"glass_break_a", &"glass_break_b", &"glass_break_c"][goods.broken % 3], at, self, -4.0)
		if _people != null:
			_people.notify_danger(at, 14.0, "glass")
	if heard.get("wood", false):
		_play_sound("wood_splinter.wav", at, -3.0)
	if heard.get("metal", false):
		_play_sound("tin_ping.wav", at, -4.0)
	_note_offence()


## A round someone ELSE fired (the draw's stranger, a lawman's retaliation): glass in its path breaks, Lil Blunt is not billed.
func stray_round(origin: Vector3, direction: Vector3, reach: float = 160.0) -> bool:
	if direction.length_squared() < 1e-8:
		return false
	var hit: Dictionary = _trace_buildings(origin, direction.normalized(), reach)
	if hit.is_empty() or str(hit.get("kind", "")) != "window" or bool((hit["window"] as Dictionary).get("broken", false)):
		return false
	_hit_window(hit, direction.normalized(), false)
	return true


func _hit_window(hit: Dictionary, _direction: Vector3, by_player: bool = true) -> void:
	var window: Dictionary = hit["window"]
	var kind: String = (_host as Ep2Interlude)._blow_kind() if by_player and _host is Ep2Interlude else "round"
	if bool(window.get("broken", false)):
		if by_player and window.has("pane") and glass != null and glass.add_blow(str(window["glass_key"]), int(window["pane"]), hit["point"], hit["normal"], kind):
			AudioManager.sfx_at(&"glass_break_b", hit["point"], self, -7.0)          # more of it falls; it is paid for once
		return
	window["broken"] = true
	broken_windows += 1
	if by_player:
		_bill_windows += 1
	if window.has("pane") and glass != null:
		# P3-B: the kit's pane breaks for real (hole + cracked rim + shards); Ep2TownGlass owns the look
		glass.break_pane(str(window["glass_key"]), int(window["pane"]), hit["point"], hit["normal"], kind)
	else:
		var pane: Node3D = _pane_for(window)
		if pane != null:
			pane.set_meta("law_broken", true)
			pane.visible = false
		else:
			window["overlay"] = _add_cracks(window, hit["normal"], hit["point"])
	_spawn_chips(hit["point"], hit["normal"], true)
	var takes: Array[StringName] = [&"glass_break_a", &"glass_break_b", &"glass_break_c"]
	if AudioManager.sfx_at(takes[broken_windows % takes.size()], hit["point"], self, -1.0) == null:
		_play_sound("window_shatter.wav", hit["point"], -2.0)
	if _people != null:
		_people.notify_danger(hit["point"], 14.0, "glass")     # P3-E: breaking glass alarms the street (it was silent before)
	if by_player:
		_note_offence()


func _note_offence() -> void:
	_fine_pending = true
	_fine_quiet = 0.0


## Advance fines, effects, the arrest and the two-minute cell conversation.
func step(delta: float) -> void:
	if glass != null:
		glass.step(delta)
	if goods != null:
		goods.step(delta)
	if retaliation.active:
		retaliation.step(delta)
		return
	_time += delta
	_cold_cd = maxf(0.0, _cold_cd - delta)
	for i in range(_effects.size() - 1, -1, -1):
		_effects[i][1] = float(_effects[i][1]) - delta
		if float(_effects[i][1]) <= 0.0:
			var node: Node = _effects[i][0]
			if is_instance_valid(node):
				node.queue_free()
			_effects.remove_at(i)
	if _fine_pending:
		_fine_quiet += delta
		if _fine_quiet >= FINE_QUIET_SECONDS:
			_charge_fine()
	if _bam != null:
		_bam.step(delta)
	match law_state:
		"approach":
			_step_approach(delta)
		"escort":
			_step_escort(delta)
		"enter":
			_step_enter(delta)
		"cell":
			_step_cell(delta)
		"release":
			_step_release(delta)
		"idle":
			_tick_cold_cast()


func _charge_fine() -> void:
	_fine_pending = false
	var amount: int = _bill_windows + int(ceil(float(_bill_holes) / 4.0)) + _bill_horses * HORSE_FINE_BTC
	_bill_holes = 0
	_bill_windows = 0
	_bill_horses = 0
	if amount <= 0:
		return
	var balance: int = GameManager.purse_balance("btc")
	var paid: int = mini(amount, maxi(0, balance))
	if paid > 0:
		GameManager.purse_spend("btc", paid)
	var debt: int = amount - paid
	if debt > 0:
		GameManager.add_town_debt_btc(debt)
	last_fine = amount
	last_debt = debt
	fines_charged += 1
	if _host != null:
		_host.call("_law_fine", amount, debt)
	fine_charged.emit(amount, paid, debt)


## True while the Sheriff, not the player, owns movement and the trigger.
func blocks_control() -> bool:
	return retaliation.active or law_state in ["approach", "escort", "enter", "release"]


## The town's story beats wait while an arrest/cell sequence is active.
func suspends_story() -> bool:
	return retaliation.active or law_state != "idle"


## True until the full CELL_SECONDS has elapsed and the Sheriff opens the gate.
func cell_locked() -> bool:
	return law_state == "cell"


## Clamp a wished-for position to the occupied cell, with a body-radius margin.
func confine_cell(p: Vector3) -> Vector3:
	var xf: Transform3D = _jail_xf()
	var local: Vector3 = xf.affine_inverse() * p
	local.x = clampf(local.x, CELL_BOUNDS.position.x + 0.22, CELL_BOUNDS.end.x - 0.22)
	local.z = clampf(local.z, CELL_BOUNDS.position.y + 0.22, CELL_BOUNDS.end.y - 0.22)
	var out: Vector3 = xf * local
	out.y = p.y
	return out


## Whether Lil Blunt is currently inside the occupied cell's bounds.
func player_in_cell() -> bool:
	if _host == null:
		return false
	var pos: Vector3 = _host.get("_player_pos")
	var local: Vector3 = _jail_xf().affine_inverse() * pos
	return CELL_BOUNDS.has_point(Vector2(local.x, local.z))


## An arrest is active from the hit until the Sheriff has walked him back out.
func is_arrest_active() -> bool:
	return law_state != "idle"


## True specifically during the locked two-minute stay.
func is_in_cell() -> bool:
	return law_state == "cell"


## Seconds already served (kept after release as test/story evidence).
func cell_elapsed() -> float:
	return _cell_t


## Seconds left before the gate may open.
func cell_seconds_left() -> float:
	return maxf(0.0, CELL_SECONDS - _cell_t)


## The new cellmate; his missing GLB falls back through Ep2TownFolk.setup().
func get_bam() -> Ep2TownFolk:
	return _bam


## Whether a property/animal fine is waiting for three quiet seconds.
func pending_fine() -> bool:
	return _fine_pending


func _set_state(value: String) -> void:
	law_state = value
	arrest_state_changed.emit(law_state)


func _begin_arrest() -> void:
	if law_state != "idle":
		return
	_host.call("_law_arrest_started")
	_line("SHERIFF", ARREST_LINE)
	_approach_repath = 0.0
	_release_stage = 0
	if _bam != null:
		_bam.visible = true
	if _sheriff == null:
		_enter_cell()
		return
	_sheriff.stop()
	_set_state("approach")
	_step_approach(0.0)


func _step_approach(delta: float) -> void:
	if _sheriff == null:
		return
	var player: Vector3 = _host.get("_player_pos")
	_approach_repath -= delta
	if _approach_repath <= 0.0 and _sheriff.position.distance_to(player) > 1.75:
		_approach_repath = 0.65
		_sheriff.walk_to(_stand_off(_sheriff.position, player, 1.45), 2.05)
	if _sheriff.position.distance_to(player) <= 1.9 and not _sheriff.is_walking():
		_sheriff.walk_path([Ep2GoldTown.door_world("Bldg_Jail", 3.0), Ep2GoldTown.door_world("Bldg_Jail", -0.8), _world(CELL_GUARD_LOCAL)], 2.05)
		_set_state("escort")


func _step_escort(delta: float) -> void:
	if _sheriff == null:
		return
	var goal: Vector3 = _world(CELL_GUARD_LOCAL)
	var forward: Vector3 = goal - _sheriff.position
	forward.y = 0.0
	if forward.length() < 0.1:
		forward = Vector3(0.0, 0.0, 1.0)
	var follow: Vector3 = _sheriff.position - forward.normalized() * 1.15
	_move_player(follow, 3.8, delta)
	if not _sheriff.is_walking() and _sheriff.position.distance_to(goal) < 0.45:
		_sheriff.walk_to(_world(CELL_GATE_LOCAL) + (_world(CELL_VISIT_LOCAL) - _world(CELL_GATE_LOCAL)).normalized() * 0.25, 1.4)
		_set_state("enter")


func _step_enter(delta: float) -> void:
	var target: Vector3 = _world(CELL_PLAYER_LOCAL)
	_move_player(target, 2.8, delta)
	var player: Vector3 = _host.get("_player_pos")
	if player.distance_to(target) < 0.14:
		_enter_cell()


func _enter_cell() -> void:
	var state: Ep2ArmoryState = _host.get("armory") as Ep2ArmoryState
	if state != null:
		state.confiscate_firearms()
	_cell_t = 0.0
	_cell_hush = 0.0
	_cell_line_i = 0
	cell_captioned.clear()
	cell_line_times.clear()
	if _gate != null:
		_gate.visible = true
	if _bam != null:
		_bam.visible = true
		_bam.hold_clip("Idle")
		_bam.face_point(_host.get("_player_pos"))
	_set_state("cell")


func _step_cell(delta: float) -> void:
	_cell_t += delta
	while _cell_line_i < CELL_LINES.size() and _cell_t >= maxf(float(CELL_LINE_TIMES[_cell_line_i]), _cell_hush):
		var line: Array = CELL_LINES[_cell_line_i]
		cell_captioned.append([str(line[0]), str(line[1])])
		cell_line_times.append(_cell_t)
		_line(str(line[0]), str(line[1]))
		_cell_line_i += 1
	if _cell_t >= CELL_SECONDS:
		_open_release()


func _open_release() -> void:
	release_count += 1
	if _gate != null:
		_gate.visible = false
	_release_stage = 0
	_line("SHERIFF", PATCHED_LINE if _sentenced else RELEASE_LINE)
	if _sheriff != null:
		_sheriff.walk_to(_world(CELL_GUARD_LOCAL), 1.4)
	_set_state("release")


func _step_release(delta: float) -> void:
	if _release_stage == 0:
		var visit: Vector3 = _world(CELL_VISIT_LOCAL)
		_move_player(visit, 2.4, delta)
		var player: Vector3 = _host.get("_player_pos")
		if player.distance_to(visit) < 0.16:
			_release_stage = 1
			if _sheriff != null:
				_sheriff.walk_path([Ep2GoldTown.door_world("Bldg_Jail", -0.8), Ep2GoldTown.door_world("Bldg_Jail", 2.2)], 1.7)
	else:
		var outside: Vector3 = Ep2GoldTown.door_world("Bldg_Jail", 2.2)
		_move_player(outside, 3.0, delta)
		var player: Vector3 = _host.get("_player_pos")
		if player.distance_to(outside) < 0.25:
			_cold_cd = 8.0
			_set_state("idle")
			if _sentenced:
				_sentenced = false
				_host.call("_law_sentence_served")


func _move_player(target: Vector3, speed: float, delta: float) -> void:
	var pos: Vector3 = _host.get("_player_pos")
	var flat := Vector3(target.x - pos.x, 0.0, target.z - pos.z)
	if flat.length() > 0.001:
		pos += flat.normalized() * minf(flat.length(), speed * delta)
	pos.y = 0.0
	_host.set("_player_pos", pos)


static func _stand_off(from: Vector3, to: Vector3, gap: float) -> Vector3:
	var away := Vector3(from.x - to.x, 0.0, from.z - to.z)
	if away.length() < 0.01:
		away = Vector3.FORWARD
	return Vector3(to.x, 0.0, to.z) + away.normalized() * gap


func _line(who: String, text: String) -> void:
	caption_log.append({"who": who, "text": text, "time": _time})
	if _host != null:
		_host.call("_law_line", who, text)


func _tick_cold_cast() -> void:
	if GameManager.town_standing != "cold" or _cold_cd > 0.0 or _host == null:
		return
	if not bool(_host.call("has_player_control")) or bool(_host.call("is_show_active")):
		return
	var player: Vector3 = _host.get("_player_pos")
	for entry in [["SHERIFF", _sheriff, SHERIFF_COLD_LINES], ["MIKE DEAN", _minister, MINISTER_COLD_LINES]]:
		var who: String = str(entry[0])
		var folk: Ep2TownFolk = entry[1]
		if folk == null or bool(_cold_cast_done.get(who, false)):
			continue
		if folk.global_position.distance_to(player) < 4.2:
			_cold_cast_done[who] = true
			_cold_cd = 12.0
			_host.call("_law_cold_cast", who, entry[2])
			return


## One of the five cold street lines, keyed to its own recorded speaker.
static func cold_line_for(id: String) -> Array:
	return COLD_PEOPLE_LINES.get(id, [])


func _jail_xf() -> Transform3D:
	return Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Jail"))


func _world(local: Vector3) -> Vector3:
	return Ep2GoldTown.local_to_world("Bldg_Jail", local)


func _build_cell_folk() -> void:
	_bam = Ep2TownFolk.new()
	_bam.name = "BamBankmanFree"
	_bam.looping_clips.assign(["Idle", "Observe", "Talk"])
	_bam.clip_blend = 0.18
	add_child(_bam)
	_bam.setup(BAM_MODEL, 1.92, Color(0.30, 0.27, 0.23))   # 1.92 m with his top hat (a 1.75 m man)
	_bam.position = _world(CELL_BAM_LOCAL)
	_bam.hold_clip("Idle")                     # his scan rig: Idle, Greet, Point, Carry, Walk
	_bam.face_point(_world(CELL_PLAYER_LOCAL))
	_bam.visible = false


func _build_cell_gate() -> void:
	_gate = Node3D.new()
	_gate.name = "LawCellGate"
	add_child(_gate)
	_gate.position = _world(CELL_GATE_LOCAL)
	_gate.rotation.y = _jail_xf().basis.get_euler().y
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.13, 0.12, 0.11)
	iron.metallic = 0.65
	iron.roughness = 0.55
	for i in 6:
		var x: float = -0.50 + float(i) * 0.20
		_gate_box(_gate, Vector3(0.035, 2.10, 0.035), Vector3(x, 1.05, 0.0), iron)
	for y in [0.12, 1.08, 2.04]:
		_gate_box(_gate, Vector3(1.15, 0.045, 0.045), Vector3(0.0, float(y), 0.0), iron)
	_gate.visible = false


func _gate_box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = at
	parent.add_child(instance)


# --- buildings, windows and their lightweight damage ---------------------------------------------------------

## The drawn copy of a LAYOUT piece: matched by its transform, so the second Bldg_A is not mistaken for the first.
func _building_node(piece: String, xf: Transform3D) -> Node3D:
	if _visuals == null:
		return null
	for node in _visuals.find_children("*", "Node3D", true, false):
		var n := node as Node3D
		if String(n.name).contains(piece) and n.transform.origin.distance_to(xf.origin) < 0.05 \
				and absf(n.transform.basis.z.dot(xf.basis.z) - 1.0) < 0.01:
			return n
	return _visuals.find_child(piece, true, false) as Node3D


func _build_building_tests() -> void:
	_buildings.clear()
	if glass == null:
		glass = Ep2TownGlass.new()
		add_child(glass)
	for entry in Ep2GoldTown.LAYOUT:
		if Ep2Slice.due(): await Ep2Slice.next()
		var piece: String = str(entry[0])
		if piece == "Bldg_Jail" and not Ep2GoldTown.jail_v1:
			continue
		var fp_key: String = "Bldg_Armory2" if piece == "Bldg_Armory" and Ep2GoldTown.armory_v2 else piece
		var fp: Array = Ep2GoldTown.FOOTPRINT.get(fp_key, [8.0, 9.0, 0.0])
		var width: float = float(fp[0])
		var depth: float = float(fp[1])
		var height: float = 3.6
		if piece == "Bldg_Saloon" or fp_key == "Bldg_Armory2":
			height = 7.16
		elif piece == "Church":
			height = 8.5
		var xf: Transform3D = Ep2GoldTown.building_xform(entry)
		var node: Node3D = _building_node(fp_key, xf)
		var record: Dictionary = {"piece": piece, "xf": xf, "w": width, "d": depth, "h": height, "windows": [], "node": node}
		var normal: Vector3 = (xf.basis * Vector3.BACK).normalized()
		# P3-B: the kit's real street-front panes are the windows (each its own pane, broken once); without the kit's glass
		# (streamed extras missing) the two authored openings stand in, as before.
		var gkey: String = Ep2TownGlass.key_for(piece, xf)
		var panes: Array = glass.register(gkey, node, xf) if glass != null and node != null else []
		for pane in panes:
			record["windows"].append({"piece": piece, "centre": Vector3((pane["centre"] as Vector3).x, (pane["centre"] as Vector3).y, 0.0),
				"size": pane["size"], "broken": glass.is_broken(gkey, int(pane["pane"])), "xf": xf, "normal": normal, "overlay": null,
				"glass_key": gkey, "pane": int(pane["pane"])})
		if panes.is_empty():
			for side in [-1.0, 1.0]:
				var centre := Vector3(side * width * 0.29, 1.65, 0.0)
				record["windows"].append({"piece": piece, "centre": centre, "size": Vector2(0.95, 1.25), "broken": false,
					"xf": xf, "normal": normal, "overlay": null})
		_buildings.append(record)


func _trace_buildings(eye: Vector3, direction: Vector3, limit: float) -> Dictionary:
	var best: Dictionary = {}
	var best_t: float = limit
	for building in _buildings:
		var xf: Transform3D = building["xf"]
		var inv: Transform3D = xf.affine_inverse()
		var origin: Vector3 = inv * eye
		var dir: Vector3 = xf.basis.inverse() * direction
		var w: float = float(building["w"])
		var d: float = float(building["d"])
		var h: float = float(building["h"])
		var faces: Array = [
			{"axis": 2, "value": 0.0, "normal": Vector3.BACK, "front": true},
			{"axis": 2, "value": -d, "normal": Vector3.FORWARD, "front": false},
			{"axis": 0, "value": -w * 0.5, "normal": Vector3.LEFT, "front": false},
			{"axis": 0, "value": w * 0.5, "normal": Vector3.RIGHT, "front": false},
		]
		for face in faces:
			var axis: int = int(face["axis"])
			if absf(dir[axis]) < 1e-6:
				continue
			var t: float = (float(face["value"]) - origin[axis]) / dir[axis]
			if t <= 0.02 or t >= best_t:
				continue
			var point: Vector3 = origin + dir * t
			if point.y < 0.0 or point.y > h:
				continue
			var inside: bool = absf(point.x) <= w * 0.5 and point.z <= 0.001 and point.z >= -d - 0.001 if axis == 2 \
				else absf(point.x - float(face["value"])) < 0.02 and point.z <= 0.001 and point.z >= -d - 0.001
			if not inside:
				continue
			var kind: String = "facade"
			var window: Dictionary = {}
			if bool(face["front"]):
				for candidate in building["windows"]:
					var centre: Vector3 = candidate["centre"]
					var size: Vector2 = candidate["size"]
					if absf(point.x - centre.x) <= size.x * 0.5 and absf(point.y - centre.y) <= size.y * 0.5:
						kind = "window"
						window = candidate
						break
			best_t = t
			best = {"kind": kind, "piece": building["piece"], "t": t, "point": eye + direction * t,
				"normal": (xf.basis * (face["normal"] as Vector3)).normalized(), "window": window}
	return best


## A safe authored aim point on a building's front, away from door and windows.
func facade_target(piece: String) -> Vector3:
	for building in _buildings:
		if str(building["piece"]) == piece:
			# away from every window (the kit's real panes sit anywhere on the front since P3-B)
			var w: float = float(building["w"])
			for c in [Vector2(-0.44, 1.30), Vector2(0.44, 1.30), Vector2(-0.44, 0.55), Vector2(0.0, 0.40), Vector2(0.44, 0.55)]:
				var local := Vector3(c.x * w, c.y, 0.0)
				var clear := true
				for window in building["windows"]:
					var wc: Vector3 = window["centre"]
					var ws: Vector2 = window["size"]
					if absf(local.x - wc.x) <= ws.x * 0.5 + 0.12 and absf(local.y - wc.y) <= ws.y * 0.5 + 0.12:
						clear = false
						break
				if clear:
					return (building["xf"] as Transform3D) * local
			return (building["xf"] as Transform3D) * Vector3(-w * 0.44, 1.30, 0.0)
	return Vector3.ZERO


## Outward normal of a building's street-facing facade.
func front_normal(piece: String) -> Vector3:
	for building in _buildings:
		if str(building["piece"]) == piece:
			return ((building["xf"] as Transform3D).basis * Vector3.BACK).normalized()
	return Vector3.BACK


## Number of testable window openings on a building front.
func window_count(piece: String) -> int:
	for building in _buildings:
		if str(building["piece"]) == piece:
			return (building["windows"] as Array).size()
	return 0


## Centre of one window opening in world space.
func window_target(piece: String, index: int = 0) -> Vector3:
	for building in _buildings:
		if str(building["piece"]) == piece:
			var windows: Array = building["windows"]
			if index >= 0 and index < windows.size():
				return (building["xf"] as Transform3D) * (windows[index]["centre"] as Vector3)
	return Vector3.ZERO


func _pane_for(window: Dictionary) -> Node3D:
	var piece: String = str(window["piece"])
	for building in _buildings:
		if str(building["piece"]) != piece:
			continue
		var root: Node = building["node"]
		if root == null:
			return null
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node
			var name: String = String(mesh.name).to_lower()
			if ("pane" in name or "glass" in name) and not bool(mesh.get_meta("law_broken", false)):
				return mesh
	return null


func _add_cracks(window: Dictionary, normal: Vector3, at: Vector3) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = window["size"]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _crack_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	var overlay := MeshInstance3D.new()
	overlay.name = "BrokenWindow"
	overlay.mesh = quad
	add_child(overlay)
	overlay.global_position = (window["xf"] as Transform3D) * (window["centre"] as Vector3) + normal * 0.006
	overlay.look_at(overlay.global_position + normal, Vector3.UP)
	var off: Vector3 = overlay.to_local(at)                                # the cracks run out from where it was struck
	mat.texture_repeat = false
	mat.uv1_offset = Vector3(-off.x / quad.size.x, off.y / quad.size.y, 0.0).clamp(Vector3(-0.4, -0.4, 0.0), Vector3(0.4, 0.4, 0.0))
	return overlay


static func _crack_texture() -> ImageTexture:
	if _crack_tex != null:
		return _crack_tex
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for branch in 9:
		var p := Vector2(32.0, 32.0)
		var angle: float = float(branch) * TAU / 9.0 + 0.12 * sin(float(branch) * 4.0)
		for step in 22:
			angle += 0.20 * sin(float(step * branch + step))
			p += Vector2(cos(angle), sin(angle)) * 1.45
			for ox in [-1, 0, 1]:
				for oy in [-1, 0, 1]:
					var x: int = int(p.x) + ox
					var y: int = int(p.y) + oy
					if x >= 0 and x < 64 and y >= 0 and y < 64:
						image.set_pixel(x, y, Color(0.72, 0.82, 0.86, 0.72))
	_crack_tex = ImageTexture.create_from_image(image)
	return _crack_tex


func _spawn_chips(at: Vector3, normal: Vector3, glass: bool) -> void:
	var particles := CPUParticles3D.new()
	particles.amount = 18 if glass else 9
	particles.lifetime = 0.75 if glass else 0.55
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.emitting = false
	particles.direction = normal
	particles.spread = 52.0
	particles.initial_velocity_min = 1.0
	particles.initial_velocity_max = 2.8
	particles.gravity = Vector3(0.0, -7.0, 0.0)
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.4
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.018, 0.006, 0.035) if glass else Vector3(0.012, 0.008, 0.055)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.78, 0.84, 0.72) if glass else Color(0.42, 0.25, 0.11)
	mat.roughness = 0.8
	if glass:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = mat
	particles.mesh = mesh
	add_child(particles)
	particles.global_position = at + normal * 0.025
	particles.restart()
	particles.emitting = true
	_effects.append([particles, 1.4])


## Gunfire, impacts and shouts. A duel fires these in bursts, so the stream is decoded once and the players are a small reused
## ring: building an AudioStreamPlayer3D and going through the resource loader on every shot was a per-shot hitch mid-fight.
const SOUND_VOICES := 6
var _sound_streams: Dictionary = {}
var _sound_ring: Array = []
var _sound_next: int = 0

func _play_sound(file: String, at: Vector3, volume: float) -> void:
	var path: String = SOUND_DIR + file
	var stream: AudioStream = _sound_streams.get(path) as AudioStream
	if stream == null:
		if not ResourceLoader.exists(path):
			return
		stream = load(path) as AudioStream
		if stream == null:
			return
		_sound_streams[path] = stream
	var voice: AudioStreamPlayer3D = null
	for v in _sound_ring:
		if v != null and is_instance_valid(v) and not (v as AudioStreamPlayer3D).playing:
			voice = v
			break
	if voice == null:
		if _sound_ring.size() < SOUND_VOICES:
			voice = AudioStreamPlayer3D.new()
			voice.bus = "SFX"
			voice.unit_size = 8.0
			voice.max_distance = 90.0
			add_child(voice)
			_sound_ring.append(voice)
		else:
			voice = _sound_ring[_sound_next % _sound_ring.size()]
			_sound_next += 1
	voice.stream = stream
	voice.volume_db = volume
	voice.global_position = at
	voice.play()


# --- optional blood (the parallel FX packet may not be mounted) ----------------------------------------------

func _load_blood() -> void:
	if _blood_checked:
		return
	_blood_checked = true
	if ResourceLoader.exists(BLOOD_SCRIPT):
		_blood = load(BLOOD_SCRIPT) as Script


func _blood_spurt(at: Vector3, direction: Vector3, size: float) -> void:
	_load_blood()
	if _blood != null:
		_blood.call("spurt", self, at, direction, size)
		blood_events += 1


## A blow on a body: blood and the wound where it struck, and the body gives way along it.
func _blood_wound(body: Node3D, at: Vector3, direction: Vector3, size: float, react: bool = true) -> void:
	_load_blood()
	if _blood == null:
		return
	var host: Ep2Interlude = _host as Ep2Interlude
	var force: Vector3 = host._swing_force(direction) if host != null and host._melee else direction
	_blood.call("wound", _fx_root(), body, at, force, size, host._blow_kind() if host != null else "round", react)
	blood_events += 2


func _blood_stain(body: Node3D, at: Vector3, normal: Vector3, size: float) -> void:
	_load_blood()
	if _blood != null:
		_blood.call("stain", body, at, normal, size)
		blood_events += 1


func _blood_pool(at: Vector3, radius: float, grow_s: float) -> void:
	_load_blood()
	if _blood != null:
		_blood.call("pool", self, Vector3(at.x, 0.0, at.z), radius, grow_s)
		blood_events += 1
