extends RefCounted
## 学习数据：错题库 + 掌握度统计，持久化到 user://learn_data.json。
## 错题按「错误次数 + 时间」安排下次复习：错得越多间隔越长，答对会继续拉长间隔，连续答对 3 次移出错题库。

const GrammarData := preload("res://scripts/grammar_data.gd")
const STORE_DEFAULT := "user://learn_data.json"
const DIFF_WEIGHT := {"easy": 1.0, "normal": 1.5, "hard": 2.0}
const LEVEL_LABELS := {"new": "未接触", "intro": "初步了解", "familiar": "熟悉", "mastered": "精通"}
## 错误次数 1..7 对应的下次复习间隔（分钟）：10 分钟 → 1 小时 → 4 小时 → 1 天 → 2 天 → 4 天 → 7 天
const BASE_STEPS_MIN := [10, 60, 240, 1440, 2880, 5760, 10080]

## 关卡通关规则：每道题需连续答对 6 次才变绿，本关全部题目变绿才算真正通关。
const LEVEL_GREEN_STREAK := 6
const DATA_VERSION := 2

static var _path := STORE_DEFAULT
static var _data: Dictionary = {}
static var _loaded := false
static var _now_override := -1.0

static func set_store_path(path: String) -> void:
	_path = path
	_loaded = false
	_data = {}

static func now() -> int:
	if _now_override >= 0.0:
		return int(_now_override)
	return int(Time.get_unix_time_from_system())

static func set_now_override(t: float) -> void:
	_now_override = t

static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var d := _fresh_data()
	if FileAccess.file_exists(_path):
		var f := FileAccess.open(_path, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				d = parsed
	if typeof(d.get("wrong")) != TYPE_DICTIONARY:
		d["wrong"] = {}
	if typeof(d.get("stats")) != TYPE_DICTIONARY:
		d["stats"] = {"grammar": {}, "words": {}}
	if typeof(d["stats"].get("grammar")) != TYPE_DICTIONARY:
		d["stats"]["grammar"] = {}
	if typeof(d["stats"].get("words")) != TYPE_DICTIONARY:
		d["stats"]["words"] = {}
	if typeof(d.get("levels")) != TYPE_DICTIONARY:
		d["levels"] = {}
	if typeof(d.get("level_progress")) != TYPE_DICTIONARY:
		d["level_progress"] = {}
	if int(d.get("version", 1)) < DATA_VERSION:
		# 旧规则（答满 12/20 题即通关）作废：通关状态重算，逐题进度从零开始。
		d["levels"] = {}
		if int(d.get("version", 1)) < 2:
			d["level_progress"] = {}
		d["version"] = DATA_VERSION
		_data = d
		_save()
		_migrate_legacy_scopes()
		return
	d["version"] = DATA_VERSION
	_data = d
	_migrate_legacy_scopes()

static func _fresh_data() -> Dictionary:
	return {"version": DATA_VERSION, "wrong": {}, "stats": {"grammar": {}, "words": {}}, "levels": {}, "level_progress": {}}

static func _migrate_legacy_scopes() -> void:
	var legacy := ["lexical", "tense", "sentence", "clause", "special"]
	var changed := false
	var wrong: Dictionary = _data.get("wrong", {})
	for key in wrong.keys():
		var rec = wrong[key]
		if typeof(rec) == TYPE_DICTIONARY and String(rec.get("kind", "")) == "grammar":
			var sc := String(rec.get("scope", ""))
			if legacy.has(sc):
				var ns := GrammarData.scope_for_topic(String(rec.get("topic", "")))
				if ns != "":
					rec["scope"] = ns
					changed = true
	var g: Dictionary = _data.get("stats", {}).get("grammar", {})
	for topic in g.keys():
		var st = g[topic]
		if typeof(st) == TYPE_DICTIONARY and legacy.has(String(st.get("scope", ""))):
			var ns2 := GrammarData.scope_for_topic(String(topic))
			if ns2 != "":
				st["scope"] = ns2
				changed = true
	if changed:
		_save()

static func _save() -> void:
	var f := FileAccess.open(_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_data, "\t"))

