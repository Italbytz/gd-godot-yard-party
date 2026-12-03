class_name PartySoundManager
extends Node

## Audio manager for Couch Party: FluidSynth music loops + SoX-processed SFX pool.
## Connects automatically to MinigameBase signals via bind_sim().

var _is_headless: bool = false
var _players: Array[AudioStreamPlayer] = []
var _pool_size: int = 8
var _pool_idx: int = 0
var _sfx_tracks: Dictionary = {}

var _music_player: AudioStreamPlayer
var _music_tracks: Dictionary = {}
var _current_music_key: String = ""
var _music_vol: float = 0.8
var _music_muted: bool = false
var _sfx_muted: bool = false

const MUSIC_PATHS := {
	"lobby": "res://assets/audio/music/music_lobby.ogg",
	"minigame": "res://assets/audio/music/music_minigame.ogg",
	"victory": "res://assets/audio/music/music_victory.ogg",
}

const SFX_PATHS := {
	"jump": "res://assets/audio/sfx/sfx_jump.ogg",
	"bump": "res://assets/audio/sfx/sfx_bump.ogg",
	"hit": "res://assets/audio/sfx/sfx_hit.ogg",
	"explosion": "res://assets/audio/sfx/sfx_explosion.ogg",
	"eliminate": "res://assets/audio/sfx/sfx_eliminate.ogg",
	"pickup": "res://assets/audio/sfx/sfx_pickup.ogg",
	"score": "res://assets/audio/sfx/sfx_score.ogg",
	"alert": "res://assets/audio/sfx/sfx_alert.ogg",
	"fail": "res://assets/audio/sfx/sfx_fail.ogg",
	"action": "res://assets/audio/sfx/sfx_action.ogg",
	"round_win": "res://assets/audio/sfx/sfx_round_win.ogg",
}

const SIM_SIGNAL_SFX := {
	"player_jumped": "jump",
	"player_bumped": "bump",
	"player_hit": "hit",
	"boat_hit": "hit",
	"core_hit": "hit",
	"bomb_exploded": "explosion",
	"player_eliminated": "eliminate",
	"player_fell": "eliminate",
	"runner_eliminated": "eliminate",
	"item_picked": "pickup",
	"player_succeeded": "pickup",
	"ghost_banished": "pickup",
	"item_scored": "score",
	"player_escaped": "score",
	"boat_finished": "score",
	"wave_alert": "alert",
	"prompt_shown": "alert",
	"signal_shown": "alert",
	"player_failed": "fail",
	"boat_paddled": "action",
	"pulse_triggered": "action",
	"ball_launched": "action",
	"bomb_launched": "action",
	"round_ended": "round_win",
}


func _ready() -> void:
	_is_headless = (DisplayServer.get_name() == "headless") or (AudioServer.get_driver_name() == "Dummy")
	if _is_headless:
		return

	for _i in range(_pool_size):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

	for k in SFX_PATHS:
		var path: String = SFX_PATHS[k]
		if ResourceLoader.exists(path):
			_sfx_tracks[k] = load(path)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "Master"
	add_child(_music_player)
	_apply_music_volume()

	for k in MUSIC_PATHS:
		var path: String = MUSIC_PATHS[k]
		if ResourceLoader.exists(path):
			var st = load(path)
			if st is AudioStreamOggVorbis:
				st.loop = true
			_music_tracks[k] = st


func play_music(track_key: String) -> void:
	if _is_headless or _music_player == null:
		return
	if track_key == "" or track_key == "none":
		_current_music_key = ""
		_music_player.stop()
		return
	if _current_music_key == track_key and _music_player.playing:
		return
	var st = _music_tracks.get(track_key)
	if st == null:
		return
	_current_music_key = track_key
	_music_player.stream = st
	_music_player.play()


func set_music_volume(linear: float) -> void:
	_music_vol = clampf(linear, 0.0, 1.0)
	_apply_music_volume()


func set_music_muted(muted: bool) -> void:
	_music_muted = muted
	_apply_music_volume()


func set_sfx_muted(muted: bool) -> void:
	_sfx_muted = muted


func _apply_music_volume() -> void:
	if _music_player == null:
		return
	if _music_muted or _music_vol <= 0.01:
		_music_player.volume_db = -80.0
	else:
		_music_player.volume_db = linear_to_db(_music_vol) - 10.0


func play_sfx(key: String, pitch_jitter: float = 0.06, vol_db: float = -4.0) -> void:
	if _is_headless or _sfx_muted or _players.is_empty():
		return
	var st = _sfx_tracks.get(key)
	if st == null:
		return
	var p := _players[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool_size
	p.stream = st
	p.volume_db = vol_db
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	p.play()


func bind_sim(sim: Object) -> void:
	if sim == null:
		return
	var sig_args: Dictionary = {}
	for sig in sim.get_signal_list():
		sig_args[sig["name"]] = (sig["args"] as Array).size()

	for sig_name in SIM_SIGNAL_SFX:
		if sig_args.has(sig_name):
			var argc: int = int(sig_args[sig_name])
			var sfx_key: String = SIM_SIGNAL_SFX[sig_name]
			var cb := Callable(self, "_on_sim_sfx").bind(sfx_key)
			if argc > 0:
				cb = cb.unbind(argc)
			sim.connect(sig_name, cb)

	if sig_args.has("door_tested"):
		sim.connect("door_tested", Callable(self, "_on_door_tested"))


func _on_sim_sfx(sfx_key: String) -> void:
	play_sfx(sfx_key)


func _on_door_tested(_floor_idx: int, _door_idx: int, is_open: bool) -> void:
	play_sfx("action" if is_open else "fail")
