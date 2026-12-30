class_name Ep2FarmerTrip
extends RefCounted
const PARK := Vector3(-25.5,0,1453.9)
## The last bends of every way in: west of the miners' lot (their heaps reach x -23.6, z 1423-1430), then up to the trough.
const BACK_LOT_BENDS := [Vector2(-25,1417),Vector2(-27.5,1422),Vector2(-27.5,1433),Vector2(-26,1444)]
const PHASES := ["inbound","waiting","collect","handover","deliver","inspect","return","complete","interrupted"]
## In town he is one of PHASES. Once he has set out for the claim office checkpoint he is AWAY: that road room owns him and his cart.
const AWAY := "auction"
var cart: Ep2RoadCart
var town: GoldTownChamber
var phase: String="inbound"
var timer: float=0
var travelled: float=0
var delivered: bool=false
var points := PackedVector3Array()
var arc := PackedFloat32Array()
var worker: Ep2TownPeople.Person
var parcel: Node3D
var _crowd: Ep2TownPeople
var _collision: Array=[]
var _his_circle: Array=[]                          # him on foot beside her, in the town survey only while he stands there
var _said: AudioStreamPlayer3D
var _met: int=0
var _word_due: bool=false                       # he has looked up at him and waits for whoever is talking to finish
const HIS_R := .28
## What he says when Lil Blunt walks up: the recorded greeting that remembers him, or until that take exists the end of his line from the road.
const REMEMBERS := "town_farmer_remembers"
const FROM_THE_ROAD := "res://src/episode2/extras/audio/town/vo_cart_man_room.ogg"
const ANSWER := "vo_lb_cart.mp3"

func enter_town(room: GoldTownChamber,woods: Node,saved: Dictionary={}) -> void:
	if phase==AWAY or (town==room and is_instance_valid(cart)):return
	town=room
	_crowd=room.get_people()
	if is_instance_valid(woods) and is_instance_valid(woods._cart):
		cart=woods._cart as Ep2RoadCart
		woods._cart_external=true
		cart.reparent(town._visuals,false)
	else:
		cart=town.take_entry_cart()
		if cart==null:
			cart=Ep2RoadCart.new()
			town._visuals.add_child(cart)
			cart.build(WoodsQuadChamber.CART_MODEL,WoodsQuadChamber.CART_SCALE)
		var road: PackedVector3Array=Ep2LakeRoad.smooth(WoodsQuadChamber.RIDE_TRAIL,1.5)
		var start: Array=_sample(road,_lengths(road),WoodsQuadChamber.CART_S0)
		cart.position=start[0]+Vector3(-cos(start[1]),0,sin(start[1]))*WoodsQuadChamber.CART_LATERAL
		cart.rotation.y=start[1]
	_make_path(woods)
	parcel=_crowd._parcel()
	parcel.name="FarmerDelivery"
	cart.add_child(parcel)
	parcel.position=Vector3(.95,1.10,-.6)
	if not saved.is_empty():_restore(saved)
	_place()
	if phase!="inbound":cart.set_parked(true)
	cart.drink_at_trough=phase!="inbound" and cart.position.distance_to(PARK)<.5
	# Shared mutable circles follow him and remain in the retained town survey.
	for z in [-2.5,0,2.3]:
		var circle: Array=[Vector2.ZERO,.9 if z<2 else .65]
		_collision.append([circle,float(z)])
		town._town_col.props.append(circle)
	_update_collision()

## He leaves town for the claim office checkpoint. Returns his own cart, out of the tree, for the road room to stand there (null when the
## town room does not exist); the town keeps no farmer, donkey or footprint, and his delivery is on the store counter.
func leave_for_auction() -> Ep2RoadCart:
	if phase==AWAY:return null
	var leaving: Ep2RoadCart=cart if is_instance_valid(cart) else null
	if leaving!=null and is_instance_valid(town):
		if worker!=null and is_instance_valid(worker.folk) and not worker.folk.dead and phase in ["deliver","inspect","return"]:
			worker.folk.place(Ep2GoldTown.shop_spots("Bldg_A").out)
		if is_instance_valid(parcel) and not delivered and phase!="interrupted":
			parcel.reparent(town._visuals,false)
			_set_on_counter()
			if worker!=null and is_instance_valid(worker.folk):worker.folk.drop_prop("FarmerDelivery")
	if leaving!=null:
		if is_instance_valid(_said):_said.queue_free()
		leaving.reset_seat()
		leaving.drink_at_trough=false
		if leaving.get_parent()!=null:leaving.get_parent().remove_child(leaving)
	var home: GoldTownChamber=town
	clear()
	town=home                                          # the root saves the crowd through this reference
	phase=AWAY
	return leaving

