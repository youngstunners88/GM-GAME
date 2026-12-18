extends Node
## FIX THE SHIT 7 M8 (founder 2026-12-18): "The voices of these characters is too soft as the music is overpowering and i want for the
## player not to be able to proceed until they're done talking to Lil Blunt." The auction road room, ridden at full mounted speed (forward
## held every frame, as the interlude's own movement would carry him) into the AUCTION GROUNDS arch:
##  - the horse eases down before the guards (no snap stop) and halts in front of them (~5.6 m);
##  - he never crosses the halt line until the guards' talk is RELEASED, and RELEASED only comes after every line has been said;
##  - while they talk his position moves < 0.3 m, the music is ducked under every line, each voice is near-field;
##  - then he rides on through the arch, and riding back and in again never halts him a second time (the state is the room's);
##  - shoot both guards before the line: no hold at all.
## Mutation (2026-12-18): with the hold removed (APPROACH never halts) the halt / never-crosses / talk-before-pass checks fail.
## Run: godot --headless --path . res://tests/ep2_m8_gate_talk_test.tscn -> "EP2_M8_GATE_TALK: N checks, 0 FAIL"
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const DT := 1.0 / 30.0
var _n := 0
var _fail := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_n += 1
	if not ok:
		_fail += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _room() -> AuctionRoadChamber:
	var r := ROAD.instantiate() as AuctionRoadChamber
	r.handoff = {"road_mounted": true}
	add_child(r)
	r.set_physics_process(false)
	r.bind_armory(Ep2ArmoryState.post_hideout())
	r.setup(0, [], 0)
	r.step(DT)                                       # the road builds its people on its first tick
	return r


## One frame of riding with forward held: the interlude moves him walk_speed along the road, then the room ticks.
func _ride(r: AuctionRoadChamber, dir: float = 1.0) -> void:
	r._player_pos += r._forward * r.walk_speed * DT * dir
	r.step(DT)
	await get_tree().process_frame


func _ready() -> void:
	print("EP2_M8_GATE_TALK")
	var r: AuctionRoadChamber = _room()
	check("the arch guards are standing", r.guards.size() >= 2, str(r.guards.size()))
	r._player_pos = r.at(AuctionRoadChamber.GATE_HALT_S - 40.0)
	r.step(DT)
	var full: float = r.walk_speed
	var eased_at_3m: float = -1.0
	var crossed := false
	var halted_at := Vector3.INF
	var max_drift := 0.0
	var ducked_all := true
	var near_field := true
	var said_before_release: int = -1
	var states: Array = [r.gate_talk]
	for f in 30 * 40:
		await _ride(r)
		var s: float = r.road_s(r._player_pos)
		if eased_at_3m < 0.0 and s >= AuctionRoadChamber.GATE_HALT_S - 3.0:
			eased_at_3m = r.walk_speed
		if r.gate_talk != states[-1]:
			states.append(r.gate_talk)
			if r.gate_talk == AuctionRoadChamber.GateTalk.RELEASED:
				said_before_release = r.gate_said.size()
		if r.gate_talk != AuctionRoadChamber.GateTalk.RELEASED and s > AuctionRoadChamber.GATE_HALT_S + 0.05:
			crossed = true
		if r.gate_talk == AuctionRoadChamber.GateTalk.TALKING:
			if halted_at == Vector3.INF:
				halted_at = r._player_pos
			max_drift = maxf(max_drift, r._player_pos.distance_to(halted_at))
			var voice: Node = null
			for g in r.guards:
				for c in (g as Node).get_children():
					if c is AudioStreamPlayer3D and str(c.name).begins_with("GateVoice"):
						voice = c
						near_field = near_field and (c as AudioStreamPlayer3D).unit_size >= 12.0
			if voice != null and not AudioManager.is_speech_ducking():
				ducked_all = false
		if r.gate_talk == AuctionRoadChamber.GateTalk.RELEASED and s > AuctionRoadChamber.GATE_GUARD_S + 4.0:
			break
	var S := AuctionRoadChamber.GateTalk
	check("the horse eases down before the guards (speed 3 m short %.2f < half of %.2f, never a snap)" % [eased_at_3m, full],
		eased_at_3m > 0.0 and eased_at_3m < full * 0.5)
	check("he is HALTED at the arch, then they TALK, then RELEASED (states %s)" % str(states),
		states == [S.APPROACH, S.HALTED, S.TALKING, S.RELEASED])
	check("he never rides past the halt line before they are done", not crossed)
	var near_m: float = INF
	if halted_at != Vector3.INF:
		for i in 2:
			near_m = minf(near_m, halted_at.distance_to((r.guards[i] as Node3D).position))
	check("halted in front of the guards, close enough to hear them (%.1f m, 4-7)" % near_m, near_m >= 4.0 and near_m <= 7.0)
	check("while they talk he stays put (drift %.3f m < 0.3)" % max_drift, halted_at != Vector3.INF and max_drift < 0.3)
	check("RELEASED only after every line was said (%d of %d)" % [said_before_release, AuctionRoadChamber.GATE_LINES.size()],
		said_before_release == AuctionRoadChamber.GATE_LINES.size())
	check("each line is heard: the music is ducked under it and the voice is near-field", ducked_all and near_field,
		"ducked %s near %s" % [ducked_all, near_field])
	check("then he rides on through the arch at his own speed (%.2f)" % r.walk_speed,
		r.road_s(r._player_pos) > AuctionRoadChamber.GATE_GUARD_S + 4.0 and is_equal_approx(r.walk_speed, full))
	# ride back out and in again: never halted twice
	for f in 30 * 6:
		await _ride(r, -1.0)
	var said: int = r.gate_said.size()
	var again := false
	for f in 30 * 8:
		await _ride(r)
		again = again or r.gate_talk != S.RELEASED
	check("riding back and in again: no second hold, no second talk", not again and r.gate_said.size() == said and
		r.road_s(r._player_pos) > AuctionRoadChamber.GATE_HALT_S + 1.0, str(r.road_s(r._player_pos) - AuctionRoadChamber.GATE_HALT_S))
	r.queue_free()
	await get_tree().process_frame
	# both guards shot before he gets there: nobody to hold him
	var r2: AuctionRoadChamber = _room()
	for row in AuctionRoadChamber.GATE_GUARDS:
		r2._down[str(row[0])] = true
	r2._player_pos = r2.at(AuctionRoadChamber.GATE_HALT_S - 20.0)
	r2.step(DT)
	for f in 30 * 8:
		await _ride(r2)
	check("with both guards down he is never held", r2.road_s(r2._player_pos) > AuctionRoadChamber.GATE_GUARD_S + 2.0 and r2.gate_said.is_empty(),
		str(r2.road_s(r2._player_pos) - AuctionRoadChamber.GATE_HALT_S))
	r2.queue_free()
	print("EP2_M8_GATE_TALK: %d checks, %d FAIL" % [_n, _fail])
	get_tree().quit(1 if _fail > 0 else 0)
