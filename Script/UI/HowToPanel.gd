extends Control
## 玩法说明面板（主菜单 / 暂停界面共用）。
## 外部只需控制 visible；关闭按钮在本脚本内处理。

@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	visible = false
	_close_button.pressed.connect(func() -> void: visible = false)
