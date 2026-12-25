extends Node
## Rich talks about the Sharps while he goes for it, not after: from the moment Lil Blunt is at the counter the first word comes within one
## line, he names the rifle before the glass moves, there is no silence and never two lines at once, and "Take a look" waits for the rifle.
## Prints EP2_SHARPS_TALK: N checks, M FAIL.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const DT := 1.0 / 30.0
var _checks := 0
var _fails := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	GameManager.personal_armory = {}
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	var clock := [0.0]
	var lines: Array = []                                # [start, end, id]
	c.line_spoken.connect(func(id: String) -> void: lines.append([clock[0], clock[0] + Ep2TownVoiceBank.seconds(id), id]))
	var counter: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Armory", Vector3(0.0, 0.0, -1.6))
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	var intro: Ep2ArmoryIntro = c.get_intro()
	var at_counter := -1.0
	var lid_t := -1.0
	var in_hand_t := -1.0
	while clock[0] < 90.0 and intro.stage != Ep2ArmoryIntro.Stage.SHARPS_BACK:
		if clock[0] >= 1.0 and at_counter < 0.0:
			c._player_pos = counter
			at_counter = clock[0]
		c.step(DT)
		await get_tree().process_frame
		clock[0] += DT
		if lid_t < 0.0 and c._case.lid_angle > 0.001:
			lid_t = clock[0]
		if in_hand_t < 0.0 and c.get_rich().held_prop("Sharps") != null:
			in_hand_t = clock[0]
	var talk: Array = []
	for i in Ep2ArmoryIntro.SHARPS_LINES.size():
		var who: String = "rich" if Ep2ArmoryIntro.SHARPS_LINES[i][0] == "RICH" else "utah"
		var id: String = Ep2TownVoiceBank.id_for(who, str(Ep2ArmoryIntro.SHARPS_LINES[i][1]).replace("{price}", intro._price_words()))
		for l in lines:
			if l[2] == id: talk.append(l)
	check("all the recorded Sharps lines are said, once each and in order", talk.size() == Ep2ArmoryIntro.SHARPS_LINES.size() and talk == _sorted(talk), "%d of %d" % [talk.size(), Ep2ArmoryIntro.SHARPS_LINES.size()])
	if talk.size() < 5:
		_end()
		return
	var longest := 0.0
	for id in ["town_trade_00", "town_trade_01", "town_trade_02", "town_trade_03"]:
		longest = maxf(longest, Ep2TownVoiceBank.seconds(id))
	check("he starts on the Sharps within one line of Lil Blunt reaching the counter", talk[0][0] - at_counter <= longest + 0.5, "%.1f s" % (talk[0][0] - at_counter))
	check("he names the rifle before the glass opens", lid_t > 0.0 and talk[1][0] < lid_t, "named at %.1f s, glass moves at %.1f s" % [talk[1][0], lid_t])
	check("\"Take a look\" comes once it is in his hands", in_hand_t > 0.0 and talk[4][0] >= in_hand_t, "said %.1f s, in hand %.1f s" % [talk[4][0], in_hand_t])
	var gap := 0.0
	var overlap := 0.0
	for i in range(1, lines.size()):
		overlap = maxf(overlap, lines[i - 1][1] - lines[i][0])
		if lines[i][0] >= at_counter and lines[i][0] <= talk[-1][0]:
			gap = maxf(gap, lines[i][0] - lines[i - 1][1])
	check("no silence longer than 1.5 s from the counter to the last line", gap <= 1.5, "%.1f s" % gap)
	check("never two lines at once", overlap <= 0.15, "%.2f s" % overlap)
	_end()


func _sorted(a: Array) -> Array:
	var b: Array = a.duplicate()
	b.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return b


func _end() -> void:
	print("EP2_SHARPS_TALK: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
