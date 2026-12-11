class_name AudioGen
extends RefCounted
## All sound is generated procedurally — no audio files. WAV data is built
## from sine/noise math at runtime and cached. play() spawns a temporary
## AudioStreamPlayer on the requested bus and frees it when done.

const RATE := 22050

static var _cache: Dictionary = {}



static func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = samples.size()
	return s


static func _noise(dur: float, decay: float, lowpass: float) -> PackedFloat32Array:
	var n := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var last := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := randf_range(-1.0, 1.0)
		last = last + lowpass * (w - last)
		out[i] = last * exp(-t * decay)
	return out


static func _tone(freq: float, dur: float, vol: float, wobble := 0.0, second := 0.0) -> PackedFloat32Array:
	var n := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := freq * (1.0 + wobble * sin(TAU * 5.0 * t))
		phase += TAU * f / RATE
		var env := minf(1.0, t * 60.0) * exp(-t * 3.0)
		var v := sin(phase) + second * sin(phase * 2.0)
		out[i] = v * vol * env
	return out


static func _cached(name: String, builder: Callable) -> AudioStreamWAV:
	if _cache.has(name):
		return _cache[name]
	var s: AudioStreamWAV = builder.call()
	_cache[name] = s
	return s


static func shot() -> AudioStreamWAV:
	return _cached("shot", func() -> AudioStreamWAV:
		var n := _noise(0.18, 28.0, 0.55)
		var th := _tone(95.0, 0.18, 0.8)
		for i in n.size():
			n[i] = clampf(n[i] * 0.9 + th[i] * 0.7, -1.0, 1.0)
		return _wav(n)
	)


static func shotgun() -> AudioStreamWAV:
	return _cached("shotgun", func() -> AudioStreamWAV:
		var n := _noise(0.38, 14.0, 0.4)
		var th := _tone(62.0, 0.38, 1.0)
		for i in n.size():
			n[i] = clampf(n[i] + th[i], -1.0, 1.0)
		return _wav(n)
	)


static func groan() -> AudioStreamWAV:
	return _cached("groan", func() -> AudioStreamWAV:
		return _wav(_tone(72.0, 0.9, 0.5, 0.12, 0.45))
	)


static func pickup() -> AudioStreamWAV:
	return _cached("pickup", func() -> AudioStreamWAV:
		var n := int(RATE * 0.18)
		var out := PackedFloat32Array()
		out.resize(n)
		for i in n:
			var t := float(i) / RATE
			var f := 880.0 if t < 0.09 else 1318.0
			out[i] = sin(TAU * f * t) * 0.45 * exp(-t * 8.0)
		return _wav(out)
	)


static func click() -> AudioStreamWAV:
	return _cached("click", func() -> AudioStreamWAV:
		return _wav(_tone(1200.0, 0.05, 0.35))
	)


static func horn() -> AudioStreamWAV:
	return _cached("horn", func() -> AudioStreamWAV:
		var n := int(RATE * 1.0)
		var out := PackedFloat32Array()
		out.resize(n)
		for i in n:
			var t := float(i) / RATE
			var env := minf(1.0, t * 4.0) * (1.0 - t * 0.6)
			out[i] = (sin(TAU * 55.0 * t) * 0.6 + sin(TAU * 110.0 * t) * 0.3) * env
		return _wav(out)
	)


static func reload_sfx() -> AudioStreamWAV:
	return _cached("reload", func() -> AudioStreamWAV:
		var n := _noise(0.28, 20.0, 0.7)
		for i in n.size():
			var t := float(i) / RATE
			var tick := 1.0 if (t > 0.02 and t < 0.05) or (t > 0.18 and t < 0.21) else 0.15
			n[i] = n[i] * tick
		return _wav(n)
	)


static func hit_sfx() -> AudioStreamWAV:
	return _cached("hit", func() -> AudioStreamWAV:
		return _wav(_noise(0.12, 45.0, 0.3))
	)


static func fence_break() -> AudioStreamWAV:
	return _cached("fence", func() -> AudioStreamWAV:
		var n := _noise(0.3, 18.0, 0.5)
		var th := _tone(70.0, 0.3, 0.7)
		for i in n.size():
			n[i] = clampf(n[i] + th[i], -1.0, 1.0)
		return _wav(n)
	)


