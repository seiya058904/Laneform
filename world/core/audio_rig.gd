extends Node
## Multi-bus immersive audio rig for Laneform V5:
## - Dedicated buses: Master, Engine, Ambience, Voice, UI
## - Cabin low-pass & tunnel reverb dynamically modulated by view/location
## - Rich multi-harmonic inline-4 engine + intake load + lift-off burble + straight-cut Reverse whine
## - Asphalt / curb / soil surface rolling acoustics, brake pad bite, passing oncoming traffic Doppler whoosh
## - Fixed SFX player pool (zero node churn / zero shutdown leaks)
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
var sfx_pool: Array = []
var _sfx_idx := 0
var ui_player := AudioStreamPlayer.new()
var voice_player := AudioStreamPlayer.new()

var clips: Dictionary = {}
var voice_cache: Dictionary = {}

# Engine & acoustic synthesis state
var _phase := 0.0
var _phase2 := 0.0
var _rev_whine_ph := 0.0
var _tire_lp := 0.0
var _tire_lp2 := 0.0
var _wind_lp := 0.0
var _whoosh_lp := 0.0
var _whoosh_bp := 0.0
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
var _prev_load := 0.0

# Voice queue
var _voice_queue: Array = []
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
	for bname in ["Engine", "Ambience", "Voice", "UI"]:
		if AudioServer.get_bus_index(bname) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bname)
			AudioServer.set_bus_send(idx, "Master")
	var eidx := AudioServer.get_bus_index("Engine")
	if eidx >= 0:
		lp_filter = AudioEffectLowPassFilter.new()
		lp_filter.cutoff_hz = 2200.0
		lp_filter.resonance = 0.22
		AudioServer.add_bus_effect(eidx, lp_filter)
		tunnel_reverb = AudioEffectReverb.new()
		tunnel_reverb.room_size = 0.62
		tunnel_reverb.damping = 0.58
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

	# Fixed 6-voice SFX pool (zero dynamic node allocation or leak!)
	sfx_pool.clear()
	for i in 6:
		var sp := AudioStreamPlayer.new()
		sp.bus = "Engine"
		add_child(sp)
		sfx_pool.append(sp)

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
	# Crisp VW/Jetta mechanical turn-signal relay TICK / TOCK
	for pair in [["tick", 2020.0, 0.020, 0.40], ["tock", 1480.0, 0.022, 0.30]]:
		var n := int(sr * pair[2])
		var buf := PackedFloat32Array()
		buf.resize(n)
		for i in n:
			var t := float(i) / sr
			var env := exp(-t * 185.0) * (1.0 - exp(-t * 2000.0))
			var body := sin(TAU * pair[1] * t) + 0.42 * sin(TAU * pair[1] * 1.85 * t) + randf_range(-0.25, 0.25) * exp(-t * 460.0)
			buf[i] = body * env * pair[3]
		clips[pair[0]] = _make_wav(buf)

	# Reverse chime (soft double-tone radar beep inside cabin)
	var rn := int(sr * 0.24)
	var rbuf := PackedFloat32Array()
	rbuf.resize(rn)
	for i in rn:
		var t := float(i) / sr
		var env := sin(minf(1.0, t / 0.014) * PI * 0.5) * exp(-maxf(0.0, t - 0.05) * 16.0)
		rbuf[i] = (sin(TAU * 790.0 * t) + 0.20 * sin(TAU * 1580.0 * t)) * env * 0.22
	clips["reverse_beep"] = _make_wav(rbuf)

	# Curb / suspension bump thud (realistic low-end rubber tire thump)
	var cn := int(sr * 0.15)
	var cbuf := PackedFloat32Array()
	cbuf.resize(cn)
	var clp := 0.0
	for i in cn:
		var t := float(i) / sr
		clp = clp * 0.86 + randf_range(-1.0, 1.0) * 0.14
		cbuf[i] = (sin(TAU * (82.0 - 38.0 * t / 0.15) * t) * 0.65 + clp * 0.50) * exp(-t * 26.0) * 0.44
	clips["curb_thud"] = _make_wav(cbuf)

	# Collision impact
	var hn := int(sr * 0.28)
	var hbuf := PackedFloat32Array()
	hbuf.resize(hn)
	var hlp := 0.0
	for i in hn:
		var t := float(i) / sr
		hlp = hlp * 0.78 + randf_range(-1.0, 1.0) * 0.22
		hbuf[i] = (sin(TAU * 58.0 * t) * 0.55 + hlp * 0.82) * exp(-t * 13.5) * 0.54
	clips["collision"] = _make_wav(hbuf)

	# Subtle gear-selector mechanical notch click
	var gn := int(sr * 0.045)
	var gbuf := PackedFloat32Array()
	gbuf.resize(gn)
	for i in gn:
		var t := float(i) / sr
		var env := exp(-t * 95.0) * minf(1.0, t / 0.004)
		gbuf[i] = (sin(TAU * 420.0 * t) * 0.6 + sin(TAU * 1120.0 * t) * 0.35) * env * 0.25
	clips["gear_notch"] = _make_wav(gbuf)

	# UI hover micro-tick
	var uh := int(sr * 0.028)
	var uhb := PackedFloat32Array()
	uhb.resize(uh)
	for i in uh:
		var t := float(i) / sr
		uhb[i] = sin(TAU * 960.0 * t) * exp(-t * 150.0) * 0.13
	clips["ui_hover"] = _make_wav(uhb)

	# UI confirm chime
	var uc := int(sr * 0.14)
	var ucb := PackedFloat32Array()
	ucb.resize(uc)
	for i in uc:
		var t := float(i) / sr
		var f := 587.3 if t < 0.055 else 880.0
		var env := exp(-fposmod(t, 0.055) * 28.0) * minf(1.0, t / 0.006)
		ucb[i] = (sin(TAU * f * t) + 0.16 * sin(TAU * f * 2.0 * t)) * env * 0.21
	clips["ui_confirm"] = _make_wav(ucb)

	# UI back soft click
	var ub := int(sr * 0.072)
	var ubb := PackedFloat32Array()
	ubb.resize(ub)
	for i in ub:
		var t := float(i) / sr
		ubb[i] = sin(TAU * lerpf(510.0, 330.0, t / 0.072) * t) * exp(-t * 48.0) * 0.17
	clips["ui_back"] = _make_wav(ubb)

	# Success chord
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

	# Soft error double buzz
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
	if _headless or not clips.has(clip_id) or sfx_pool.is_empty():
		return
	var p: AudioStreamPlayer = sfx_pool[_sfx_idx % sfx_pool.size()]
	_sfx_idx = (_sfx_idx + 1) % sfx_pool.size()
	p.stream = clips[clip_id]
	p.volume_db = vol_db
	p.play()

