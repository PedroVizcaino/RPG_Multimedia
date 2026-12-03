class_name MusicManagerData
extends Node

## Música original del juego (compuesta y sintetizada en tools/music/compose_music.py,
## sin copyright de terceros). Elige la pista según la escena activa y la cambia con
## un fundido cruzado. Los combates superponen su propia música y, al terminar,
## se recupera la pista de la escena.

const MUSIC_DIR: String = "res://assets/audio/music/"
const LOOPING_TRACKS: Array[StringName] = [
	&"title", &"village", &"wilds", &"house", &"battle", &"boss", &"victory", &"game_over",
]
const SCENE_TRACKS: Dictionary = {
	"res://scenes/title_screen.tscn": &"title",
	"res://scenes/controls_screen.tscn": &"title",
	"res://scenes/world.tscn": &"village",
	"res://scenes/north_zone.tscn": &"wilds",
	"res://scenes/east_zone.tscn": &"wilds",
	"res://scenes/west_zone.tscn": &"wilds",
	"res://scenes/northeast_zone.tscn": &"wilds",
	"res://scenes/victory_screen.tscn": &"victory",
	"res://scenes/game_over.tscn": &"game_over",
}
const DEFAULT_INTERIOR_TRACK: StringName = &"house"
const MUSIC_VOLUME_DB: float = -8.0
const SILENT_DB: float = -60.0
const FADE_TIME: float = 0.9
const BATTLE_FADE_TIME: float = 0.35

var _players: Array[AudioStreamPlayer] = []
var _active_index: int = 0
var _current_track: StringName = &""
var _scene_track: StringName = &""
var _in_battle: bool = false
var _streams: Dictionary = {}
var _tweens: Array[Tween] = [null, null]
var _jingle_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in 2:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "MusicPlayer%d" % i
		player.volume_db = SILENT_DB
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		_players.append(player)
	_jingle_player = AudioStreamPlayer.new()
	_jingle_player.name = "JinglePlayer"
	_jingle_player.volume_db = MUSIC_VOLUME_DB
	_jingle_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_jingle_player)

	SceneManager.transition_started.connect(_on_transition_started)
	SceneManager.scene_changed.connect(_on_scene_changed)


## Pista asociada a una escena: exteriores y pantallas por tabla, el resto (casas) "house".
func get_track_for_scene(scene_path: String) -> StringName:
	if SCENE_TRACKS.has(scene_path):
		return SCENE_TRACKS[scene_path]
	return DEFAULT_INTERIOR_TRACK


func play_track(track: StringName, fade_time: float = FADE_TIME) -> void:
	if track == _current_track and _players[_active_index].playing:
		return
	var stream: AudioStream = _get_stream(track)
	if stream == null:
		return
	_current_track = track
	var old_index: int = _active_index
	_active_index = 1 - _active_index
	_fade_player(old_index, SILENT_DB, fade_time, true)
	var new_player: AudioStreamPlayer = _players[_active_index]
	new_player.stream = stream
	new_player.volume_db = SILENT_DB
	new_player.play()
	_fade_player(_active_index, MUSIC_VOLUME_DB, fade_time, false)


func stop_music(fade_time: float = FADE_TIME) -> void:
	_current_track = &""
	for i: int in _players.size():
		_fade_player(i, SILENT_DB, fade_time, true)


func start_battle_music(is_boss: bool) -> void:
	_in_battle = true
	_jingle_player.stop()
	play_track(&"boss" if is_boss else &"battle", BATTLE_FADE_TIME)


## Sintonía corta de victoria en combate: silencia la música de batalla mientras suena.
func play_battle_won() -> void:
	stop_music(0.25)
	var stream: AudioStream = _get_stream(&"battle_win")
	if stream == null:
		return
	_jingle_player.stream = stream
	_jingle_player.play()


func end_battle_music() -> void:
	if not _in_battle:
		return
	_in_battle = false
	# Si el combate termina con un cambio de escena (derrota o jefe final),
	# la transición ya ha elegido la pista nueva.
	if SceneManager.is_transitioning:
		return
	_fade_out_jingle()
	if not _scene_track.is_empty():
		play_track(_scene_track)


func _on_transition_started(_from_scene: String, to_scene: String) -> void:
	_in_battle = false
	_fade_out_jingle()
	_scene_track = get_track_for_scene(to_scene)
	play_track(_scene_track)


func _on_scene_changed(scene_path: String) -> void:
	_scene_track = get_track_for_scene(scene_path)
	if not _in_battle:
		play_track(_scene_track)


func _fade_out_jingle() -> void:
	if not _jingle_player.playing:
		return
	var tween: Tween = create_tween()
	tween.tween_property(_jingle_player, "volume_db", SILENT_DB, 0.4)
	tween.tween_callback(_jingle_player.stop)
	tween.tween_callback(func() -> void: _jingle_player.volume_db = MUSIC_VOLUME_DB)


func _fade_player(index: int, target_db: float, duration: float, stop_after: bool) -> void:
	if _tweens[index] != null and _tweens[index].is_valid():
		_tweens[index].kill()
	var player: AudioStreamPlayer = _players[index]
	if stop_after and not player.playing:
		return
	var tween: Tween = create_tween()
	tween.tween_property(player, "volume_db", target_db, maxf(duration, 0.01))
	if stop_after:
		tween.tween_callback(player.stop)
	_tweens[index] = tween


func _get_stream(track: StringName) -> AudioStream:
	if _streams.has(track):
		return _streams[track]
	var path: String = MUSIC_DIR + String(track) + ".ogg"
	if not ResourceLoader.exists(path):
		push_warning("MusicManager: no se encuentra la pista '%s'." % path)
		return null
	var stream: AudioStream = load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = LOOPING_TRACKS.has(track)
	_streams[track] = stream
	return stream
