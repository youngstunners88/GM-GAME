extends Node
## How loud Inferno's rifle is in the running woods, over the forest, the music and Lil Blunt's own Winchester: records what the player
## hears (the Master bus) in real time and prints peak and RMS (dBFS, left / right) for each.
##   godot --headless --path . res://tools/ep2_shots/inferno_bang_level.tscn -- wav=<file>
const CASES := {"beside him, in view": Vector2(2.0, 3.0), "10 m to his left": Vector2(-10.0, 0.0), "12 m behind him": Vector2(0.0, -12.0),
	"30 m behind him": Vector2(4.0, -30.0)}
var w: WoodsQuadChamber


func _ready() -> void:
	w = (load("res://src/episode2/chamber/woods_quad.tscn") as PackedScene).instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.debug_invulnerable = true
	AudioManager.play_music(WoodsQuadChamber.MUSIC)
	for b in w._bears:
		b.actor.position = Vector3(900.0, 0.0, -900.0)
	await get_tree().create_timer(3.0).timeout
	_say("forest and music alone", await _hear(2.0))
	w._vm._play_shot()
	_say("Lil Blunt's own Winchester", await _hear(0.4))
	await get_tree().create_timer(2.5).timeout
	var i := 0
	for name in CASES:
		var br: Ep2BearBrain = w._bears[i]
		i += 1
		w._player_pos = Vector3(-2.5, 0.0, 30.0)
		w._look_yaw = 0.0
		var off: Vector2 = CASES[name]
		w._bull.stop()
		w._bull.position = w._player_pos + Vector3(-off.x, 0.0, off.y)        # x to his right (he looks along +z)
		br.actor.position = w._player_pos + Vector3(0.0, 0.0, 12.0)
		br.alarm(w._player_pos)
		var shots: int = w.get_bull_shots()
		var until: int = Time.get_ticks_msec() + 9000
		while w.get_bull_shots() == shots and Time.get_ticks_msec() < until:
			await get_tree().process_frame
		if w.get_bull_shots() == shots:
			print("BANG %s: he had no clear shot" % name)
		else:
			_say(name, await _hear(0.4))
		br.actor.position = Vector3(900.0, 0.0, -900.0)
		br.take_hit(Vector3.ZERO, "test")
		br.take_hit(Vector3.ZERO, "test")
		br.take_hit(Vector3.ZERO, "test")
		await get_tree().create_timer(3.0).timeout
	get_tree().quit()


func _hear(seconds: float) -> AudioStreamWAV:
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	rec.set_recording_active(true)
	await get_tree().create_timer(seconds).timeout
	rec.set_recording_active(false)
	var wav: AudioStreamWAV = rec.get_recording()
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	return wav


func _say(label: String, wav: AudioStreamWAV) -> void:
	var sum := [0.0, 0.0]
	var peak := 0.0
	var n: int = wav.data.size() / 4
	for k in n:
		for c in 2:
			var v: float = wav.data.decode_s16(k * 4 + c * 2) / 32768.0
			sum[c] += v * v
			peak = maxf(peak, absf(v))
	print("BANG %s: peak %.1f dB, left %.1f dB, right %.1f dB (%.2f s)" % [label, linear_to_db(maxf(peak, 0.00001)),
		linear_to_db(sqrt(maxf(sum[0] / maxf(n, 1), 1e-10))), linear_to_db(sqrt(maxf(sum[1] / maxf(n, 1), 1e-10))), float(n) / wav.mix_rate])
