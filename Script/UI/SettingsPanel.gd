extends Control
## 主菜单设置面板：背景音乐开关 / 音效开关 / 玩法说明入口。
## 复用全局 GameState 的音频开关，不重复保存状态。

signal how_to_requested

@onready var _music_button: Button = %MusicButton
@onready var _sfx_button: Button = %SfxButton
@onready var _how_to_button: Button = %HowToButton
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	visible = false
	_music_button.pressed.connect(func() -> void: GameState.set_music_enabled(not GameState.music_enabled))
	_sfx_button.pressed.connect(func() -> void: GameState.set_sfx_enabled(not GameState.sfx_enabled))
	_how_to_button.pressed.connect(func() -> void: how_to_requested.emit())
	_close_button.pressed.connect(func() -> void: visible = false)
	GameState.music_enabled_changed.connect(_on_audio_changed)
	GameState.sfx_enabled_changed.connect(_on_audio_changed)
	_refresh_labels()


func _on_audio_changed(_enabled: bool) -> void:
	_refresh_labels()


func _refresh_labels() -> void:
	_music_button.text = "背景音乐：%s" % ("开" if GameState.music_enabled else "关")
	_sfx_button.text = "音效：%s" % ("开" if GameState.sfx_enabled else "关")
