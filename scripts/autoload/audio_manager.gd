extends Node
## Autoload: music, interface, combat foley, Tekken-style character select announcer,
## and per-champion character voice SFX.
## Supports instant playback of newly generated WAV files via raw PCM AudioStreamWAV
## fallback even before Godot finishes importing them!

const MUSIC := {
	&"menu": preload("res://assets/audio/music/menu_theme.wav"),
	&"ancient_arena": preload("res://assets/audio/music/ancient_arena.wav"),
	&"battlefield": preload("res://assets/audio/music/battlefield.wav"),
	&"mythic_summit": preload("res://assets/audio/music/mythic_summit.wav"),
}

const SFX_PRELOADED := {
	&"ui_move": preload("res://assets/audio/sfx/ui_move.wav"),
	&"ui_confirm": preload("res://assets/audio/sfx/ui_confirm.wav"),
	&"ui_back": preload("res://assets/audio/sfx/ui_back.wav"),
	&"intro": preload("res://assets/audio/sfx/intro.wav"),
	&"round": preload("res://assets/audio/sfx/round.wav"),
	&"fight": preload("res://assets/audio/sfx/fight.wav"),
	&"ko": preload("res://assets/audio/sfx/ko.wav"),
	&"time_up": preload("res://assets/audio/sfx/time_up.wav"),
	&"timer_tick": preload("res://assets/audio/sfx/timer_tick.wav"),
	&"special_ready": preload("res://assets/audio/sfx/special_ready.wav"),
	&"win": preload("res://assets/audio/sfx/win.wav"),
	&"lose": preload("res://assets/audio/sfx/lose.wav"),
	&"whoosh_punch": preload("res://assets/audio/sfx/whoosh_punch.wav"),
	&"whoosh_kick": preload("res://assets/audio/sfx/whoosh_kick.wav"),
	&"whoosh_special": preload("res://assets/audio/sfx/whoosh_special.wav"),
	&"hit_light": preload("res://assets/audio/sfx/hit_light.wav"),
	&"hit_heavy": preload("res://assets/audio/sfx/hit_heavy.wav"),
	&"hit_special": preload("res://assets/audio/sfx/hit_special.wav"),
	&"block": preload("res://assets/audio/sfx/block.wav"),
	&"jump": preload("res://assets/audio/sfx/jump.wav"),
	&"knockdown": preload("res://assets/audio/sfx/knockdown.wav"),
	&"thunder": preload("res://assets/audio/sfx/thunder.wav"),
	&"rifle": preload("res://assets/audio/sfx/rifle.wav"),
}

