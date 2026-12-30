extends Node
var checks := 0
var failed := 0
func check(label: String,ok: bool) -> void:
	checks+=1
	if not ok:failed+=1
	print("[PASS] "+label if ok else "[FAIL] "+label)
func _ready() -> void:
	var save_guard: RefCounted=preload("res://tests/ep2_save_guard.gd").new()
	process_mode=Node.PROCESS_MODE_ALWAYS
	GameManager.town_people_state={}
	var session:=Ep2SessionRoot.new()
	add_child(session)
	session.set_process(false)
	session.set_physics_process(false)
	var woods: WoodsQuadChamber=load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	session.add_child(woods)
	woods.setup()
	woods.set_physics_process(false)
	woods._cart_state=3
	woods._tick_cart(.25)
	var original: Ep2RoadCart=woods.get_cart_node()
	var driver: Node3D=original._farmer
	var start_distance: float=original.distance_m
	session._active=woods
	session._mode=session.Mode.CHAMBER
	session._chain_id="gold_town"
	session._enter_chamber_chained(0)
	session.set_process(false)
	session.set_physics_process(false)
	var town: GoldTownChamber=session._active
	town.set_physics_process(false)
	var trip: Ep2FarmerTrip=session.farmer_trip
	check("the actual road cart transfers into town",trip.cart==original and original.get_parent()==town._visuals)
	check("the original farmer rig and rolling phase survive",original._farmer==driver and is_equal_approx(original.distance_m,start_distance))
	check("parked woods gives the continuing trip one simulation owner",woods._cart_external and woods.get_parent() is SubViewport)
	var before: Vector3=original.position
	trip.tick(session,.25)
	check("the farmer continues moving while the player is in town",original.position.distance_to(before)>.5)
	# 2026-11-19: the town's rounds used to pass through the donkey. They land in it now; it startles and the trip goes on
	var body: Vector3=original.global_transform*Vector3(0,.95,1.55)
	var eye: Vector3=body+original.global_transform.basis.x.normalized()*6.0
	var shot: Dictionary=town._law.player_shot(eye,(body-eye).normalized())
	check("a town round at the farmer's donkey lands in it",str(shot.get("kind",""))=="donkey" and original.startles==1 and original.startle_time>=0.0 and town._law.donkey_hits==1)
	check("...without a fine, a death or a stopped trip",is_instance_valid(original) and original.get_parent()==town._visuals and not town._law.pending_fine())
	var travelled: float=original.distance_m
	woods._tick_cart(1)
	check("the old woods cannot advance his wheels a second time",is_equal_approx(original.distance_m,travelled))
	get_tree().paused=true
	before=original.position
	trip.tick(session,1)
	check("Tabs or pause freezes the whole journey",original.position==before and is_equal_approx(original.distance_m,travelled))
	get_tree().paused=false
	var saved: Dictionary=trip.snapshot()
	check("the continuing road route is saved with its actual progress",saved.path.size()>20 and saved.id=="road_farmer" and float(saved.distance)>0)
	var restored:=Ep2FarmerTrip.new()
	restored.enter_town(town,null,saved)
	check("a fresh restore preserves the moving cart's exact survey position",restored.cart.position.distance_to(original.position)<.001)
	check("a fresh restore preserves the donkey and axle distance",absf(restored.cart.distance_m-original.distance_m)<.001)
	restored.worker=town.get_people().people[0]
	restored.parcel.free()
	check("leaving Episode 2 saves the trip when his parcel is already gone",restored.snapshot().get("worker",{}).get("carrying")==false)
	restored.worker=null
	restored.cart.free()
	restored.clear()
	var stages: Dictionary={}
	var clear_of_walls: bool=true
	var clear_of_props: bool=true
	var miner_gap: float=INF
	var own_circles: Array=trip._collision.map(func(row):return row[0])
	var street_props: Array=town._town_col.props.filter(func(p):return not own_circles.has(p))
	var miner_spots: Array=[]
	for row in Ep2BackLotMiners.MINERS:
		miner_spots.append(row["at"])
		if row.has("mound"):miner_spots.append(Vector2(row["mound"].x,row["mound"].z))
	var carrying_save: Dictionary={}
	var carrying_town: Dictionary={}
	var carrying_position: Vector3
	var duel_tested: bool=false
	var duel_safe: bool=false
	var resumed: bool=false
	var parcel: Node3D=trip.parcel
	for i in 12000:
		trip.tick(session,.1)
		stages[trip.phase]=true
		if not duel_tested and trip.phase=="collect":
			duel_tested=true
			town.get_people().set_context("duel")
			for j in 140:
				town.get_people().step(.05,Vector3(50,0,1300))
				trip.tick(session,.05)
				stages[trip.phase]=true
			duel_safe=trip.phase=="collect" and trip.parcel.get_parent()==original and not trip.delivered
			town.get_people().set_context("normal")
			for j in 480:
				town.get_people().step(.05,Vector3(50,0,1300))
				trip.tick(session,.05)
				stages[trip.phase]=true      # the worker may already be standing by the trough: the hand-over can happen in here
			resumed=trip.worker!=null and trip.worker.state not in ["flee","shelter"] and (trip.worker.folk.is_walking() or trip.phase!="collect")
		if carrying_save.is_empty() and trip.phase=="deliver" and trip._inside_store(trip.worker.folk.position):
			carrying_save=trip.snapshot()
			carrying_position=trip.worker.folk.position
			session._persist_town()
			carrying_town=GameManager.town_people_state.duplicate(true)
		if trip.phase=="inbound":
			for row in trip._collision:
				var centre: Vector2=row[0][0]
				if Ep2GoldTown.collide(centre,row[0][1],town._town_col.walls,[]).distance_to(centre)>.001:
					if clear_of_walls: print("FARMER_WALL_CONTACT ",original.position," circle=",centre)
					clear_of_walls=false
				# J5 (2026-12-14): the donkey parks with its head over the water it drinks from, so its head circle (z 2.3) may
				# reach that one trough; its body and the cart's circles stay clear of it, and of every rail, lamp, keg and miner.
				var props_here: Array=street_props if float(row[1])<2.0 else street_props.filter(func(p):return (p[0] as Vector2).distance_to(Vector2(Ep2GoldTown.DONKEY_TROUGH.x,Ep2GoldTown.DONKEY_TROUGH.z))>.01)
				if Ep2GoldTown.collide(centre,row[0][1],[],props_here).distance_to(centre)>.001:
					if clear_of_props: print("FARMER_PROP_CONTACT ",original.position," circle=",centre)
					clear_of_props=false
				for spot in miner_spots:miner_gap=minf(miner_gap,centre.distance_to(spot)-float(row[0][1]))
		if i%60==0:await get_tree().process_frame
		if trip.phase=="complete":break
	print("FARMER_PHASES ",stages," phase=",trip.phase," position=",original.position)
	check("he actually reaches the service yard",original.position.distance_to(Ep2FarmerTrip.PARK)<.01)
	check("a real town duel interrupts the errand without moving goods",duel_tested and duel_safe)
	check("his full approach remains outside the real building walls",clear_of_walls)
	# mobile sprint 2026-11-10: the cart used to park in the back-lot miners' dirt (the donkey in the digger's swing) and drove over the jail's rail
	check("...and clear of every rail, lamp, horse, keg and miner in the survey",clear_of_props)
	for row in trip._collision:
		for spot in miner_spots:miner_gap=minf(miner_gap,(row[0][0] as Vector2).distance_to(spot)-float(row[0][1]))
	print("FARMER_MINER_GAP ",miner_gap)
	check("the cart never comes within 2.5 m of a back-lot miner or his heap, on the way in or parked",miner_gap>=2.5)
	var trough: Vector3=Ep2GoldTown.DONKEY_TROUGH
	var nose: Vector3=original.position+original.basis*Vector3(0,0,2.95)
	check("the donkey stands nose-to at a real water trough",nose.distance_to(trough)<1.0 and street_props.any(func(p):return (p[0] as Vector2).distance_to(Vector2(trough.x,trough.z))<.01))
	var shop_door: Vector3=Ep2GoldTown.door_world("Bldg_Armory",0.0)
	check("...the one in the yard below Rich & Utah's, off their doorstep",trough.distance_to(shop_door)<16.0 and original.position.distance_to(shop_door)>8.0)
	var lane_gap: float=INF
	for row in trip._collision:
		lane_gap=minf(lane_gap,Geometry2D.get_closest_point_to_segment(row[0][0],Vector2(-12,1452),Vector2(-20,1462)).distance_to(row[0][0])-float(row[0][1]))
	check("...and out of the lane Inferno and his quad use to reach the shop",lane_gap>=2.0)
	check("a real existing worker collects the delivery",stages.has("collect") and stages.has("handover"))
	check("the worker walks into the actual store and back",stages.has("deliver") and stages.has("inspect") and stages.has("return") and trip.phase=="complete")
	check("the same parcel ends on the store counter",trip.delivered and trip.parcel==parcel and parcel.get_parent()==town._visuals)
	check("the background cast is not duplicated",town.get_people().people.size()==Ep2TownPeople.ROSTER.size())
	var planted: bool=original.parked
	for hoof in original.hoof_positions():planted=planted and absf(hoof.y)<.015
	check("a parked donkey has all four soles on the ground",planted)
	check("the same worker resumes the actual route after the draw",resumed)
	var complete: Dictionary=trip.snapshot()
	trip.clear()
	check("the worker returns to his own ambient routine",town.get_people().people.all(func(p):return p.external_owner==""))
	original.free()
	parcel.free()
	trip.enter_town(town,null,complete)
	check("restoring completed business never repeats the handover",trip.phase=="complete" and trip.delivered)
	check("restored wheel phase matches the saved journey",absf(trip.cart.distance_m-float(complete.distance))<.001)
	check("completed delivery restore remains the same town survey",trip.cart.position.distance_to(Ep2FarmerTrip.PARK)<.01)
	check("the actual interior/carry state can be saved",not carrying_save.is_empty())
	var old_cart: Ep2RoadCart=trip.cart
	var old_parcel: Node3D=trip.parcel
	trip.clear()
	old_cart.free()
	old_parcel.free()
	trip.enter_town(town,null,carrying_save)
	check("mid-delivery restore retains the real worker and exact height",trip.worker!=null and trip.worker.folk.position.distance_to(carrying_position)<.001)
	check("mid-delivery restore reconnects the same carried goods",trip.worker!=null and trip.worker.folk.held_prop("FarmerDelivery")==trip.parcel and not trip.delivered)
	GameManager.town_people_state=carrying_town
	var loaded:=Ep2SessionRoot.new()
	add_child(loaded)
	loaded.set_process(false)
	loaded.set_physics_process(false)
	loaded._chain_id="gold_town"
	loaded._enter_chamber_chained(0)
	loaded._active.set_physics_process(false)
	check("a real session load retains the whole town during a shop delivery",is_equal_approx(loaded._active.get_people().elapsed,float(carrying_town.elapsed)) and loaded.farmer_trip.worker!=null and loaded.farmer_trip.worker.folk.position.distance_to(carrying_position)<.001)
	loaded.free()
	var interrupted_worker: Ep2TownPeople.Person=trip.worker
	interrupted_worker.folk.fall_dead()
	trip.tick(session,.1)
	check("a dead delivery worker is never resurrected or replaced mid-carry",interrupted_worker.folk.dead and trip.worker==null and trip.phase=="interrupted")
	check("interrupted goods remain in the actual town",trip.parcel.get_parent()==town._visuals and not trip.delivered)
	trip.tick(session,1)
	check("an interruption cannot silently finish the delivery",trip.phase=="interrupted" and not trip.delivered)
	_one_farmer(session,town,woods)
	session.queue_free()
	await get_tree().process_frame
	save_guard.restore()
	print("EP2_FARMER_TRIP: %d checks, %d failed"%[checks,failed])
	get_tree().quit(failed)

