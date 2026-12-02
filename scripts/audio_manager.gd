extends Node

signal mute_changed(muted: bool)

var _click: AudioStreamPlayer
var _release: AudioStreamPlayer
var _engine: AudioStreamPlayer
var _triumph: AudioStreamPlayer
var _bgm: AudioStreamPlayer
var _skid: AudioStreamPlayer
var _bark: AudioStreamPlayer
var _spot: AudioStreamPlayer

var engine_volume_db := -8.0
var skid_volume_db := -16.0
var bgm_volume_db := -12.0

# Bus-based mixer settings (persisted via SaveManager)
const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
var master_volume_db := 0.0
var sfx_volume_db := 0.0
var music_volume_db := 0.0
var muted := false

func _ready() -> void:
	_setup_buses()
	_refresh_nodes()
	_create_beep_sounds()
	_setup_bgm()
	_apply_buses()
	_load_audio_settings()

func _setup_buses() -> void:
	# Ensure dedicated Music and SFX buses exist, both routed to Master.
	if AudioServer.get_bus_index(MUSIC_BUS) == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, MUSIC_BUS)
		AudioServer.set_bus_send(i, "Master")
	if AudioServer.get_bus_index(SFX_BUS) == -1:
		AudioServer.add_bus()
		var j := AudioServer.bus_count - 1
		AudioServer.set_bus_name(j, SFX_BUS)
		AudioServer.set_bus_send(j, "Master")

func _apply_buses() -> void:
	# Route the music player to the Music bus and every effect to the SFX bus.
	if _bgm: _bgm.bus = MUSIC_BUS
	for p in [_click, _release, _engine, _triumph, _skid, _bark, _spot]:
		if p:
			p.bus = SFX_BUS

func _load_audio_settings() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("get_audio"):
		var a: Dictionary = sm.call("get_audio")
		master_volume_db = float(a.get("master_db", 0.0))
		sfx_volume_db = float(a.get("sfx_db", 0.0))
		music_volume_db = float(a.get("music_db", 0.0))
		muted = bool(a.get("muted", false))
	_apply_master()
	_apply_sfx()
	_apply_music()

func _apply_master() -> void:
	AudioServer.set_bus_volume_db(0, master_volume_db)
	AudioServer.set_bus_mute(0, muted)

func _apply_sfx() -> void:
	var i := AudioServer.get_bus_index(SFX_BUS)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, sfx_volume_db)

func _apply_music() -> void:
	var i := AudioServer.get_bus_index(MUSIC_BUS)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, music_volume_db)

func _refresh_nodes() -> void:
	# Try to resolve players in the running scene. Safe if not found.
	var root := get_tree().get_current_scene()
	if root == null:
		return
	# Only override from scene if nodes actually exist; otherwise keep existing players
	var click_node := root.get_node_or_null("Audio/Click")
	if click_node:
		_click = click_node
	var release_node := root.get_node_or_null("Audio/Release")
	if release_node:
		_release = release_node
	var engine_node := root.get_node_or_null("Audio/Engine")
	if engine_node:
		_engine = engine_node
	var triumph_node := root.get_node_or_null("Audio/Triumph")
	if triumph_node:
		_triumph = triumph_node
	var skid_node := root.get_node_or_null("Audio/Skid")
	if skid_node:
		_skid = skid_node
	var bark_node := root.get_node_or_null("Audio/Bark")
	if bark_node:
		_bark = bark_node
	var spot_node := root.get_node_or_null("Audio/Spot")
	if spot_node:
		_spot = spot_node
	
	var created_any := false
	# Create engine player if it doesn't exist at all
	if not _engine:
		_engine = AudioStreamPlayer.new()
		add_child(_engine)
		_engine.volume_db = -8.0
		created_any = true
	
	# Create triumph player if it doesn't exist
	if not _triumph:
		_triumph = AudioStreamPlayer.new()
		add_child(_triumph)
		_triumph.volume_db = -3.0
		created_any = true
	
	# Create skid player if it doesn't exist
	if not _skid:
		_skid = AudioStreamPlayer.new()
		add_child(_skid)
		_skid.volume_db = -30.0
		created_any = true
	
	# Create bark/notice player if it doesn't exist
	if not _bark:
		_bark = AudioStreamPlayer.new()
		add_child(_bark)
		_bark.volume_db = -3.0
		created_any = true
	
	# Create spot player if it doesn't exist
	if not _spot:
		_spot = AudioStreamPlayer.new()
		add_child(_spot)
		_spot.volume_db = -6.0
		created_any = true
	
	# If we created any new players, ensure their streams are loaded
	if created_any:
		_create_beep_sounds()
	_apply_buses()