static func ambient() -> AudioStreamWAV:
	return _cached("ambient", func() -> AudioStreamWAV:
		var dur := 6.0
		var n := int(RATE * dur)
		var out := PackedFloat32Array()
		out.resize(n)
		var last := 0.0
		for i in n:
			var t := float(i) / RATE
			var lfo := 0.75 + 0.25 * sin(TAU * 0.08 * t)
			var w := randf_range(-1.0, 1.0)
			last = last + 0.02 * (w - last)
			var v := (sin(TAU * 55.0 * t) * 0.35 + sin(TAU * 82.5 * t) * 0.2
				+ sin(TAU * 110.0 * t) * 0.12 + last * 0.5) * lfo
			# Crossfade the ends so the loop is seamless.
			var edge := minf(1.0, minf(t, dur - t) * 4.0)
			out[i] = v * 0.5 * edge
		return _wav(out, true)
	)


static func play(parent: Node, stream: AudioStreamWAV, bus: String, vol_db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = bus
	p.volume_db = vol_db
	p.pitch_scale = pitch
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


static func play_shot(parent: Node) -> void:
	play(parent, shot(), "SFX", -6.0, randf_range(0.96, 1.05))


static func play_shotgun(parent: Node) -> void:
	play(parent, shotgun(), "SFX", -4.0, randf_range(0.95, 1.03))


static func chatter() -> AudioStreamWAV:
	return _cached("chatter", func() -> AudioStreamWAV:
		# Short murmur: syllable-like blips of band-passed noise, like
		# overheard conversation. Not words — just the sound of talking.
		var dur := 0.9
		var n := int(RATE * dur)
		var out := PackedFloat32Array()
		out.resize(n)
		var last := 0.0
		var t0 := 0.0
		var blip := 220.0
		for i in n:
			var t := float(i) / RATE
			if t - t0 > 0.12:
				t0 = t
				blip = randf_range(180.0, 320.0)
			var w := randf_range(-1.0, 1.0)
			last = last + 0.08 * (w - last)
			var env := 0.6 + 0.4 * sin(TAU * 3.0 * t)
			out[i] = (last * 1.4 + sin(TAU * blip * t) * 0.12) * env * exp(-t * 1.2)
		return _wav(out)
	)


static func play_groan(parent: Node, dist: float) -> void:
	play(parent, groan(), "SFX", clampf(-10.0 - dist * 0.55, -34.0, -8.0), randf_range(0.85, 1.2))


static func play_chatter(parent: Node, dist: float) -> void:
	play(parent, chatter(), "SFX", clampf(-14.0 - dist * 0.6, -32.0, -12.0), randf_range(0.9, 1.15))


static func play_pickup(parent: Node) -> void:
	play(parent, pickup(), "SFX", -10.0)


static func play_click(parent: Node) -> void:
	play(parent, click(), "SFX", -14.0)


static func bark() -> AudioStreamWAV:
	return _cached("bark", func() -> AudioStreamWAV:
		# short bark cue (procedural) - Playto companion
		var samples := _tone(520.0, 0.09, 0.55, 40.0, 320.0)
		samples.append_array(_tone(420.0, 0.07, 0.45, 30.0, 260.0))
		return _wav(samples, false))


static func play_horn(parent: Node) -> void:
	play(parent, horn(), "SFX", -8.0)


static func play_bark(parent: Node) -> void:
	play(parent, bark(), "SFX", -10.0, randf_range(0.95, 1.1))


static func play_reload(parent: Node) -> void:
	play(parent, reload_sfx(), "SFX", -10.0)


static func play_hit(parent: Node) -> void:
	play(parent, hit_sfx(), "SFX", -12.0)


static func play_fence_break(parent: Node) -> void:
	play(parent, fence_break(), "SFX", -8.0)


static func start_ambient(parent: Node) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = ambient()
	p.bus = "Music"
	p.volume_db = -16.0
	parent.add_child(p)
	p.play()
	return p
