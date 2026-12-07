extends Node
## FIX THE SHIT F5 + F12 gate (founder 2026-12-06): signs fit the world.
##  F12: every auction sign (the hall's header, the second sign under it, the stage header, the posted terms, the XAUT crate, the gate,
##       the claim wagon, the week's pot) is a painted board (Ep2PaintedSign: timber backing, the town painter's board, LIT material),
##       never floating Label3D text. The grounds' tents are tents and the gate is timber, not flat boxes.
##  F5:  the Stockpile header is the town's painted board, and the Tripo shell takes the works' plank grain (its baked atlas read smeared).
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SIGN_WORDS := ["AUCTION", "CLAIM", "POT", "XAUT", "NUMBERS", "STOCKPILE", "LICENSES"]
const KEYS := ["STOCKPILE", "AUCTIONHOUSE", "GOLDRUSH", "THISWEEK", "NOTICE_CLAIM", "XAUT", "AUCTIONGROUNDS", "CLAIMOFFICE", "POT"]
const SOURCES := ["res://src/episode2/chamber/ep2_auction_house.gd", "res://src/episode2/chamber/auction_road.gd",
	"res://src/episode2/extras/auction/heist.gd", "res://src/episode2/extras/stockpile/stockpile_site.gd"]
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _boards(root: Node) -> Dictionary:
	var out: Dictionary = {}
	for n in root.find_children("*", "Node3D", true, false):
		if n.has_meta("ep2_painted_sign"):
			out[str(n.get_meta("ep2_painted_sign"))] = n
	return out


func _sign_labels(root: Node) -> Array:
	var bad: Array = []
	for l in root.find_children("*", "Label3D", true, false):
		var t: String = (l as Label3D).text.to_upper()
		for w in SIGN_WORDS:
			if w in t:
				bad.append(t.replace("\n", " / "))
				break
	return bad


func _ready() -> void:
	var missing: Array = []
	for k in KEYS:
		if not ResourceLoader.exists("res://src/episode2/assets/town/sign_%s.png" % k):
			missing.append(k)
	check("every sign is painted by the town's painter (sign_<KEY>.png)", missing.is_empty(), str(missing))
	# the source: no sign text set on a Label3D anywhere in the auction or the Stockpile (the pot sign is built only in the heist)
	var src_bad: Array = []
	for p in SOURCES:
		var f := FileAccess.open(p, FileAccess.READ)
		var txt: String = f.get_as_text() if f != null else ""
		var lines: PackedStringArray = txt.split("\n")
		for i in lines.size():
			var ln: String = lines[i]
			if ".text = \"" in ln:
				for w in SIGN_WORDS:
					if w in ln.to_upper():
						src_bad.append("%s:%d" % [p.get_file(), i + 1])
						break
	check("no auction or Stockpile sign is a Label3D in the source", src_bad.is_empty(), str(src_bad))
	# F12 on the built road + hall
	var c: AuctionRoadChamber = ROAD.instantiate() as AuctionRoadChamber
	add_child(c)
	c.setup(0, [], 0)
	for i in 3: await get_tree().process_frame
	var b: Dictionary = _boards(c)
	var want: Array = ["AUCTIONHOUSE", "GOLDRUSH", "THISWEEK", "NOTICE_CLAIM", "AUCTIONGROUNDS", "CLAIMOFFICE"]
	var absent: Array = want.filter(func(k): return not b.has(k))
	check("the road and the hall carry painted boards: header, the sign under it, stage, terms, gate, wagon", absent.is_empty(), "missing %s" % str(absent))
	check("...and no floating sign text is left on them", _sign_labels(c).is_empty(), str(_sign_labels(c)))
	var lit: bool = true
	for k in b:
		var face: MeshInstance3D = (b[k] as Node3D).get_node_or_null("Face") as MeshInstance3D
		var m: StandardMaterial3D = face.material_override as StandardMaterial3D if face != null else null
		if m == null or m.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL or m.albedo_texture == null:
			lit = false
		if (b[k] as Node3D).get_node_or_null("Backing") == null:
			lit = false
	check("each board is lit paint on a timber backing (shaded like the wood round it, never unshaded text)", lit)
	var hb: Node3D = b.get("AUCTIONHOUSE")
	check("the facade's boards are lit at dusk by their own lanterns", hb != null and not hb.find_children("*", "OmniLight3D", true, false).is_empty())
	var tents: int = 0
	var gate: Node = c.find_child("AuctionGate", true, false)
	if gate != null:
		for n in gate.get_children():
			if n is MeshInstance3D and (n as MeshInstance3D).mesh is PrismMesh:
				tents += 1
	check("the grounds' tents are ridge tents (4), not flat boxes", tents == 4, str(tents))
	c.queue_free()
	await get_tree().process_frame
	# F5 on the built town
	var town: GoldTownChamber = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.setup(0, [], 0)
	for i in 3: await get_tree().process_frame
	var sp: Node = town.find_child("Stockpile", true, false)
	if sp == null:
		check("the Stockpile is built (extras present)", false)
		_end()
		return
	check("the Stockpile's header is the town's painted board", _boards(sp).has("STOCKPILE"))
	var grained: bool = false
	for mi in sp.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.name != "Stockpile_Shell" or m.mesh == null:
			continue
		var o := m.get_surface_override_material(0) as StandardMaterial3D
		grained = o != null and o.detail_enabled and o.detail_albedo != null and o.detail_albedo.resource_path == Ep2GoldTown.PLANK_TEX \
			and o.uv2_triplanar
	check("the Tripo shell takes the works' plank grain (PLANK_TEX, triplanar)", grained)
	check("...and no floating sign text at the Stockpile", _sign_labels(sp).is_empty(), str(_sign_labels(sp)))
	_end()


func _end() -> void:
	print("EP2_PAINTED_SIGNS: %s" % ("ALL PASS" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(0 if failures == 0 else 1)