const DYNAMIC_SFX_PATHS := {
	&"whoosh_blade": "res://assets/audio/sfx/whoosh_blade.wav",
	&"whoosh_heavy_weapon": "res://assets/audio/sfx/whoosh_heavy_weapon.wav",
	&"whoosh_hammer": "res://assets/audio/sfx/whoosh_hammer.wav",
	&"dash_whoosh": "res://assets/audio/sfx/dash_whoosh.wav",
	&"hit_slash_light": "res://assets/audio/sfx/hit_slash_light.wav",
	&"hit_slash_heavy": "res://assets/audio/sfx/hit_slash_heavy.wav",
	&"hit_blunt_heavy": "res://assets/audio/sfx/hit_blunt_heavy.wav",
	&"hit_counter": "res://assets/audio/sfx/hit_counter.wav",
	&"parry_clang": "res://assets/audio/sfx/parry_clang.wav",
	&"hit_guard_crush": "res://assets/audio/sfx/hit_guard_crush.wav",
	&"shield_block": "res://assets/audio/sfx/shield_block.wav",
	&"wall_bounce": "res://assets/audio/sfx/wall_bounce.wav",
	&"seize_grab": "res://assets/audio/sfx/seize_grab.wav",
	&"voice_grunt_light_1": "res://assets/audio/sfx/voice_grunt_light_1.wav",
	&"voice_grunt_light_2": "res://assets/audio/sfx/voice_grunt_light_2.wav",
	&"voice_grunt_heavy_1": "res://assets/audio/sfx/voice_grunt_heavy_1.wav",
	&"voice_grunt_heavy_2": "res://assets/audio/sfx/voice_grunt_heavy_2.wav",
	&"voice_hurt_light": "res://assets/audio/sfx/voice_hurt_light.wav",
	&"voice_hurt_heavy": "res://assets/audio/sfx/voice_hurt_heavy.wav",
	&"voice_ko": "res://assets/audio/sfx/voice_ko.wav",
	&"voice_ult_mortal": "res://assets/audio/sfx/voice_ult_mortal.wav",
	&"voice_ult_god": "res://assets/audio/sfx/voice_ult_god.wav",
	&"voice_victory": "res://assets/audio/sfx/voice_victory.wav",
	&"sfx_tiger_roar": "res://assets/audio/sfx/sfx_tiger_roar.wav",
	&"sfx_horse_gallop": "res://assets/audio/sfx/sfx_horse_gallop.wav",
	&"sfx_phalanx_spears": "res://assets/audio/sfx/sfx_phalanx_spears.wav",
	&"sfx_sword_storm": "res://assets/audio/sfx/sfx_sword_storm.wav",
	&"sfx_tidal_wave": "res://assets/audio/sfx/sfx_tidal_wave.wav",
	&"sfx_viking_warhorn": "res://assets/audio/sfx/sfx_viking_warhorn.wav",
	&"sfx_sniper_deadeye": "res://assets/audio/sfx/sfx_sniper_deadeye.wav",
	&"sfx_zeus_thunder": "res://assets/audio/sfx/sfx_zeus_thunder.wav",
	&"sfx_thor_mjolnir": "res://assets/audio/sfx/sfx_thor_mjolnir.wav",
	&"sfx_susanoo_tempest": "res://assets/audio/sfx/sfx_susanoo_tempest.wav",
	&"sfx_anubis_curse": "res://assets/audio/sfx/sfx_anubis_curse.wav",
	&"sfx_ult_clash": "res://assets/audio/sfx/sfx_ult_clash.wav",
	&"sfx_tag_switch": "res://assets/audio/sfx/sfx_tag_switch.wav",
	&"sfx_tekken_slowmo": "res://assets/audio/sfx/sfx_tekken_slowmo.wav",
	# K.O. impact (Street Fighter whack + Tekken sub boom), made by tools/generate_ko_sfx.py
	&"sfx_ko_hit": "res://assets/audio/sfx/sfx_ko_hit.wav",
	# Tekken-style character select lock-in sting
	&"sfx_select_sting": "res://assets/audio/sfx/sfx_select_sting.wav",
	# Ultimate signature sounds that match each fighter's ultimate + personality
	&"sfx_caesar_march": "res://assets/audio/sfx/sfx_caesar_march.wav",
	&"sfx_caesar_royal": "res://assets/audio/sfx/sfx_caesar_royal.wav",
	&"sfx_tiger_summon": "res://assets/audio/sfx/sfx_tiger_summon.wav",
	&"sfx_zeus_charge": "res://assets/audio/sfx/sfx_zeus_charge.wav",
	&"sfx_zeus_storm": "res://assets/audio/sfx/sfx_zeus_storm.wav",
	&"sfx_simo_aim": "res://assets/audio/sfx/sfx_simo_aim.wav",
	&"sfx_simo_shot": "res://assets/audio/sfx/sfx_simo_shot.wav",
	# Bespoke Ultimate cut-in ignition SFX for all remaining champions & bosses
	&"sfx_ignite_nai": "res://assets/audio/sfx/sfx_ignite_nai.wav",
	&"sfx_ignite_crazy_horse": "res://assets/audio/sfx/sfx_ignite_crazy_horse.wav",
	&"sfx_ignite_leonidas": "res://assets/audio/sfx/sfx_ignite_leonidas.wav",
	&"sfx_ignite_ragnar": "res://assets/audio/sfx/sfx_ignite_ragnar.wav",
	&"sfx_ignite_musashi": "res://assets/audio/sfx/sfx_ignite_musashi.wav",
	&"sfx_ignite_lapu_lapu": "res://assets/audio/sfx/sfx_ignite_lapu_lapu.wav",
	&"sfx_ignite_thor": "res://assets/audio/sfx/sfx_ignite_thor.wav",
	&"sfx_ignite_susanoo": "res://assets/audio/sfx/sfx_ignite_susanoo.wav",
	&"sfx_ignite_anubis": "res://assets/audio/sfx/sfx_ignite_anubis.wav",
	&"sfx_kei_blast": "res://assets/audio/sfx/sfx_kei_blast.wav",
	&"sfx_kei_mega_boom": "res://assets/audio/sfx/sfx_kei_mega_boom.wav",
	&"sfx_kei_monster_roar": "res://assets/audio/sfx/sfx_kei_monster_roar.wav",
	&"sfx_kei_transform_lightning": "res://assets/audio/sfx/sfx_kei_transform_lightning.wav",
	&"sfx_wojtek_artillery": "res://assets/audio/sfx/sfx_wojtek_artillery.wav",
	&"sfx_magellan_flintlock": "res://assets/audio/sfx/sfx_magellan_flintlock.wav",
	&"sfx_magellan_cannon": "res://assets/audio/sfx/sfx_magellan_cannon.wav",
	&"sfx_genghis_bow": "res://assets/audio/sfx/sfx_genghis_bow.wav",
	&"sfx_genghis_horde": "res://assets/audio/sfx/sfx_genghis_horde.wav",
	&"sfx_suntzu_fan": "res://assets/audio/sfx/sfx_suntzu_fan.wav",
	&"sfx_suntzu_seal": "res://assets/audio/sfx/sfx_suntzu_seal.wav",
	&"sfx_jack_blade": "res://assets/audio/sfx/sfx_jack_blade.wav",
	&"sfx_jack_mist": "res://assets/audio/sfx/sfx_jack_mist.wav",
	&"sfx_joan_radiance": "res://assets/audio/sfx/sfx_joan_radiance.wav",
	&"sfx_joan_banner": "res://assets/audio/sfx/sfx_joan_banner.wav",
	&"sfx_poseidon_wave": "res://assets/audio/sfx/sfx_poseidon_wave.wav",
	&"sfx_poseidon_kraken": "res://assets/audio/sfx/sfx_poseidon_kraken.wav",
	&"sfx_ignite_magellan": "res://assets/audio/sfx/sfx_ignite_magellan.wav",
	&"sfx_ignite_genghis_khan": "res://assets/audio/sfx/sfx_ignite_genghis_khan.wav",
	&"sfx_ignite_sun_tzu": "res://assets/audio/sfx/sfx_ignite_sun_tzu.wav",
	&"sfx_ignite_jack_the_ripper": "res://assets/audio/sfx/sfx_ignite_jack_the_ripper.wav",
	&"sfx_ignite_joan_of_arc": "res://assets/audio/sfx/sfx_ignite_joan_of_arc.wav",
	&"sfx_ignite_poseidon": "res://assets/audio/sfx/sfx_ignite_poseidon.wav",
	&"sfx_ignite_wojtek": "res://assets/audio/sfx/sfx_ignite_wojtek.wav",
	&"sfx_ignite_dev_king": "res://assets/audio/sfx/sfx_ignite_dev_king.wav",
	&"sfx_ignite_dev_kharl": "res://assets/audio/sfx/sfx_ignite_dev_kharl.wav",
	&"sfx_ignite_dev_hans": "res://assets/audio/sfx/sfx_ignite_dev_hans.wav",
	&"sfx_ignite_dev_jenny": "res://assets/audio/sfx/sfx_ignite_dev_jenny.wav",
}

