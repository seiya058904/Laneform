extends Node
## Multi-bus audio rig for Jinxing V4:
## - Dedicated buses: Master, Engine, Ambience, Voice, UI
## - Cabin low-pass & tunnel reverb dynamically modulated by view/location
## - Multi-harmonic inline-4 engine, road tire rumble, curb impact, brake hiss, wind rush
## - Mechanical turn-signal relay tick-tock, reverse chime, tactile UI feedback sounds
## - Prioritized offline Chinese voice queue with subtitle synchronization

signal subtitle_changed(text: String, active: bool)

const VOICE_DIR := "res://audio/voice/"

var buses_ready := false
var lp_filter: AudioEffectLowPassFilter = null
var tunnel_reverb: AudioEffectReverb = null
var amb_lp: AudioEffectLowPassFilter = null

var engine_player := AudioStreamPlayer.new()
var engine_pb: AudioStreamGeneratorPlayback = null
var amb_player := AudioStreamPlayer.new()
var amb_pb: AudioStreamGeneratorPlayback = null
var sfx_player := AudioStreamPlayer.new()
var ui_player := AudioStreamPlayer.new()
var voice_player := AudioStreamPlayer.new()

# Pre-baked procedural PCM clips
var clips: Dictionary = {}
var voice_cache: Dictionary = {}

# Engine synthesis state
var _phase := 0.0
var _phase2 := 0.0
var _tire_lp := 0.0
var _wind_lp := 0.0
var _amb_lp_state := 0.0
var _amb_lp2 := 0.0
var _amb_phase := 0.0
var _rev_timer := 0.0
var _last_blink_on := false
var _last_gear := 1
var _last_impulse := 0.0
var _last_curb_hit := 0.0
var _muted_drive := true
var _drive_fade := 0.0

# Voice queue
var _voice_queue: Array = [] # {id, text, prio, allow_dup}
var _current_prio := 99
var _spoken_cooldown: Dictionary = {}
var _subtitle_hold := 0.0
var _subtitle_active := false
var _clock := 0.0
var _headless := false

func _ready():
	_headless = DisplayServer.get_name() == "headless"
	_setup_buses()
	_build_clips()
	_setup_players()

func _setup_buses():
	if buses_ready:
		return
	buses_ready = true
	for name in ["Engine", "Ambience", "Voice", "UI"]:
		if AudioServer.get_bus_index(name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, name)
			AudioServer.set_bus_send(idx, "Master")
	var eidx := AudioServer.get_bus_index("Engine")
	if eidx >= 0:
		lp_filter = AudioEffectLowPassFilter.new()
		lp_filter.cutoff_hz = 2200.0
		lp_filter.resonance = 0.25
		AudioServer.add_bus_effect(eidx, lp_filter)
		tunnel_reverb = AudioEffectReverb.new()
		tunnel_reverb.room_size = 0.58
		tunnel_reverb.damping = 0.62
		tunnel_reverb.wet = 0.0
		tunnel_reverb.dry = 1.0
		AudioServer.add_bus_effect(eidx, tunnel_reverb)
	var aidx := AudioServer.get_bus_index("Ambience")
	if aidx >= 0:
		amb_lp = AudioEffectLowPassFilter.new()
		amb_lp.cutoff_hz = 1600.0
		AudioServer.add_bus_effect(aidx, amb_lp)

func _setup_players():
	var es := AudioStreamGenerator.new()
	es.mix_rate = 22050
	es.buffer_length = 0.14
	engine_player.stream = es
	engine_player.bus = "Engine"
	engine_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(engine_player)

	var as_ := AudioStreamGenerator.new()
	as_.mix_rate = 22050
	as_.buffer_length = 0.18
	amb_player.stream = as_
	amb_player.bus = "Ambience"
	amb_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(amb_player)

	sfx_player.bus = "Engine"
	sfx_player.max_polyphony = 6
	add_child(sfx_player)

	ui_player.bus = "UI"
	ui_player.max_polyphony = 4
	add_child(ui_player)

	voice_player.bus = "Voice"
	voice_player.finished.connect(_on_voice_finished)
	add_child(voice_player)

	if not _headless:
		engine_player.play()
		engine_pb = engine_player.get_stream_playback()
		amb_player.play()
		amb_pb = amb_player.get_stream_playback()