func _set_on_counter() -> void:
	parcel.scale=Vector3.ONE
	parcel.rotation=Vector3.ZERO
	parcel.position=Ep2GoldTown.local_to_world("Bldg_A",Ep2GoldTown.WALKIN_SHOPS.Bldg_A[1]+Vector3(0,1.10,-.05))

func _make_path(woods: Node) -> void:
	points=PackedVector3Array([cart.position])
	var road: PackedVector3Array=woods._ride_pts if is_instance_valid(woods) else Ep2LakeRoad.smooth(WoodsQuadChamber.RIDE_TRAIL,1.5)
	for i in range(1,road.size()-1,4):
		if road[i].z<=cart.position.z+.5 or road[i].z>=1374:continue
		var tangent: Vector3=(road[i+1]-road[i-1]).normalized()
		points.append(road[i]+Vector3(-tangent.z,0,tangent.x)*WoodsQuadChamber.CART_LATERAL)
	var last: Vector3=points[-1]
	var bends: Array=[]
	if last.z<1374:
		bends.append_array([Vector2(-3.1,1379),Vector2(-4.5,1385),Vector2(-13,1388),Vector2(-20,1392),Vector2(-20,1404),Vector2(-20.5,1411)])
	else:
		bends.append_array([Vector2(-5,1404),Vector2(-13,1404),Vector2(-20,1405.5),Vector2(-21,1411)])
	bends.append_array(BACK_LOT_BENDS)
	bends.append(Vector2(PARK.x,PARK.z))
	if last.x< -8 and last.z>1376:
		# already off the road and in the back lots (a save from before the trough existed): on from the bend nearest him, never back
		var near: int=0
		for i in bends.size():
			if (bends[i] as Vector2).distance_to(Vector2(last.x,last.z))<(bends[near] as Vector2).distance_to(Vector2(last.x,last.z)):near=i
		bends=bends.slice(mini(near+1,bends.size()-1))
	bends.push_front(Vector2(last.x,last.z))
	var curve: PackedVector3Array=Ep2LakeRoad.smooth(bends,1.5)
	for i in range(1,curve.size()):points.append(curve[i])
	arc=_lengths(points)

func _lengths(path: PackedVector3Array) -> PackedFloat32Array:
	var out:=PackedFloat32Array([0.0])
	for i in range(1,path.size()):out.append(out[-1]+path[i].distance_to(path[i-1]))
	return out

func _sample(path: PackedVector3Array,lengths: PackedFloat32Array,s: float) -> Array:
	var i: int=1
	s=clampf(s,0,lengths[-1])
	while i<lengths.size()-1 and lengths[i]<s:i+=1
	var a: Vector3=path[i-1]
	var b: Vector3=path[i]
	return [a.lerp(b,(s-lengths[i-1])/maxf(.001,lengths[i]-lengths[i-1])),atan2(b.x-a.x,b.z-a.z)]

func _place() -> void:
	var pose: Array=_sample(points,arc,travelled)
	cart.position=pose[0]
	cart.rotation.y=pose[1]

func tick(session: Node,delta: float) -> void:
	if not is_instance_valid(cart) or not is_instance_valid(town) or delta<=0 or not is_finite(delta) or session.get_tree().paused:return
	delta=minf(delta,.5)
	# Both outdoor rooms use the same survey; the mounted world adopts town visuals.
	var parent: Node3D=town._visuals
	if is_instance_valid(session._active) and session._active is WoodsQuadChamber:parent=session._active._visuals
	if cart.get_parent()!=parent:cart.reparent(parent,false)
	if phase=="inbound":
		var before: Vector3=cart.position
		travelled=minf(arc[-1],travelled+WoodsQuadChamber.CART_SPEED*delta)
		_place()
		cart.set_parked(false)
		cart.advance_motion(delta,cart.position.distance_to(before))
		cart.drink_at_trough=false
		if travelled>=arc[-1]:
			phase="waiting"
			cart.drink_at_trough=cart.position.distance_to(PARK)<.5
			cart.set_parked(true)
	else:
		cart.advance_motion(delta,0)
		_business(delta)
		_neighbourly(session,delta)
	_update_collision()