static func reset_for_tests() -> void:
	_data = _fresh_data()
	_loaded = true
	_now_override = -1.0
	_save()

static func _base_interval_min(wrong_count: int) -> int:
	var idx := clampi(wrong_count - 1, 0, BASE_STEPS_MIN.size() - 1)
	var m := int(BASE_STEPS_MIN[idx])
	if wrong_count > BASE_STEPS_MIN.size():
		m += (wrong_count - BASE_STEPS_MIN.size()) * 1440
	return mini(m, 43200)

static func _grammar_snapshot(q: Dictionary) -> Dictionary:
	var opts: Array = []
	for o in q.get("options", []):
		opts.append(String(o))
	var acc: Array = []
	for a in q.get("accept", []):
		acc.append(String(a))
	return {
		"kind": "grammar",
		"id": String(q.get("id", "")),
		"scope": String(q.get("scope", "")),
		"topic": String(q.get("topic", "未分类")),
		"difficulty": String(q.get("difficulty", "normal")),
		"type": String(q.get("type", "choice")),
		"stem": String(q.get("stem", "")),
		"options": opts,
		"answer": q.get("answer", 0),
		"accept": acc,
		"explain": String(q.get("explain", "")),
	}

## 更新错题库里的一条记录。correct=true 表示这次答对了（推进间隔/掌握），false 表示答错（累加错误次数并重置复习间隔）。
static func _update_wrong(key: String, snapshot: Dictionary, correct: bool) -> void:
	if key == "grammar:" or key == "word:":
		return
	var wrong: Dictionary = _data["wrong"]
	var t := now()
	if correct:
		if wrong.has(key):
			var rec: Dictionary = wrong[key]
			rec["correct_streak"] = int(rec.get("correct_streak", 0)) + 1
			rec["last_seen_time"] = t
			if int(rec["correct_streak"]) >= 3:
				wrong.erase(key)
			else:
				var base := _base_interval_min(int(rec.get("wrong_count", 1)))
				var mult := int(pow(2.0, float(mini(int(rec["correct_streak"]), 6))))
				var mins := mini(base * mult, 43200)
				rec["next_due"] = t + mins * 60
				wrong[key] = rec
		return
	var rec2: Dictionary
	if wrong.has(key):
		rec2 = wrong[key]
		rec2["wrong_count"] = int(rec2.get("wrong_count", 0)) + 1
		rec2["correct_streak"] = 0
	else:
		rec2 = snapshot.duplicate(true)
		rec2["wrong_count"] = 1
		rec2["correct_streak"] = 0
	rec2["last_wrong_time"] = t
	rec2["last_seen_time"] = t
	rec2["next_due"] = t + _base_interval_min(int(rec2["wrong_count"])) * 60
	wrong[key] = rec2

static func record_grammar(question: Dictionary, correct: bool) -> void:
	if question.is_empty():
		return
	_ensure()
	var topic := String(question.get("topic", "")).strip_edges()
	if topic == "":
		topic = "未分类"
	var diff := String(question.get("difficulty", "normal"))
	var w := float(DIFF_WEIGHT.get(diff, 1.0))
	var g: Dictionary = _data["stats"]["grammar"]
	if not g.has(topic):
		g[topic] = {"scope": String(question.get("scope", "")), "attempts": 0, "correct": 0, "weighted_attempts": 0.0, "weighted_correct": 0.0, "by_difficulty": {}}
	var st: Dictionary = g[topic]
	st["scope"] = String(question.get("scope", st.get("scope", "")))
	st["attempts"] = int(st.get("attempts", 0)) + 1
	st["weighted_attempts"] = float(st.get("weighted_attempts", 0.0)) + w
	if correct:
		st["correct"] = int(st.get("correct", 0)) + 1
		st["weighted_correct"] = float(st.get("weighted_correct", 0.0)) + w
	var bd = st.get("by_difficulty", {})
	if typeof(bd) != TYPE_DICTIONARY:
		bd = {}
		st["by_difficulty"] = bd
	if not bd.has(diff):
		bd[diff] = {"attempts": 0, "correct": 0}
	bd[diff]["attempts"] = int(bd[diff].get("attempts", 0)) + 1
	if correct:
		bd[diff]["correct"] = int(bd[diff].get("correct", 0)) + 1
	_update_wrong("grammar:" + String(question.get("id", "")), _grammar_snapshot(question), correct)
	_save()

