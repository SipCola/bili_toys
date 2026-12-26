extends Node

const RATE := 22050
var _players: Dictionary[String, AudioStreamPlayer] = {}
var _mix := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 4717
	# Rifle crack, low punch, then the return of the bolt.
	_noise(0.0, 0.058, 0.86, 1.0)
	_noise(0.003, 0.24, 0.22, 1.2)
	_sweep(0.0, 0.105, 218, 56, 0.82)
	_sweep(0.006, 0.175, 92, 61, 0.56)
	_clack(0.048, 0.33)
	_cache("fire", 0.44)

	_clack(0.0, 0.75)
	_noise(0.04, 0.16, 0.32, 0.7, 0.03)
	_clack(0.38, 1.0)
	_sweep(0.38, 0.09, 224, 130, 0.65)
	_noise(0.63, 0.13, 0.42, 0.74, 0.045)
	_clack(0.71, 0.88)
	_clack(0.79, 0.58)
	_cache("reload", 0.31)

	_noise(0.018, 0.067, 0.8, 0.8)
	_sweep(0.018, 0.082, 970, 430, 0.62)
	_sweep(0.022, 0.05, 1510, 1270, 0.3)
	_cache("hit", 0.23)

	_noise(0.018, 0.05, 0.85, 0.48)
	_sweep(0.019, 0.2, 1490, 1390, 0.59)
	_sweep(0.019, 0.14, 2380, 2220, 0.22)
	_sweep(0.025, 0.085, 643, 380, 0.46)
	_cache("head", 0.22)

	_noise(0.045, 0.25, 0.28, 1.2)
	_sweep(0.046, 0.25, 166, 45, 0.82)
	_sweep(0.069, 0.23, 856, 93, 0.44)
	_cache("kill", 0.32)

	_noise(0.0, 0.28, 0.25, 0.92)
	_sweep(0.0, 0.29, 147, 48, 0.86)
	_sweep(0.003, 0.27, 224, 65, 0.49)
	_sweep(0.01, 0.18, 388, 112, 0.3)
	_cache("hurt", 0.38)

	_noise(0.0, 0.23, 0.22, 0.68, 0.025)
	_sweep(0.0, 0.17, 136, 371, 0.35, 0.02)
	_cache("jump", 0.18)

	_sweep(0.0, 0.15, 490, 1460, 0.65)
	_sweep(0.055, 0.24, 1450, 1510, 0.29)
	_cache("pickup", 0.16)

	_sweep(0.0, 0.3, 347, 691, 0.66, 0.04)
	_sweep(0.0, 0.3, 700, 1390, 0.27, 0.04)
	_sweep(0.16, 0.26, 347, 691, 0.23)
	_cache("wave", 0.21)

	_noise(0.0, 0.52, 0.34, 0.48, 0.12)
	_sweep(0.0, 0.42, 212, 1620, 0.65, 0.12)
	_sweep(0.0, 0.42, 425, 3250, 0.22, 0.12)
	_sweep(0.19, 0.61, 834, 863, 0.42, 0.025)
	_sweep(0.19, 0.63, 1657, 1712, 0.22, 0.025)
	_cache("win", 0.23)

	_noise(0.0, 0.45, 0.14, 0.73)
	_sweep(0.0, 0.78, 285, 47, 0.76, 0.04)
	_sweep(0.0, 0.78, 295, 42, 0.44, 0.04)
	_sweep(0.0, 0.68, 585, 96, 0.32, 0.04)
	_cache("lose", 0.29)

	_sweep(0.0, 0.054, 965, 492, 0.68)
	_noise(0.0, 0.022, 0.6, 0.52)
	_cache("click", 0.18)


func play(cue: String) -> void:
	var player := _players.get(cue) as AudioStreamPlayer
	if player:
		if cue in ["fire", "hit", "kill"]:
			player.pitch_scale = _rng.randf_range(0.965, 1.035)
		player.play()


func _clack(at: float, gain: float) -> void:
	_noise(at, 0.062, 0.93, gain)
	_sweep(at, 0.058, 585, 316, gain * 0.48)
	_sweep(at, 0.039, 1883, 1662, gain * 0.18)
	_noise(at + 0.027, 0.042, 0.7, gain * 0.63)


func _sweep(at: float, duration: float, start_hz: float, end_hz: float,
		gain: float, attack := 0.001) -> void:
	var first := int(at * RATE)
	var count := int(duration * RATE)
	_mix.resize(maxi(_mix.size(), first + count))
	var phase := 0.0
	var step := TAU * start_hz / RATE
	var ratio := pow(end_hz / start_hz, 1.0 / count)
	for i in count:
		var tail := 1.0 - float(i) / count
		_mix[first + i] += sin(phase) * gain * minf(1.0, i / (attack * RATE)) * tail * tail
		phase += step
		step *= ratio


func _noise(at: float, duration: float, cutoff: float, gain: float, attack := 0.0006) -> void:
	var first := int(at * RATE)
	var count := int(duration * RATE)
	_mix.resize(maxi(_mix.size(), first + count))
	var filtered := 0.0
	for i in count:
		filtered += (_rng.randf_range(-1.0, 1.0) - filtered) * cutoff
		var tail := 1.0 - float(i) / count
		_mix[first + i] += filtered * gain * minf(1.0, i / (attack * RATE)) * tail * tail


func _cache(cue: String, peak: float) -> void:
	var maximum := 0.001
	for value in _mix:
		maximum = maxf(maximum, absf(value))
	var pcm := PackedByteArray()
	pcm.resize(_mix.size() * 2)
	var scale := peak * 32767.0 / maximum
	for i in _mix.size():
		pcm.encode_s16(i * 2, int(_mix[i] * scale))
	_mix.clear()

	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	sample.data = pcm
	var player := AudioStreamPlayer.new()
	player.stream = sample
	player.max_polyphony = 3
	add_child(player)
	_players[cue] = player
