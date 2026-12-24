extends Node

# Adaptive Northern Folk-Horror Music & Foley Audio Director («Чёрная Икона»)
# - 9 music tracks with equal-power crossfades; each plays its intro once, then loops from "from" (seconds)
# - battle_lik and battle_iznanka share a 120 BPM grid that starts on a downbeat,
#   so the hand flips between them exactly on the beat
# - Continuous beeswax fire crackle & northern wind ambience scaling with Candle level
# - 16 tactile acoustic foley & folk-horror sound effects (zero electronic sine beeps)

const MUSIC := {
	"cover": 2.18576,
	"story": 0.0,
	"trail": 22.06204,
	"battle_lik": 4.0,
	"battle_iznanka": 0.0,
	"boss": 41.61633,
	"rest": 2.0,
	"victory": 0.0,
	"defeat": 0.0
}
const BAR := 2.0 # seconds in a 4/4 bar at 120 BPM
const RESUMED := ["trail", "rest"] # visited often and briefly: they go on from where they stopped

var muted := false
var music_muted := false
var music_vol := 0.85
var sfx_vol := 0.92

var tracks := {}
var bank := {}

var music_a: AudioStreamPlayer
var music_b: AudioStreamPlayer
var active_slot := 0 # 0 -> music_a is target, 1 -> music_b is target
var current_track := ""
var gain_a := 0.0 # 0..1 along the crossfade
var gain_b := 0.0
var left_at := {}

var amb_player: AudioStreamPlayer
var amb_target_db := -18.0

var sfx_players: Array[AudioStreamPlayer] = []

func _ready() -> void:
	music_a = AudioStreamPlayer.new()
	music_b = AudioStreamPlayer.new()
	music_a.volume_db = -80.0
	music_b.volume_db = -80.0
	add_child(music_a)
	add_child(music_b)

	amb_player = AudioStreamPlayer.new()
	amb_player.volume_db = -20.0
	add_child(amb_player)

	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		sfx_players.append(p)

	for id in MUSIC:
		var st: AudioStreamOggVorbis = load("res://audio/music_%s.ogg" % id)
		st.loop = true
		st.loop_offset = MUSIC[id]
		tracks[id] = st

	var amb_stream := _load_wav("res://audio/amb_candle_wind.wav", true)
	if amb_stream != null:
		amb_player.stream = amb_stream
		amb_player.play()

	var sfx_map := {
		"button": "res://audio/sfx_button.wav",
		"page": "res://audio/sfx_page.wav",
		"card": "res://audio/sfx_card_pick.wav",
		"card_play": "res://audio/sfx_card_play.wav",
		"hit": "res://audio/sfx_hit.wav",
		"ward": "res://audio/sfx_ward.wav",
		"stitch": "res://audio/sfx_stitch.wav",
		"wax_seal": "res://audio/sfx_wax_seal.wav",
		"bell": "res://audio/sfx_bell.wav",
		"flip": "res://audio/sfx_flip.wav",
		"candle_up": "res://audio/sfx_candle_up.wav",
		"candle_down": "res://audio/sfx_candle_down.wav",
		"coins": "res://audio/sfx_coins.wav",
		"relic": "res://audio/sfx_relic.wav",
		"victory": "res://audio/sfx_victory.wav",
		"defeat": "res://audio/sfx_defeat.wav"
	}
	for k in sfx_map:
		var st := _load_wav(sfx_map[k], false)
		if st != null:
			bank[k] = st

	set_music("cover")

func _load_wav(res_path: String, make_loop: bool) -> AudioStreamWAV:
	if not ResourceLoader.exists(res_path):
		return null
	var st = load(res_path)
	if st is AudioStreamWAV:
		var wav: AudioStreamWAV = st
		if make_loop:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var bytes_per_frame := (2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if wav.stereo else 1)
			if bytes_per_frame > 0 and wav.data.size() > bytes_per_frame:
				wav.loop_end = int(wav.data.size() / bytes_per_frame) - 1
		return wav
	return null

func set_music(track_id: String) -> void:
	if track_id == current_track or not tracks.has(track_id):
		return
	var cur_p := music_a if active_slot == 0 else music_b
	var nxt_p := music_b if active_slot == 0 else music_a
	var pos := cur_p.get_playback_position() if cur_p.playing else 0.0
	left_at[current_track] = pos
	var seek := 0.0
	if current_track.begins_with("battle_") and track_id.begins_with("battle_"):
		seek = synced_position(pos, track_id)
	elif track_id in RESUMED:
		seek = float(left_at.get(track_id, 0.0))
	current_track = track_id
	active_slot = 1 - active_slot
	# Coming straight back to a track that is still fading out: just raise it again
	if nxt_p.playing and nxt_p.stream == tracks[track_id]:
		return
	nxt_p.stream = tracks[track_id]
	if active_slot == 0:
		gain_a = 0.0
	else:
		gain_b = 0.0
	nxt_p.volume_db = -60.0
	if not muted and not music_muted:
		nxt_p.play(seek)