static func record_word(word: Dictionary, book_id: String, unit_id: String, correct: bool) -> void:
	if word.is_empty():
		return
	var w := String(word.get("word", "")).strip_edges()
	if w == "":
		return
	_ensure()
	var uid := unit_id
	if uid == "" or uid == "all":
		uid = String(word.get("unit", unit_id))
	if uid == "":
		uid = "all"
	var bid := book_id if book_id != "" else "core"
	var ws: Dictionary = _data["stats"]["words"]
	var label := bid + ":" + uid
	if not ws.has(label):
		ws[label] = {"attempts": 0, "correct": 0}
	ws[label]["attempts"] = int(ws[label].get("attempts", 0)) + 1
	if correct:
		ws[label]["correct"] = int(ws[label].get("correct", 0)) + 1
	var snapshot := {
		"kind": "word",
		"word": w,
		"meaning": String(word.get("meaning", "")),
		"phonetic": String(word.get("phonetic", "")),
		"book_id": bid,
		"unit_id": uid,
	}
	_update_wrong("word:" + w.to_lower(), snapshot, correct)
	_save()

## 取一道到期未复习的语法错题（匹配当前语法范围与题型）。
static func take_due_grammar(scope_id, qtype: String, used_ids: Array, topic_filter: Array = []) -> Dictionary:
	_ensure()
	var t := now()
	var wrong: Dictionary = _data["wrong"]
	var best_key := ""
	var best_due := 1.0e18
	for key in wrong.keys():
		var rec = wrong[key]
		if typeof(rec) != TYPE_DICTIONARY:
			continue
		if String(rec.get("kind", "")) != "grammar":
			continue
		var rec_scope := String(rec.get("scope", ""))
		if scope_id is Array:
			if not scope_id.has(rec_scope):
				continue
		elif rec_scope != String(scope_id):
			continue
		if String(rec.get("type", "")) != qtype:
			continue
		if not topic_filter.is_empty() and not topic_filter.has(String(rec.get("topic", ""))):
			continue
		var qid := String(rec.get("id", ""))
		if used_ids.has(qid):
			continue
		var due := float(rec.get("next_due", 0.0))
		if due > float(t):
			continue
		if best_key == "" or due < best_due:
			best_key = String(key)
			best_due = due
	if best_key == "":
		return {}
	var r: Dictionary = wrong[best_key]
	var out := r.duplicate(true)
	for k in ["kind", "wrong_count", "correct_streak", "next_due", "last_wrong_time", "last_seen_time", "book_id", "unit_id"]:
		out.erase(k)
	out["review"] = true
	return out

