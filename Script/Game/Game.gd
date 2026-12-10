extends Control
## 游玩主场景（竖屏 9:16）：发牌、选牌、计分、倒计时、升桌与结束。
## 选满 3 张自动结算；结算与升桌用上升字幕播报，不弹窗打断。
## 可调接口（Inspector）：initial_time / max_time / danger_time。
## 信号：score_changed / stage_changed / combo_changed / time_changed /
##       round_resolved / game_finished。

signal score_changed(value: int)
signal stage_changed(stage: int)
signal combo_changed(multiplier: float)
signal time_changed(time_left: float)
signal round_resolved(result: Dictionary)
signal game_finished(final_score: int)

const CARD_SCENE := preload("res://Scene/Game/Card.tscn")

## ---------------------------- 平衡参数（集中调这里） ----------------------------
## 阶段累计分阈值：达到后升桌（进阶所需分数逐级提高）
const STAGE_THRESHOLDS := [0, 500, 1500, 3000, 6000]
## 阶段得分效率：越往后相同牌型得分越少
const STAGE_SCORE_MULT := [1.0, 0.9, 0.8, 0.7, 0.6]
## 阶段加时系数：越往后相同牌型补时越少
const STAGE_TIME_MULT := [1.0, 0.75, 0.5, 0.3, 0.12]
## 阶段倒计时消耗速度：越往后读秒越快
const STAGE_TIME_DRAIN := [1.0, 1.15, 1.35, 1.6, 1.9]

## 基础分（下标 = 牌型等级-1：高牌 ~ 皇家同花顺）
const HAND_SCORE := [10, 20, 50, 80, 120, 150, 200, 300, 500, 1000]
## 基础加时秒数；高牌为负，乱选会明显掉时间
const HAND_TIME := [-6.0, 1.0, 2.5, 4.0, 5.0, 5.5, 6.5, 8.0, 10.0, 12.0]

## 选中本轮最高牌型（完美选择）的得分倍率 / 正加时倍率
const PERFECT_SCORE_MULT := 1.25
const PERFECT_TIME_BONUS := 1.3
## 未选中最优组合时，正加时只按此比例结算
const MISS_TIME_PENALTY := 0.55
## 连续成牌（一对及以上）的得分连击：每层 +10%，最高 2 倍
const COMBO_STEP := 0.1
const COMBO_MAX := 2.0

## 回合节奏（秒）：发牌动画 / 结算字幕 / 升桌字幕
const DEAL_FREEZE := 0.75
const RESOLVE_FREEZE := 0.7
const STAGE_UP_FREEZE := 1.0

## 完美牌型播放看板娘语音的概率与冷却（秒），避免过于吵闹
const PERFECT_VOICE_CHANCE := 0.45
const VOICE_COOLDOWN := 8.0

## 牌面尺寸：底牌最大最显眼，公共牌缩小以适配竖屏
const HOLE_CARD_WIDTH := 160.0
const COMMUNITY_CARD_WIDTH := 104.0

const SUITS := ["Clubs", "Diamonds", "Hearts", "Spades"]
const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]

## 音效分组：Resource/Sound/Bonus
const SFX := {
	"select": [
		"res://Resource/Sound/Bonus/cardSlide1.ogg",
		"res://Resource/Sound/Bonus/cardSlide2.ogg",
		"res://Resource/Sound/Bonus/cardSlide3.ogg",
	],
	"confirm": [
		"res://Resource/Sound/Bonus/cardPlace1.ogg",
		"res://Resource/Sound/Bonus/cardPlace2.ogg",
		"res://Resource/Sound/Bonus/cardPlace3.ogg",
	],
	"score": [
		"res://Resource/Sound/Bonus/chipsCollide1.ogg",
		"res://Resource/Sound/Bonus/chipsCollide2.ogg",
		"res://Resource/Sound/Bonus/chipsCollide3.ogg",
	],
	"shuffle": ["res://Resource/Sound/Bonus/dieShuffle1.ogg"],
	"tick": ["res://Resource/Sound/Bonus/dieThrow1.ogg"],
	"over": ["res://Resource/Sound/Bonus/dieThrow2.ogg"],
}

