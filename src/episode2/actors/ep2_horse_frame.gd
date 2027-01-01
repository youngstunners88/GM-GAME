class_name Ep2HorseFrame
extends RefCounted
## Where things on a yard horse are while it breathes, grazes and walks. A point given in the horse's own rest space (+x its nose,
## +z its right side, metres) is carried by the bone it lies on, and comes back in the horse's parent's space.
const WALK_MPS := 0.693                      # ground speed at which horse_walk's hooves stand still, at speed_scale 1
## Half-depths of the coat either side of the middle line: rows y 1.05, 1.15, 1.25, 1.35; columns x -1.0 .. 0.35 every 0.15.
const COAT_X := -1.0
const COAT_DX := 0.15
const COAT_Y := 1.05
const COAT_DY := 0.10
const LEFT: Array = [
	[-.222, -.256, -.234, -.173, -.227, -.221, -.193, -.171, -.189, -.148],
	[-.231, -.256, -.238, -.182, -.246, -.230, -.199, -.177, -.171, -.120],
	[-.219, -.247, -.235, -.179, -.229, -.215, -.186, -.165, -.151, -.086],
	[-.174, -.222, -.214, -.174, -.178, -.180, -.146, -.125, -.119, -.072]]
const RIGHT: Array = [
	[.233, .282, .280, .251, .327, .328, .321, .320, .318, .286],
	[.252, .290, .291, .267, .340, .337, .317, .317, .309, .258],
	[.244, .283, .295, .266, .328, .320, .308, .297, .297, .239],
	[.215, .270, .279, .255, .278, .286, .268, .270, .267, .225]]

var horse: Node3D
var skel: Skeleton3D
var _rel := Transform3D.IDENTITY
var _bone: Dictionary = {}


static func of(who: Node3D) -> Ep2HorseFrame:
	var f := Ep2HorseFrame.new()
	f.horse = who
	for node in who.find_children("*", "Skeleton3D", true, false):
		f.skel = node
		break
	if f.skel == null: return null
	var c: Node = f.skel
	while c != null and c != who:
		if c is Node3D: f._rel = (c as Node3D).transform * f._rel
		c = c.get_parent()
	for n in ["spine", "head"]:
		var i: int = f.skel.find_bone(n)
		if i < 0: return null
		f._bone[n] = i
	return f


## Rest space -> the horse's parent's space, moving with `bone`.
func on(bone: String = "spine") -> Transform3D:
	return horse.transform * inside(bone)


## Rest space -> the horse's own space, moving with `bone`.
func inside(bone: String = "spine") -> Transform3D:
	return _rel * skel.get_bone_global_pose(_bone[bone]) * _from_rest(bone)


func _from_rest(bone: String) -> Transform3D:
	return skel.get_bone_global_rest(_bone[bone]).affine_inverse() * _rel.affine_inverse()


## Fix a mesh modelled on the resting horse to one of its bones.
func wear(node: Node3D, bone: String) -> BoneAttachment3D:
	var hook := BoneAttachment3D.new()
	hook.name = node.name + "Hook"
	skel.add_child(hook)
	hook.bone_name = bone
	hook.add_child(node)
	node.transform = _from_rest(bone)
	return hook


## The coat at length `x` and height `y` on his left (side -1) or right (+1), in rest space.
func coat(side: float, x: float, y: float) -> Vector3:
	var rows: Array = LEFT if side < 0.0 else RIGHT
	var u: float = clampf((x - COAT_X) / COAT_DX, 0.0, 8.999)
	var v: float = clampf((y - COAT_Y) / COAT_DY, 0.0, 2.999)
	var i := int(u)
	var j := int(v)
	var a: float = lerpf(rows[j][i], rows[j][i + 1], u - i)
	var b: float = lerpf(rows[j + 1][i], rows[j + 1][i + 1], u - i)
	return Vector3(x, y, lerpf(a, b, v - j))


## Outward from the coat there, in rest space.
func out(side: float, y: float) -> Vector3:
	return Vector3(0.0, (y - 1.12) * 1.1, side).normalized()