func _create_beep_sounds() -> void:
	# Create simple beep sounds using AudioStreamWAV
	if _click:
		_click.stream = _generate_beep(1000.0, 0.1)
		_click.volume_db = -6.0
	
	if _release:
		_release.stream = _generate_beep(600.0, 0.12)
		_release.volume_db = -6.0
	
	# Use sampled sounds from the sounds directory for engine/throttle, triumph, skid and bark
	if _engine:
		var engine_stream: AudioStream = load("res://sounds/throttle.ogg") as AudioStream
		if engine_stream:
			_engine.stream = engine_stream
			_engine.volume_db = engine_volume_db
		
	if _triumph:
		var cheer_stream: AudioStream = load("res://sounds/cheer.ogg") as AudioStream
		if cheer_stream:
			_triumph.stream = cheer_stream
			_triumph.volume_db = -3.0
	
	if _skid:
		var skid_stream: AudioStream = load("res://sounds/tirescreech.ogg") as AudioStream
		if skid_stream:
			_skid.stream = skid_stream
			_skid.volume_db = skid_volume_db
	
	if _bark:
		var bark_stream: AudioStream = load("res://sounds/bark2.ogg") as AudioStream
		if bark_stream:
			_bark.stream = bark_stream
			_bark.volume_db = -3.0
	
	if _spot:
		var spot_stream: AudioStream = load("res://sounds/spot.ogg") as AudioStream
		if spot_stream:
			_spot.stream = spot_stream
			_spot.volume_db = -6.0