## Lil Blunt comes up to him at the trough: he looks up from the brush, lifts a hand and has a word; Lil Blunt answers the first time.
func _neighbourly(session: Node,delta: float) -> void:
	var here: bool=session._active==town and town.has_player_control()
	var him: Vector3=cart.to_local(town._player_pos) if here and absf(town._player_pos.y-cart.position.y)<1.0 else Vector3.INF
	if cart.attend(delta,him):
		_met+=1
		_word_due=true
	if not him.is_finite() or not cart.on_foot() or him.distance_to(cart.groom.spot())>Ep2FarmerGroom.FORGETS_M:_word_due=false
	if not _word_due:return
	var am: Node=town.get_node_or_null("/root/AudioManager")
	if am!=null and am.is_voice_playing() or Ep2LbSays.busy(town):return
	if not is_instance_valid(_said):
		_said=AudioStreamPlayer3D.new()
		_said.name="FarmerSays"
		_said.unit_size=6.0
		_said.max_distance=22.0
		cart.add_child(_said)
	if _said.playing:return
	_word_due=false
	_said.position=cart.groom.spot()+Vector3(0,1.6,0)
	var take: AudioStream=Ep2TownVoiceBank.stream(REMEMBERS)
	if take==null and ResourceLoader.exists(FROM_THE_ROAD):take=load(FROM_THE_ROAD)
	if take==null:return
	cart.groom.talk_left=maxf(cart.groom.talk_left,take.get_length()+2.0)
	Ep2Speech.play_3d(_said,take,him.distance_to(cart.groom.spot()))
	if _met==1:
		town.get_tree().create_timer(take.get_length()+.25,false).timeout.connect(_answer)

func _answer() -> void:
	if not is_instance_valid(town) or not is_instance_valid(cart) or not town.has_player_control():return
	var am: Node=town.get_node_or_null("/root/AudioManager")
	if am!=null and not am.is_voice_playing() and not Ep2LbSays.busy(town):am.play_voice(ANSWER)

func _update_collision() -> void:
	if cart.on_foot() and cart.groom.clock>=Ep2FarmerGroom.settled():
		var spot: Vector3=cart.transform*cart.groom.spot()
		if _his_circle.is_empty() and Vector2(town._player_pos.x-spot.x,town._player_pos.z-spot.z).length()>HIS_R+.4:
			_his_circle=[Vector2(spot.x,spot.z),HIS_R]
			town._town_col.props.append(_his_circle)
	for row in _collision:
		var at: Vector3=cart.position+cart.basis*Vector3(0,0,row[1])
		row[0][0]=Vector2(at.x,at.z)

func _plan(target: Vector3,indoor: bool=false) -> bool:
	if indoor and Ep2GoldTown.shop_spots("Bldg_A").is_empty():return false
	var at: Vector3=worker.folk.position
	if indoor and _inside_store(at):
		target.y=Ep2GoldTown.shop_floor_y("Bldg_A",target)
		worker.folk.walk_path([target],worker.speed)
		return true
	var end: Vector3=Ep2GoldTown.shop_spots("Bldg_A").out if indoor else target
	var route: Array=[]
	for point in _crowd.navigation.path(Vector2(at.x,at.z),Vector2(end.x,end.z)):
		route.append(Vector3(point.x,0,point.y))
	if route.is_empty() and at.distance_to(end)>2:return false
	route.append(end)
	if indoor:
		var xf: Transform3D=Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_A"))
		route.append(xf*Vector3(0,Ep2GoldTown.PORCH_Y,1.3))
		var door: Vector3=Ep2GoldTown.shop_spots("Bldg_A").door
		door.y=Ep2GoldTown.shop_floor_y("Bldg_A",door)
		target.y=Ep2GoldTown.shop_floor_y("Bldg_A",target)
		route.append(door)
		route.append(target)
	worker.folk.use_height=true
	worker.folk.walk_path(route,worker.speed)
	return true

func _inside_store(at: Vector3) -> bool:
	var xf: Transform3D=Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_A"))
	var local: Vector3=xf.affine_inverse()*at
	return local.z<-.3 and local.z>-7.7 and absf(local.x)<3.2

func _leave_store() -> void:
	var shop: Dictionary=Ep2GoldTown.shop_spots("Bldg_A")
	if _inside_store(worker.folk.position):
		var porch: Vector3=Ep2GoldTown.local_to_world("Bldg_A",Vector3(0,Ep2GoldTown.PORCH_Y,1.3))
		var door: Vector3=shop.door
		door.y=Ep2GoldTown.shop_floor_y("Bldg_A",door)
		worker.folk.walk_path([door,porch,shop.out],worker.speed)
	else:_plan(shop.out)

