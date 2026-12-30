class_name Ep2LakeRoad
extends RefCounted
## The same surveyed road is visible at the ranch, during mounting and on the ride.
const ORIGIN := Vector3(-13,0,1230)
const POINTS: Array = [
	Vector2(0,0),Vector2(10,-9),Vector2(21,-9),Vector2(33,-10),
	Vector2(73,-22),Vector2(112,-27),Vector2(161,-26),Vector2(207,-34),
	Vector2(258,-24),Vector2(304,-13),Vector2(355,-15),Vector2(401,-18),
	Vector2(450,-19),Vector2(496,-18)]
const FORK_S := 172.0
const AUCTION_OBJECTIVE := "Ride the trail to the AUCTION GROUNDS sign and turn onto the auction road."      # the lake and the trail say the same
const FORK_YAW := PI * 0.25
const FORK_DRAWN := 150.0             # metres of the branch drawn from the trail's rooms (the road room carries it on to the grounds)
const GREEN_FROM_S := 250.0
const GREEN_TO_S := 400.0
const RETURN_POINTS := [Vector3(21,0,-6),Vector3(21,0,30),Vector3(13,0,70),Vector3(13,0,145)]

## Where Logan's Lake stands in the trail's frame: its SPAWN (the trail mouth) on the trail's last point, turned to the trail's last heading
## less 0.1 rad. LakeTrailChamber.lake_transform() is this (the trail's _route_pts are smooth(POINTS, 1.5)); static so the lake's own
## landform can carve the trail's real route into its ground (F9, Ep2LakeLandform.trail_cut). LAKE_SPAWN == LogansLakeChamber.SPAWN.
const LAKE_SPAWN := Vector3(-8, 0, -13)
static var _lake_xf_cache: Array = []
static func lake_xform() -> Transform3D:
	if not _lake_xf_cache.is_empty():
		return _lake_xf_cache[0]
	var pts: PackedVector3Array = smooth(POINTS, 1.5)
	var n: int = pts.size()
	var heading: float = atan2(pts[n - 1].x - pts[n - 2].x, pts[n - 1].z - pts[n - 2].z)
	var basis := Basis(Vector3.UP, heading - 0.1)
	_lake_xf_cache = [Transform3D(basis, pts[n - 1] - basis * LAKE_SPAWN)]
	return _lake_xf_cache[0]


## The trail's centre line in the LAKE's frame (the stretch the trail rides through the lake's ground south of its mouth), ordered from
## the mouth outward.
static func route_in_lake(z_min: float = -140.0) -> PackedVector3Array:
	var inv: Transform3D = lake_xform().affine_inverse()
	var pts: PackedVector3Array = smooth(POINTS, 1.5)
	var out := PackedVector3Array()
	for i in range(pts.size() - 1, -1, -1):
		var q: Vector3 = inv * pts[i]
		out.append(Vector3(q.x, 0.0, q.z))
		if q.z < z_min:
			break
	return out


static func smooth(points: Array,spacing: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in points.size()-1:
		var p0: Vector2=points[maxi(i-1,0)]
		var p1: Vector2=points[i]
		var p2: Vector2=points[i+1]
		var p3: Vector2=points[mini(i+2,points.size()-1)]
		var steps: int=maxi(4,int(p1.distance_to(p2)/spacing))
		for k in steps:
			var t: float=float(k)/steps
			var t2: float=t*t
			var t3: float=t2*t
			var p: Vector2=.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t2+(-p0+3*p1-3*p2+p3)*t3)
			out.append(Vector3(p.x,0,p.y))
	var last: Vector2=points[-1]
	out.append(Vector3(last.x,0,last.y))
	return out

static func dirt_road_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=load("res://src/episode2/art/lake_road.gdshader")
	mat.set_shader_parameter("sand_tex",load("res://src/episode2/assets/town/tex_desert.jpg"))
	mat.set_shader_parameter("gravel_tex",load("res://src/episode2/assets/textures/tex_gravel.jpg"))
	if ResourceLoader.exists(Ep2LakeLandscape.FLOOR):
		mat.set_shader_parameter("forest_tex",load(Ep2LakeLandscape.FLOOR))
	return mat

static func build(parent: Node3D,origin: Vector3=Vector3.ZERO) -> Node3D:
	var root := Node3D.new()
	Ep2Slice.hold()
	build_sliced(parent,origin,root)
	Ep2Slice.release()
	return root


