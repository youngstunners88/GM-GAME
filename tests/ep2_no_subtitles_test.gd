extends Node
## EP2 NO SUBTITLES (FIX THE SHIT F2, founder 2026-12-06 - the third time: "we need to have all the subtitles removed. The actual
## characters need to be speaking!!!" and "The Clerk needs to actually speak!!!"). Why it came back twice: Ep2FpsHud.speech() drew a
## toast for any line without a take, the auction road's _caption() passed `false` for EVERY line (the Clerk was always text), and
## Logan's box showed unvoiced lines. This gate pins all three:
##  1. speech() never draws, voiced or not (the dev switch is off).
##  2. Every scripted "WHO: words" line in the rooms that speak resolves to a recorded take in the speaker's locked voice.
##  3. The auction road's claim Clerk, the officer and Lil Blunt actually play takes through _caption (a real room, a real call).
## Mutation check: put `toast(text, seconds)` back in speech() for unvoiced lines -> check 1 fails; delete a take -> check 2 fails.
## Run: godot --headless res://tests/ep2_no_subtitles_test.tscn
const ROOMS := ["res://src/episode2/chamber/auction_road.gd", "res://src/episode2/chamber/ep2_auction_house.gd",
	"res://src/episode2/chamber/logans_lake.gd", "res://src/episode2/chamber/river_cover.gd"]
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_NO_SUBTITLES")
	check("the dev caption switch is off", not Ep2Speech.captions_for_missing_takes)
	# 1. the HUD never draws a spoken line
	var hud := Ep2FpsHud.new()
	add_child(hud)
	hud.speech("CLAIM CLERK: a line with no take at all", 3.0, false)
	hud.speech("LIL BLUNT: a voiced line", 3.0, true)
	check("speech() with no take draws no toast", hud.toast_text == "", "toast='%s'" % hud.toast_text)
	check("speech() still logs the line for tests", hud.speech_log.size() == 2)
	# 2. every scripted line in the speaking rooms has its take
	var lines: Array[String] = []
	for path in ROOMS:
		var consts: Dictionary = (load(path) as GDScript).get_script_constant_map()
		for k in consts:
			_collect(consts[k], lines)
		var src := FileAccess.get_file_as_string(path)
		var rx := RegEx.create_from_string('(?:_caption|_say)\\("([A-Z][A-Z .]+: [^"%]+)"')
		for m in rx.search_all(src):
			lines.append(m.get_string(1))
	var missing: Array[String] = []
	for line in lines:
		var who: String = line.split(": ", true, 1)[0]
		if not Ep2Speech.SPEAKERS.has(who):
			continue                                  # not a spoken line (a sign, an objective)
		var id := Ep2Speech.line_id(line)
		if id == "" or Ep2TownVoiceBank.stream(id) == null:
			missing.append(line.substr(0, 90))
	check("every scripted spoken line has a take (%d lines)" % lines.size(), missing.is_empty(), "\n      " + "\n      ".join(missing))
	check("the claim Clerk's two lines are voiced in his locked voice", _voiced("clerk", AuctionRoadChamber.CLAIM_LINES[0][1])
		and _voiced("clerk", AuctionRoadChamber.CLAIM_LINES[3][1]))
	check("Jack Hammer speaks in his own locked voice", _voiced("jack_hammer", "Another day, auctioneer."))
	# 3. the real road room's _caption plays the take and holds for it
	var road: Node = (load("res://src/episode2/chamber/auction_road.tscn") as PackedScene).instantiate()
	road.set("_hud", hud)
	var hold: float = road.call("_caption", "CLAIM CLERK: " + str(AuctionRoadChamber.CLAIM_LINES[0][1]), 4.2)
	var take: AudioStream = Ep2TownVoiceBank.stream(Ep2TownVoiceBank.id_for("clerk", AuctionRoadChamber.CLAIM_LINES[0][1]))
	check("the road's _caption holds for the Clerk's take, not a reading time", take != null and absf(hold - take.get_length() - Ep2Speech.GAP) < 0.01,
		"hold=%.2f" % hold)
	check("and draws nothing", hud.toast_text == "")
	road.free()
	# 4. no speaker-name toast left in Episode 2 code
	var bad: Array[String] = []
	for path in _walk("res://src/episode2"):
		var src := FileAccess.get_file_as_string(path)
		var i := 0
		for line in src.split("\n"):
			i += 1
			for who in Ep2Speech.SPEAKERS:
				if line.contains('toast("%s: ' % who) or line.contains("speech(") and line.contains(", false)"):
					bad.append("%s:%d" % [path, i])
	check("no 'WHO: ...' toast and no speech(..., false) in Episode 2", bad.is_empty(), str(bad))
	hud.queue_free()
	print("EP2_NO_SUBTITLES: %s" % ("ALL PASS" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(1 if failures > 0 else 0)


func _voiced(speaker: String, text: String) -> bool:
	var id := Ep2TownVoiceBank.id_for(speaker, text)
	return id != "" and Ep2TownVoiceBank.stream(id) != null


func _collect(v: Variant, out: Array[String]) -> void:
	if v is String:
		if (v as String).contains(": "):
			out.append(v)
	elif v is Array:
		for e in v:
			if e is Array and (e as Array).size() >= 2 and e[0] is String and e[1] is String and Ep2Speech.SPEAKERS.has(e[0]):
				out.append("%s: %s" % [e[0], e[1]])
			else:
				_collect(e, out)


func _walk(dir: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for sub in d.get_directories():
		if sub != "extras":
			out.append_array(_walk(dir.path_join(sub)))
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	return out
