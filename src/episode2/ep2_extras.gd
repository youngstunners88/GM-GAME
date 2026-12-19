class_name Ep2Extras
extends RefCounted
## EPISODE 2 EXTRAS, STREAMED (founder 2026-10-19: "Stream Episode 2 extras").
##
## The web build has a hard 190 MiB gate on index.pck (itch rejects any file over 200 MB). New Episode 2 art that does not fit -
## the two-storey Armory, the founder's Tripo Rich and Utah with their mocap clips - lives under res://src/episode2/extras/.
## CI leaves that folder OUT of index.pck and packs it into a second file, ep2_extras.pck, deployed next to it
## (tools/ep2_extras/pack_extras.gd). When Episode 2 starts, the web build downloads that pack into user:// and mounts it with
## ProjectSettings.load_resource_pack; from then on ResourceLoader.exists() finds the extras like any other resource.
##
## Rules: callers ALWAYS check `has(path)` and keep their old asset as the fallback, so a slow or failed download only means the
## old Armory / old Rich and Utah are shown - never a missing building. In the editor, tests and a desktop run the files are on
## disk (has() is true at once, nothing downloads).

const PACK := "ep2_extras.pck"
## In MEMORY only, never under user:// (mobile sprint 2026-11-11). user:// is mirrored to IndexedDB on the web: the first save after the
## pack landed copied all 198 MB into the browser's storage (a long stall at a Save, and a quota failure on phones, iOS Safari above
## all). Nothing ever read that copy back - every run fetches the pack again (the browser's HTTP cache serves a repeat) - so it lives
## in the engine's plain in-memory /tmp.
const LOCAL := "/tmp/ep2_extras.pck"
const ARMORY := "res://src/episode2/extras/armory/armory2.glb"
const BORCHARDT_GUN := "res://src/episode2/extras/armory/borchardt_c93.glb"   # gun only (Meshy image-to-3D of the founder's C93 reference): the stranger's, in the draw
## The trade counter's display pieces (founder 2026-11-03, tools/ep2_forge/meshy_prop_to_game.py ... solid): his gun-only and in-hand models and the Shipment crate.
const SHOWCASE_DIR := "res://src/episode2/extras/armory/showcase/"
const SHIPMENT := "res://src/episode2/extras/armory/showcase/shipment.glb"
## The founder's guns cut to a rack budget, geometry only (tools/ep2_blender/build_rack_guns.py): Ep2ArmoryRacks stocks both floors with them.
const RACK_GUNS := "res://src/episode2/extras/armory/rack_guns.glb"
const GUN_HAND := "res://src/episode2/extras/armory/lil_blunt_gun_hand.glb"   # the Golden Remington's glove, bracer and arm with the gun taken away (tools/ep2_forge/founder_gun_hand.py)
const SHARPS_SCOPED := "res://src/episode2/extras/armory/sharps_scoped.glb"   # the founder's Sharps with the telescopic sight, first person (tools/ep2_forge/build_scoped_sharps.py)
const SHARPS_HANDS := "res://src/episode2/extras/armory/sharps_hands.glb"   # Lil Blunt's gloves, cuff and leaf sleeve from the founder's Meshy Sharps, cut to fit the scoped one (tools/ep2_forge/graft_sharps_hands.py)
const SHARPS := "res://src/episode2/extras/armory/sharps_1874.glb"        # Rich's Sharps Model 1874 Buffalo Gun (case, hand, the long rifle he sells)
const GATLING := "res://src/episode2/extras/armory/gatling_post.glb"      # the Colt Gatling on its post (NOT FOR SALE) + the firing yard's plates and bale
## The smelter's CAD prop kit (founder 2026-10-25 "not grey primitives"): Colt SAA, kegs, anvil, tongs, ladle, ingot mould, tools, chain, crates (Ep2KitProps).
const SMELTER_KIT := "res://src/episode2/extras/hideout/smelter_kit.glb"
const BOW := "res://src/episode2/extras/bow/founder_bow.glb"            # the founder's Tripo bow (Drive 2026-10-20): riser + Lil Blunt's left arm, flexing limbs, arrow, string hand
## The day-88 river's kit (founder 2026-11-06 "the ridge ... looks very cheap"; Tripo P2): the dock's receiving warehouse, the layered
## sandstone rock (overlooks, cliff, banks, rapids, the cairn) and the overlooks' sandbag cover. RiverCoverChamber keeps its old set without them.
const RIVER_WAREHOUSE := "res://src/episode2/extras/river/dock_warehouse.glb"
const RIVER_ROCK := "res://src/episode2/extras/river/ridge_rock.glb"
# Rich & Utah are the Codex rerig models (2026-12-18). Any re-export must be followed by
# `python3 tools/ep2_forge/glb_double_sided.py <glb>` or FTS7 M5's see-through tears come back
# (ep2_m5_solid_bodies_test catches it).
const RICH := "res://src/episode2/extras/folk/rich_armory2.glb"
const UTAH := "res://src/episode2/extras/folk/utah_armory2.glb"
## The town kit with REAL openings (windows, doors, side windows; 2026-10-19 openings pass): same piece names as town_kit.glb.
const TOWN_KIT := "res://src/episode2/extras/town/town_kit2.glb"
const SALOON_LADDER := "res://src/episode2/extras/town/saloon_ladder.glb"   # the saloon's side ladder up to the balcony (tools/ep2_blender/build_saloon_ladder.py)
## The town's CAD interior furniture (founder 2026-10-25 "more furnished furniture and subtle details"): the saloon's bar, back bar,
## bentwood chairs, tables, piano, chandelier; the certificate office's counter, pigeonholes, desk, stove, safe; clocks, lamps, the jail's
## and the Armory's small things (Ep2KitProps Twn_*, placed by Ep2GoldTown._furnish).
const TOWN_FURNITURE := "res://src/episode2/extras/town/town_furniture.glb"
## The townspeople (Ep2TownPeople), one rigged GLB each.
const PEOPLE_DIR := "res://src/episode2/extras/people/"
## The town Stockpile (east back lot) and the Reserve (under Fort Knox's hill), founder prompt 2026-11-21: the depot model, the kit that
## holds the wheelbarrows and the Reserve, the script that places both, and the depot's workers (MPFB2 folk in extras/folk_mpfb/).
const STOCKPILE := "res://src/episode2/extras/stockpile/stockpile.glb"
const RESERVE := "res://src/episode2/extras/stockpile/stockpile_kit.glb"      # its "Reserve" node
const STOCKPILE_SITE := "res://src/episode2/extras/stockpile/stockpile_site.gd"
const STOCKPILE_WORKERS := "res://src/episode2/extras/stockpile/stockpile_workers.gd"
## The jailhouse (founder lock 2026-10-20): building + cells + nav points, its painted sign, and the accomplice in cell A.
const JAIL := "res://src/episode2/extras/jail/jailhouse.glb"
const JAIL_SIGN := "res://src/episode2/extras/jail/sign_JAIL.png"
const PRISONER := "res://src/episode2/extras/people/prisoner_accomplice.glb"
## Minister Mike Dean rigged on the townfolk skeleton (founder 2026-10-25 post-draw: he runs out in a panic, then kneels and prays by the body).
const MINISTER := "res://src/episode2/extras/people/minister_mike_dean.glb"
## Jack Hammer (Jackson Mccree), the main antagonist: since 2026-10-27 the founder's own Tripo model (Drive "Jack+Hammer.glb"; it
## replaces our 2026-10-21 Hunyuan scan), Mixamo rig, 1.92 m, CMU clips (Idle, Walk, Greet, Point, Talk) + his own Tripo emotes.
const JACK_HAMMER := "res://src/episode2/extras/people/jack_hammer.glb"
## Sheriff James (founder Drive model 2026-10-27: "the new sheriff that needs to replace the current one ... keep the narrative and the
## voice as is"): Mixamo rig, pipe, hat in hand; CMU clips Idle, Walk, Greet, Point, Talk, Counter, CigarPuff (tools/ep2_motion/clips_sheriff_james.json).
const SHERIFF_JAMES := "res://src/episode2/extras/folk/sheriff_james.glb"
## Renegade, the charismatic auctioneer who hosts the auction (founder Drive model 2026-10-27): Mixamo rig, gold suit, pipe;
## CMU clips Idle, Walk, Greet, Point, Talk, Counter (tools/ep2_motion/clips_renegade.json).
const RENEGADE := "res://src/episode2/extras/folk/renegade.glb"
## The auction's new cast (founder 2026-11-16, sheets in design/ep2/auction/cast-references-20261116): two license checkers and a
## five-piece band. Each is used only when its GLB is in the pack; until then the checkers keep their old models and the band stays off.
## Built from PEOPLE_DIR on purpose: scripts/check-ep2-extras-pack.sh requires every literal extras path in this file to be packed.
const CHECKER_A := PEOPLE_DIR + "auction_checker_a.glb"      # the claim wagon's clerk ("Certificate man.jpg")
const CHECKER_B := PEOPLE_DIR + "auction_checker_b.glb"      # the hall's doorman ("Certificate man2.jpg")
const BAND_LEAD := PEOPLE_DIR + "auction_band_lead.glb"      # the woman who sings
const BAND_FIDDLE := PEOPLE_DIR + "auction_band_fiddle.glb"
const BAND_GUITAR := PEOPLE_DIR + "auction_band_guitar.glb"  # plays the banjo
const BAND_BASS := PEOPLE_DIR + "auction_band_bass.glb"
const BAND_HARMONICA := PEOPLE_DIR + "auction_band_harmonica.glb"
## The auction's new rich crowd (founder prompt 2026-12-16): 13 kept supplied GLBs + 7 created characters (3 gold-jewellery men,
## 4 high-class women). Each is its own file; the hall skips any that are not in the streamed pack.
const AUCTION_BARON := PEOPLE_DIR + "auction_baron.glb"
const AUCTION_BANKER := PEOPLE_DIR + "auction_banker.glb"
const AUCTION_MAGNATE := PEOPLE_DIR + "auction_magnate.glb"
const AUCTION_DOWAGER := PEOPLE_DIR + "auction_dowager.glb"
const AUCTION_HEIRESS := PEOPLE_DIR + "auction_heiress.glb"
const AUCTION_BANKERWIFE := PEOPLE_DIR + "auction_bankerwife.glb"
const AUCTION_WIDOW := PEOPLE_DIR + "auction_widow.glb"
const AUCTION_FROCK := PEOPLE_DIR + "auction_frock.glb"
const AUCTION_BROWNVEST := PEOPLE_DIR + "auction_brownvest.glb"
const AUCTION_TANHAT := PEOPLE_DIR + "auction_tanhat.glb"
const AUCTION_BOWLER := PEOPLE_DIR + "auction_bowler.glb"
const AUCTION_GREYWATCH := PEOPLE_DIR + "auction_greywatch.glb"
const AUCTION_GOLDWAISTCOAT := PEOPLE_DIR + "auction_goldwaistcoat.glb"
const AUCTION_TOPHAT := PEOPLE_DIR + "auction_tophat.glb"
const AUCTION_ATTENDEE := PEOPLE_DIR + "auction_attendee.glb"
const AUCTION_BLACKDRESS := PEOPLE_DIR + "auction_blackdress.glb"
const AUCTION_BLUEDRESS := PEOPLE_DIR + "auction_bluedress.glb"
const AUCTION_BROWNDRESS := PEOPLE_DIR + "auction_browndress.glb"
const AUCTION_GREYSUIT := PEOPLE_DIR + "auction_greysuit.glb"
const AUCTION_GOTHIC := PEOPLE_DIR + "auction_gothic.glb"
const AUCTION_CAST := [AUCTION_BARON, AUCTION_BANKER, AUCTION_MAGNATE, AUCTION_DOWAGER, AUCTION_HEIRESS, AUCTION_BANKERWIFE,
	AUCTION_WIDOW, AUCTION_FROCK, AUCTION_BROWNVEST, AUCTION_TANHAT, AUCTION_BOWLER, AUCTION_GREYWATCH, AUCTION_GOLDWAISTCOAT,
	AUCTION_TOPHAT, AUCTION_ATTENDEE, AUCTION_BLACKDRESS, AUCTION_BLUEDRESS, AUCTION_BROWNDRESS, AUCTION_GREYSUIT, AUCTION_GOTHIC]