static func build_sliced(parent: Node3D,origin: Vector3,root: Node3D) -> void:
	root.name="LakeRoadSurvey"
	root.position=origin
	parent.add_child(root)
	var mat: ShaderMaterial=dirt_road_material()
	var points: PackedVector3Array=smooth(POINTS,1.5)
	var arc: Array[float]=[0.0]
	for i in range(1,points.size()):arc.append(arc[-1]+points[i].distance_to(points[i-1]))
	var visible_points := points
	var trail_mat: ShaderMaterial=mat.duplicate() as ShaderMaterial
	var drawn: float=arc[-1]
	trail_mat.set_shader_parameter("green_from",GREEN_FROM_S/drawn)
	trail_mat.set_shader_parameter("green_to",GREEN_TO_S/drawn)
	ribbon(root,visible_points,5.8,trail_mat,.022).name="LakeTrail"
	if Ep2Slice.due(): await Ep2Slice.next()
	ribbon(root,PackedVector3Array(RETURN_POINTS),5.8,mat,.022).name="TownReturnRoad"
	if Ep2Slice.due(): await Ep2Slice.next()
	ribbon(root,branch_points(),BRANCH_W,mat,.021).name="AuctionFork"
	if Ep2Slice.due(): await Ep2Slice.next()
	var wood := StandardMaterial3D.new()
	wood.albedo_color=Color(0.36,0.25,0.15)
	wood.roughness=0.9
	Ep2Signpost.standard(root,"AUCTION GROUNDS  >",sign_foot(),FORK_YAW+PI,SIGN_W,wood)


const BRANCH_W := 5.4                  # the auction branch's drawn width (AuctionRoadChamber draws the same road on to the grounds)
const SIGN_W := 3.6
const SIGN_SIDE := -5.6                # across the branch (its right = +); the board spans SIGN_SIDE +- SIGN_W/2
const SIGN_CLEAR := 3.5                # the board's near end from the branch's centre (the road is 3 m each side)

## The drawn branch (every "AuctionFork" ribbon under `root`: the trail's survey and the town's) shown or put away. The auction road room
## draws the same road on from the fork; where its road is in the world (adopted at the fork, or copied ahead into the trail) the branch
## goes, so two alpha roads never lie on top of each other (F9).
static func show_branch(root: Node, on: bool) -> void:
	if root == null:
		return
	for n in root.find_children("AuctionFork", "", true, false):
		(n as Node3D).visible = on


## Where the fork's signpost stands (local): 7 m down the branch, on its outer verge.
static func sign_foot() -> Vector3:
	var d := Vector3(sin(FORK_YAW),0,cos(FORK_YAW))
	return fork_point()+d*7.0+Vector3(d.z,0,-d.x)*SIGN_SIDE


## The trail's centre at distance s along the smoothed survey (local), and its direction there.
static func at_s(s: float) -> Array:
	var pts: PackedVector3Array=smooth(POINTS,1.5)
	var acc: float=0.0
	for i in range(1,pts.size()):
		var l: float=pts[i].distance_to(pts[i-1])
		if acc+l>=s:
			return [pts[i-1].lerp(pts[i],(s-acc)/maxf(l,0.001)),(pts[i]-pts[i-1]).normalized()]
		acc+=l
	return [pts[pts.size()-1],(pts[pts.size()-1]-pts[pts.size()-2]).normalized()]


## Ground distance (local) from p to the trail's own centre line (C7: the auction road's roadside scatter keeps off the trail at the fork).
static var _trail_pts: PackedVector3Array = PackedVector3Array()
static func trail_dist(p: Vector3) -> float:
	if _trail_pts.is_empty():
		_trail_pts=smooth(POINTS,1.5)
	var best: float=INF
	for i in range(1,_trail_pts.size()):
		var q: Vector3=Geometry3D.get_closest_point_to_segment(Vector3(p.x,0,p.z),_trail_pts[i-1],_trail_pts[i])
		best=minf(best,Vector2(p.x-q.x,p.z-q.z).length())
	return best


## Ground distance (local) from p to the branch's centre line: scenery keeps off the road (C7: firs and cover stood across it).
static func branch_dist(p: Vector3) -> float:
	var a: Vector3=fork_point()
	var d := Vector3(sin(FORK_YAW),0,cos(FORK_YAW))
	var t: float=clampf((p-a).dot(d),0.0,FORK_DRAWN)
	var q: Vector3=a+d*t
	return Vector2(p.x-q.x,p.z-q.z).length()


static func fork_point() -> Vector3:
	return at_s(FORK_S)[0]


