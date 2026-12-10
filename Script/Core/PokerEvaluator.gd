class_name PokerEvaluator
extends RefCounted
## 扑克牌型判定（纯逻辑，无节点依赖）。
## 外部接口：
##   PokerEvaluator.evaluate(cards)          -> 5 张牌的牌型字典
##   PokerEvaluator.best_category(hole, pub) -> 本轮 5 选 3 中最高牌型等级
##   PokerEvaluator.COMBOS                   -> 10 种“5 选 3”组合下标
## 修改数值平衡请到 Game.gd 顶部的 HAND_SCORE / HAND_TIME。

const RANK_VALUE := {
	"2": 2, "3": 3, "4": 4, "5": 5, "6": 6, "7": 7,
	"8": 8, "9": 9, "10": 10, "J": 11, "Q": 12, "K": 13, "A": 14,
}

## 牌型等级与名称（1 最低，10 最高）
const HAND_TABLE := [
	{"rank": 1, "name": "高牌"},
	{"rank": 2, "name": "一对"},
	{"rank": 3, "name": "两对"},
	{"rank": 4, "name": "三条"},
	{"rank": 5, "name": "顺子"},
	{"rank": 6, "name": "同花"},
	{"rank": 7, "name": "葫芦"},
	{"rank": 8, "name": "四条"},
	{"rank": 9, "name": "同花顺"},
	{"rank": 10, "name": "皇家同花顺"},
]

## 公共牌 5 选 3 的全部组合下标。
const COMBOS := [
	[0, 1, 2], [0, 1, 3], [0, 1, 4], [0, 2, 3], [0, 2, 4],
	[0, 3, 4], [1, 2, 3], [1, 2, 4], [1, 3, 4], [2, 3, 4],
]


## 判定 5 张牌的牌型。cards: Array[Dictionary]，每项含 "suit" / "rank"。
static func evaluate(cards: Array) -> Dictionary:
	if cards.size() != 5:
		return HAND_TABLE[0].duplicate()

	var values: Array[int] = []
	var suit_set := {}
	for card in cards:
		values.append(int(RANK_VALUE.get(String(card.get("rank", "")), 0)))
		suit_set[String(card.get("suit", ""))] = true
	values.sort()
	values.reverse()

	var is_flush := suit_set.size() == 1

	var counts := {}
	for v in values:
		counts[v] = int(counts.get(v, 0)) + 1

	var four := false
	var trips := 0
	var pairs := 0
	for count in counts.values():
		match int(count):
			4:
				four = true
			3:
				trips += 1
			2:
				pairs += 1

	var straight_high := _straight_high(values)

	var rank := 1
	if is_flush and straight_high == 14:
		rank = 10
	elif is_flush and straight_high > 0:
		rank = 9
	elif four:
		rank = 8
	elif trips >= 1 and pairs >= 1:
		rank = 7
	elif is_flush:
		rank = 6
	elif straight_high > 0:
		rank = 5
	elif trips >= 1:
		rank = 4
	elif pairs >= 2:
		rank = 3
	elif pairs == 1:
		rank = 2

	var entry: Dictionary = HAND_TABLE[rank - 1]
	var result := entry.duplicate()
	result["straight_high"] = straight_high
	return result


## 本轮 10 种组合里能达到的最高牌型等级（用于“完美倍率”判定）。
static func best_category(hole_cards: Array, community_cards: Array) -> int:
	var best := 0
	for combo in COMBOS:
		var five: Array = hole_cards.duplicate()
		five.append(community_cards[combo[0]])
		five.append(community_cards[combo[1]])
		five.append(community_cards[combo[2]])
		best = maxi(best, int(evaluate(five).get("rank", 1)))
	return best


static func _straight_high(sorted_values: Array) -> int:
	var unique: Array[int] = []
	for v in sorted_values:
		if not unique.has(v):
			unique.append(v)
	if unique.size() != 5:
		return -1
	if unique[0] - unique[4] == 4:
		return unique[0]
	# A-2-3-4-5 视为以 5 为高的顺子
	if unique == [14, 5, 4, 3, 2]:
		return 5
	return -1
