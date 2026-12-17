extends Node3D
## RICH-CROWD AMBIENT CHATTER (founder prompt 2026-12-16, workstream E): the new auction-rich crowd murmurs in pairs/trios.
## One ambient line at a time, positional AudioStreamPlayer3D on each new person (bus SFX, TALK_REACH 16 m, DUCK_DB -10 dB),
## through Ep2Speech.play_3d; only READY takes from Ep2TownVoiceBank; no captions and no subtitles, never the room's scripted speech call.
##
## Scheduling: per-knot timers (6-14 s rest), deterministic seeded RNG, shuffle bags per slot+bucket, a 30 % goldmine bucket deck
## with at least two generic lines between any two goldmine lines, speaker repeat guard 18 s, and the prompt's timing:
## after a line the next line waits take.length + Ep2Speech.GAP + 0.3-0.8 s; after an exchange the scheduler holds
## take.length + Ep2Speech.GAP + 2.0-5.0 s before the next exchange. While a scripted line is playing (house._talk_left > 0.05)
## an exchange may only START (and each line only plays) from far-from-stage speakers (> 6 m from the stage footprint) at -6 dB
## (VOICE_FAR_DB) so the ambient talk sits under the auctioneer instead of burying him (documented in REPORT.md).
## Streamed (extras/auction, loaded by path, no class_name); the hall calls tick(delta, player_pos) from its own tick.

const TALK_REACH := 16.0
const DUCK_DB := -10.0
const VOICE_UNIT := 16.0
const VOICE_MAX_DB := 2.5
const VOICE_DB := 0.0
const VOICE_FAR_DB := -6.0
const MAX_VOICES := 1
const TICK_DT := 0.1
const HOLD_EXTRA_MIN := 2.0
const HOLD_EXTRA_MAX := 5.0
const LINE_GAP_MIN := 0.3
const LINE_GAP_MAX := 0.8
const KNOT_REST_MIN := 6.0
const KNOT_REST_MAX := 14.0
const SPEAKER_REPEAT_S := 18.0
const STAGE_FAR_M := 6.0
const LOG_CAP := 128
const DEFAULT_SEED := 20261216
const ALLOWED_PHASES := ["calls", "jack", "after"]
const BUCKET_PATTERN := ["generic", "generic", "goldmine", "generic", "generic", "goldmine", "generic", "generic", "goldmine", "generic"]

## Every recorded line per slot, split by chatter bucket (goldmine 18 of 56 = 32 %).
const LINES := {
	"auction_baron": {
		"generic": ["auction_baron_01", "auction_baron_02", "auction_baron_03", "auction_baron_04", "auction_baron_05"],
		"goldmine": ["auction_baron_06", "auction_baron_07", "auction_baron_08"],
	},
	"auction_banker": {
		"generic": ["auction_banker_01", "auction_banker_02", "auction_banker_03", "auction_banker_04", "auction_banker_05", "auction_banker_06"],
		"goldmine": ["auction_banker_07", "auction_banker_08"],
	},
	"auction_magnate": {
		"generic": ["auction_magnate_01", "auction_magnate_02", "auction_magnate_03", "auction_magnate_04", "auction_magnate_05"],
		"goldmine": ["auction_magnate_06", "auction_magnate_07", "auction_magnate_08"],
	},
	"auction_dowager": {
		"generic": ["auction_dowager_01", "auction_dowager_02", "auction_dowager_03", "auction_dowager_04", "auction_dowager_05", "auction_dowager_06"],
		"goldmine": ["auction_dowager_07", "auction_dowager_08"],
	},
	"auction_heiress": {
		"generic": ["auction_heiress_01", "auction_heiress_02", "auction_heiress_03", "auction_heiress_04", "auction_heiress_05"],
		"goldmine": ["auction_heiress_06", "auction_heiress_07", "auction_heiress_08"],
	},
	"auction_bankerwife": {
		"generic": ["auction_bankerwife_01", "auction_bankerwife_02", "auction_bankerwife_03", "auction_bankerwife_04", "auction_bankerwife_05", "auction_bankerwife_06"],
		"goldmine": ["auction_bankerwife_07", "auction_bankerwife_08"],
	},
	"auction_widow": {
		"generic": ["auction_widow_01", "auction_widow_02", "auction_widow_03", "auction_widow_04", "auction_widow_05"],
		"goldmine": ["auction_widow_06", "auction_widow_07", "auction_widow_08"],
	},
}