## 取一道到期未复习的单词错题（匹配当前词书与单元）。
static func take_due_word(book_id: String, unit_id: String, used_keys: Array) -> Dictionary:
	_ensure()
	var t := now()
	var wrong: Dictionary = _data["wrong"]
	var best_key := ""
	var best_due := 1.0e18
	for key in wrong.keys():
		var rec = wrong[key]
		if typeof(rec) != TYPE_DICTIONARY:
			continue
		if String(rec.get("kind", "")) != "word":
			continue
		if book_id != "" and String(rec.get("book_id", "")) != book_id:
			continue
		var ru := String(rec.get("unit_id", ""))
		if unit_id != "" and unit_id != "all" and ru != unit_id and ru != "all":
			continue
		var w := String(rec.get("word", "")).strip_edges().to_lower()
		if w == "" or used_keys.has(w):
			continue
		var due := float(rec.get("next_due", 0.0))
		if due > float(t):
			continue
		if best_key == "" or due < best_due:
			best_key = String(key)
			best_due = due
	if best_key == "":
		return {}
	var r: Dictionary = wrong[best_key]
	return {
		"word": String(r.get("word", "")),
		"meaning": String(r.get("meaning", "")),
		"phonetic": String(r.get("phonetic", "")),
		"unit": String(r.get("unit_id", "")),
		"review": true,
	}

static func wrong_records(kind_filter: String = "all") -> Array:
	_ensure()
	var out: Array = []
	var t := now()
	for key in _data["wrong"].keys():
		var rec = _data["wrong"][key]
		if typeof(rec) != TYPE_DICTIONARY:
			continue
		if kind_filter != "all" and String(rec.get("kind", "")) != kind_filter:
			continue
		var item: Dictionary = rec.duplicate(true)
		item["key"] = String(key)
		item["due_in"] = int(float(rec.get("next_due", 0.0)) - float(t))
		out.append(item)
	out.sort_custom(func(a, b): return float(a.get("next_due", 0.0)) < float(b.get("next_due", 0.0)))
	return out

static func wrong_count(kind_filter: String = "all") -> int:
	_ensure()
	var n := 0
	for key in _data["wrong"].keys():
		var rec = _data["wrong"][key]
		if typeof(rec) != TYPE_DICTIONARY:
			continue
		if kind_filter != "all" and String(rec.get("kind", "")) != kind_filter:
			continue
		n += 1
	return n

## 语法知识点掌握度：难度加权正确率 × 覆盖度（加权答题量 / 30），100 分制。
## 等级：初步了解（答过题）→ 熟悉（加权答题量 ≥10 且正确率 ≥60%）→ 精通（加权答题量 ≥30 且正确率 ≥85%、掌握度 ≥75）。
## 可传多个原始 topic（游戏路线里一个知识点关卡合并了多个 topic）。
static func grammar_mastery_topics(topics: Array) -> Dictionary:
	_ensure()
	var attempts := 0
	var correct := 0
	var wa := 0.0
	var wc := 0.0
	for tp in topics:
		var st = _data["stats"]["grammar"].get(String(tp), {})
		if typeof(st) != TYPE_DICTIONARY:
			continue
		attempts += int(st.get("attempts", 0))
		correct += int(st.get("correct", 0))
		wa += float(st.get("weighted_attempts", 0.0))
		wc += float(st.get("weighted_correct", 0.0))
	var acc := wc / wa if wa > 0.0 else 0.0
	var coverage := clampf(wa / 30.0, 0.0, 1.0)
	var score := int(round(100.0 * acc * coverage))
	var level := "new"
	if wa > 0.0:
		if score >= 75 and wa >= 30.0 and acc >= 0.85:
			level = "mastered"
		elif wa >= 10.0 and acc >= 0.6:
			level = "familiar"
		else:
			level = "intro"
	var wc_count := 0
	var due_count := 0
	var t := now()
	for rec in _data["wrong"].values():
		if typeof(rec) == TYPE_DICTIONARY and String(rec.get("kind", "")) == "grammar" and topics.has(String(rec.get("topic", ""))):
			wc_count += 1
			if float(rec.get("next_due", 0.0)) <= float(t):
				due_count += 1
	return {
		"topics": topics.duplicate(),
		"attempts": attempts,
		"correct": correct,
		"weighted_attempts": wa,
		"accuracy": acc,
		"score": score,
		"level": level,
		"level_label": String(LEVEL_LABELS.get(level, level)),
		"wrong_count": wc_count,
		"due_count": due_count,
	}