## Every champion has their OWN distinct voice pack (assets/audio/voice/<id>_<kind>.wav)
## and optional Tekken-style announcer callout (assets/audio/announcer/announcer_<id>.wav).
const CHAMPION_IDS := [
	&"zeus", &"anubis", &"thor", &"ragnar", &"leonidas", &"susanoo", &"musashi",
	&"simo_hayha", &"julius_caesar", &"crazy_horse", &"lapu_lapu", &"nai_khanom_tom",
	&"magellan", &"genghis_khan", &"sun_tzu", &"jack_the_ripper", &"joan_of_arc", &"wojtek", &"poseidon",
	&"dev_kei", &"dev_king", &"dev_kharl", &"dev_jenny", &"dev_hans",
]
const VOICE_KINDS := [
	&"pick", &"ult", &"clash", &"light1", &"light2", &"heavy1", &"heavy2",
	&"hurt_light", &"hurt_heavy", &"win", &"ko",
]

const SFX_VOICES := 14

## No generated voice for these champions: character select / victory / ultimate / clash use their old scream instead.
## Crazy Horse and Leonidas have no dedicated scream set, so they use the old shared scream (their generated clips are
## ignored, which also makes their ultimate / clash fall back to that same scream, pitched per champion in fighter.gd).
## Tom keeps his own kiai clips.
const NO_SPOKEN_VOICE := []
## Anubis uses his V7 voice set (pick, grunts, hurt, KO) but has NO ultimate / clash / victory line.
const SKIP_KINDS := {}
const SCREAM_STANDINS := {}
## Pitch of the shared scream on select / victory (same value fighter.gd uses in the fight), so Leonidas keeps his deeper scream.
const SCREAM_PITCH := {&"leonidas": 0.93}
## Own-clip stand-ins that are not in the normal voice set (Leonidas is in NO_SPOKEN_VOICE, so his generated lines stay ignored).
const EXTRA_CLIPS := {
	&"v_leonidas_scream": "res://assets/audio/voice/leonidas_scream.wav",
	&"v_leonidas_clash": "res://assets/audio/voice/leonidas_clash.wav",
}
## Optional per-champion level trim (dB) for own-clip stand-ins: keeps the V7 select scream at the -5 dB it had in V7 select
## (PICK_SCREAM_DB -3 + this), and puts the ultimate close to its old -3 dB.
const SCREAM_GAIN_DB := {&"leonidas": -2.0}

