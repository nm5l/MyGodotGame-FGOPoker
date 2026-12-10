extends Control
## 上升字幕播报（不打断游玩节奏）。
## 接口：
##   show_hand(hand_name, gained, time_gain, perfect, combo_mult)
##   show_stage(stage, score_mult)

@onready var _box: VBoxContainer = %Box
@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle

const START_Y := 980.0
const END_Y := 850.0


func _ready() -> void:
	visible = false
	_box.modulate.a = 0.0


## 单轮结算播报：牌型、得分、加时、完美 / 连击。
func show_hand(hand_name: String, gained: int, time_gain: float, perfect: bool, combo_mult: float) -> void:
	_title.text = hand_name
	var parts: Array[String] = ["+%d 分" % gained, "时间 +%.1f 秒" % time_gain]
	if perfect:
		parts.append("完美 ×1.25")
	if combo_mult > 1.0:
		parts.append("连击 ×%.1f" % combo_mult)
	_subtitle.text = "  ·  ".join(parts)
	_play(Color(1, 0.86, 0.32))


## 升桌播报。
func show_stage(stage: int, score_mult: float) -> void:
	_title.text = "阶段提升！"
	_subtitle.text = "第 %d 桌 · 分数倍率 ×%.2f" % [stage, score_mult]
	_play(Color(1, 0.7, 0.24))


func _play(color: Color) -> void:
	_title.add_theme_color_override("font_color", color)
	visible = true
	_box.position = Vector2(_box.position.x, START_Y)
	_box.modulate.a = 0.0

	var tw := create_tween()
	tw.tween_property(_box, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(_box, "position:y", 930.0, 0.45)
	tw.tween_property(_box, "position:y", END_Y, 0.75)
	tw.parallel().tween_property(_box, "modulate:a", 0.0, 0.45).set_delay(0.3)
	tw.tween_callback(func() -> void: visible = false)