func _business(delta: float) -> void:
	if phase in ["complete","interrupted"]:return
	if phase=="waiting":
		if Ep2GoldTown.shop_spots("Bldg_A").is_empty():return
		timer=maxf(0,timer-delta)
		if timer>0:return
		for id in ["bald_worker","rancher","youth"]:
			worker=_crowd.reserve_delivery(id)
			if worker!=null:break
		if worker==null:return
		if not _plan(PARK+Vector3(1.45,0,-.6)):
			_crowd.release_delivery(worker)
			worker=null
			timer=5
			return
		phase="collect"
		return
	if worker==null or not is_instance_valid(worker.folk) or worker.folk.dead:
		var carrying: bool=is_instance_valid(parcel) and parcel.get_parent()!=cart and not delivered
		if carrying:
			parcel.reparent(town._visuals,true)
			parcel.position.y=Ep2GoldTown.shop_floor_y("Bldg_A",parcel.position)+.08
		if worker!=null:_crowd.release_delivery(worker)
		worker=null
		phase="interrupted" if carrying else ("complete" if delivered else "waiting")
		return
	if _crowd._mode!="normal" or worker.state in ["flee","shelter"]:return
	worker.folk.step(delta)
	match phase:
		"collect":
			if not worker.folk.is_walking():
				if worker.folk.position.distance_to(PARK+Vector3(1.45,0,-.6))>.25:
					_plan(PARK+Vector3(1.45,0,-.6))
					return
				worker.folk.face_point(PARK+Vector3(.95,0,-.6))
				worker.folk.hold_clip("Inspect")
				cart.greet()
				timer=3
				phase="handover"
		"handover":
			if worker.folk.position.distance_to(PARK+Vector3(1.45,0,-.6))>.5:
				phase="collect" if parcel.get_parent()==cart else "deliver"
				if phase=="collect":_plan(PARK+Vector3(1.45,0,-.6))
				else:_plan(Ep2GoldTown.shop_spots("Bldg_A").counter,true)
				return
			timer-=delta
			if timer<=1.5 and parcel.get_parent()==cart:_carry()
			if timer<=0:
				if _plan(Ep2GoldTown.shop_spots("Bldg_A").counter,true):phase="deliver"
				else:timer=2
		"deliver":
			if not worker.folk.is_walking():
				if worker.folk.position.distance_to(Ep2GoldTown.shop_spots("Bldg_A").counter)>.25:
					_plan(Ep2GoldTown.shop_spots("Bldg_A").counter,true)
					return
				parcel.reparent(town._visuals,false)
				parcel.scale=Vector3.ONE
				parcel.position=Ep2GoldTown.local_to_world("Bldg_A",Ep2GoldTown.WALKIN_SHOPS.Bldg_A[1]+Vector3(0,1.10,-.05))
				worker.folk.drop_prop("FarmerDelivery")
				worker.folk.hold_clip("Inspect")
				delivered=true
				timer=2
				phase="inspect"
		"inspect":
			timer-=delta
			if timer<=0:
				_leave_store()
				phase="return"
		"return":
			if not worker.folk.is_walking():
				if worker.folk.position.distance_to(Ep2GoldTown.shop_spots("Bldg_A").out)>.25:
					_leave_store()
					return
				_crowd.release_delivery(worker)
				worker=null
				phase="complete"

func _carry() -> void:
	parcel.get_parent().remove_child(parcel)
	if not worker.folk.attach_prop(parcel,"RightHand",Vector3(0,-.08,.06)):
		cart.add_child(parcel)
		parcel.position=Vector3(.95,1.10,-.6)

func snapshot() -> Dictionary:
	var path: Array=[]
	for point in points:path.append([point.x,point.y,point.z])
	var record: Dictionary={"id":"road_farmer","phase":phase,"s":travelled,"timer":timer,"path":path,"distance":cart.distance_m,"clock":cart._time,"greeting":cart.greeting_time,"delivered":delivered,"on_foot":cart.groom.clock if cart.groom!=null else 0.0,"met":_met}
	if phase=="interrupted" and is_instance_valid(parcel):record["dropped_position"]=[parcel.position.x,parcel.position.y,parcel.position.z]
	if worker!=null and is_instance_valid(worker.folk):
		var goals: Array=[]
		if worker.folk.is_walking():
			for p in [worker.folk._goal]+worker.folk._path:goals.append([p.x,p.y,p.z])
		var pos: Vector3=worker.folk.position
		record["worker"]={"id":worker.id,"position":[pos.x,pos.y,pos.z],"goals":goals,"carrying":is_instance_valid(parcel) and parcel.get_parent()!=cart and not delivered}
	return record