## Gate-readable log: {at, id, speaker, bucket, knot, ducked}, newest last, capped like voice_log.
var chatter_log: Array = []
var seed_value: int = DEFAULT_SEED
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _entries: Array = []
var _knots: Dictionary = {}
var _bags: Dictionary = {}
var _bucket_deck: Array = []
var _bucket_at: int = 0
var _speaker_last_at: Dictionary = {}
var _t: float = 0.0
var _acc: float = 0.0
var _hold_until: float = 0.0
var _busy_until: float = 0.0
var _next_line_at: float = 0.0
var _active: Dictionary = {}
var _last_line_id: String = ""
var _last_bucket: String = ""
var _prev_knot: String = ""
var _lines_played: int = 0
var _goldmine_played: int = 0
var _exchange_seq: int = 0
var _started: bool = false
var _talk_left_now: float = 0.0


## Attach one positional voice player to each new chatter person and build the knots/bags. Deterministic for a fixed seed.
func setup(people: Array, p_seed: int = 0) -> void:
	for c in get_children():
		c.queue_free()
	_entries.clear()
	_knots.clear()
	_bags.clear()
	_bucket_deck.clear()
	_speaker_last_at.clear()
	chatter_log.clear()
	_active = {}
	_t = 0.0
	_acc = 0.0
	_busy_until = 0.0
	_next_line_at = 0.0
	_hold_until = 0.7
	_lines_played = 0
	_goldmine_played = 0
	_exchange_seq = 0
	_last_line_id = ""
	_last_bucket = ""
	_prev_knot = ""
	_bucket_at = 0
	_talk_left_now = 0.0
	rng.seed = p_seed if p_seed != 0 else seed_value
	for f in people:
		if not is_instance_valid(f) or not (f is Ep2TownFolk):
			continue
		var folk: Ep2TownFolk = f
		var slot: String = str(folk.get_meta("chatter_slot", ""))
		if slot == "" or not LINES.has(slot):
			continue
		var player := AudioStreamPlayer3D.new()
		player.name = "ChatterVoice"
		player.bus = "SFX"
		player.unit_size = VOICE_UNIT
		player.max_db = VOICE_MAX_DB
		player.max_distance = 34.0
		player.volume_db = VOICE_DB
		player.position = Vector3(0.0, folk.height_m * 0.92, 0.0)
		folk.add_child(player)
		var e: Dictionary = {
			"folk": folk, "slot": slot, "knot": str(folk.get_meta("chatter_knot", "")),
			"player": player, "home_facing": folk.facing,
			"base_clip": str(folk.get_meta("chatter_base_clip", "Idle")),
		}
		_entries.append(e)
		if not _knots.has(e["knot"]):
			_knots[e["knot"]] = {"members": [], "next_at": rng.randf_range(0.2, 1.3)}
		(_knots[e["knot"]]["members"] as Array).append(_entries.size() - 1)
		if not _speaker_last_at.has(slot):
			_speaker_last_at[slot] = -999.0
	var off: int = rng.randi_range(0, BUCKET_PATTERN.size() - 1)
	for i in BUCKET_PATTERN.size():
		_bucket_deck.append(BUCKET_PATTERN[(i + off) % BUCKET_PATTERN.size()])
	_started = true


