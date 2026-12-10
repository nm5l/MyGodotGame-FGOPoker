extends Node
## 全局状态（Autoload：GameState）。
## 负责：看板娘随机选择、历史最高分存档。
## 其他脚本可直接读取 GameState.girl_index / GameState.best_score。

signal girl_changed(index: int)
signal best_score_changed(best: int)
signal music_enabled_changed(enabled: bool)
signal sfx_enabled_changed(enabled: bool)

## 看板娘图片数量（Resource/Picture/看板娘*.png）
const GIRL_COUNT := 4
const SAVE_PATH := "user://fgo_poker.save"

var girl_index := 0
var best_score := 0
## 暂停菜单里的音乐 / 音效开关（本次运行内有效）
var music_enabled := true
var sfx_enabled := true


func _ready() -> void:
	_load_save()


## 每次进入主菜单时调用：随机换一位看板娘。
func randomize_girl() -> int:
	girl_index = randi() % GIRL_COUNT
	girl_changed.emit(girl_index)
	return girl_index


## 手动指定看板娘（0 起）。
func set_girl(index: int) -> void:
	girl_index = clampi(index, 0, GIRL_COUNT - 1)
	girl_changed.emit(girl_index)


## 提交本局得分，刷新最高分并落盘。
func submit_score(value: int) -> bool:
	if value <= best_score:
		return false
	best_score = value
	_save()
	best_score_changed.emit(best_score)
	return true


## 暂停菜单使用：音乐开关。
func set_music_enabled(value: bool) -> void:
	if music_enabled == value:
		return
	music_enabled = value
	music_enabled_changed.emit(music_enabled)


## 暂停菜单使用：音效开关。
func set_sfx_enabled(value: bool) -> void:
	if sfx_enabled == value:
		return
	sfx_enabled = value
	sfx_enabled_changed.emit(sfx_enabled)


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_score = int(cfg.get_value("player", "best_score", 0))


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "best_score", best_score)
	cfg.save(SAVE_PATH)