func apply_volumes(audio_cfg: Dictionary):
	_set_bus_vol("Master", float(audio_cfg.get("master", 0.85)))
	_set_bus_vol("Engine", float(audio_cfg.get("engine", 0.72)))
	_set_bus_vol("Ambience", float(audio_cfg.get("ambience", 0.55)))
	_set_bus_vol("Voice", float(audio_cfg.get("voice", 0.92)))
	_set_bus_vol("UI", float(audio_cfg.get("ui", 0.75)))

func _set_bus_vol(bus_name: String, lin: float):
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var v := clampf(lin, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, v <= 0.005)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.001)))

func _make_wav(samples: PackedFloat32Array, mix_rate: int = 22050) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate = mix_rate
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var s := clampi(roundi(samples[i] * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, s)
	wav.data = bytes
	return wav

func _build_clips():
	var sr := 22050.0
	# Mechanical turn-signal relay TICK (higher crisp click) and TOCK (softer lower click)
	for pair in [["tick", 1950.0, 0.022, 0.42], ["tock", 1420.0, 0.024, 0.31]]:
		var n := int(sr * pair[2])
		var buf := PackedFloat32Array()
		buf.resize(n)
		for i in n:
			var t := float(i) / sr
			var env := exp(-t * 175.0) * (1.0 - exp(-t * 1800.0))
			var body := sin(TAU * pair[1] * t) + 0.45 * sin(TAU * pair[1] * 1.9 * t) + randf_range(-0.3, 0.3) * exp(-t * 420.0)
			buf[i] = body * env * pair[3]
		clips[pair[0]] = _make_wav(buf)

	# Reverse chime (soft double-tone beep inside cabin)
	var rn := int(sr * 0.24)
	var rbuf := PackedFloat32Array()
	rbuf.resize(rn)
	for i in rn:
		var t := float(i) / sr
		var env := sin(minf(1.0, t / 0.015) * PI * 0.5) * exp(-maxf(0.0, t - 0.05) * 16.0)
		rbuf[i] = (sin(TAU * 780.0 * t) + 0.22 * sin(TAU * 1560.0 * t)) * env * 0.24
	clips["reverse_beep"] = _make_wav(rbuf)

	# Curb / bump thud
	var cn := int(sr * 0.14)
	var cbuf := PackedFloat32Array()
	cbuf.resize(cn)
	var clp := 0.0
	for i in cn:
		var t := float(i) / sr
		clp = clp * 0.85 + randf_range(-1.0, 1.0) * 0.15
		cbuf[i] = (sin(TAU * (88.0 - 42.0 * t / 0.14) * t) * 0.6 + clp * 0.55) * exp(-t * 28.0) * 0.42
	clips["curb_thud"] = _make_wav(cbuf)

	# Collision dull impact
	var hn := int(sr * 0.26)
	var hbuf := PackedFloat32Array()
	hbuf.resize(hn)
	var hlp := 0.0
	for i in hn:
		var t := float(i) / sr
		hlp = hlp * 0.78 + randf_range(-1.0, 1.0) * 0.22
		hbuf[i] = (sin(TAU * 62.0 * t) * 0.55 + hlp * 0.8) * exp(-t * 14.0) * 0.55
	clips["collision"] = _make_wav(hbuf)

	# UI hover micro-tick
	var uh := int(sr * 0.032)
	var uhb := PackedFloat32Array()
	uhb.resize(uh)
	for i in uh:
		var t := float(i) / sr
		uhb[i] = sin(TAU * 920.0 * t) * exp(-t * 140.0) * 0.14
	clips["ui_hover"] = _make_wav(uhb)

	# UI confirm chime (warm 2-note interval)
	var uc := int(sr * 0.14)
	var ucb := PackedFloat32Array()
	ucb.resize(uc)
	for i in uc:
		var t := float(i) / sr
		var f := 587.3 if t < 0.055 else 880.0
		var env := exp(-fposmod(t, 0.055) * 28.0) * minf(1.0, t / 0.006)
		ucb[i] = (sin(TAU * f * t) + 0.16 * sin(TAU * f * 2.0 * t)) * env * 0.22
	clips["ui_confirm"] = _make_wav(ucb)

	# UI back soft click
	var ub := int(sr * 0.075)
	var ubb := PackedFloat32Array()
	ubb.resize(ub)
	for i in ub:
		var t := float(i) / sr
		ubb[i] = sin(TAU * lerpf(520.0, 340.0, t / 0.075) * t) * exp(-t * 48.0) * 0.18
	clips["ui_back"] = _make_wav(ubb)

	# Success chord (pass / checkpoint ok)
	var ok_n := int(sr * 0.38)
	var okb := PackedFloat32Array()
	okb.resize(ok_n)
	for i in ok_n:
		var t := float(i) / sr
		var s1 := sin(TAU * 523.25 * t) * exp(-t * 7.0)
		var s2 := sin(TAU * 659.25 * maxf(0.0, t - 0.055)) * (1.0 if t >= 0.055 else 0.0) * exp(-maxf(0.0, t - 0.055) * 6.5)
		var s3 := sin(TAU * 783.99 * maxf(0.0, t - 0.11)) * (1.0 if t >= 0.11 else 0.0) * exp(-maxf(0.0, t - 0.11) * 6.0)
		okb[i] = (s1 + s2 + s3) * 0.13
	clips["sfx_ok"] = _make_wav(okb)

	# Soft error double buzz (clear, not grating)
	var er_n := int(sr * 0.26)
	var erb := PackedFloat32Array()
	erb.resize(er_n)
	for i in er_n:
		var t := float(i) / sr
		var gate := 1.0 if (t < 0.095 or (t > 0.13 and t < 0.23)) else 0.0
		erb[i] = (sin(TAU * 245.0 * t) + 0.3 * sin(TAU * 368.0 * t)) * gate * 0.16 * exp(-fmod(t, 0.13) * 14.0)
	clips["sfx_err"] = _make_wav(erb)

func play_ui(clip_id: String):
	if _headless or not clips.has(clip_id):
		return
	ui_player.stream = clips[clip_id]
	ui_player.play()

func play_sfx(clip_id: String, vol_db: float = 0.0):
	if _headless or not clips.has(clip_id):
		return
	var p := AudioStreamPlayer.new()
	p.stream = clips[clip_id]
	p.bus = "Engine"
	p.volume_db = vol_db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func set_drive_active(active: bool):
	_muted_drive = not active

func reset_mechanical():
	_last_blink_on = false
	_last_gear = 1
	_rev_timer = 0.0
	_last_impulse = 0.0
	_last_curb_hit = 0.0

func step_drive(real_dt: float, car, mode: int, blink_on: bool, blink_active: bool, in_tunnel_factor: float, on_curb: bool, on_soil: bool):
	_clock += real_dt
	var target_fade := 0.0 if _muted_drive else 1.0
	_drive_fade = lerpf(_drive_fade, target_fade, 1.0 - exp(-real_dt * 12.0))

	if not _headless and lp_filter != null:
		var base_cut := 1480.0 if mode == 0 else 6400.0
		lp_filter.cutoff_hz = lerpf(lp_filter.cutoff_hz, base_cut + in_tunnel_factor * 400.0, 1.0 - exp(-real_dt * 8.0))
	if not _headless and tunnel_reverb != null:
		tunnel_reverb.wet = lerpf(tunnel_reverb.wet, in_tunnel_factor * (0.22 if mode == 0 else 0.42), 1.0 - exp(-real_dt * 6.0))
	if not _headless and amb_lp != null:
		amb_lp.cutoff_hz = lerpf(amb_lp.cutoff_hz, 1250.0 if mode == 0 else 4200.0, 1.0 - exp(-real_dt * 6.0))

	if _drive_fade > 0.02 and not _headless:
		# Turn-signal relay click
		if blink_active:
			if blink_on != _last_blink_on:
				play_sfx("tick" if blink_on else "tock", -2.0 if mode == 0 else -8.0)
				_last_blink_on = blink_on
		else:
			_last_blink_on = false

		# Reverse chime inside cabin when reversing
		var gear := int(car.transmission.gear)
		if gear < 0:
			if _last_gear >= 0:
				_rev_timer = 0.0
			_rev_timer -= real_dt
			if _rev_timer <= 0.0:
				play_sfx("reverse_beep", -4.0 if mode == 0 else -10.0)
				_rev_timer = 0.92
		_last_gear = gear

		# Curb / collision transient thuds
		if car.bump > 0.45 and _clock - _last_curb_hit > 0.28:
			play_sfx("curb_thud", lerpf(-8.0, 0.0, clampf(car.bump, 0.0, 1.0)))
			_last_curb_hit = _clock
		if car.impulse > 260.0 and _clock - _last_impulse > 0.42:
			play_sfx("collision", lerpf(-6.0, 2.0, clampf((car.impulse - 260.0) / 1400.0, 0.0, 1.0)))
			_last_impulse = _clock

	# Update procedural engine + tire + wind generator
	if _headless or engine_pb == null or amb_pb == null:
		return
	var speed := absf(car.signed_speed)
	var rpm := float(car.transmission.rpm)
	var load := float(car.transmission.load)
	var shifting := float(car.transmission.change_time) > 0.0
	var base_freq := maxf(16.0, rpm / 30.0)
	var gain := (0.042 if mode == 0 else 0.058) * (1.0 + 0.34 * in_tunnel_factor) * _drive_fade
	var n := mini(engine_pb.get_frames_available(), 1200)
	if n > 0:
		var buf := PackedVector2Array()
		buf.resize(n)
		var shift_dip := 0.72 if shifting else 1.0
		var surface_grit := 1.85 if on_soil else (1.55 if on_curb else 1.0)
		var brake_sq := 1.0 if (car.braking > 0.35 and speed > 1.8) else 0.0
		for i in n:
			_phase = fposmod(_phase + TAU * base_freq / 22050.0, TAU * 2.0)
			_phase2 = fposmod(_phase2 + TAU * (base_freq * 1.015) / 22050.0, TAU * 2.0)
			var r := randf_range(-1.0, 1.0)
			_tire_lp = _tire_lp * 0.885 + r * 0.115
			_wind_lp = _wind_lp * 0.945 + r * 0.055
			# Warm 4-cylinder fundamental + firing harmonics + gentle intake grit
			var eng := (sin(_phase) + 0.38 * sin(_phase * 2.0) + 0.16 * sin(_phase * 3.0) + 0.24 * sin(_phase2 * 0.5)) * (0.28 + 0.68 * load) * shift_dip
			eng = tanh(eng * 1.08) * 0.9
			var tires := _tire_lp * (speed * 0.085 * surface_grit + minf(1.0, car.bump) * 1.35)
			var slip := r * (minf(0.24, car.slip_sound * 0.8) + brake_sq * 0.015 * sin(_phase * 9.0))
			var wind := _wind_lp * (speed * speed * 0.0022)
			var sample := (eng + tires + slip + wind) * gain
			buf[i] = Vector2(sample, sample)
		engine_pb.push_buffer(buf)

	# Ambient roadside wind / distant city wash
	var an := mini(amb_pb.get_frames_available(), 1200)
	if an > 0:
		var abuf := PackedVector2Array()
		abuf.resize(an)
		var again := (0.018 if mode == 0 else 0.032) * (1.0 + 0.4 * in_tunnel_factor)
		if _muted_drive:
			again = 0.014 # Soft calm breeze on main menu!
		for i in an:
			_amb_phase = fposmod(_amb_phase + 0.18 / 22050.0 * TAU, TAU)
			var r := randf_range(-1.0, 1.0)
			_amb_lp_state = _amb_lp_state * 0.97 + r * 0.03
			_amb_lp2 = _amb_lp2 * 0.992 + _amb_lp_state * 0.008
			var gust := 0.72 + 0.28 * sin(_amb_phase)
			var val := (_amb_lp2 * 2.8 + _amb_lp_state * 0.45) * gust * again
			abuf[i] = Vector2(val * 0.96, val * 1.04)
		amb_pb.push_buffer(abuf)

# === Prioritized Chinese voice queue ===

func queue_voice(clip_id: String, text: String, prio: int = 1, cooldown_s: float = 8.0, interrupt_lower: bool = false):
	if clip_id != "" and cooldown_s > 0.0:
		var last_t: float = float(_spoken_cooldown.get(clip_id, -999.0))
		if _clock - last_t < cooldown_s:
			return
		_spoken_cooldown[clip_id] = _clock
	if interrupt_lower and voice_player.playing and prio < _current_prio:
		voice_player.stop()
		_voice_queue.clear()
	# Deduplicate identical queued item
	for item in _voice_queue:
		if item["id"] == clip_id and clip_id != "":
			return
	_voice_queue.append({"id": clip_id, "text": text, "prio": prio})
	_voice_queue.sort_custom(func(a, b): return int(a["prio"]) < int(b["prio"]))
	if not voice_player.playing:
		_play_next_voice()

func clear_voice(clear_cooldowns: bool = false):
	_voice_queue.clear()
	if voice_player.playing:
		voice_player.stop()
	_current_prio = 99
	_subtitle_hold = 0.0
	if _subtitle_active:
		_subtitle_active = false
		subtitle_changed.emit("", false)
	if clear_cooldowns:
		_spoken_cooldown.clear()

func step_voice(real_dt: float):
	if _subtitle_hold > 0.0:
		_subtitle_hold -= real_dt
		if _subtitle_hold <= 0.0 and not voice_player.playing:
			if _subtitle_active:
				_subtitle_active = false
				subtitle_changed.emit("", false)
			if _voice_queue.size() > 0:
				_play_next_voice()
	elif not voice_player.playing and _voice_queue.size() > 0:
		_play_next_voice()

func _play_next_voice():
	if _voice_queue.is_empty():
		_current_prio = 99
		return
	var item: Dictionary = _voice_queue.pop_front()
	_current_prio = int(item["prio"])
	var text: String = str(item["text"])
	var cid: String = str(item["id"])
	_subtitle_active = true
	subtitle_changed.emit(text, true)
	var stream: AudioStream = _load_voice_stream(cid)
	if stream != null and not _headless:
		voice_player.stream = stream
		voice_player.play()
		_subtitle_hold = maxf(2.0, stream.get_length() + 0.45)
	else:
		_subtitle_hold = clampf(float(text.length()) * 0.16, 2.2, 5.2)

func _on_voice_finished():
	_current_prio = 99
	if _subtitle_hold > 0.65:
		_subtitle_hold = 0.65

func _load_voice_stream(clip_id: String) -> AudioStream:
	if clip_id == "":
		return null
	if voice_cache.has(clip_id):
		return voice_cache[clip_id]
	for ext in [".ogg", ".wav"]:
		var p: String = VOICE_DIR + clip_id + str(ext)
		if ResourceLoader.exists(p):
			var s = load(p)
			if s is AudioStream:
				voice_cache[clip_id] = s
				return s
	return null