## The man at the claim office before the auction is the man Inferno drove past: his cart leaves town and stands at the checkpoint.
func _one_farmer(session: Ep2SessionRoot,town: GoldTownChamber,woods: WoodsQuadChamber) -> void:
	var trip: Ep2FarmerTrip=session.farmer_trip
	for old in town._visuals.find_children("*","Node3D",true,false):
		if old is Ep2RoadCart and old!=trip.cart:old.free()
	var circles: int=town._town_col.props.size()-trip._collision.size()-(0 if trip._his_circle.is_empty() else 1)
	var his_cart: Ep2RoadCart=trip.cart
	var his_rig: Node3D=his_cart._farmer
	check("before the auction road he is in town",his_cart.get_parent()==town._visuals and _carts(session).size()==1)
	session._on_prebuild_requested("auction_road")
	var road: AuctionRoadChamber=session._pb_node
	for i in 4000:
		if session.is_prebuilt("auction_road"):break
		road.prebuild_step(50.0)
	check("the claim office checkpoint is built with his very cart, donkey and driver",road._cart==his_cart and road._cart._farmer==his_rig and road._cart.get_parent()==road._visuals)
	check("back in town by Rich's there is no cart, donkey or farmer",town._visuals.get_node_or_null("DonkeyCart")==null and town._visuals.find_children("*","Node3D",true,false).all(func(n):return not n is Ep2RoadCart))
	check("...and nothing invisible left standing at the trough",town._town_col.props.size()==circles)
	check("...nor on the woods road",woods.get_cart_node()==null)
	check("one farmer in the whole world",_carts(session)==[his_cart])
	check("no borrowed worker is left behind",town.get_people().people.all(func(p):return p.external_owner==""))
	trip.enter_town(town,null,{})
	trip.tick(session,1.0)
	check("walking back into town never brings a second one",trip.cart==null and _carts(session)==[his_cart])
	session._persist_town()
	check("the town still saves its people without him",GameManager.town_people_state.get("people",[]).size()==Ep2TownPeople.ROSTER.size() and not GameManager.town_people_state.has("farmer_trip"))


func _carts(session: Node) -> Array:
	return session.find_children("*","Node3D",true,false).filter(func(n):return n is Ep2RoadCart and not n.is_queued_for_deletion())