## The walk-in shops' two keepers (founder fix pack 2026-10-27: "two more shopkeepers (women are fine) behind the counters"): Hunyuan3D-2.1
## scans of SDXL references with a second, sharper head scan (tools/ep2_runpod/hunyuan cast_*.py), rigged on the townfolk skeleton by
## tools/ep2_motion/rig_scan_character.py --skirt (Idle, Greet, Point, Carry, Walk). The General Store's (apron) and the Hotel desk's.
const SHOPKEEPER_GENERAL := "res://src/episode2/extras/people/shopkeeper_general.glb"
const SHOPKEEPER_HOTEL := "res://src/episode2/extras/people/shopkeeper_hotel.glb"
## Canonical founder stable assets stay at their requested town paths, but their
## imported payloads stream with this pack (main-pack headroom is under1MiB).
## Dude's Chill Bud patch, the founder's Meshy plants (2026-11-02; tools/ep2_forge/meshy_prop_to_game.py). The Grove stays at 47k triangles: it is
## thin loose leaves, and every reduction below that shredded it, so it is placed once with a draw distance (Ep2BudPatch.PLANTS).
const PATCH_GROVE := "res://src/episode2/extras/patch/purple_bloom_grove.glb"
const PATCH_FROST := "res://src/episode2/extras/patch/purple_frost.glb"
const PATCH_TREE := "res://src/episode2/extras/patch/purple_bloom_tree.glb"
const PATCH_BUD_ICON := "res://src/episode2/extras/patch/chill_bud.png"
const STABLE_DUDE := "res://src/episode2/assets/town/dude_stable_owner.glb"
const STABLE_ASSISTANT := "res://src/episode2/assets/town/stable_assistant.glb"