## Frame update, called from Ep2AuctionHouse.tick so real play and headless tests follow the same clock. Decisions run at 10 Hz.
func tick(delta: float, player_pos: Vector3) -> void:
	if not _started:
		return
	_t += delta
	_acc += delta
	if _acc < TICK_DT:
		return
	_acc = 0.0
	var house: Node = get_parent()
	if house == null:
		return
	var phase: String = str(house.get("phase")) if house.get("phase") != null else ""
	_talk_left_now = float(house.get("_talk_left")) if house.get("_talk_left") != null else 0.0
	var allowed: bool = phase in ALLOWED_PHASES
	var player_in: bool = house.has_method("inside") and bool(house.call("inside", player_pos)) and player_pos.z > Ep2AuctionHouse.Z0 + 1.0
	if not allowed or not player_in:
		# panic phases own the crowd's pose (Alert, facing Jack): never fight _flee/_set_phase
		_cancel_active(not (phase in ["steal", "flee", "left"]))
		return
	if not _active.is_empty():
		_tick_active(player_pos)
		return
	if _t < _hold_until or _t < _busy_until:
		return
	_try_start_exchange(player_pos)


func _tick_active(player_pos: Vector3) -> void:
	var end_at: float = float(_active.get("end_at", -1.0))
	if end_at >= 0.0:
		if _t >= end_at:
			_finish_exchange()
			return
		return
	if _t < _next_line_at or _t < _busy_until:
		return
	_play_next(player_pos)


func _try_start_exchange(player_pos: Vector3) -> void:
	var ready_knots: Array = []
	for knot_id in _knots:
		var k: Dictionary = _knots[knot_id]
		if _t < float(k["next_at"]):
			continue
		if not _members_clear(k["members"] as Array):
			continue
		if _eligible_members(str(knot_id), player_pos, _talk_left_now).size() < 2:
			continue
		ready_knots.append(str(knot_id))
	if ready_knots.is_empty():
		return
	ready_knots.sort()
	var pick: String = ready_knots[rng.randi_range(0, ready_knots.size() - 1)]
	if pick == _prev_knot and ready_knots.size() > 1:
		pick = ready_knots[(ready_knots.find(pick) + 1) % ready_knots.size()]
	var queue: Array = _exchange_plan(pick, player_pos, _talk_left_now)
	if queue.is_empty():
		return
	_prev_knot = pick
	var k2: Dictionary = _knots[pick]
	k2["next_at"] = _t + rng.randf_range(KNOT_REST_MIN, KNOT_REST_MAX)
	_exchange_seq += 1
	_active = {
		"knot": pick, "members": k2["members"], "queue": queue, "pos": 0,
		"end_at": -1.0, "started_at": _t, "seq": _exchange_seq,
	}
	_play_next(player_pos)


func _members_clear(members: Array) -> bool:
	for mi in members:
		var e: Dictionary = _entries[int(mi)]
		var folk: Ep2TownFolk = e["folk"]
		if folk == null or not is_instance_valid(folk) or folk.dead:
			return false
	return true


## Side-effect-free eligibility: members of a knot who are alive, in reach, off the 18 s repeat guard, allowed under a scripted line.
func _eligible_members(knot_id: String, player_pos: Vector3, talk_left: float) -> Array:
	var eligible: Array = []
	for mi in _knots[knot_id]["members"]:
		var e: Dictionary = _entries[int(mi)]
		var folk: Ep2TownFolk = e["folk"]
		if folk == null or not is_instance_valid(folk) or folk.dead:
			continue
		if folk.position.distance_to(player_pos) > TALK_REACH:
			continue
		var slot: String = str(e["slot"])
		if _t - float(_speaker_last_at.get(slot, -999.0)) < SPEAKER_REPEAT_S:
			continue
		if talk_left > 0.05 and _stage_distance(folk.position) <= STAGE_FAR_M:
			continue
		if not _slot_has_ready(slot):
			continue
		eligible.append(int(mi))
	return eligible


func _slot_has_ready(slot: String) -> bool:
	if not LINES.has(slot):
		return false
	for b in ["generic", "goldmine"]:
		for id in LINES[slot][b]:
			if Ep2TownVoiceBank.stream(str(id)) != null:
				return true
	return false