enum State { DEALING, PLAYING, RESOLVING, STAGE_UP, PAUSED, GAME_OVER }

@export var initial_time := 75.0
@export var max_time := 100.0
@export var danger_time := 6.0

@onready var _community_row: HBoxContainer = %CommunityRow
@onready var _hole_row: HBoxContainer = %HoleRow
@onready var _score_label: Label = %ScoreLabel
@onready var _stage_label: Label = %StageLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _info_label: Label = %InfoLabel
@onready var _voice_subtitle: Label = %VoiceSubtitle
@onready var _pause_button: Button = %PauseButton
@onready var _danger_overlay: ColorRect = %DangerOverlay
@onready var _rising_banner = %RisingBanner
@onready var _sfx_player: AudioStreamPlayer = %SfxPlayer
@onready var _kanban_girl = %KanbanGirl
@onready var _game_over_panel = %GameOverPanel
@onready var _pause_panel = %PausePanel
@onready var _how_to_panel: Control = %HowToPanel

var state: State = State.DEALING
var score := 0
var stage := 1
var combo := 0
var time_left := 60.0
var round_number := 0

var hole_cards: Array = []
var community_cards: Array = []
var community_nodes: Array = []
var hole_nodes: Array = []
var selected_indices: Array[int] = []

var _last_tick_second := -1
var _previous_state: State = State.PLAYING
var _subtitle_token := 0


func _ready() -> void:
	_kanban_girl.set_girl(GameState.girl_index)
	_kanban_girl.subtitle_requested.connect(_on_girl_subtitle)
	time_left = initial_time

	_pause_button.pressed.connect(_toggle_pause)
	_game_over_panel.retry_requested.connect(_on_retry_requested)
	_game_over_panel.menu_requested.connect(_on_menu_requested)
	_pause_panel.resume_requested.connect(_toggle_pause)
	_pause_panel.menu_requested.connect(_on_menu_requested)
	_pause_panel.how_to_requested.connect(func() -> void: _how_to_panel.visible = true)
	GameState.sfx_enabled_changed.connect(_on_sfx_enabled_changed)
	_sfx_player.volume_db = -6.0

	_build_card_nodes()
	_update_hud()
	_update_timer_label()
	_start_round()


func _process(delta: float) -> void:
	if state != State.PLAYING:
		return

	time_left = maxf(0.0, time_left - delta * STAGE_TIME_DRAIN[stage - 1])
	_update_timer_label()
	_update_danger()
	time_changed.emit(time_left)

	if time_left <= 0.0:
		_on_time_up()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if state == State.PLAYING or state == State.PAUSED:
			_toggle_pause()
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- 发牌 / 选牌

func _build_card_nodes() -> void:
	for i in 5:
		var card = CARD_SCENE.instantiate()
		card.set_card_width(COMMUNITY_CARD_WIDTH)
		_community_row.add_child(card)
		card.card_clicked.connect(_on_card_clicked)
		community_nodes.append(card)

	for i in 2:
		var card = CARD_SCENE.instantiate()
		card.set_card_width(HOLE_CARD_WIDTH)
		_hole_row.add_child(card)
		card.set_selectable(false)
		hole_nodes.append(card)


func _start_round() -> void:
	state = State.DEALING
	round_number += 1
	selected_indices.clear()

	_draw_cards()

	for i in community_nodes.size():
		var node = community_nodes[i]
		node.reset_visual()
		node.set_selectable(true)
		node.setup(community_cards[i])
	for i in hole_nodes.size():
		var node = hole_nodes[i]
		node.reset_visual()
		node.setup(hole_cards[i])

	_update_info_text()
	_update_hud()
	_update_timer_label()
	_reset_danger()

	_play_sfx("shuffle")
	_animate_deal()

	await get_tree().create_timer(DEAL_FREEZE).timeout
	if not is_inside_tree() or state != State.DEALING:
		return
	state = State.PLAYING
	_last_tick_second = -1