## Character select levels.  The announcer's name call and the champion's spoken line are mastered to the SAME loudness
## (tools/elevenlabs_voice_director.py), so they are played at the same volume.  The old-scream stand-ins keep their own level.
const PICK_VOICE_DB := -5.0
const PICK_SCREAM_DB := -3.0
const PICK_QUEUE_MAX := 3

var _sfx_cache: Dictionary = {}
var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _music_key: StringName = &""
var _voiced: Dictionary = {}
var _announcer_player: AudioStreamPlayer
var _pick_player: AudioStreamPlayer
var _pick_queue: Array = []   # champion ids waiting for their name call + select line (they never cut each other)
var _pick_running := false
var _pick_serial := 0   # bumped by stop_pick_voice(): a sequence that wakes up with an old serial ends silently
var _line_player: AudioStreamPlayer
var _line_serial := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SFX_PRELOADED:
		_sfx_cache[key] = SFX_PRELOADED[key]
	for key in DYNAMIC_SFX_PATHS:
		var stream := _load_wav_safe(String(DYNAMIC_SFX_PATHS[key]))
		if stream != null:
			_sfx_cache[key] = stream
	for cid in CHAMPION_IDS:
		for kind in VOICE_KINDS:
			if NO_SPOKEN_VOICE.has(cid):
				break
			if (SKIP_KINDS.get(cid, []) as Array).has(kind):
				continue
			var vkey := StringName("v_%s_%s" % [cid, kind])
			var vstream := _load_wav_safe("res://assets/audio/voice/%s_%s.wav" % [cid, kind])
			if vstream != null:
				_sfx_cache[vkey] = vstream
				_voiced[cid] = true
		var ann_key := StringName("ann_%s" % cid)
		var ann_stream := _load_wav_safe("res://assets/audio/announcer/announcer_%s.wav" % cid)
		if ann_stream != null:
			_sfx_cache[ann_key] = ann_stream

	for ekey in EXTRA_CLIPS:
		var extra := _load_wav_safe(String(EXTRA_CLIPS[ekey]))
		if extra != null:
			_sfx_cache[ekey] = extra

	# The announcer's "K.O.!" shout (optional: tools/elevenlabs_voice_director.py --only ko --kinds ko_call)
	var ko_call := _load_wav_safe("res://assets/audio/announcer/announcer_ko.wav")
	if ko_call != null:
		_sfx_cache[&"ann_ko"] = ko_call

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.volume_db = -9.0
	add_child(_music_player)
	_music_player.finished.connect(_on_music_finished)
	for i in SFX_VOICES:
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer%d" % i
		add_child(player)
		_sfx_players.append(player)


