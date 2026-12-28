extends Node3D

const FOLK := preload("res://src/episode2/extras/folk_mpfb/mpfb_folk.gd")
const FLOOR_Y := 0.12
## The Meshy guest for each slot: rigged with its own clips (Idle, Talk, Bid, Cheer). The MPFB figure stands in when it is absent.
const GUESTS := {"au_bidder": "auction_guest_bidder", "au_lady": "auction_guest_lady", "au_youth": "auction_guest_youth",
	"au_matron": "auction_guest_matron", "au_elder": "auction_guest_elder"}
const GUEST_DIR := "res://src/episode2/extras/people/"
const BLOCK := Vector3(0.0, 0.0, 26.0)
const JACK := Vector3(-8.4, 0.0, 21.4)
## [id, height, house-local x, z, base clip, on a swell: "clap" | "bid" | ""]
const EXTRAS: Array = [
	["au_bidder", 1.76, 6.6, 16.8, "Idle", "bid"],
	["au_lady", 1.64, -6.8, 17.4, "Idle", "clap"],
	["au_youth", 1.80, 6.8, 9.8, "Idle", "clap"],
	["au_matron", 1.60, -7.2, 9.0, "Idle", "clap"],
	["au_elder", 1.66, -3.0, 7.0, "Idle", ""],
]

class Extra:
	var folk: Ep2TownFolk
	var clip: String = "Idle"
	var on_swell: String = ""
	var ik: Dictionary = {}
	var clap: float = 0.0          # 0..1 how much the hands are on the clap
	var phase: float = 0.0
	var bid_t: float = 0.0
	var meshy: bool = false
	var cheer_t: float = 0.0

var extras: Array = []
var _house: Node = null


## Set by a caller that awaits build() itself; otherwise the five are built the moment this enters the tree.
var in_slices := false

func _ready() -> void:
	if not in_slices:
		build()


## Stands the five in the hall, one after the other; a background build pauses between them.
func build() -> void:
	_house = get_parent()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1124
	for row in EXTRAS:
		var guest: String = GUEST_DIR + str(GUESTS[str(row[0])]) + ".glb"
		if Ep2Extras.has(guest): await Ep2Slice.warm(guest)
		if Ep2Slice.due(): await Ep2Slice.next()
		var f: Ep2TownFolk = _guest(str(row[0]), float(row[1]))
		var meshy: bool = f != null
		if f == null:
			f = FOLK.make(self, str(row[0]), float(row[1]))
		if f == null:
			continue
		f.use_height = true
		f.clip_blend = 0.3
		f.place(Vector3(float(row[2]), FLOOR_Y, float(row[3])))
		f.face_point(BLOCK)
		f.rotation.y = f.facing
		var e := Extra.new()
		e.folk = f
		e.meshy = meshy
		e.clip = str(row[4])
		e.on_swell = str(row[5])
		e.phase = rng.randf_range(0.0, TAU)
		f.hold_clip(e.clip)
		var ap: AnimationPlayer = f.anim_player()
		if ap != null and ap.current_animation != "":
			ap.seek(rng.randf_range(0.0, maxf(ap.current_animation_length - 0.1, 0.0)), true)
		if e.on_swell == "clap" and not meshy:
			e.ik = FOLK.arm_iks(f)
		if _house != null and _house.has_method("_solid"):
			_house.call("_solid", float(row[2]), float(row[3]), 0.3, 0.3)
		extras.append(e)


func _process(delta: float) -> void:
	var swell: float = float(_house.get("_swell")) if _house != null and "_swell" in _house else 0.0
	var phase: String = str(_house.get("phase")) if _house != null and "phase" in _house else ""
	var jack_here: bool = phase in ["jack", "steal"]
	for e in extras:
		if not is_instance_valid(e.folk) or e.folk.dead:
			continue
		if e.folk.has_meta("cowering"):
			e.folk.step(delta)
			continue
		e.folk.face_point(JACK if jack_here else BLOCK)
		var want_clap: bool = e.on_swell == "clap" and swell > 0.35 and not jack_here
		e.clap = move_toward(e.clap, 1.0 if want_clap else 0.0, delta * 3.0)
		e.phase += delta * TAU * 2.3
		if not e.ik.is_empty():
			_clap(e)
		if e.meshy and e.on_swell == "clap":
			if want_clap and e.cheer_t <= 0.0 and e.folk.play_clip("Cheer"):
				e.cheer_t = 3.0
			if e.cheer_t > 0.0:
				e.cheer_t -= delta
				if e.cheer_t <= 0.0:
					e.folk.hold_clip(e.clip)
		if e.on_swell == "bid":
			if swell > 0.9 and e.bid_t <= 0.0 and not jack_here and e.folk.play_clip("Bid"):
				e.bid_t = 2.4
			if e.bid_t > 0.0:
				e.bid_t -= delta
				if e.bid_t <= 0.0:
					e.folk.hold_clip(e.clip)
		e.folk.step(delta)


func _clap(e: Extra) -> void:
	var f: Ep2TownFolk = e.folk
	var side: Vector3 = FOLK.across(f)                    # toward his left
	var fwd: Vector3 = side.cross(Vector3.UP)              # left x up = his front
	var centre: Vector3 = f.global_position + Vector3.UP * f.height_m * 0.70 + fwd * 0.30
	var gap: float = 0.025 + 0.09 * absf(sin(e.phase))
	for s in e.ik:
		var ik: Ep2ArmIK = e.ik[s]
		ik.reaching = e.clap > 0.01
		ik.influence = e.clap
		ik.target_world = centre + side * (gap if s == "Left" else -gap)


func _guest(id: String, height: float) -> Ep2TownFolk:
	var path: String = GUEST_DIR + str(GUESTS.get(id, "")) + ".glb"
	if not GUESTS.has(id) or not ResourceLoader.exists(path):
		return null
	var f := Ep2TownFolk.new()
	f.name = id
	f.looping_clips.assign(["Idle", "Talk"])
	add_child(f)
	if not f.setup(path, height):
		f.queue_free()
		return null
	return f