func _draw_cards() -> void:
	# 完全自由随机：整副牌洗匀后直接发 7 张，不做重发或牌型干预
	var deck := _full_deck()
	deck.shuffle()
	hole_cards = [deck[0], deck[1]]
	community_cards = [deck[2], deck[3], deck[4], deck[5], deck[6]]


func _full_deck() -> Array:
	var deck: Array = []
	for suit in SUITS:
		for rank in RANKS:
			deck.append({"suit": suit, "rank": rank})
	return deck


func _animate_deal() -> void:
	var all_nodes: Array = hole_nodes + community_nodes
	for i in all_nodes.size():
		var card = all_nodes[i]
		var rest: Vector2 = card.display_scale
		card.modulate.a = 0.0
		card.scale = rest * 0.82
		var tw := create_tween()
		tw.tween_interval(i * 0.07)
		tw.tween_property(card, "modulate:a", 1.0, 0.16)
		tw.parallel().tween_property(card, "scale", rest, 0.22) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_card_clicked(card) -> void:
	if state != State.PLAYING:
		return
	var index := community_nodes.find(card)
	if index == -1:
		return

	if selected_indices.has(index):
		selected_indices.erase(index)
		card.set_selected(false)
		_play_sfx("select")
	elif selected_indices.size() >= 3:
		card.shake()
		return
	else:
		selected_indices.append(index)
		card.set_selected(true)
		_play_sfx("select")

	_update_info_text()

	# 选满 3 张直接验证
	if selected_indices.size() == 3:
		_resolve_round()


func _update_info_text() -> void:
	_info_label.text = "%d/3" % selected_indices.size()


func _on_girl_subtitle(text: String, duration: float) -> void:
	_subtitle_token += 1
	var token := _subtitle_token
	_voice_subtitle.text = text
	_voice_subtitle.visible = true
	await get_tree().create_timer(duration).timeout
	if is_inside_tree() and token == _subtitle_token:
		_voice_subtitle.visible = false


# ---------------------------------------------------------------- 结算

func _resolve_round() -> void:
	state = State.RESOLVING
	for card in community_nodes:
		card.set_selectable(false)
	_play_sfx("confirm")

	var five: Array = hole_cards.duplicate()
	for index in selected_indices:
		five.append(community_cards[index])

	var hand := PokerEvaluator.evaluate(five)
	var best_rank := PokerEvaluator.best_category(hole_cards, community_cards)
	var rank := int(hand.get("rank", 1))
	var perfect: bool = rank == best_rank

	var combo_mult := 1.0
	if rank >= 2:
		combo += 1
		combo_mult = minf(1.0 + COMBO_STEP * (combo - 1), COMBO_MAX)
	else:
		combo = 0

	var stage_score_mult: float = STAGE_SCORE_MULT[stage - 1]
	var stage_time_mult: float = STAGE_TIME_MULT[stage - 1]
	var base_score: float = float(HAND_SCORE[clampi(rank - 1, 0, HAND_SCORE.size() - 1)])
	var base_time: float = float(HAND_TIME[clampi(rank - 1, 0, HAND_TIME.size() - 1)])
	var gained := int(floor(base_score * stage_score_mult * combo_mult * (PERFECT_SCORE_MULT if perfect else 1.0)))
	var time_gain: float = base_time * stage_time_mult
	# 正加时区分完美选择与乱选；负加时（高牌）不额外放大
	if time_gain > 0.0:
		time_gain *= PERFECT_TIME_BONUS if perfect else MISS_TIME_PENALTY

	score += gained
	time_left = clampf(time_left + time_gain, 0.0, max_time)

	var result := {
		"hand_name": String(hand.get("name", "高牌")),
		"hand_rank": int(hand.get("rank", 1)),
		"gained": gained,
		"time_gain": time_gain,
		"combo": combo,
		"combo_mult": combo_mult,
		"perfect": perfect,
		"stage": stage,
		"stage_score_mult": stage_score_mult,
		"round": round_number,
	}

	_update_hud()
	_update_timer_label()
	_update_danger()
	_play_sfx("score")
	_rising_banner.show_hand(result["hand_name"], gained, time_gain, perfect, combo_mult)
	if perfect:
		_kanban_girl.try_play_battle_voice(PERFECT_VOICE_CHANCE, VOICE_COOLDOWN)
	round_resolved.emit(result)

	# 字幕保持期间冻结倒计时，稍后进入下一轮
	await get_tree().create_timer(RESOLVE_FREEZE).timeout
	if not is_inside_tree() or state != State.RESOLVING:
		return
	if time_left <= 0.0:
		_on_time_up()
		return

	var new_stage := _stage_for_score(score)
	if new_stage > stage:
		stage = new_stage
		stage_changed.emit(stage)
		_update_hud()
		state = State.STAGE_UP
		_rising_banner.show_stage(stage, STAGE_SCORE_MULT[stage - 1])
		await get_tree().create_timer(STAGE_UP_FREEZE).timeout
		if not is_inside_tree() or state != State.STAGE_UP:
			return

	_start_round()


