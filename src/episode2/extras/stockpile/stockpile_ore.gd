extends Node3D
## The Stockpile's ore. Every piece is one tracked node from the moment the boulder splits until it sinks into the strong bin: it always
## has a holder (the ground, a man's hands, the barrow, the box on the scale, the bin) and moves between holders on a short visible arc.

signal handoff(id: int, stage: String)

const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const STAGES := ["floor", "hands", "barrow", "box", "bin"]
const PER_BOULDER := 4
const BIN_SHOWN := 8                     # pieces lying on top in the bin before the oldest settles into the heap
const SETTLE_S := 1.6


class Piece:
	var id: int = 0
	var node: Node3D = null
	var stage: String = ""
	var holder: Node3D = null
	var slot: Transform3D = Transform3D.IDENTITY
	var from: Transform3D = Transform3D.IDENTITY
	var t: float = 1.0
	var dur: float = 1.0
	var hop: float = 0.0
	var wait: float = 0.0
	var sink: float = -1.0


var pieces: Array = []
var made: int = 0
var settled: int = 0
var _kit: Node3D = null


func setup() -> void:
	_kit = (load(SITE.STOCKPILE) as PackedScene).instantiate() as Node3D


## The kit the pieces are copied from.
func kit() -> Node3D:
	return _kit


## The kit goes with this node, not with a move of the room in the tree.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_kit):
		_kit.free()


## A boulder at `at` breaks into pieces that tumble to `spots` (world points on the ground).
func split(at: Vector3, spots: Array) -> void:
	for i in spots.size():
		var p := Piece.new()
		made += 1
		p.id = made
		p.node = SITE.take(_kit, "Chunk%d" % (made % 3), self)
		p.node.name = "Ore%d" % made
		var a: float = i * TAU / spots.size() + 0.6
		p.node.global_transform = Transform3D(Basis(Vector3(cos(a), 0.3, sin(a)).normalized(), a), at + Vector3(cos(a), 0.0, sin(a)) * 0.09)
		pieces.append(p)
		var lie := Transform3D(Basis(Vector3.UP, a * 2.0), (spots[i] as Vector3) + Vector3(0.0, 0.09, 0.0))
		pass_to(p, self, global_transform.affine_inverse() * lie, "floor", 0.62 + 0.07 * i, 0.28)


## A piece already lying in `holder` when the player first sees the yard: the crew are found mid-shift.
func seed_in(holder: Node3D, slot: Transform3D, stage: String) -> void:
	var p := Piece.new()
	made += 1
	p.id = made
	p.node = SITE.take(_kit, "Chunk%d" % (made % 3), self)
	p.node.name = "Ore%d" % made
	p.holder = holder
	p.slot = slot
	p.stage = stage
	p.node.global_transform = holder.global_transform * slot
	pieces.append(p)


## The shift went on unseen: what was on its way has gone into the bin.
func clear() -> void:
	for p: Piece in pieces:
		settled += 1
		p.node.queue_free()
	pieces.clear()


## Give a piece to `holder` at `slot` (the holder's frame) on an arc `hop` metres high that takes `dur` seconds, after `wait`.
func pass_to(p: Piece, holder: Node3D, slot: Transform3D, stage: String, dur: float, hop: float, wait: float = 0.0) -> void:
	p.from = p.node.global_transform
	if p.holder != null and p.t >= 1.0 and wait > 0.0:
		p.from = p.holder.global_transform.affine_inverse() * p.from      # in that holder's frame, so it rides along while it waits
		p.node.set_meta("old", p.holder)
	p.holder = holder
	p.slot = slot
	p.stage = stage
	p.dur = maxf(dur, 0.01)
	p.t = 0.0
	p.hop = hop
	p.wait = wait
	handoff.emit(p.id, stage)


func at_stage(stage: String) -> Array:
	return pieces.filter(func(p: Piece) -> bool: return p.stage == stage)


## Every piece of a stage has landed.
func still(stage: String) -> bool:
	for p: Piece in pieces:
		if p.stage == stage and p.t < 1.0:
			return false
	return true


func accounted_for() -> bool:
	return made == pieces.size() + settled


func step(delta: float) -> void:
	for p: Piece in pieces.duplicate():
		if p.wait > 0.0:
			p.wait -= delta
			var old: Node3D = p.node.get_meta("old") if p.node.has_meta("old") else null
			if old != null:
				p.node.global_transform = old.global_transform * p.from
				if p.wait <= 0.0:
					p.from = p.node.global_transform
					p.node.remove_meta("old")
			continue
		var home: Transform3D = p.holder.global_transform * p.slot
		if p.t < 1.0:
			p.t = minf(1.0, p.t + delta / p.dur)
			var spin := Basis(Vector3(0.7, 0.2, 0.68).normalized(), p.hop * 9.0 * (p.t - 1.0) * (1.0 - p.t))
			var b: Basis = Basis(p.from.basis.get_rotation_quaternion().slerp(home.basis.get_rotation_quaternion(), p.t)) * spin
			p.node.global_transform = Transform3D(b, p.from.origin.lerp(home.origin, p.t) + Vector3.UP * p.hop * 4.0 * p.t * (1.0 - p.t))
		else:
			p.node.global_transform = home.orthonormalized()
		if p.sink >= 0.0:
			p.sink += delta / SETTLE_S
			p.node.global_position.y -= 0.34 * smoothstep(0.0, 1.0, p.sink)
			if p.sink >= 1.0:
				settled += 1
				pieces.erase(p)
				p.node.queue_free()
	var shown: Array = at_stage("bin").filter(func(p: Piece) -> bool: return p.t >= 1.0 and p.sink < 0.0)
	if shown.size() > BIN_SHOWN:
		(shown[0] as Piece).sink = 0.0
