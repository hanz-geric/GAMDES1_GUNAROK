extends Node
## Autoload: music, interface, combat foley, and character voice SFX.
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
	# Ultimate signature sounds that match each fighter's ultimate + personality
	&"sfx_caesar_march": "res://assets/audio/sfx/sfx_caesar_march.wav",
	&"sfx_caesar_royal": "res://assets/audio/sfx/sfx_caesar_royal.wav",
	&"sfx_tiger_summon": "res://assets/audio/sfx/sfx_tiger_summon.wav",
	&"sfx_zeus_charge": "res://assets/audio/sfx/sfx_zeus_charge.wav",
	&"sfx_zeus_storm": "res://assets/audio/sfx/sfx_zeus_storm.wav",
	&"sfx_simo_aim": "res://assets/audio/sfx/sfx_simo_aim.wav",
	&"sfx_simo_shot": "res://assets/audio/sfx/sfx_simo_shot.wav",
}

## Every champion has their OWN voice actor + lines (assets/audio/voice/<id>_<kind>.wav).
## Cached as "v_<id>_<kind>".  See tools/voice_spec.py for who says what.
const CHAMPION_IDS := [
	&"zeus", &"anubis", &"thor", &"ragnar", &"leonidas", &"susanoo", &"musashi",
	&"simo_hayha", &"julius_caesar", &"crazy_horse", &"lapu_lapu", &"nai_khanom_tom",
]
const VOICE_KINDS := [
	&"pick", &"ult", &"light1", &"light2", &"heavy1", &"heavy2",
	&"hurt_light", &"hurt_heavy", &"win", &"ko",
]

const SFX_VOICES := 12

var _sfx_cache: Dictionary = {}
var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _music_key: StringName = &""
var _voiced: Dictionary = {}
var _pick_player: AudioStreamPlayer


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
			var vkey := StringName("v_%s_%s" % [cid, kind])
			var vstream := _load_wav_safe("res://assets/audio/voice/%s_%s.wav" % [cid, kind])
			if vstream != null:
				_sfx_cache[vkey] = vstream
				_voiced[cid] = true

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
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is AudioStream:
			return loaded as AudioStream
	# Fallback: parse 16-bit PCM WAV directly from disk so new WAVs work immediately on F5!
	if not FileAccess.file_exists(res_path):
		return null
	var bytes := FileAccess.get_file_as_bytes(res_path)
	if bytes.size() < 44:
		return null
	var pos := 12
	var channels := 1
	var mix_rate := 22050
	var bits := 16
	var pcm := PackedByteArray()
	while pos + 8 <= bytes.size():
		var chunk_id := bytes.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_size := bytes.decode_u32(pos + 4)
		var data_start := pos + 8
		if chunk_id == "fmt " and data_start + 16 <= bytes.size():
			channels = bytes.decode_u16(data_start + 2)
			mix_rate = bytes.decode_u32(data_start + 4)
			bits = bytes.decode_u16(data_start + 14)
		elif chunk_id == "data":
			var data_end := mini(bytes.size(), data_start + int(chunk_size))
			pcm = bytes.slice(data_start, data_end)
			break
		pos = data_start + int(chunk_size) + (int(chunk_size) & 1)
	if pcm.is_empty():
		return null
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS if bits == 16 else AudioStreamWAV.FORMAT_8_BITS
	wav.stereo = channels > 1
	wav.mix_rate = mix_rate
	wav.data = pcm
	return wav


func get_sfx_stream(key: StringName) -> AudioStream:
	return _sfx_cache.get(key, null) as AudioStream


## True when this champion has their own recorded voice set.
func has_champion_voice(champion_id: StringName) -> bool:
	return _voiced.has(champion_id)


func champion_voice_key(champion_id: StringName, kind: StringName) -> StringName:
	return StringName("v_%s_%s" % [champion_id, kind])


## Character-select "picked!" line.  Cuts off the previous pick line so quick re-picks don't pile up.
func play_pick_voice(champion_id: StringName) -> void:
	var stream := get_sfx_stream(champion_voice_key(champion_id, &"pick"))
	if stream == null:
		return
	if _pick_player == null:
		_pick_player = AudioStreamPlayer.new()
		_pick_player.name = "PickVoicePlayer"
		add_child(_pick_player)
	_pick_player.stream = stream
	_pick_player.volume_db = 1.5
	_pick_player.play()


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


func _on_music_finished() -> void:
	# WAV files import without looping, so restart the track by hand.
	_music_player.play()