static func grammar_mastery(topic: String) -> Dictionary:
	var m := grammar_mastery_topics([topic])
	m["topic"] = topic
	return m

static func level_cleared(key: String) -> bool:
	_ensure()
	return bool(_data.get("levels", {}).get(key, false))

static func record_level_clear(key: String) -> void:
	if key == "":
		return
	_ensure()
	if not _data.has("levels") or typeof(_data["levels"]) != TYPE_DICTIONARY:
		_data["levels"] = {}
	_data["levels"][key] = true
	_save()

## 关卡逐题状态：green（连续答对 6 次）/ red（最近一次做错）/ yellow（答对过但未满 6 连）/ empty（未作答）。
static func _state_from_record(rec: Dictionary) -> String:
	if int(rec.get("streak", 0)) >= LEVEL_GREEN_STREAK:
		return "green"
	if bool(rec.get("wrong", false)):
		return "red"
	if int(rec.get("streak", 0)) > 0:
		return "yellow"
	return "empty"

static func level_question_state(node_key: String, qid: String) -> String:
	_ensure()
	var by_node = _data.get("level_progress", {}).get(node_key, {})
	if typeof(by_node) != TYPE_DICTIONARY:
		return "empty"
	var rec = by_node.get(qid, {})
	if typeof(rec) != TYPE_DICTIONARY:
		return "empty"
	return _state_from_record(rec)

static func level_question_streak(node_key: String, qid: String) -> int:
	_ensure()
	var by_node = _data.get("level_progress", {}).get(node_key, {})
	if typeof(by_node) != TYPE_DICTIONARY:
		return 0
	var rec = by_node.get(qid, {})
	if typeof(rec) != TYPE_DICTIONARY:
		return 0
	return int(rec.get("streak", 0))

## 记录一道关卡题目的作答，返回这道题的最新状态。
static func record_level_answer(node_key: String, question: Dictionary, correct: bool) -> String:
	if node_key == "" or question.is_empty():
		return "empty"
	var qid := String(question.get("id", ""))
	if qid == "":
		return "empty"
	_ensure()
	if not _data.has("level_progress") or typeof(_data["level_progress"]) != TYPE_DICTIONARY:
		_data["level_progress"] = {}
	if typeof(_data["level_progress"].get(node_key, null)) != TYPE_DICTIONARY:
		_data["level_progress"][node_key] = {}
	var by_node: Dictionary = _data["level_progress"][node_key]
	var rec = by_node.get(qid, {})
	if typeof(rec) != TYPE_DICTIONARY:
		rec = {"streak": 0, "wrong": false}
	if correct:
		rec["streak"] = int(rec.get("streak", 0)) + 1
		rec["wrong"] = false
	else:
		rec["streak"] = 0
		rec["wrong"] = true
	by_node[qid] = rec
	_save()
	return _state_from_record(rec)

## 汇总某关全部题目的状态。question_ids 为该关题库的题目 id 列表（顺序即时进度条顺序）。
static func level_progress_summary(node_key: String, question_ids: Array) -> Dictionary:
	_ensure()
	var states: Array = []
	var green := 0
	var red := 0
	var yellow := 0
	var empty := 0
	for qid in question_ids:
		var st := level_question_state(node_key, String(qid))
		states.append(st)
		match st:
			"green":
				green += 1
			"red":
				red += 1
			"yellow":
				yellow += 1
			_:
				empty += 1
	var total := question_ids.size()
	return {
		"total": total,
		"green": green,
		"red": red,
		"yellow": yellow,
		"empty": empty,
		"states": states,
		"cleared": total > 0 and green == total,
	}

static func level_color(level: String) -> Color:
	match level:
		"mastered":
			return Color("#7fd7ff")
		"familiar":
			return Color("#9be564")
		"intro":
			return Color("#f4c542")
		_:
			return Color("#6f8a78")
