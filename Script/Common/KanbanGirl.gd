extends TextureRect
class_name KanbanGirl
## 看板娘显示 + 语音。贴图来自 Resource/Picture/看板娘*.png，
## 语音来自 Resource/Sound/看板娘/看板娘N/{主菜单,游戏内}。
## 接口：
##   set_girl(index)
##   play_menu_voice()                     主菜单点击时调用
##   try_play_battle_voice(chance, cooldown) 完美牌型时按概率播放
## 信号：subtitle_requested(text, duration) 供场景显示语音字幕

signal subtitle_requested(text: String, duration: float)

const GIRLS := [
	preload("res://Resource/Picture/看板娘1.png"),
	preload("res://Resource/Picture/看板娘2.png"),
	preload("res://Resource/Picture/看板娘3.png"),
	preload("res://Resource/Picture/看板娘4.png"),
]

## 每位看板娘的「主菜单」语音
const MENU_VOICES := [
	[
		"res://Resource/Sound/看板娘/看板娘1/主菜单/你能让我玩得开心吗？.mp3",
		"res://Resource/Sound/看板娘/看板娘1/主菜单/卡牌玩得还开心吗？.mp3",
		"res://Resource/Sound/看板娘/看板娘1/主菜单/那么，卡牌会怎么说呢……？.mp3",
	],
	[
		"res://Resource/Sound/看板娘/看板娘2/主菜单/唔嗯唔嗯，祝福之钟越多越好。.ogg",
		"res://Resource/Sound/看板娘/看板娘2/主菜单/唔嗯，再一次对余刮目相看了吗，御主！.ogg",
		"res://Resource/Sound/看板娘/看板娘2/主菜单/漂亮地赢得胜利吧！.ogg",
	],
	[
		"res://Resource/Sound/看板娘/看板娘3/主菜单/嗯，交给我吧.mp3",
		"res://Resource/Sound/看板娘/看板娘3/主菜单/战斗的钟声被敲响了！.mp3",
		"res://Resource/Sound/看板娘/看板娘3/主菜单/来吧，让我们开始对你的裁定吧.mp3",
	],
	[
		"res://Resource/Sound/看板娘/看板娘4/主菜单/战斗吗？但愿我能回应你的期待！.mp3",
		"res://Resource/Sound/看板娘/看板娘4/主菜单/要开始了哦～！.mp3",
		"res://Resource/Sound/看板娘/看板娘4/主菜单/达·芬奇亲登场！我们今天也精力充沛地开始吧！.mp3",
	],
]

## 每位看板娘的「游戏内」语音
const BATTLE_VOICES := [
	[
		"res://Resource/Sound/看板娘/看板娘1/游戏内/就这么办吧.mp3",
		"res://Resource/Sound/看板娘/看板娘1/游戏内/很好很好，乖孩子.mp3",
		"res://Resource/Sound/看板娘/看板娘1/游戏内/真是一场精彩的较量.mp3",
	],
	[
		"res://Resource/Sound/看板娘/看板娘2/游戏内/就说嘛.ogg",
		"res://Resource/Sound/看板娘/看板娘2/游戏内/真是的可爱的家伙.ogg",
		"res://Resource/Sound/看板娘/看板娘2/游戏内/真有一手.ogg",
	],
	[
		"res://Resource/Sound/看板娘/看板娘3/游戏内/嗯！.mp3",
		"res://Resource/Sound/看板娘/看板娘3/游戏内/这么做吗？.mp3",
		"res://Resource/Sound/看板娘/看板娘3/游戏内/这是理所当然的结果吧.mp3",
	],
	[
		"res://Resource/Sound/看板娘/看板娘4/游戏内/嗯嗯.mp3",
		"res://Resource/Sound/看板娘/看板娘4/游戏内/嗯，这个角度！太完美了！.mp3",
		"res://Resource/Sound/看板娘/看板娘4/游戏内/黄金律也是分种类的哦☆.mp3",
	],
]

## 主菜单里是否允许点击看板娘触发语音
@export var clickable := false

var _voice_player: AudioStreamPlayer
var _last_voice_time := -100.0
var _last_voice_path := ""


func _ready() -> void:
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoicePlayer"
	_voice_player.volume_db = -6.0
	add_child(_voice_player)

	if clickable:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	GameState.sfx_enabled_changed.connect(_on_sfx_enabled_changed)
	set_girl(GameState.girl_index)


func set_girl(index: int) -> void:
	texture = GIRLS[clampi(index, 0, GIRLS.size() - 1)]


## 主菜单点击：随机播放一条主菜单语音。
func play_menu_voice() -> bool:
	return _play_from(MENU_VOICES)


## 完美牌型时调用：按概率 + 冷却时间播放，避免过于频繁。
func try_play_battle_voice(chance: float, cooldown: float) -> bool:
	if randf() > chance:
		return false
	if Time.get_ticks_msec() / 1000.0 - _last_voice_time < cooldown:
		return false
	return _play_from(BATTLE_VOICES)


func _play_from(bank: Array) -> bool:
	if not GameState.sfx_enabled:
		return false
	var index := clampi(GameState.girl_index, 0, bank.size() - 1)
	var paths: Array = bank[index]
	if paths.is_empty():
		return false

	var path: String = paths[randi() % paths.size()]
	# 尽量避免连续两次相同的语音
	if paths.size() > 1 and path == _last_voice_path:
		path = paths[(paths.find(path) + 1) % paths.size()]

	var stream: AudioStream = load(path)
	if stream == null:
		push_warning("看板娘语音加载失败：" + path)
		return false

	_voice_player.stream = stream
	_voice_player.play()
	_last_voice_time = Time.get_ticks_msec() / 1000.0
	_last_voice_path = path

	var duration := clampf(stream.get_length(), 1.5, 6.0)
	subtitle_requested.emit(path.get_file().get_basename(), duration)
	return true


func _on_sfx_enabled_changed(enabled: bool) -> void:
	if not enabled and _voice_player:
		_voice_player.stop()


func _gui_input(event: InputEvent) -> void:
	if not clickable:
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			play_menu_voice()
