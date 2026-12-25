extends Node
## FIX THE SHIT 7 M5 (founder 2026-12-18): "all of the horses And to some extent the people have transparent spots in them. Fix it with the
## same skill you used to fix the guns in Rich and Utah's." The guns' fix (7b57448b): weld seams before decimating + draw both faces where a
## shell stays open. The horse got the weld (L10, horse.glb 3 open edges; ep2_one_horse_one_world_test keeps it). These bodies are open at
## their source (the Meshy/Tripo originals are torn too), so each one must import DOUBLE-SIDED: a tear then shows the body's own far side,
## never the world behind it. TORN = every horse/donkey/person GLB measured on 2026-12-18 with >= 50 open edges after a positional weld.
## Mutation (2026-12-18): on the files before tools/ep2_forge/glb_double_sided.py, 16 of them imported single-sided -> 16 FAIL.
## Run: godot --headless --path . res://tests/ep2_m5_solid_bodies_test.tscn -> "EP2_M5_SOLID_BODIES: N checks, 0 FAIL"
const TORN := [
	"res://src/episode2/extras/people/hotel_receptionist.glb",
	"res://src/episode2/extras/road_cart/donkey.glb", "res://src/episode2/extras/folk/utah_armory2.glb", "res://src/episode2/extras/road_cart/farmer.glb",
	"res://src/episode2/assets/town/cowboy.glb", "res://src/episode2/assets/town/dude_stable_owner.glb", "res://src/episode2/assets/town/cowboy_duel.glb",
	"res://src/episode2/extras/lake/logan.glb", "res://src/episode2/extras/people/previous_sheriff/sheriff_walk.glb",
	"res://src/episode2/extras/people/minister_mike_dean.glb", "res://src/episode2/extras/people/hotel_daisy.glb", "res://src/episode2/assets/town/donkey_cart.glb",
	"res://src/episode2/extras/people/hotel_scarlett.glb", "res://src/episode2/extras/people/auction_gothic.glb", "res://src/episode2/extras/folk_mpfb/au_matron.glb",
	"res://src/episode2/extras/river_assets/hammer_rifleman.glb", "res://src/episode2/extras/folk/sheriff_james.glb", "res://src/episode2/extras/people/auction_baron.glb",
	"res://src/episode2/extras/people/auction_brownvest.glb", "res://src/episode2/extras/people/auction_widow.glb", "res://src/episode2/extras/folk_mpfb/au_lady.glb",
	"res://src/episode2/extras/people/auction_dowager.glb", "res://src/episode2/extras/people/auction_banker.glb", "res://src/episode2/extras/folk/rich_armory2.glb",
	"res://src/episode2/assets/town/rich_armory.glb", "res://src/episode2/extras/people/auction_magnate.glb", "res://src/episode2/extras/folk/renegade.glb",
	"res://src/episode2/extras/people/auction_heiress.glb", "res://src/episode2/assets/town/utah_armory.glb", "res://src/episode2/extras/people/townswoman_dressmaker.glb",
	"res://src/episode2/extras/people/auction_bankerwife.glb", "res://src/episode2/extras/people/jack_hammer.glb", "res://src/episode2/extras/people/townsgirl_bob.glb",
	"res://src/episode2/extras/people/shopkeeper_hotel.glb", "res://src/episode2/extras/people/auction_attendee.glb", "res://src/episode2/extras/stockpile/crew/crew_breaker.glb",
	"res://src/episode2/extras/stockpile/crew/crew_hauler.glb", "res://src/episode2/extras/people/shopkeeper_general.glb", "res://src/episode2/extras/people/townswoman_grandma.glb",
	"res://src/episode2/extras/stockpile/crew/crew_carrier.glb", "res://src/episode2/extras/people/hammer_tommy_b.glb", "res://src/episode2/extras/people/auction_goldwaistcoat.glb",
	"res://src/episode2/extras/folk_mpfb/au_elder.glb", "res://src/episode2/extras/people/auction_tophat.glb", "res://src/episode2/extras/stockpile/crew/crew_weighmaster.glb", "res://src/episode2/extras/people/auction_guest_youth.glb",
	"res://src/episode2/extras/folk_mpfb/au_bidder.glb", "res://src/episode2/extras/people/townsgirl_braided.glb",
	"res://src/episode2/extras/folk_mpfb/au_youth.glb", "res://src/episode2/extras/people/auction_greywatch.glb", "res://src/episode2/extras/people/townswoman_lady.glb",
	"res://src/episode2/extras/people/hammer_tommy_a.glb", "res://src/episode2/extras/people/auction_frock.glb", "res://src/episode2/extras/people/auction_greysuit.glb",
	"res://src/episode2/extras/people/townsman_youth.glb", "res://src/episode2/extras/people/townswoman_grandmother.glb", "res://src/episode2/extras/people/auction_bowler.glb",
	"res://src/episode2/extras/people/auction_blackdress.glb", "res://src/episode2/extras/people/townsboy.glb", "res://src/episode2/extras/people/auction_bluedress.glb",
	"res://src/episode2/extras/people/auction_tanhat.glb", "res://src/episode2/extras/people/auction_browndress.glb", "res://src/episode2/extras/people/hammer_tommy_gold.glb",
]
var _n := 0
var _fail := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_n += 1
	if not ok:
		_fail += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	print("EP2 M5 solid bodies")
	for p in TORN:
		if not ResourceLoader.exists(p):
			check(p.get_file() + " is in the build", false)
			continue
		var n: Node = (load(p) as PackedScene).instantiate()
		var single: int = 0
		var all: int = 0
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			if mesh == null:
				continue
			for si in mesh.get_surface_count():
				var m := (mi as MeshInstance3D).get_active_material(si) as BaseMaterial3D
				all += 1
				if m != null and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and m.cull_mode != BaseMaterial3D.CULL_DISABLED:
					single += 1
		check("%s draws both faces (no see-through tears)" % p.get_file(), all > 0 and single == 0, "%d/%d single-sided" % [single, all])
		n.free()
	print("EP2_M5_SOLID_BODIES: %d checks, %d FAIL" % [_n, _fail])
	get_tree().quit(0 if _fail == 0 else 1)