func _generate_beep(frequency: float, duration: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var samples := int(sample_rate * duration)
	var data := PackedFloat32Array()
	
	for i in samples:
		var t := float(i) / sample_rate
		var amplitude := sin(2.0 * PI * frequency * t) * 0.3
		# Fade out to avoid clicks
		if t > duration * 0.8:
			var fade := 1.0 - (t - duration * 0.8) / (duration * 0.2)
			amplitude *= fade
		data.append(amplitude)
	
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	
	# Convert float data to 16-bit PCM (little-endian)
	var pcm_data := PackedByteArray()
	for sample in data:
		var int_sample := int(sample * 32767.0)
		int_sample = clamp(int_sample, -32768, 32767)
		# Encode as 16-bit little-endian
		pcm_data.append(int_sample & 0xFF)
		pcm_data.append((int_sample >> 8) & 0xFF)
	
	wav.data = pcm_data
	return wav

func _generate_triumph_sound() -> AudioStreamWAV:
	var sample_rate := 22050
	var duration := 1.5
	var samples := int(sample_rate * duration)
	var data := PackedFloat32Array()
	
	# Create a triumphant chord progression
	var frequencies = [523.25, 659.25, 783.99]  # C5, E5, G5 major chord
	
	for i in samples:
		var t := float(i) / sample_rate
		var amplitude := 0.0
		
		# Add harmonics for richer sound
		for freq in frequencies:
			amplitude += sin(2.0 * PI * freq * t) * 0.15
			amplitude += sin(2.0 * PI * freq * 2.0 * t) * 0.05  # Octave harmonic
		
		# Add some vibrato
		amplitude *= (1.0 + 0.1 * sin(2.0 * PI * 6.0 * t))
		
		# Envelope: attack, sustain, decay
		var envelope := 1.0
		if t < 0.1:
			envelope = t / 0.1  # Attack
		elif t > duration - 0.3:
			envelope = (duration - t) / 0.3  # Decay
		
		amplitude *= envelope
		data.append(amplitude)
	
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	
	# Convert float data to 16-bit PCM
	var pcm_data := PackedByteArray()
	for sample in data:
		var int_sample := int(sample * 32767.0)
		int_sample = clamp(int_sample, -32768, 32767)
		pcm_data.append(int_sample & 0xFF)
		pcm_data.append((int_sample >> 8) & 0xFF)
	
	wav.data = pcm_data
	return wav

func click() -> void:
	if _click == null: _refresh_nodes()
	if _click and _click.stream:
		_click.play()

func release() -> void:
	if _release == null: _refresh_nodes()
	if _release and _release.stream:
		_release.play()

func thrust(on: bool) -> void:
	if _engine == null: _refresh_nodes()
	if _engine and _engine.stream:
		if on:
			_engine.volume_db = engine_volume_db
			if not _engine.playing:
				_engine.play()
		else:
			# Stop engine sound completely when not throttling
			_engine.stop()

func skid(on: bool) -> void:
	if _skid == null: _refresh_nodes()
	if _skid and _skid.stream:
		if on:
			if not _skid.playing:
				_skid.play()
		else:
			_skid.stop()

func triumph() -> void:
	# Duck background music slightly so cheer is clearly audible
	if _bgm and _bgm.stream:
		_bgm.volume_db = -20.0
	if _triumph and _triumph.stream:
		# Ensure we restore BGM when triumph finishes
		if not _triumph.is_connected("finished", Callable(self, "_on_triumph_finished")):
			_triumph.finished.connect(Callable(self, "_on_triumph_finished"))
		_triumph.play()

func _on_triumph_finished() -> void:
	# Restore background music level after cheer
	if _bgm and _bgm.stream:
		_bgm.volume_db = bgm_volume_db

func set_engine_volume_db(v: float) -> void:
	engine_volume_db = v
	if _engine:
		_engine.volume_db = v

func set_skid_volume_db(v: float) -> void:
	skid_volume_db = v
	if _skid:
		_skid.volume_db = v

func set_bgm_volume_db(v: float) -> void:
	bgm_volume_db = v
	if _bgm:
		_bgm.volume_db = v

func get_engine_volume_db() -> float:
	return engine_volume_db

func get_skid_volume_db() -> float:
	return skid_volume_db

func get_bgm_volume_db() -> float:
	return bgm_volume_db

# --- Mixer (Master / SFX / Music buses + Mute) ---------------------------

func set_master_volume_db(v: float) -> void:
	master_volume_db = v
	_apply_master()
	_persist_audio("master_db", v)

func get_master_volume_db() -> float:
	return master_volume_db

func set_sfx_volume_db(v: float) -> void:
	sfx_volume_db = v
	_apply_sfx()
	_persist_audio("sfx_db", v)

func get_sfx_volume_db() -> float:
	return sfx_volume_db

func set_music_volume_db(v: float) -> void:
	music_volume_db = v
	_apply_music()
	_persist_audio("music_db", v)

func get_music_volume_db() -> float:
	return music_volume_db

func set_muted(m: bool) -> void:
	muted = m
	_apply_master()
	_persist_audio("muted", m)
	mute_changed.emit(m)

func is_muted() -> bool:
	return muted

func toggle_mute() -> bool:
	set_muted(not muted)
	return muted

func _persist_audio(key: String, value) -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("set_audio_value"):
		sm.call("set_audio_value", key, value)

func bark_notice() -> void:
	if _bark == null: _refresh_nodes()
	if _bark and _bark.stream:
		_bark.play()

func spot() -> void:
	if _spot == null: _refresh_nodes()
	if _spot and _spot.stream:
		_spot.play()

func _setup_bgm() -> void:
	if not _bgm:
		_bgm = AudioStreamPlayer.new()
		add_child(_bgm)
	var bgm_stream: AudioStream = load("res://sounds/background_music.ogg") as AudioStream
	if bgm_stream:
		_bgm.stream = bgm_stream
		_bgm.volume_db = bgm_volume_db
		if not _bgm.is_connected("finished", Callable(self, "_on_bgm_finished")):
			_bgm.finished.connect(Callable(self, "_on_bgm_finished"))
		if not _bgm.playing:
			_bgm.play()

func _on_bgm_finished() -> void:
	if _bgm and _bgm.stream:
		_bgm.play()