func _load_wav_safe(res_path: String) -> AudioStream:
	# First try Godot's imported resource (only accept if non-empty > 0.05s!)
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is AudioStream and (loaded as AudioStream).get_length() > 0.05:
			return loaded as AudioStream
	# Direct disk WAV parser: handles 8-bit, 16-bit, 24-bit PCM, AND 32-bit float WAVs immediately on F5!
	if not FileAccess.file_exists(res_path):
		return null
	var bytes := FileAccess.get_file_as_bytes(res_path)
	if bytes.size() < 44:
		return null
	var pos := 12
	var audio_fmt := 1
	var channels := 1
	var mix_rate := 44100
	var bits := 16
	var raw_pcm := PackedByteArray()
	while pos + 8 <= bytes.size():
		var chunk_id := bytes.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_size := bytes.decode_u32(pos + 4)
		var data_start := pos + 8
		if chunk_id == "fmt " and data_start + 16 <= bytes.size():
			audio_fmt = bytes.decode_u16(data_start)
			channels = bytes.decode_u16(data_start + 2)
			mix_rate = bytes.decode_u32(data_start + 4)
			bits = bytes.decode_u16(data_start + 14)
		elif chunk_id == "data":
			var data_end := bytes.size() if (chunk_size == 0 or chunk_size >= 0x7FFFFFFF) else mini(bytes.size(), data_start + int(chunk_size))
			raw_pcm = bytes.slice(data_start, data_end)
			break
		pos = data_start + int(chunk_size) + (int(chunk_size) & 1)
	if raw_pcm.is_empty():
		return null
	var final_pcm := raw_pcm
	var fmt := AudioStreamWAV.FORMAT_16_BITS
	if bits == 8:
		fmt = AudioStreamWAV.FORMAT_8_BITS
	elif bits == 24:
		# Convert 24-bit PCM -> 16-bit PCM cleanly
		var n := raw_pcm.size() / 3
		final_pcm = PackedByteArray()
		final_pcm.resize(n * 2)
		for i in n:
			final_pcm[i * 2] = raw_pcm[i * 3 + 1]
			final_pcm[i * 2 + 1] = raw_pcm[i * 3 + 2]
	elif bits == 32 and audio_fmt == 3:
		# Convert 32-bit IEEE float WAV -> 16-bit PCM cleanly
		var n := raw_pcm.size() / 4
		final_pcm = PackedByteArray()
		final_pcm.resize(n * 2)
		for i in n:
			var s := clampi(int(round(raw_pcm.decode_float(i * 4) * 32767.0)), -32768, 32767)
			final_pcm.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = fmt
	wav.stereo = channels > 1
	wav.mix_rate = mix_rate
	wav.data = final_pcm
	return wav


func get_sfx_stream(key: StringName) -> AudioStream:
	var cached := _sfx_cache.get(key, null) as AudioStream
	if cached != null:
		return cached
	if DYNAMIC_SFX_PATHS.has(key):
		var loaded := _load_wav_safe(String(DYNAMIC_SFX_PATHS[key]))
		if loaded != null:
			_sfx_cache[key] = loaded
			return loaded
	return null


## True when this champion has their own voice set.
func has_champion_voice(champion_id: StringName) -> bool:
	return _voiced.has(champion_id)


func champion_voice_key(champion_id: StringName, kind: StringName) -> StringName:
	return StringName("v_%s_%s" % [champion_id, kind])


## Stream for this champion's select / victory line (their scream stand-in if they have no spoken line).
func line_stream(champion_id: StringName, kind: StringName) -> AudioStream:
	if SCREAM_STANDINS.has(champion_id) and (SCREAM_STANDINS[champion_id] as Dictionary).has(kind):
		return get_sfx_stream((SCREAM_STANDINS[champion_id] as Dictionary)[kind])
	return get_sfx_stream(champion_voice_key(champion_id, kind))


## Pitch for a champion's select / victory stand-in.  The shared scream is pitched per champion (Leonidas 0.93);
## a champion's own clip ("v_..." key) already has his voice, so it plays at 1.0 like Tom's.
func _scream_pitch(champion_id: StringName, kind: StringName) -> float:
	if not SCREAM_STANDINS.has(champion_id):
		return 1.0
	var key := String((SCREAM_STANDINS[champion_id] as Dictionary).get(kind, ""))
	if key.begins_with("v_"):
		return 1.0
	return float(SCREAM_PITCH.get(champion_id, 1.0))


