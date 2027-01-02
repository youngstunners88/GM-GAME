class_name Ep2Wildlife
extends Node3D

const AMBIENCE := "res://src/assets/sounds/ep2_woods_ambience_loop.ogg"
const GUST := "res://src/assets/sounds/ep2_woods_wind_gust.mp3"
const CALLS := ["res://src/assets/sounds/ep2_bird_call_1.mp3", "res://src/assets/sounds/ep2_bird_call_2.mp3", "res://src/assets/sounds/ep2_bird_call_3.mp3"]
const FLUTTER := "res://src/assets/sounds/ep2_birds_flutter.mp3"
const BIRD_COUNT := 7

var seed: int = 1886
var ambience_db: float = -14.0
var _rng := RandomNumberGenerator.new()
var _listener: Node3D = null
var _centre := Vector3.ZERO
var _half := Vector2(60.0, 60.0)
var _canopy_y: float = 32.0
var _birds: Array[Ep2Raven] = []
## Asked with (from, to) on the ground plane: the trunk in the way as Vector3(x, z, radius), or Vector3.ZERO when the way is clear.
var trunk_in_way: Callable = Callable()
var _ambience: AudioStreamPlayer = null
var _gust: AudioStreamPlayer = null
var _calls: Array = []                 # AudioStreamPlayer3D pool
var _t_gust: float = 8.0
var _t_call: float = 3.0
var _t_flock: float = 20.0
var calls_played: int = 0
var gusts_played: int = 0
var flocks_flushed: int = 0
var birds_shot: int = 0
const HIT_RADIUS := 0.32                  # body and inner wings: a little generous, like every small target in the game
const TRUNK_TOP := 30.0                   # m: above this the birds are in the crowns, clear of the trunks
const LOOK_AHEAD := 9.0
const FLUSH_MIN := 30.0                   # m: a bird is only re-seated for a flush from this far off
var _fallen: Array[Ep2Raven] = []


func setup(listener: Node3D, centre: Vector3, half_extent: Vector2, canopy_y: float, play_ambience: bool = true) -> void:
	_rng.seed = seed
	_listener = listener
	_centre = centre
	_half = half_extent
	_canopy_y = canopy_y
	_add_birds()
	_ambience = _player(AMBIENCE, ambience_db, true)
	_gust = _player(GUST, ambience_db + 2.0, false)
	for i in 3:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 18.0
		p.max_distance = 140.0
		p.volume_db = -4.0
		add_child(p)
		_calls.append(p)
	if play_ambience:
		start_ambience()


func start_ambience() -> void:
	if _ambience != null and _ambience.stream != null and not _ambience.playing:
		_ambience.play()


