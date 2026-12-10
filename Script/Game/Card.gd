extends Control
class_name PokerCard
## 单张扑克牌节点。资源来自 Resource/Picture/Poker。
## 外部接口：
##   setup(data)             data = {"suit": "Spades", "rank": "A"}
##   set_selectable(bool)    是否允许点击
##   set_selected(bool)      选中高亮
##   shake()                 选满 3 张后再点击的抖动反馈
## 信号：card_clicked(card)

signal card_clicked(card: PokerCard)

const POKER_DIR := "res://Resource/Picture/Poker/"
const SUITS := ["Clubs", "Diamonds", "Hearts", "Spades"]
const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]

@onready var _face: TextureRect = $Face
@onready var _selection: NinePatchRect = $SelectionBorder

var card_data := {}
var selected := false
var selectable := true
## 基准缩放（底牌与公共牌尺寸不同）
var display_scale := Vector2.ONE

var _scale_tween: Tween


func _ready() -> void:
	resized.connect(_update_pivot)
	_update_pivot()
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _update_pivot() -> void:
	pivot_offset = size * 0.5


## 用 {"suit", "rank"} 设置牌面。
func setup(data: Dictionary) -> void:
	card_data = data
	var path := POKER_DIR + "card%s%s.png" % [data.get("suit", "Spades"), data.get("rank", "A")]
	if ResourceLoader.exists(path):
		_face.texture = load(path)
	else:
		push_warning("找不到牌面贴图：" + path)


## 便捷写法：setup_card("Spades", "A")
func setup_card(suit: String, rank: String) -> void:
	setup({"suit": suit, "rank": rank})


## 设置卡牌显示宽度（按 140:190 比例自动算高度）。
## 公共牌用小尺寸、底牌用大尺寸时调用。
func set_card_width(width: float) -> void:
	var height := width * 190.0 / 140.0
	custom_minimum_size = Vector2(width, height)
	size = Vector2(width, height)
	_update_pivot()


func set_selectable(value: bool) -> void:
	selectable = value
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if value else Control.CURSOR_ARROW
	if not value and selected:
		set_selected(false)


func set_selected(value: bool) -> void:
	selected = value
	_selection.visible = value
	_scale_to(display_scale * (1.06 if value else 1.0))


## 复位到发牌前状态（新一轮开始时调用）。
func reset_visual() -> void:
	if _scale_tween:
		_scale_tween.kill()
	selected = false
	_selection.visible = false
	rotation = 0.0
	scale = display_scale
	modulate = Color.WHITE


func shake() -> void:
	var tw := create_tween()
	tw.tween_property(self, "rotation", 0.07, 0.05)
	tw.tween_property(self, "rotation", -0.07, 0.08)
	tw.tween_property(self, "rotation", 0.0, 0.06)


func _scale_to(target: Vector2) -> void:
	if _scale_tween:
		_scale_tween.kill()
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", target, 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT and selectable:
			accept_event()
			card_clicked.emit(self)


func _on_mouse_entered() -> void:
	if selectable and not selected:
		_scale_to(display_scale * 1.03)


func _on_mouse_exited() -> void:
	if not selected:
		_scale_to(display_scale)