## Key of a champion's OWN old-scream clip for this kind (e.g. Leonidas "ult" -> v_leonidas_scream), or &"" when the
## champion uses the shared scream / his normal voice set.  fighter.gd uses it for the ultimate and the ultimate clash.
func standin_own_clip_key(champion_id: StringName, kind: StringName) -> StringName:
	if not SCREAM_STANDINS.has(champion_id):
		return &""
	var key := StringName((SCREAM_STANDINS[champion_id] as Dictionary).get(kind, &""))
	if String(key).begins_with("v_") and get_sfx_stream(key) != null:
		return key
	return &""


## Level trim (dB) for that own-clip stand-in; 0.0 for the shared scream and for normal voice sets.
func standin_gain_db(champion_id: StringName, kind: StringName) -> float:
	if standin_own_clip_key(champion_id, kind) == &"":
		return 0.0
	return float(SCREAM_GAIN_DB.get(champion_id, 0.0))


func announcer_voice_key(champion_id: StringName) -> StringName:
	return StringName("ann_%s" % champion_id)


## Tekken-style Character Select sequence:
## 1) Dramatic lock-in sting, then the announcer calls the warrior's name (assets/audio/announcer/announcer_<id>.wav).
## 2) Then the warrior's own select line (v_<id>_pick, or their old scream for Crazy Horse / Tom / Leonidas).
## V15: lock-ins are QUEUED.  Before, the second player's lock-in stopped the first player's name call and replaced the
## first player's select line half-way (that was the "voice line gets cut" bug in 2-player select).  Now every
## sequence plays to the end, one after the other; if more than PICK_QUEUE_MAX are waiting the oldest waiting one is dropped.
func play_pick_voice(champion_id: StringName, replace_current: bool = true) -> void:
	_ensure_pick_players()
	play_sfx(&"sfx_select_sting", -2.5, 1.0)  # lock-in hit (separate player: it never cuts a voice)
	if replace_current:
		stop_pick_voice()  # end previous name announce/voice immediately when another character is selected
	_pick_queue.append(champion_id)
	while _pick_queue.size() > PICK_QUEUE_MAX:
		_pick_queue.pop_front()
	if not _pick_running:
		_run_pick_queue()


func _ensure_pick_players() -> void:
	if _announcer_player == null:
		_announcer_player = AudioStreamPlayer.new()
		_announcer_player.name = "AnnouncerPlayer"
		add_child(_announcer_player)
	if _pick_player == null:
		_pick_player = AudioStreamPlayer.new()
		_pick_player.name = "PickVoicePlayer"
		add_child(_pick_player)


func _run_pick_queue() -> void:
	_pick_running = true
	var my_serial := _pick_serial
	while not _pick_queue.is_empty():
		var cid: StringName = _pick_queue.pop_front()
		await _play_pick_sequence(cid, my_serial)
		if my_serial != _pick_serial:
			return  # stop_pick_voice() was called: it already reset the queue / running flag
	_pick_running = false


## Timer based (not the players' "finished" signal) so a sequence can never hang.
func _stream_seconds(stream: AudioStream, pitch: float = 1.0) -> float:
	return (stream.get_length() / maxf(pitch, 0.1)) + 0.03


func _play_pick_sequence(champion_id: StringName, serial: int = -1) -> void:
	var ann_stream := get_sfx_stream(announcer_voice_key(champion_id))
	var pick_stream := line_stream(champion_id, &"pick")
	if ann_stream != null:
		_announcer_player.stream = ann_stream
		_announcer_player.volume_db = PICK_VOICE_DB
		_announcer_player.pitch_scale = 1.0
		_announcer_player.play()
		await get_tree().create_timer(_stream_seconds(ann_stream)).timeout
		if serial != -1 and serial != _pick_serial:
			return
		if pick_stream != null:
			await get_tree().create_timer(0.04).timeout
	elif pick_stream != null:
		await get_tree().create_timer(0.18).timeout
	if pick_stream == null or (serial != -1 and serial != _pick_serial):
		return
	var is_scream := SCREAM_STANDINS.has(champion_id)
	var pitch := _scream_pitch(champion_id, &"pick") if is_scream else 1.0
	_pick_player.stream = pick_stream
	_pick_player.volume_db = (PICK_SCREAM_DB + standin_gain_db(champion_id, &"pick")) if is_scream else PICK_VOICE_DB
	_pick_player.pitch_scale = pitch
	_pick_player.play()
	await get_tree().create_timer(_stream_seconds(pick_stream, pitch)).timeout