func _player(path: String, db: float, loop: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.volume_db = db
	if ResourceLoader.exists(path):
		var st: AudioStream = load(path)
		if loop and st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		elif loop and st is AudioStreamMP3:
			(st as AudioStreamMP3).loop = true
		p.stream = st
	add_child(p)
	return p


## The flock, once the streamed pack with its model is in. Until then the wood has its sounds only.
func _add_birds() -> void:
	if not _birds.is_empty() or not _fallen.is_empty() or not Ep2Raven.ready_to_build():
		return
	for i in BIRD_COUNT:
		var bird := Ep2Raven.build(_random_air_point(i % 3 == 0), _rng.randf_range(7.5, 10.5), _rng.randf() * TAU)
		add_child(bird)
		bird.goal = _random_air_point(false)
		_birds.append(bird)


func _random_air_point(low: bool) -> Vector3:
	var x: float = _centre.x + _rng.randf_range(-_half.x, _half.x)
	var z: float = _centre.z + _rng.randf_range(-_half.y, _half.y)
	var y: float = _rng.randf_range(4.0, 9.0) if low else _canopy_y + _rng.randf_range(-4.0, 10.0)
	return Vector3(x, y, z)


## Metres along the ray to the nearest flying bird, or -1.0. Nothing is hurt here.
func ray_distance(eye: Vector3, dir: Vector3) -> float:
	var best: float = -1.0
	for b in _birds:
		var t: float = _ray_sphere(eye, dir, b.global_position, HIT_RADIUS)
		if t >= 0.0 and (best < 0.0 or t < best):
			best = t
	return best


## The round lands on the nearest bird on the ray: it falls, the rest scatter. Returns true when a bird was hit.
func shoot(eye: Vector3, dir: Vector3) -> bool:
	var hit: int = -1
	var best: float = INF
	for i in _birds.size():
		var t: float = _ray_sphere(eye, dir, _birds[i].global_position, HIT_RADIUS)
		if t >= 0.0 and t < best:
			best = t
			hit = i
	scare(_birds[hit].global_position if hit >= 0 else eye + dir * 20.0)
	if hit < 0:
		return false
	var bird: Ep2Raven = _birds[hit]
	_birds.remove_at(hit)
	_fallen.append(bird)
	bird.fall(dir * 2.0)
	Ep2VultureMesh.feather_puff(self, bird.global_position, 12)
	birds_shot += 1
	return true


## A gunshot (or a near miss): every bird still flying bursts away from it and climbs, with the wing flutter.
func scare(at: Vector3) -> void:
	for b in _birds:
		b.startle(at)
	if ResourceLoader.exists(FLUTTER) and not _calls.is_empty():
		var p: AudioStreamPlayer3D = _calls[(calls_played + 2) % _calls.size()]
		p.stream = load(FLUTTER)
		p.global_position = at
		p.play()


func get_fallen_count() -> int:
	return _fallen.size()


static func _ray_sphere(o: Vector3, d: Vector3, c: Vector3, r: float) -> float:
	var oc: Vector3 = o - c
	var b: float = oc.dot(d)
	var disc: float = b * b - (oc.length_squared() - r * r)
	if disc < 0.0:
		return -1.0
	var t: float = -b - sqrt(disc)
	return t if t >= 0.0 else -1.0


func get_birds() -> Array[Ep2Raven]:
	return _birds


## The point to fly for: the goal, or a way round the trunk that stands before it.
func _clear_way(b: Ep2Raven) -> Vector3:
	if not trunk_in_way.is_valid() or b.position.y > TRUNK_TOP:
		return b.goal
	var along := Vector2(b.velocity.x, b.velocity.z).normalized()
	var from := Vector2(b.position.x, b.position.z)
	var trunk: Vector3 = trunk_in_way.call(from, from + along * LOOK_AHEAD)
	if trunk == Vector3.ZERO:
		return b.goal
	var off: Vector2 = Vector2(trunk.x, trunk.y) - from
	var side: float = -1.0 if along.cross(off) > 0.0 else 1.0      # pass it on the side the bird is already nearer to
	var round_it: Vector2 = Vector2(trunk.x, trunk.y) + Vector2(-along.y, along.x) * side * (trunk.z + 1.6)
	return Vector3(round_it.x, b.position.y, round_it.y)


## Advance the birds and the soundscape by `delta` seconds.
func step(delta: float) -> void:
	_add_birds()
	for f in _fallen:
		f.step(delta)
	if _listener != null and is_instance_valid(_listener):
		var lp: Vector3 = _listener.global_position
		_centre = Vector3(lp.x, 0.0, lp.z)            # the wood's life follows the player
	for b in _birds:
		if b.position.distance_to(b.goal) < 5.0 or b.position.distance_to(_centre) > maxf(_half.x, _half.y) * 1.6:
			b.goal = _random_air_point(_rng.randf() < 0.25)    # one in four legs swoops down between the trunks
		var leg: Vector3 = b.goal
		b.goal = _clear_way(b)
		b.step(delta)
		b.goal = leg
	_t_gust -= delta
	if _t_gust <= 0.0:
		_t_gust = _rng.randf_range(14.0, 30.0)
		if _gust.stream != null:
			_gust.play()
			gusts_played += 1
	_t_call -= delta
	if _t_call <= 0.0:
		_t_call = _rng.randf_range(3.5, 9.0)
		_play_call()
	_t_flock -= delta
	if _t_flock <= 0.0:
		_t_flock = _rng.randf_range(35.0, 70.0)
		_flush_flock()


func _play_call() -> void:
	var path: String = CALLS[_rng.randi() % CALLS.size()]
	if not ResourceLoader.exists(path):
		return
	var p: AudioStreamPlayer3D = _calls[calls_played % _calls.size()]
	p.stream = load(path)
	var a: float = _rng.randf() * TAU
	var d: float = _rng.randf_range(12.0, 45.0)
	p.global_position = _centre + Vector3(cos(a) * d, _rng.randf_range(6.0, 22.0), sin(a) * d)
	p.pitch_scale = _rng.randf_range(0.93, 1.08)
	p.play()
	calls_played += 1


func _in_sight(at: Vector3) -> bool:
	var eye := _listener as Camera3D
	return eye != null and eye.is_inside_tree() and (at - eye.global_position).normalized().dot(-eye.global_basis.z) > 0.35


## A few birds burst out of a tree near the player, climbing away, with the wing flutter.
func _flush_flock() -> void:
	if _birds.is_empty():
		return
	var a: float = _rng.randf() * TAU
	for i in 6:                                       # they rise from where he is not looking, never out of thin air before him
		if not _in_sight(_centre + Vector3(cos(a), 0.0, sin(a)) * 22.0):
			break
		a += TAU / 6.0
	var origin: Vector3 = _centre + Vector3(cos(a) * 22.0, 9.0, sin(a) * 22.0)
	if _in_sight(origin):
		return
	var rising: int = 0
	for b in _birds:
		if rising >= 3:
			break
		if b.position.distance_to(_centre) < FLUSH_MIN or _in_sight(b.position):
			continue
		rising += 1
		b.launch(origin + Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.5, 1.5)),
			Vector3(cos(a + 1.0), 0.3, sin(a + 1.0)) * b.cruise)
		b.startle(origin)
		b.goal = origin + Vector3(cos(a + 1.0) * 40.0, _canopy_y + 6.0, sin(a + 1.0) * 40.0)
	if rising == 0:
		return
	if ResourceLoader.exists(FLUTTER) and not _calls.is_empty():
		var p: AudioStreamPlayer3D = _calls[(calls_played + 1) % _calls.size()]
		p.stream = load(FLUTTER)
		p.global_position = origin
		p.play()
	flocks_flushed += 1


func get_bird_count() -> int:
	return _birds.size()


func is_ambience_playing() -> bool:
	return _ambience != null and _ambience.playing