static var _state: String = ""            # "" never started, "loading", "ready", "failed"


## True when `path` can be loaded now (on disk in the editor/desktop, or after the web pack mounted).
static func has(path: String) -> bool:
	return ResourceLoader.exists(path)


## "ready" once the pack mounted (or the files are already present), "loading", "failed" or "" (not started).
static func state() -> String:
	if _state == "" and has(ARMORY):
		return "ready"
	return _state


## Retry a failed download at the player's request; retain an already mounted pack.
static func retry(from: Node) -> void:
	if _state != "failed": return
	_state = ""
	start(from)


## Start the background download once, from any node in the tree (Episode 2's entry calls it). No-op off the web or when the
## extras are already loadable.
##
## WHY NOT HTTPRequest (2026-10-19 incident): itch's CDN gzips ep2_extras.pck for browsers and reports the COMPRESSED size as
## Content-Length while the browser hands Godot the decompressed bytes. Godot 4.3's web HTTPClient treats that mismatch as an
## error ("err != 0 && err != 1") and the download "failed (http 200)", so the town never got its new art. The browser's own
## fetch() handles compression correctly, so the bytes come from a literal JS fetch and are written straight into the engine's
## virtual file system (Godot 4.3's public `Engine.copyToFS(path, buffer)` on the page's `engine` object - GodotFS.copy_to_fs makes the
## folder and writes the file) at the real path of
## user://ep2_extras.pck; Godot then mounts that file like any other pack.
static func start(from: Node) -> void:
	if _state != "" or has(ARMORY) or not OS.has_feature("web") or from == null or not from.is_inside_tree():
		return
	_state = "loading"
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	win.set("__ep2x_state", "loading")
	win.set("__ep2x_path", LOCAL)
	win.set("__ep2x_tag", GameManager.BUILD_TAG)       # CI stamps it per build, so a new pack is never served stale
	# Pure literal (security-sentinel INJ-003 form (a)): page base + pack name + the tag read from window, never interpolated.
	JavaScriptBridge.eval("(function(){if(window.__ep2x_abort){window.__ep2x_abort.abort();}var controller=new AbortController();window.__ep2x_abort=controller;var base=window.location.href.substring(0,window.location.href.lastIndexOf('/')+1);fetch(base+'ep2_extras.pck?v='+encodeURIComponent(window.__ep2x_tag),{signal:controller.signal}).then(function(r){if(!r.ok){throw new Error('http '+r.status);}return r.arrayBuffer();}).then(function(b){if(controller.signal.aborted){return;}window.__ep2x_buf=b;window.__ep2x_state='fetched';}).catch(function(e){if(controller.signal.aborted){return;}window.__ep2x_state='failed: '+e;});})();", true)
	_watch(from.get_tree())


## May the fetched pack be written and mounted NOW? Set by Episode 2's entry (false while the cart runs or a film plays). Unset = yes.
static var mount_gate: Callable = Callable()


## Write the fetched bytes into the engine's file system (the stall), free the browser's copy, and report the JS state.
static func _write_fetched() -> String:
	JavaScriptBridge.eval("(function(){try{engine.copyToFS(window.__ep2x_path,window.__ep2x_buf);window.__ep2x_state='ready';}catch(e){window.__ep2x_state='failed: '+e;}window.__ep2x_buf=null;})();", true)
	return str(JavaScriptBridge.eval("window.__ep2x_state", true))


## A safe moment has come (the black after the film): if the pack is fetched and waiting, mount it in this frame.
static func mount_now() -> void:
	if _state != "loading" or not OS.has_feature("web"):
		return
	if str(JavaScriptBridge.eval("window.__ep2x_state", true)) != "fetched":
		return
	var st: String = _write_fetched()
	_state = "ready" if st == "ready" and ProjectSettings.load_resource_pack(LOCAL, false) and has(ARMORY) else "failed"
	print("[EP2] extras ", _state, " (", st, ", mounted at a safe moment)")


## Poll the JS side twice a second until the file is written (or it failed / 5 minutes passed), then mount it.
static func _watch(tree: SceneTree) -> void:
	var waited: float = 0.0
	while waited < 300.0:
		await tree.create_timer(0.5).timeout
		waited += 0.5
		var st: String = str(JavaScriptBridge.eval("window.__ep2x_state", true))
		if st == "loading":
			continue
		if st == "fetched":
			# The bytes are here. Writing 198 MB into the engine's file system and mounting it stops the one thread for about a
			# second on a desktop and five at a phone-class CPU (measured 2026-11-11): never in the runner or under the film.
			if mount_gate.is_valid() and not bool(mount_gate.call()):
				waited = minf(waited, 290.0)       # the download is done: waiting for a safe moment is not a timeout
				continue
			st = _write_fetched()
		if _state != "loading":
			return                                 # mount_now() already did it
		if st == "ready" and ProjectSettings.load_resource_pack(LOCAL, false):
			_state = "ready" if has(ARMORY) else "failed"
		else:
			_state = "failed"
		print("[EP2] extras ", _state, " (", st, ")")
		return
	JavaScriptBridge.eval("if(window.__ep2x_abort){window.__ep2x_abort.abort();}", true)
	_state = "failed"
	print("[EP2] extras failed (timeout)")