func _vec(value: Variant) -> Variant:
	if not value is Array or value.size()!=3:return null
	for n in value:
		if not (n is int or n is float) or not is_finite(float(n)) or absf(float(n))>10000:return null
	return Vector3(value[0],value[1],value[2])

func _number(value: Variant,fallback: float,low: float,high: float) -> float:
	if not (value is int or value is float) or not is_finite(float(value)):return fallback
	return clampf(float(value),low,high)

func _restore(data: Dictionary) -> void:
	var rows: Variant=data.get("path",[])
	if not rows is Array or rows.size()<2 or rows.size()>2048:return
	var restored := PackedVector3Array()
	for row in rows:
		var p: Variant=_vec(row)
		if p==null:return
		restored.append(p)
	points=restored
	arc=_lengths(points)
	travelled=_number(data.get("s",0),0,0,arc[-1])
	phase=str(data.get("phase","inbound"))
	if phase not in PHASES:phase="inbound"
	if points[-1].distance_to(PARK)>.5:
		# A save from before the cart went on to the trough: its road ends in the miners' lot. Still coming in, he carries on from
		# where he is; already parked there, he is found at the water (a load is a cut - nobody watches him cross the yard).
		var here: Array=_sample(points,arc,travelled)
		cart.position=here[0]
		cart.rotation.y=here[1]
		_make_path(null)
		travelled=0.0 if phase=="inbound" else arc[-1]
	timer=_number(data.get("timer",0),0,0,10)
	delivered=bool(data.get("delivered",false))
	cart.distance_m=_number(data.get("distance",0),0,0,10000000)
	cart._time=_number(data.get("clock",0),0,0,10000000)
	cart.greeting_time=_number(data.get("greeting",-1),-1,-1,3)
	_met=int(_number(data.get("met",0),0,0,1000))
	if cart.groom!=null and phase!="inbound":          # a save from before he ever climbed down finds him already at her side
		cart.groom.clock=_number(data.get("on_foot",Ep2FarmerGroom.settled()),Ep2FarmerGroom.settled(),0,1e7)
	if delivered:
		parcel.reparent(town._visuals,false)
		parcel.position=Ep2GoldTown.local_to_world("Bldg_A",Ep2GoldTown.WALKIN_SHOPS.Bldg_A[1]+Vector3(0,1.10,-.05))
	if phase=="interrupted":
		parcel.reparent(town._visuals,false)
		var dropped: Variant=_vec(data.get("dropped_position",[]))
		parcel.position=dropped if dropped!=null else PARK+Vector3(1.45,.08,-.6)
	var w: Variant=data.get("worker",{})
	if not w is Dictionary or w.is_empty():
		if phase not in ["inbound","complete","interrupted"]:phase="waiting"
		return
	worker=_crowd.reserve_delivery(str(w.get("id","")),true)
	if worker==null:
		phase="waiting" if not delivered else "complete"
		return
	var pos: Variant=_vec(w.get("position",[]))
	worker.folk.use_height=true
	if pos!=null:worker.folk.place(pos)
	var goals: Array=[]
	var stored_goals: Variant=w.get("goals",[])
	if not stored_goals is Array:stored_goals=[]
	for row in stored_goals.slice(0,128):
		var goal: Variant=_vec(row)
		if goal!=null:goals.append(goal)
	if not goals.is_empty():worker.folk.walk_path(goals,worker.speed)
	else:worker.folk.hold_clip("Inspect")
	if bool(w.get("carrying",false)) and not delivered:_carry()

func clear() -> void:
	phase="inbound"
	timer=0
	travelled=0
	delivered=false
	if worker!=null and _crowd!=null:_crowd.release_delivery(worker)
	if is_instance_valid(town):
		for row in _collision:town._town_col.props.erase(row[0])
		if not _his_circle.is_empty():town._town_col.props.erase(_his_circle)
	_his_circle=[]
	_met=0
	_word_due=false
	worker=null
	cart=null
	town=null
	_crowd=null
	_collision.clear()
	parcel=null