## Plan a 2-3 line exchange among distinct slots in a knot (2 lines for pairs, 3 for trios; each speaker once).
func _exchange_plan(knot_id: String, player_pos: Vector3, talk_left: float) -> Array:
	var eligible: Array = _eligible_members(knot_id, player_pos, talk_left)
	if eligible.size() < 2:
		return []
	# shuffle a copy with our seeded rng
	for i in range(eligible.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = eligible[i]
		eligible[i] = eligible[j]
		eligible[j] = tmp
	var want: int = 3 if (eligible.size() >= 3 and rng.randf() < 0.72) else 2
	want = mini(want, eligible.size())
	var queue: Array = []
	var used_slots: Dictionary = {}
	for mi in eligible:
		if queue.size() >= want:
			break
		var e2: Dictionary = _entries[mi]
		var slot2: String = str(e2["slot"])
		if used_slots.has(slot2):
			continue
		# far-from-stage rule while the auctioneer / Jack is speaking
		if talk_left > 0.05 and _stage_distance((e2["folk"] as Node3D).position) <= STAGE_FAR_M:
			continue
		var bucket: String = _next_bucket()
		var id: String = _draw_line(slot2, bucket)
		var actual_bucket: String = bucket
		if id == "":
			actual_bucket = "generic" if bucket == "goldmine" else "goldmine"
			id = _draw_line(slot2, actual_bucket)
		if id == "":
			# put the bucket back so the deck keeps its share
			_bucket_at -= 1
			continue
		if actual_bucket != bucket:
			_bucket_at -= 1
		used_slots[slot2] = true
		queue.append({"idx": mi, "slot": slot2, "id": id, "bucket": actual_bucket})
	if queue.size() < 2:
		return []
	return queue


func _next_bucket() -> String:
	for i in range(_bucket_deck.size() + 1):
		var b: String = str(_bucket_deck[_bucket_at % _bucket_deck.size()])
		_bucket_at += 1
		if b == "goldmine" and _last_bucket == "goldmine":
			continue
		return b
	return "generic"


func _draw_line(slot: String, bucket: String) -> String:
	if not LINES.has(slot) or not (LINES[slot] as Dictionary).has(bucket):
		return ""
	var key: String = slot + ":" + bucket
	var refilled: int = 0
	while refilled < 3:
		if not _bags.has(key) or (_bags[key] as Array).is_empty():
			var fresh: Array = (LINES[slot][bucket] as Array).duplicate()
			for i in range(fresh.size() - 1, 0, -1):
				var j: int = rng.randi_range(0, i)
				var tmp: String = str(fresh[i])
				fresh[i] = fresh[j]
				fresh[j] = tmp
			_bags[key] = fresh
			refilled += 1
		var bag: Array = _bags[key]
		var pick: int = -1
		for i in range(bag.size() - 1, -1, -1):
			var id: String = str(bag[i])
			if id == _last_line_id:
				continue
			if Ep2TownVoiceBank.stream(id) == null:
				bag.remove_at(i)
				continue
			pick = i
			break
		if pick >= 0:
			var chosen: String = str(bag[pick])
			bag.remove_at(pick)
			return chosen
		if bag.is_empty():
			continue
		return ""
	return ""


func _play_next(player_pos: Vector3) -> void:
	var queue: Array = _active["queue"]
	var pos: int = int(_active["pos"])
	if pos >= queue.size():
		_finish_exchange()
		return
	var step: Dictionary = queue[pos]
	var e: Dictionary = _entries[int(step["idx"])]
	var folk: Ep2TownFolk = e["folk"]
	if folk == null or not is_instance_valid(folk) or folk.dead:
		_cancel_active(true)
		return
	if folk.position.distance_to(player_pos) > TALK_REACH:
		_cancel_active(true)
		return
	var under_call: bool = _talk_left_now > 0.05
	if under_call and _stage_distance(folk.position) <= STAGE_FAR_M:
		return                                        # wait: not a far-from-stage speaker while the auctioneer talks
	var take: AudioStream = Ep2TownVoiceBank.stream(str(step["id"]))
	if take == null:
		_cancel_active(true)
		return
	# conversation facing: speaker turns to the next/other member, listeners turn to the speaker and listen
	var partner: Ep2TownFolk = null
	for mi in _active["members"]:
		var pe: Dictionary = _entries[int(mi)]
		var pf: Ep2TownFolk = pe["folk"]
		if pf != null and is_instance_valid(pf) and not pf.dead and pf != folk:
			partner = pf
			break
	for mi in _active["members"]:
		var le: Dictionary = _entries[int(mi)]
		var lf: Ep2TownFolk = le["folk"]
		if lf == null or not is_instance_valid(lf) or lf.dead:
			continue
		if lf == folk:
			if partner != null:
				lf.face_point(partner.position)
			lf.hold_clip("Talk")
		else:
			lf.face_point(folk.position)
			lf.hold_clip("Idle")
	var pl: AudioStreamPlayer3D = e["player"]
	pl.volume_db = VOICE_FAR_DB if under_call else VOICE_DB
	Ep2Speech.play_3d(pl, take, folk.position.distance_to(player_pos), TALK_REACH, DUCK_DB)
	var id: String = str(step["id"])
	var bucket: String = str(step["bucket"])
	var knot_id: String = str(_active["knot"])
	chatter_log.append({"at": _t, "id": id, "speaker": str(step["slot"]), "bucket": bucket, "knot": knot_id,
		"ducked": under_call, "volume_db": pl.volume_db, "talk_left": _talk_left_now, "who": folk.name,
		"exchange": int(_active.get("seq", 0))})
	while chatter_log.size() > LOG_CAP:
		chatter_log.pop_front()
	_speaker_last_at[str(step["slot"])] = _t
	_last_line_id = id
	_last_bucket = bucket
	_lines_played += 1
	if bucket == "goldmine":
		_goldmine_played += 1
	_busy_until = _t + take.get_length() + Ep2Speech.GAP
	_next_line_at = _busy_until + rng.randf_range(LINE_GAP_MIN, LINE_GAP_MAX)
	_active["pos"] = pos + 1
	if pos + 1 >= queue.size():
		_active["end_at"] = _busy_until


func _finish_exchange() -> void:
	var end_at: float = float(_active.get("end_at", _t))
	_restore_members(_active.get("members", []))
	_active = {}
	_hold_until = end_at + rng.randf_range(HOLD_EXTRA_MIN, HOLD_EXTRA_MAX)


func _cancel_active(restore: bool) -> void:
	if _active.is_empty():
		return
	for e in _entries:
		var pl: AudioStreamPlayer3D = e["player"]
		if pl != null and is_instance_valid(pl) and pl.playing:
			pl.stop()
	if restore:
		_restore_members(_active.get("members", []))
	_active = {}
	_busy_until = _t
	_hold_until = maxf(_hold_until, _t + 0.3)


func _restore_members(members: Array) -> void:
	for mi in members:
		var e: Dictionary = _entries[int(mi)]
		var folk: Ep2TownFolk = e["folk"]
		if folk == null or not is_instance_valid(folk) or folk.dead:
			continue
		folk.face_yaw(float(e["home_facing"]))
		folk.hold_clip(str(e["base_clip"]))


func _stage_distance(p: Vector3) -> float:
	var x0: float = -Ep2AuctionHouse.STAGE_X
	var x1: float = Ep2AuctionHouse.STAGE_X
	var z0: float = Ep2AuctionHouse.STAGE_Z0
	var z1: float = Ep2AuctionHouse.STAGE_Z1
	var dx: float = maxf(maxf(x0 - p.x, p.x - x1), 0.0)
	var dz: float = maxf(maxf(z0 - p.z, p.z - z1), 0.0)
	return sqrt(dx * dx + dz * dz)


## Test/telemetry helpers.
func chatter_players() -> Array:
	var out: Array = []
	for e in _entries:
		out.append(e["player"])
	return out


func active_slots() -> Array:
	var seen: Dictionary = {}
	var out: Array = []
	for e in _entries:
		var s: String = str(e["slot"])
		if not seen.has(s):
			seen[s] = true
			out.append(s)
	return out


func goldmine_share() -> float:
	return float(_goldmine_played) / float(_lines_played) if _lines_played > 0 else 0.0
