extends Control
## 暂停面板：继续 / 音乐开关 / 音效开关 / 返回主菜单。

signal resume_requested
signal menu_requested
signal how_to_requested

@onready var _resume_button: Button = %ResumeButton
@onready var _music_button: Button = %MusicButton
@onready var _sfx_button: Button = %SfxButton
@onready var _how_to_button: Button = %HowToButton
@onready var _menu_button: Button = %MenuButton


func _ready() -> void:
	visible = false
	_resume_button.pressed.connect(func() -> void: resume_requested.emit())
	_menu_button.pressed.connect(func() -> void: menu_requested.emit())
	_how_to_button.pressed.connect(func() -> void: how_to_requested.emit())
	_music_button.pressed.connect(func() -> void: GameState.set_music_enabled(not GameState.music_enabled))
	_sfx_button.pressed.connect(func() -> void: GameState.set_sfx_enabled(not GameState.sfx_enabled))
	GameState.music_enabled_changed.connect(_on_audio_changed)
	GameState.sfx_enabled_changed.connect(_on_audio_changed)
	_refresh_labels()


func _on_audio_changed(_enabled: bool) -> void:
	_refresh_labels()


func _refresh_labels() -> void:
	_music_button.text = "背景音乐：%s" % ("开" if GameState.music_enabled else "关")
	_sfx_button.text = "音效：%s" % ("开" if GameState.sfx_enabled else "关")