func set_drive_active(active: bool):
	_muted_drive = not active

func reset_mechanical():
	_last_blink_on = false
	_last_gear = 1
	_rev_timer = 0.0
	_last_impulse = 0.0
	_last_curb_hit = 0.0

func step_drive(real_dt: float, car, mode: int, blink_on: bool, blink_active: bool, in_tunnel_factor: float, on_curb: bool, on_soil: bool, pass_intensity: float = 0.0, pass_pan: float = 0.0):
	_clock += real_dt
	var target_fade := 0.0 if _muted_drive else 1.0
	_drive_fade = lerpf(_drive_fade, target_fade, 1.0 - exp(-real_dt * 12.0))

	if not _headless and lp_filter != null:
		var base_cut := 1420.0 if mode == 0 else 6800.0
		lp_filter.cutoff_hz = lerpf(lp_filter.cutoff_hz, base_cut + in_tunnel_factor * 480.0, 1.0 - exp(-real_dt * 8.0))
	if not _headless and tunnel_reverb != null:
		tunnel_reverb.wet = lerpf(tunnel_reverb.wet, in_tunnel_factor * (0.26 if mode == 0 else 0.48), 1.0 - exp(-real_dt * 6.0))
	if not _headless and amb_lp != null:
		amb_lp.cutoff_hz = lerpf(amb_lp.cutoff_hz, 1200.0 if mode == 0 else 4400.0, 1.0 - exp(-real_dt * 6.0))

	if _drive_fade > 0.02 and not _headless:
		if blink_active:
			if blink_on != _last_blink_on:
				play_sfx("tick" if blink_on else "tock", -2.5 if mode == 0 else -8.5)
				_last_blink_on = blink_on
		else:
			_last_blink_on = false

		var gear := int(car.transmission.gear)
		if gear != _last_gear:
			play_sfx("gear_notch", -3.0 if mode == 0 else -9.0)
		if gear < 0:
			if _last_gear >= 0:
				_rev_timer = 0.0
			_rev_timer -= real_dt
			if _rev_timer <= 0.0:
				play_sfx("reverse_beep", -4.5 if mode == 0 else -10.5)
				_rev_timer = 0.92
		_last_gear = gear

		if car.bump > 0.42 and _clock - _last_curb_hit > 0.26:
			play_sfx("curb_thud", lerpf(-8.0, 0.0, clampf(car.bump, 0.0, 1.0)))
			_last_curb_hit = _clock
		if car.impulse > 260.0 and _clock - _last_impulse > 0.40:
			play_sfx("collision", lerpf(-6.0, 2.0, clampf((car.impulse - 260.0) / 1400.0, 0.0, 1.0)))
			_last_impulse = _clock

	if _headless or engine_pb == null or amb_pb == null:
		return
	var speed := absf(car.signed_speed)
	var rpm := float(car.transmission.rpm)
	var load := float(car.transmission.load)
	var liftoff := maxf(0.0, _prev_load - load)
	_prev_load = lerpf(_prev_load, load, 1.0 - exp(-real_dt * 6.0))
	var shifting := float(car.transmission.change_time) > 0.0
	var in_rev := int(car.transmission.gear) < 0
	var base_freq := maxf(16.0, rpm / 30.0)
	var gain := (0.044 if mode == 0 else 0.060) * (1.0 + 0.38 * in_tunnel_factor) * _drive_fade

	var n := mini(engine_pb.get_frames_available(), 1200)
	if n > 0:
		var buf := PackedVector2Array()
		buf.resize(n)
		var shift_dip := 0.70 if shifting else 1.0
		var surface_grit := 1.90 if on_soil else (1.58 if on_curb else 1.0)
		var brake_bite := 1.0 if (car.braking > 0.25 and speed > 1.2) else 0.0
		var load_growl := pow(clampf(load, 0.0, 1.0), 1.35)
		for i in n:
			_phase = fposmod(_phase + TAU * base_freq / 22050.0, TAU * 2.0)
			_phase2 = fposmod(_phase2 + TAU * (base_freq * 1.012) / 22050.0, TAU * 2.0)
			var r := randf_range(-1.0, 1.0)
			_tire_lp = _tire_lp * 0.88 + r * 0.12
			_tire_lp2 = _tire_lp2 * 0.96 + _tire_lp * 0.04
			_wind_lp = _wind_lp * 0.945 + r * 0.055
			# Rich 1.5L inline-4 firing harmonics + warm intake resonance + soft overrun burble
			var eng := (
				sin(_phase) * 0.92 +
				0.42 * sin(_phase * 2.0) +
				0.19 * sin(_phase * 3.0) * (0.4 + 0.6 * load_growl) +
				0.10 * sin(_phase * 4.0) * load_growl +
				0.26 * sin(_phase2 * 0.5) * (0.8 + 0.6 * liftoff)
			) * (0.26 + 0.72 * load) * shift_dip
			eng = tanh(eng * 1.12) * 0.88
			# Subtle straight-cut reverse gear whine proportional to reverse speed
			var rev_w := 0.0
			if in_rev and speed > 0.2:
				_rev_whine_ph = fposmod(_rev_whine_ph + TAU * (210.0 + speed * 85.0) / 22050.0, TAU)
				rev_w = sin(_rev_whine_ph) * minf(0.16, speed * 0.032)
			# Layered asphalt rumble (low-body hum + crisp tire tread texture)
			var tires := (_tire_lp2 * 1.45 + _tire_lp * 0.55) * (speed * 0.072 * surface_grit + minf(1.0, car.bump) * 1.35)
			var slip := r * (minf(0.24, car.slip_sound * 0.82) + brake_bite * 0.012 * (0.5 + 0.5 * sin(_phase * 8.0)))
			var wind := _wind_lp * (speed * speed * 0.0024)
			var sample := (eng + rev_w + tires + slip + wind) * gain
			buf[i] = Vector2(sample, sample)
		engine_pb.push_buffer(buf)

	# Ambient roadside breeze + oncoming traffic stereo Doppler whoosh
	var an := mini(amb_pb.get_frames_available(), 1200)
	if an > 0:
		var abuf := PackedVector2Array()
		abuf.resize(an)
		var again := (0.017 if mode == 0 else 0.031) * (1.0 + 0.42 * in_tunnel_factor)
		if _muted_drive:
			again = 0.013
		var w_gain := pass_intensity * (0.048 if mode == 0 else 0.095) * _drive_fade
		var pan_l := clampf(1.0 - pass_pan * 0.65, 0.35, 1.35)
		var pan_r := clampf(1.0 + pass_pan * 0.65, 0.35, 1.35)
		for i in an:
			_amb_phase = fposmod(_amb_phase + 0.16 / 22050.0 * TAU, TAU)
			var r := randf_range(-1.0, 1.0)
			_amb_lp_state = _amb_lp_state * 0.97 + r * 0.03
			_amb_lp2 = _amb_lp2 * 0.992 + _amb_lp_state * 0.008
			var gust := 0.72 + 0.28 * sin(_amb_phase)
			var base_amb := (_amb_lp2 * 2.7 + _amb_lp_state * 0.42) * gust * again
			# Band-shaped air rush for passing oncoming cars
			_whoosh_lp = _whoosh_lp * 0.84 + r * 0.16
			_whoosh_bp = _whoosh_bp * 0.96 + _whoosh_lp * 0.04
			var whoosh := (_whoosh_lp - _whoosh_bp * 0.55) * w_gain
			abuf[i] = Vector2(base_amb * 0.96 + whoosh * pan_l, base_amb * 1.04 + whoosh * pan_r)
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
