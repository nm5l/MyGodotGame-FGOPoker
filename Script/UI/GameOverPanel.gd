extends Control
## 游戏结束结算面板。
## 接口：show_result(final_score, best_score, rounds)
## 信号：retry_requested / menu_requested

signal retry_requested
signal menu_requested

@onready var _score_label: Label = %FinalScoreLabel
@onready var _best_label: Label = %BestScoreLabel
@onready var _round_label: Label = %RoundCountLabel
@onready var _retry_button: Button = %RetryButton
@onready var _menu_button: Button = %MenuButton


func _ready() -> void:
	visible = false
	_retry_button.pressed.connect(func() -> void: retry_requested.emit())
	_menu_button.pressed.connect(func() -> void: menu_requested.emit())


func show_result(final_score: int, best_score: int, rounds: int) -> void:
	_score_label.text = "本局得分  %d" % final_score
	_best_label.text = "历史最高  %d" % best_score
	_round_label.text = "共进行  %d 轮" % rounds
	visible = true
