class_name QuestionPicker
extends RefCounted
## 统一抽题器：
## - 按题目状态分桶加权（桶内等概率，只对权重 > 0 的题归一化）；
## - 同局允许重复，但不连续出同一题（题库只有 1 题时可重复）；
## - 答错进入本局重练队列：中间隔 retry_gap 题后优先重出；到期前不参与加权抽取；
##   答对出队，答错重新顺延 retry_gap 题；
## - 记录本局出现过的题，供「全部」模式做覆盖判定。

var _items: Dictionary = {}      # key -> 原始条目（Dictionary）
var _keys: Array = []            # 去重后的 key 顺序
var _key_set: Dictionary = {}
var _key_fn: Callable
var _state_fn: Callable
var _weights: Dictionary = {}
var _retry_gap: int = 3
var _question_no: int = 0
var _pending: Dictionary = {}    # key -> 到期题号（该题答错后第几题重出）
var _seen: Dictionary = {}       # key -> true，本局已出现过
var _last_key: String = ""
var _last_was_retry: bool = false

## items：候选题目条目（Dictionary 数组）；key_fn(item)->String；state_fn(key)->String 状态；
## weights：状态 -> 权重；retry_gap：答错后中间隔几题再重出。
func setup(items: Array, key_fn: Callable, state_fn: Callable, weights: Dictionary, retry_gap: int = 3) -> void:
	_items.clear()
	_keys.clear()
	_key_set.clear()
	_key_fn = key_fn
	_state_fn = state_fn
	_weights = weights.duplicate()
	_retry_gap = maxi(0, retry_gap)
	_question_no = 0
	_pending.clear()
	_seen.clear()
	_last_key = ""
	_last_was_retry = false
	for it in items:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		var k := String(_key_fn.call(it))
		if k == "" or _key_set.has(k):
			continue
		_key_set[k] = true
		_keys.append(k)
		_items[k] = it

## 取下一题；题库为空时返回 {}。
func next() -> Dictionary:
	if _keys.is_empty():
		_last_was_retry = false
		return {}
	_question_no += 1
	# 1) 到期的重练题优先（按到期题号，其次入队顺序）
	var due_key := ""
	var due_at := 1.0e18
	for k in _pending.keys():
		var d := float(_pending[k])
		if d <= float(_question_no) and (due_key == "" or d < due_at):
			due_key = String(k)
			due_at = d
	if due_key != "":
		_last_key = due_key
		_last_was_retry = true
		_seen[due_key] = true
		return _items[due_key]
	# 2) 权重抽题：排除待重练题；同局可重复，但不连续出同一题
	var candidates: Array = []
	for k in _keys:
		if _pending.has(k):
			continue
		if k == _last_key and _keys.size() > 1:
			continue
		candidates.append(k)
	if candidates.is_empty():
		# 其它题都在待重练或只有上一题可选：允许上一题（若它不在待重练）
		for k in _keys:
			if not _pending.has(k):
				candidates.append(k)
	if candidates.is_empty():
		# 所有题都在待重练且都未到期：提前取最早到期的，避免卡住
		var early_key := ""
		var early_at := 1.0e18
		for k in _pending.keys():
			var d2 := float(_pending[k])
			if early_key == "" or d2 < early_at:
				early_key = String(k)
				early_at = d2
		if early_key == "":
			return {}
		_last_key = early_key
		_last_was_retry = true
		_seen[early_key] = true
		return _items[early_key]
	var picked := _weighted_pick(candidates)
	_last_key = picked
	_last_was_retry = false
	_seen[picked] = true
	return _items[picked]

func _weighted_pick(candidates: Array) -> String:
	var total := 0.0
	var ws: Array = []
	for k in candidates:
		var st := String(_state_fn.call(k))
		var w := float(_weights.get(st, 0.0))
		if w < 0.0:
			w = 0.0
		ws.append(w)
		total += w
	if total <= 0.0:
		return String(candidates[randi() % candidates.size()])
	var r := randf() * total
	for i in candidates.size():
		r -= float(ws[i])
		if r <= 0.0:
			return String(candidates[i])
	return String(candidates[candidates.size() - 1])

## 作答后登记：答对出重练队列，答错排到「当前题号 + 1 + retry_gap」。
func record(key: String, correct: bool) -> void:
	if not _key_set.has(key):
		return
	if correct:
		_pending.erase(key)
	else:
		_pending[key] = _question_no + 1 + _retry_gap

## 「全部」模式是否覆盖完成：题库里所有题都出现过，且没有待重练题。
func coverage_complete() -> bool:
	if _keys.is_empty():
		return true
	return _seen.size() >= _keys.size() and _pending.is_empty()

func coverage_count() -> int:
	return _seen.size()

func total_count() -> int:
	return _keys.size()

func pending_count() -> int:
	return _pending.size()

func is_pending(key: String) -> bool:
	return _pending.has(key)

func last_key() -> String:
	return _last_key

func last_was_retry() -> bool:
	return _last_was_retry

func question_no() -> int:
	return _question_no