## The branch's centre line (local): off the trail at the fork, along FORK_YAW.
static func branch_points() -> PackedVector3Array:
	var out := PackedVector3Array()
	var f: Vector3=fork_point()
	var d := Vector3(sin(FORK_YAW),0,cos(FORK_YAW))
	var k: float=0.0
	while k<=FORK_DRAWN:
		out.append(f+d*k)
		k+=3.0
	return out

## A wide strip along a bending route as a ground grid, so no triangle can fold over another (a ribbon this wide does on the inside of a
## bend). UV.x is 0.5 at the route and reaches 0 / 1 at half the width; UV.y runs 0..1 along the route's points.
const BAND_CELL := 5.0
static func band(parent: Node3D,points: PackedVector3Array,width: float,mat: Material,y: float) -> MeshInstance3D:
	var half: float=width*.5
	var box := Rect2(Vector2(points[0].x,points[0].z),Vector2.ZERO)
	for p in points:
		box=box.expand(Vector2(p.x,p.z))
	box=box.grow(half)
	var cols: int=ceili(box.size.x/BAND_CELL)+1
	var rows: int=ceili(box.size.y/BAND_CELL)+1
	var dist := PackedFloat32Array()
	var along := PackedFloat32Array()
	dist.resize(cols*rows)
	dist.fill(INF)
	along.resize(cols*rows)
	# every fourth point is near enough for a soft edge, and a quarter of the work
	var line := PackedVector2Array()
	for i in range(0,points.size()-1,4):
		line.append(Vector2(points[i].x,points[i].z))
	line.append(Vector2(points[-1].x,points[-1].z))
	var last: int=line.size()-2
	for i in last+1:
		if Ep2Slice.due(): await Ep2Slice.next()
		var a: Vector2=line[i]
		var ab: Vector2=line[i+1]-a
		var reach := Rect2(a,Vector2.ZERO).expand(a+ab).grow(half+BAND_CELL*1.5)
		var from := Vector2i(((reach.position-box.position)/BAND_CELL).floor()).maxi(0)
		var to := Vector2i(((reach.end-box.position)/BAND_CELL).ceil()).min(Vector2i(cols-1,rows-1))
		for r in range(from.y,to.y+1):
			for c in range(from.x,to.x+1):
				var q: Vector2=box.position+Vector2(c,r)*BAND_CELL
				var t: float=(q-a).dot(ab)/maxf(ab.length_squared(),.0001)
				# past either end of the route the strip stops square, as the route does
				if (i==0 and t<0.0) or (i==last and t>1.0):
					continue
				t=clampf(t,0.0,1.0)
				var d: float=q.distance_to(a+ab*t)
				if d<dist[r*cols+c]:
					dist[r*cols+c]=d
					along[r*cols+c]=(float(i)+t)/float(last+1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows-1:
		for c in cols-1:
			var ids := [r*cols+c,r*cols+c+1,(r+1)*cols+c+1,(r+1)*cols+c]
			if ids.any(func(k: int) -> bool: return dist[k]==INF) or ids.all(func(k: int) -> bool: return dist[k]>half):
				continue
			for n in [0,1,3,1,2,3]:
				var k: int=ids[n]
				var q: Vector2=box.position+Vector2(k%cols,k/cols)*BAND_CELL
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(.5+minf(dist[k]/width,.5),along[k]))
				st.add_vertex(Vector3(q.x,points[0].y+y,q.y))
	var mesh := MeshInstance3D.new()
	mesh.mesh=st.commit()
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh

static func ribbon(parent: Node3D,points: PackedVector3Array,width: float,mat: Material,y: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for i in points.size():
		var tangent: Vector3=points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
		tangent.y=0
		tangent=tangent.normalized() if tangent.length()>.001 else Vector3.FORWARD
		var side := Vector3(tangent.z,0,-tangent.x)*(width*.5)
		left.append(points[i]-side+Vector3(0,y,0))
		right.append(points[i]+side+Vector3(0,y,0))
	for i in points.size()-1:
		var v0: float=float(i)/maxf(1,points.size()-1)
		var v1: float=float(i+1)/maxf(1,points.size()-1)
		for row in [[left[i],Vector2(0,v0)],[right[i],Vector2(1,v0)],[left[i+1],Vector2(0,v1)],
			[right[i],Vector2(1,v0)],[right[i+1],Vector2(1,v1)],[left[i+1],Vector2(0,v1)]]:
			st.set_normal(Vector3.UP)
			st.set_uv(row[1])
			st.add_vertex(row[0])
	var mesh := MeshInstance3D.new()
	mesh.mesh=st.commit()
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh
