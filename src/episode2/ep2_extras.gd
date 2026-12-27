class_name Ep2Extras
extends RefCounted

const PACK := "ep2_extras.pck"
const LOCAL := "/tmp/ep2_extras.pck"
const ARMORY := "res://src/episode2/extras/armory/armory2.glb"
const BORCHARDT_GUN := "res://src/episode2/extras/armory/borchardt_c93.glb"
const SHOWCASE_DIR := "res://src/episode2/extras/armory/showcase/"
const SHIPMENT := "res://src/episode2/extras/armory/showcase/shipment.glb"
const RACK_GUNS := "res://src/episode2/extras/armory/rack_guns.glb"
const GUN_HAND := "res://src/episode2/extras/armory/lil_blunt_gun_hand.glb"   # the Golden Remington's glove, bracer and arm with the gun taken away (tools/ep2_forge/founder_gun_hand.py)
const SHARPS_SCOPED := "res://src/episode2/extras/armory/sharps_scoped.glb"
const SHARPS := "res://src/episode2/extras/armory/sharps_1874.glb"        # Rich's Sharps Model 1874 Buffalo Gun (case, hand, the long rifle he sells)
const GATLING := "res://src/episode2/extras/armory/gatling_post.glb"      # the Colt Gatling on its post (NOT FOR SALE) + the firing yard's plates and bale
const SMELTER_KIT := "res://src/episode2/extras/hideout/smelter_kit.glb"
const BOW := "res://src/episode2/extras/bow/founder_bow.glb"
const RIVER_WAREHOUSE := "res://src/episode2/extras/river/dock_warehouse.glb"
const RIVER_ROCK := "res://src/episode2/extras/river/ridge_rock.glb"
const RICH := "res://src/episode2/extras/folk/rich_armory2.glb"
const UTAH := "res://src/episode2/extras/folk/utah_armory2.glb"
const TOWN_KIT := "res://src/episode2/extras/town/town_kit2.glb"
const SALOON_LADDER := "res://src/episode2/extras/town/saloon_ladder.glb"   # the saloon's side ladder up to the balcony (tools/ep2_blender/build_saloon_ladder.py)
const DARTS_KIT := "res://src/episode2/extras/town/darts/darts_kit.glb"      # the saloon's BONDS dart board, darts, slate and line (tools/ep2_blender/build_darts_kit.py)
const DARTS_ART := "res://src/episode2/extras/town/darts/bonds_dart_board.jpg"
const SHOPS_KIT := "res://src/episode2/extras/town/shops_kit.glb"      # the bathhouse and the assay counter (tools/ep2_cad/bath_assay_cad.py)
const TOWN_FURNITURE := "res://src/episode2/extras/town/town_furniture.glb"
## The townspeople (Ep2TownPeople), one rigged GLB each.
const PEOPLE_DIR := "res://src/episode2/extras/people/"
const STOCKPILE := "res://src/episode2/extras/stockpile/stockpile_depot.glb"
const RESERVE := "res://src/episode2/extras/stockpile/stockpile_kit.glb"      # its "Reserve" node
const STOCKPILE_SITE := "res://src/episode2/extras/stockpile/stockpile_site.gd"
const STOCKPILE_WORKERS := "res://src/episode2/extras/stockpile/stockpile_workers.gd"
const JAIL := "res://src/episode2/extras/jail/jailhouse.glb"
const JAIL_SIGN := "res://src/episode2/extras/jail/sign_JAIL.png"
const PRISONER := "res://src/episode2/extras/people/prisoner_accomplice.glb"
const MINISTER := "res://src/episode2/extras/people/minister_mike_dean.glb"
const JACK_HAMMER := "res://src/episode2/extras/people/jack_hammer.glb"
const RENEGADE := "res://src/episode2/extras/folk/renegade.glb"
const CHECKER_A := PEOPLE_DIR + "auction_checker_a.glb"      # the claim wagon's clerk ("Certificate man.jpg")
const CHECKER_B := PEOPLE_DIR + "auction_checker_b.glb"      # the hall's doorman ("Certificate man2.jpg")
const BAND_LEAD := PEOPLE_DIR + "auction_band_lead.glb"      # the woman who sings
const BAND_FIDDLE := PEOPLE_DIR + "auction_band_fiddle.glb"
const BAND_GUITAR := PEOPLE_DIR + "auction_band_guitar.glb"  # plays the banjo
const BAND_BASS := PEOPLE_DIR + "auction_band_bass.glb"
const BAND_HARMONICA := PEOPLE_DIR + "auction_band_harmonica.glb"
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
const SHOPKEEPER_GENERAL := "res://src/episode2/extras/people/shopkeeper_general.glb"
const SHOPKEEPER_HOTEL := "res://src/episode2/extras/people/shopkeeper_hotel.glb"
const PATCH_GROVE := "res://src/episode2/extras/patch/purple_bloom_grove.glb"
const PATCH_FROST := "res://src/episode2/extras/patch/purple_frost.glb"
const PATCH_TREE := "res://src/episode2/extras/patch/purple_bloom_tree.glb"
const PATCH_BUD_ICON := "res://src/episode2/extras/patch/chill_bud.png"
const STABLE_DUDE := "res://src/episode2/assets/town/dude_stable_owner.glb"
const STABLE_ASSISTANT := "res://src/episode2/assets/town/stable_assistant.glb"


static var _state: String = ""            # "" never started, "loading", "ready", "failed"


## True when `path` can be loaded now (on disk in the editor/desktop, or after the web pack mounted).
## The auction doorman: the streamed checker, or a townsman (a file name in the town's people folder) without the pack.
static func doorman_model() -> String:
	return CHECKER_B if ResourceLoader.exists(CHECKER_B) else "townsman_rancher"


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
