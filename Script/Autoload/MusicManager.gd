extends Node
## 背景音乐管理器（Autoload：MusicManager），跨场景常驻。
## 规则：首次播放随机选一首，之后按列表顺序循环。
## 想换歌单，改 TRACKS 即可；想调音量，改 VOLUME_DB。

signal track_changed(track_name: String)

const TRACKS := [
	"res://Resource/Sound/backmusic/backmusic1.mp3",
	"res://Resource/Sound/backmusic/backmusic2.mp3",
	"res://Resource/Sound/backmusic/backmusic3.mp3",
]
const VOLUME_DB := -10.0

var _player: AudioStreamPlayer
var _index := -1
var _track_name := ""


func _ready() -> void:
	randomize()
	_player = AudioStreamPlayer.new()
	_player.name = "BgmPlayer"
	_player.volume_db = VOLUME_DB
	add_child(_player)
	_player.finished.connect(_on_track_finished)
	GameState.music_enabled_changed.connect(_on_music_enabled_changed)
	_start_sequence()
	_apply_music_enabled(GameState.music_enabled)


## 随机起点，顺序循环。
func _start_sequence() -> void:
	if TRACKS.is_empty():
		return
	_index = randi() % TRACKS.size()
	_play_index(_index)


func _play_index(i: int) -> void:
	_index = posmod(i, TRACKS.size())
	var path: String = TRACKS[_index]
	var stream: AudioStream = load(path)
	if stream == null:
		push_warning("背景音乐加载失败：" + path)
		return
	_player.stream = stream
	_player.play()
	_track_name = path.get_file().get_basename()
	track_changed.emit(_track_name)


func _on_track_finished() -> void:
	_play_index(_index + 1)


func _on_music_enabled_changed(enabled: bool) -> void:
	_apply_music_enabled(enabled)


func _apply_music_enabled(enabled: bool) -> void:
	if _player:
		_player.stream_paused = not enabled


## 当前曲名（用于 UI 显示）。
func current_track_name() -> String:
	return _track_name


## 确保音乐在播放（从暂停/切场景恢复时用）。
func ensure_playing() -> void:
	if _player and _player.stream != null and not _player.playing:
		_player.play()


func _exit_tree() -> void:
	if _player:
		_player.stop()
		_player.stream = null
