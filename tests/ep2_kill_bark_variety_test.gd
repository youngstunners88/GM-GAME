extends Node
## KILL-LINE VARIETY (founder 2026-12-06, FIX THE SHIT F14): "little blunt needs to have more variation of phrases that he says
## when he shoots the bears on the ridge and Hammer's men". Before: every bear kill played ep2_vo_bear_down_1, every man kill
## drew a silent "GOT HIM!" toast. Checks the production picker (Ep2Interlude.next_kill_line) and the real recorded takes.
## Run: godot --headless res://tests/ep2_kill_bark_variety_test.tscn
var failed := 0
var checks := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failed += 1
	print(("[PASS] " if ok else "[FAIL] ") + label + ("" if ok or detail == "" else "  -> " + detail))


func _ready() -> void:
	for bear in [true, false]:
		var cat: String = "bear_down" if bear else "man_down"
		var ids: Array = VoiceBank.CATEGORIES.get(cat, {}).get("ids", [])
		check(cat + ": at least 12 lines in the bank", ids.size() >= 12, str(ids.size()))
		var missing: Array = []
		for id in ids:
			if not ResourceLoader.exists(VoiceBank.DIR + str(id) + ".mp3"):
				missing.append(id)
		check(cat + ": every line has a recorded take", missing.is_empty(), str(missing))
		# Three full rounds: every line once per round, never the same line twice in a row (across round boundaries too).
		var heard: Array = []
		for i in ids.size() * 3:
			heard.append(Ep2Interlude.next_kill_line(bear))
		var round_ok := true
		for r in 3:
			var round_ids: Array = heard.slice(r * ids.size(), (r + 1) * ids.size())
			for id in ids:
				if not round_ids.has(id): round_ok = false
		check(cat + ": each round plays every line once", round_ok)
		var repeat_at := -1
		for i in range(1, heard.size()):
			if heard[i] == heard[i - 1]: repeat_at = i
		check(cat + ": never the same line twice in a row", repeat_at == -1, "at %d" % repeat_at)
	# The kill reaction voices the line, never a text toast (F2: no subtitles).
	var src: String = FileAccess.get_file_as_string("res://src/episode2/chamber/interlude_base.gd")
	check("no 'GOT HIM!' / 'BEAR DOWN!' text toast on a kill", not src.contains("GOT HIM!") and not src.contains("— BEAR DOWN!"))
	check("no fixed ep2_vo_bear_down_1 on a kill", not src.contains("_begin_carry_line(\"ep2_vo_bear_down_1\")"))
	print("%d checks, %d failed" % [checks, failed])
	if failed == 0: print("ALL PASS")
	get_tree().quit(1 if failed > 0 else 0)