# Same place in the bar on another battle track; past its end, wrap by whole bars
func synced_position(pos: float, track_id: String) -> float:
	var length: float = tracks[track_id].get_length()
	var body := length - float(MUSIC[track_id])
	while pos >= length - 0.05:
		pos -= body
	return maxf(pos, fposmod(pos, BAR))

func track_for(mode: String, screen: String, iznanka: bool, is_boss: bool) -> String:
	if mode != "":
		return "story" if mode == "prologue" else "cover"
	match screen:
		"class_intro", "chapter", "crossroad": return "story"
		"victory", "defeat": return screen
		"battle": return "boss" if is_boss else ("battle_iznanka" if iznanka else "battle_lik")
		"shop", "seal", "stitch", "rest": return "rest"
		"": return "cover"
	return "trail"

func update_scene_audio(mode: String, screen: String, iznanka: bool, is_boss: bool, candle_level: int) -> void:
	set_music(track_for(mode, screen, iznanka, is_boss))

	# Scale warm beeswax fire crackle & draft ambience subtly with candle level
	var norm_c := clampf(float(candle_level) / 5.0, 0.0, 1.0)
	amb_target_db = lerpf(-21.0, -14.5, norm_c)
	if amb_player != null:
		amb_player.pitch_scale = lerpf(0.92, 1.04, norm_c)

func start_drone(iznanka: bool) -> void:
	# Backwards-compatible hook used by combat transitions
	if current_track.begins_with("battle_"):
		set_music("battle_iznanka" if iznanka else "battle_lik")

func _process(delta: float) -> void:
	if muted:
		if music_a.playing:
			music_a.stop()
		if music_b.playing:
			music_b.stop()
		if amb_player.playing:
			amb_player.stop()
		return

	if amb_player.stream != null and not amb_player.playing:
		amb_player.play()
	amb_player.volume_db = lerpf(amb_player.volume_db, amb_target_db + linear_to_db(maxf(0.0001, sfx_vol)), minf(1.0, delta * 3.0))

	var target_p := music_a if active_slot == 0 else music_b
	var fade_p := music_b if active_slot == 0 else music_a

	if music_muted:
		if music_a.playing:
			music_a.stop()
		if music_b.playing:
			music_b.stop()
		return

	if target_p.stream != null and not target_p.playing:
		target_p.play()

	var step := delta * 0.65
	gain_a = move_toward(gain_a, 1.0 if active_slot == 0 else 0.0, step)
	gain_b = move_toward(gain_b, 1.0 if active_slot == 1 else 0.0, step)
	var base_db := linear_to_db(maxf(0.0001, music_vol)) - 3.0
	music_a.volume_db = base_db + linear_to_db(maxf(0.001, sin(gain_a * PI * 0.5)))
	music_b.volume_db = base_db + linear_to_db(maxf(0.001, sin(gain_b * PI * 0.5)))
	if fade_p.playing and (gain_b if active_slot == 0 else gain_a) <= 0.0:
		fade_p.stop()

func toggle_mute() -> bool:
	muted = not muted
	if not muted and current_track != "" and tracks.has(current_track):
		var target_p := music_a if active_slot == 0 else music_b
		target_p.stream = tracks[current_track]
		target_p.volume_db = linear_to_db(maxf(0.0001, music_vol)) - 3.0
		target_p.play()
		if amb_player.stream != null:
			amb_player.play()
	return muted

func toggle_music_only() -> bool:
	music_muted = not music_muted
	if not music_muted and not muted and current_track != "" and tracks.has(current_track):
		var target_p := music_a if active_slot == 0 else music_b
		target_p.stream = tracks[current_track]
		target_p.play()
	return music_muted

func play(kind: String, pitch_jitter := 0.045, vol_offset_db := 0.0) -> void:
	if muted:
		return
	var key := kind
	if not bank.has(key):
		if key == "card_play" and bank.has("card"):
			key = "card"
		else:
			return
	var base_db := linear_to_db(maxf(0.0001, sfx_vol)) - 3.0 + vol_offset_db
	for p in sfx_players:
		if not p.playing:
			p.stream = bank[key]
			p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
			p.volume_db = base_db
			p.play()
			return
	sfx_players[0].stream = bank[key]
	sfx_players[0].pitch_scale = 1.0
	sfx_players[0].volume_db = base_db
	sfx_players[0].play()