## Victory / Defeat screens: plays a champion's spoken line (kind = &"win") once, after a short delay
## so the win / lose sting lands first.  Safe to call from a screen; stop_champion_line() cancels it.
func play_champion_line(champion_id: StringName, kind: StringName = &"win", delay_s: float = 0.5, volume_db: float = -3.0) -> void:
	_line_serial += 1
	var my_serial := _line_serial
	if _line_player == null:
		_line_player = AudioStreamPlayer.new()
		_line_player.name = "ChampionLinePlayer"
		add_child(_line_player)
	_line_player.stop()
	var stream := line_stream(champion_id, kind)
	if stream == null:
		return
	if delay_s > 0.0:
		await get_tree().create_timer(delay_s).timeout
	if my_serial != _line_serial or _line_player == null:
		return
	_line_player.stream = stream
	_line_player.volume_db = volume_db + standin_gain_db(champion_id, kind)
	_line_player.pitch_scale = _scream_pitch(champion_id, kind)
	_line_player.play()


## Leaving character select: silences the name call and the select line that are playing and drops anything still
## queued, so a voice never carries over onto the main menu / loading / match.
func stop_pick_voice() -> void:
	_pick_serial += 1
	_pick_queue.clear()
	_pick_running = false
	if _announcer_player != null:
		_announcer_player.stop()
	if _pick_player != null:
		_pick_player.stop()


## Character select: true while a name call / select line is playing or still waiting in the queue.
func pick_voice_busy() -> bool:
	return _pick_running or not _pick_queue.is_empty()


## Await this before leaving character select so the champion's voice finishes first (capped safely for Web audio).
func wait_pick_voice_done(max_wait_s: float = 3.5) -> void:
	var waited := 0.0
	var cap := minf(max_wait_s, 3.5)
	while pick_voice_busy() and waited < cap:
		await get_tree().create_timer(0.05).timeout
		waited += 0.05


func stop_champion_line() -> void:
	_line_serial += 1
	if _line_player != null:
		_line_player.stop()


## K.O.: Street Fighter style whack + clang and Tekken style sub boom (sfx_ko_hit), with the announcer's shout of
## "K.O.!" on top when assets/audio/announcer/announcer_ko.wav exists.
func play_ko() -> void:
	if get_sfx_stream(&"sfx_ko_hit") == null:
		play_sfx(&"ko")  # old synth sweep if the new file is missing
	else:
		play_sfx(&"sfx_ko_hit", -1.5)
	if get_sfx_stream(&"ann_ko") != null:
		play_sfx(&"ann_ko", -1.0)


## Round-end stinger: K.O. gets the full K.O. treatment, TIME / DECISION keep their single sfx.
func play_round_end_sound(key: StringName) -> void:
	if key == &"ko":
		play_ko()
	else:
		play_sfx(key)


func play_music(key: StringName) -> void:
	if key == _music_key and _music_player.playing:
		return
	if not MUSIC.has(key):
		return
	_music_key = key
	_music_player.stream = MUSIC[key]
	_music_player.play()


func play_sfx(key: StringName, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var stream := get_sfx_stream(key)
	if stream == null:
		return
	var player := _sfx_players[_next_voice]
	_next_voice = (_next_voice + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


## Dedicated non-stealable one-shot SFX player (never cut off by cut-ins, hitstop, or pooled SFX!).
func play_priority_sfx(key: StringName, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var stream := get_sfx_stream(key)
	var use_pitch := pitch_scale
	if stream == null:
		push_warning("[AudioManager] Priority SFX missing/empty: %s — using fallback" % String(key))
		if key == &"sfx_kei_transform_lightning":
			stream = get_sfx_stream(&"thunder")
		elif key == &"sfx_kei_monster_roar":
			stream = get_sfx_stream(&"voice_ult_god")
			use_pitch = 0.62
		elif key == &"sfx_kei_mega_boom":
			stream = get_sfx_stream(&"hit_special")
			use_pitch = 0.55
	if stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = use_pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _on_music_finished() -> void:
	# WAV files import without looping, so restart the track by hand.
	_music_player.play()
