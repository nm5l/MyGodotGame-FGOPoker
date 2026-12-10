extends Control
## 主菜单（竖屏）。进入场景时随机看板娘，音乐由 MusicManager 常驻播放。
## 玩法说明使用独立的 HowToPanel.tscn，主菜单和暂停界面共用。

const GAME_SCENE := "res://Scene/Game/Game.tscn"

@onready var _kanban_girl = %KanbanGirl
@onready var _how_to_panel: Control = %HowToPanel
@onready var _start_button: Button = %StartButton
@onready var _help_button: Button = %HelpButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton
@onready var _voice_subtitle: Label = %VoiceSubtitle
@onready var _settings_panel: Control = %SettingsPanel

var _subtitle_token := 0


func _ready() -> void:
	# 每次进入主菜单都随机换看板娘
	GameState.randomize_girl()
	_kanban_girl.set_girl(GameState.girl_index)
	_kanban_girl.subtitle_requested.connect(_on_voice_subtitle)

	_start_button.pressed.connect(_on_start_pressed)
	_help_button.pressed.connect(func() -> void: _how_to_panel.visible = true)
	_settings_button.pressed.connect(func() -> void: _settings_panel.visible = true)
	_settings_panel.how_to_requested.connect(func() -> void: _how_to_panel.visible = true)
	_quit_button.pressed.connect(func() -> void: get_tree().quit())

	MusicManager.ensure_playing()


func _on_voice_subtitle(text: String, duration: float) -> void:
	_subtitle_token += 1
	var token := _subtitle_token
	_voice_subtitle.text = text
	_voice_subtitle.visible = true
	await get_tree().create_timer(duration).timeout
	if is_inside_tree() and token == _subtitle_token:
		_voice_subtitle.visible = false


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _how_to_panel.visible:
		_how_to_panel.visible = false
		get_viewport().set_input_as_handled()
	elif _settings_panel.visible:
		_settings_panel.visible = false
		get_viewport().set_input_as_handled()