# ---------------------------------------------------------------- 倒计时 / 结束

func _on_time_up() -> void:
	if state == State.GAME_OVER:
		return
	state = State.GAME_OVER
	_reset_danger()
	time_left = 0.0
	_update_timer_label()
	_play_sfx("over")

	GameState.submit_score(score)
	_game_over_panel.show_result(score, GameState.best_score, round_number)
	game_finished.emit(score)


func _update_timer_label() -> void:
	_timer_label.text = "%.1f 秒" % time_left


func _update_danger() -> void:
	if time_left > danger_time or state != State.PLAYING:
		_reset_danger()
		return

	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	_timer_label.add_theme_color_override("font_color", Color(1.0, 0.25 + 0.2 * pulse, 0.2))
	_danger_overlay.visible = true
	_danger_overlay.color.a = 0.10 + 0.12 * pulse

	var sec := int(ceil(time_left))
	if sec > 0 and sec != _last_tick_second:
		_last_tick_second = sec
		_play_sfx("tick")


func _reset_danger() -> void:
	_danger_overlay.visible = false
	_timer_label.add_theme_color_override("font_color", Color(0.23, 0.14, 0.06))
	_last_tick_second = -1


# ---------------------------------------------------------------- 暂停 / 跳转

func _toggle_pause() -> void:
	if state == State.PLAYING:
		_previous_state = state
		state = State.PAUSED
		_pause_panel.visible = true
	elif state == State.PAUSED:
		state = _previous_state
		_pause_panel.visible = false


func _on_sfx_enabled_changed(enabled: bool) -> void:
	if not enabled:
		_sfx_player.stop()


func _on_retry_requested() -> void:
	get_tree().reload_current_scene()


func _on_menu_requested() -> void:
	get_tree().change_scene_to_file("res://Scene/Menu/MainMenu.tscn")


# ---------------------------------------------------------------- HUD / 工具

func _update_hud() -> void:
	_score_label.text = "得分 %d" % score
	_stage_label.text = "第 %d 桌" % stage
	var combo_mult := 1.0
	if combo > 0:
		combo_mult = minf(1.0 + COMBO_STEP * (combo - 1), COMBO_MAX)
	score_changed.emit(score)
	combo_changed.emit(combo_mult)


func _stage_for_score(value: int) -> int:
	var result := 1
	for i in STAGE_THRESHOLDS.size():
		if value >= STAGE_THRESHOLDS[i]:
			result = i + 1
	return result


func _play_sfx(key: String) -> void:
	if not GameState.sfx_enabled:
		return
	var paths: Array = SFX.get(key, [])
	if paths.is_empty():
		return
	var stream: AudioStream = load(paths[randi() % paths.size()])
	if stream:
		_sfx_player.stream = stream
		_sfx_player.play()
