extends RefCounted
## 游戏路线 / 知识地图的统一分类：5 大区域（兵种）→ 13 章节（scope）→ 知识点关卡链。
## 游戏里的「游戏路线」与学习中心的「知识地图」共用这一套区域、章节与知识点。

const GrammarData := preload("res://scripts/grammar_data.gd")
const LearnData := preload("res://scripts/learn_data.gd")

const REGIONS := [
	{
		"id": "infantry", "name": "步兵平原", "subtitle": "词法与动词", "unit": "swordsman",
		"desc": "人族步兵驻守的平原地带。名词、冠词、代词、形容词、介词与情态动词在这里筑起第一道防线。",
		"accent": "#c9b36a", "icon": "res://data/sprites/grammar/unit_swordsman_front.svg",
		"bg": "res://data/sprites/route/region_infantry.jpg",
		"scopes": ["noun_article", "pronoun_numeral", "adj_adv", "prep_conj", "verb_modal"],
	},
	{
		"id": "archer", "name": "弓手密林", "subtitle": "时态与语态", "unit": "archer",
		"desc": "雾霭弥漫的古老密林。时态与被动语态在树影间流动，弓手在远处点杀来犯之敌。",
		"accent": "#5fae6b", "icon": "res://data/sprites/grammar/unit_archer_front.svg",
		"bg": "res://data/sprites/route/region_archer.jpg",
		"scopes": ["tense", "passive"],
	},
	{
		"id": "cleric", "name": "牧师圣殿", "subtitle": "句子与交际", "unit": "cleric",
		"desc": "月光下的白石圣殿。句子的各种语气与日常交际在这里被吟唱，牧师为伤者带来治愈。",
		"accent": "#e8d27a", "icon": "res://data/sprites/grammar/unit_cleric_front.svg",
		"bg": "res://data/sprites/route/region_cleric.jpg",
		"scopes": ["sentence_kind", "communication"],
	},
	{
		"id": "warlock", "name": "术士高塔", "subtitle": "从句", "unit": "warlock",
		"desc": "云层之上的奥术高塔。宾语从句与定语、状语从句在这里层层嵌套，术士以奥术削弱敌人。",
		"accent": "#9a7de0", "icon": "res://data/sprites/grammar/unit_warlock_front.svg",
		"bg": "res://data/sprites/route/region_warlock.jpg",
		"scopes": ["object_clause", "relative_adverbial_clause"],
	},
	{
		"id": "curse", "name": "咒术师荒原", "subtitle": "非谓语与特殊结构", "unit": "curse",
		"desc": "被诅咒的灰烬荒原。非谓语与特殊结构盘踞于此，咒术师让敌人持续凋零。",
		"accent": "#d17a8c", "icon": "res://data/sprites/grammar/unit_curse_front.svg",
		"bg": "res://data/sprites/route/region_curse.jpg",
		"scopes": ["nonfinite", "special_structure"],
	},
]

## 每个章节（scope）下的知识点关卡链，顺序即路线顺序。
## 每个知识点把若干原始 topic 合并成一个便于闯关的知识点，topics 为题库里的原始 topic 名称。
const NODE_DEFS := {
	"noun_article": [
		{"id": "nouns", "title": "名词单复数与所有格", "topics": ["名词单复数与不可数名词", "名词", "名词所有格"]},
		{"id": "articles", "title": "冠词", "topics": ["不定冠词与定冠词", "冠词"]},
	],
	"pronoun_numeral": [
		{"id": "personal_pronouns", "title": "人称代词与物主代词", "topics": ["人称代词与物主代词", "代词辨析"]},
		{"id": "reflexive", "title": "反身代词", "topics": ["反身代词的用法"]},
		{"id": "numerals", "title": "基数词与序数词", "topics": ["基数词与序数词"]},
	],
	"adj_adv": [
		{"id": "comparative", "title": "比较级", "topics": ["形容词与副词的比较级", "形容词比较级"]},
		{"id": "superlative", "title": "最高级", "topics": ["形容词与副词的最高级"]},
		{"id": "frequency", "title": "频度副词", "topics": ["频度副词与习惯活动词汇"]},
	],
	"prep_conj": [
		{"id": "prepositions", "title": "时间、地点介词与介词短语", "topics": ["时间、地点介词与介词短语"]},
	],
	"verb_modal": [
		{"id": "modal_basic", "title": "情态动词 can / must / have to", "topics": ["情态动词 can、must、have to"]},
		{"id": "modal_deduction", "title": "情态动词表推测", "topics": ["情态动词表推测"]},
		{"id": "modal_suggestion", "title": "should / could 表建议", "topics": ["should、could 表建议"]},
	],
	"tense": [
		{"id": "present_simple", "title": "一般现在时", "topics": ["be 动词与一般现在时", "一般现在时"]},
		{"id": "past_simple_regular", "title": "一般过去时（规则动词）", "topics": ["一般过去时（规则动词）", "一般过去时"]},
		{"id": "past_simple_irregular", "title": "一般过去时（不规则与综合）", "topics": ["一般过去时（不规则动词）", "一般过去时的综合运用"]},
		{"id": "present_continuous", "title": "现在进行时", "topics": ["现在进行时的构成与用法", "现在进行时"]},
		{"id": "past_continuous", "title": "过去进行时", "topics": ["过去进行时的构成与用法", "过去进行时"]},
		{"id": "future", "title": "一般将来时", "topics": ["be going to 表打算", "will 表将来与 will 与 be going to 的区别", "一般将来时"]},
		{"id": "present_perfect", "title": "现在完成时", "topics": ["现在完成时与一般过去时的区别", "现在完成时", "时态呼应"]},
		{"id": "past_perfect", "title": "过去完成时", "topics": ["过去完成时的构成与用法", "过去完成时"]},
		{"id": "past_diff", "title": "一般过去时与过去进行时的区别", "topics": ["一般过去时与过去进行时的区别"]},
	],
	"passive": [
		{"id": "passive_present", "title": "被动语态（一般现在时）", "topics": ["被动语态（一般现在时）"]},
		{"id": "passive_past", "title": "被动语态（一般过去时）", "topics": ["被动语态（一般过去时）"]},
		{"id": "passive_modal", "title": "含情态动词的被动语态", "topics": ["含情态动词的被动语态"]},
		{"id": "passive_complex", "title": "被动语态综合（进行 / 完成）", "topics": ["被动语态与进行时、完成时的综合", "被动语态"]},
	],
	"sentence_kind": [
		{"id": "questions", "title": "疑问句", "topics": ["一般疑问句与特殊疑问句", "疑问句"]},
		{"id": "imperative", "title": "祈使句", "topics": ["祈使句的肯定与否定", "祈使句"]},
		{"id": "exclamation", "title": "感叹句", "topics": ["感叹句 what 与 how 的选择", "感叹句"]},
		{"id": "suggestion_sentence", "title": "提出建议的句式", "topics": ["提出建议的多种句式"]},
		{"id": "sentence_misc", "title": "否定句、There be 与主谓一致", "topics": ["否定句", "There be", "主谓一致"]},
	],
	"communication": [
		{"id": "comm_advice", "title": "提建议与表达许可", "topics": ["提建议与表达许可"]},
		{"id": "comm_requests", "title": "礼貌请求与问路指路", "topics": ["礼貌请求与问路指路"]},
		{"id": "comm_invite", "title": "表达偏好、邀请与回应", "topics": ["表达偏好、提出邀请与回应"]},
		{"id": "comm_goodbye", "title": "表达遗憾、祝愿与道别", "topics": ["表达遗憾、祝愿与道别"]},
		{"id": "comm_greeting", "title": "问候、介绍与告别", "topics": ["问候、介绍与告别的功能表达"]},
	],
	"object_clause": [
		{"id": "object_that", "title": "宾语从句（that 引导）", "topics": ["宾语从句（that 引导）", "宾语从句"]},
		{"id": "object_wh", "title": "宾语从句（疑问词引导）与陈述语序", "topics": ["宾语从句（疑问词引导）与陈述语序"]},
	],
	"relative_adverbial_clause": [
		{"id": "relative_clause", "title": "定语从句（that / which / who）", "topics": ["定语从句（that/which/who）", "定语从句"]},
		{"id": "relative_pronoun", "title": "关系代词的选择与省略", "topics": ["关系代词的选择与省略"]},
		{"id": "adverbial_time", "title": "时间状语从句（when / while）", "topics": ["when 与 while 引导的时间状语从句", "状语从句"]},
	],
	"nonfinite": [
		{"id": "infinitive_object", "title": "动词不定式作宾语", "topics": ["动词不定式作宾语", "不定式"]},
		{"id": "by_doing", "title": "by + doing 表方式方法", "topics": ["by + doing 表方式方法"]},
		{"id": "causative_make", "title": "make 使役结构", "topics": ["make 使役结构"]},
		{"id": "gerund_participle", "title": "动名词与分词", "topics": ["动名词", "分词"]},
	],
	"special_structure": [
		{"id": "used_to_supposed", "title": "used to / be supposed to", "topics": ["be supposed to 与 be expected to", "used to 表过去习惯"]},
		{"id": "comparison_structure", "title": "比较结构", "topics": ["比较结构"]},
		{"id": "phrasal_verbs", "title": "短语动词与宾语位置", "topics": ["短语动词的类型与宾语位置"]},
		{"id": "word_formation", "title": "构词法与语境猜词", "topics": ["构词法与语境猜词", "构词法初步：派生与合成"]},
	],
}

static var _built := false
static var _nodes: Dictionary = {}
static var _topic_to_node: Dictionary = {}
static var _node_qids: Dictionary = {}
static var _q_by_id: Dictionary = {}

static func _build() -> void:
	if _built:
		return
	_built = true
	_nodes = {}
	_topic_to_node = {}
	_node_qids = {}
	_q_by_id = {}
	var by_scope: Dictionary = {}
	for q in GrammarData.questions():
		var sid := String(q.get("scope", ""))
		if not by_scope.has(sid):
			by_scope[sid] = {}
		var tp := String(q.get("topic", ""))
		by_scope[sid][tp] = int(by_scope[sid].get(tp, 0)) + 1
	for s in GrammarData.scopes():
		var sid := String(s["id"])
		var raw_counts: Dictionary = by_scope.get(sid, {})
		var mapped: Array = []
		var list: Array = []
		var defs: Array = NODE_DEFS.get(sid, [])
		for d in defs:
			var node := {
				"id": String(d["id"]),
				"title": String(d["title"]),
				"scope": sid,
				"topics": [],
				"count": 0,
			}
			var topics: Array = d.get("topics", [])
			for tp in topics:
				var t := String(tp)
				if raw_counts.has(t):
					node["topics"].append(t)
					node["count"] = int(node["count"]) + int(raw_counts[t])
					mapped.append(t)
					_topic_to_node[t] = sid + "/" + String(node["id"])
			# 没有原始题目的 topic 不进入关卡，避免空节点
			if not node["topics"].is_empty():
				list.append(node)
		var rest: Array = []
		var rest_count := 0
		for tp in raw_counts.keys():
			if not mapped.has(tp):
				rest.append(String(tp))
				rest_count += int(raw_counts[tp])
		if rest_count > 0:
			var extra := {
				"id": "other",
				"title": "其他知识点",
				"scope": sid,
				"topics": rest,
				"count": rest_count,
			}
			list.append(extra)
			for tp in rest:
				_topic_to_node[String(tp)] = sid + "/other"
		_nodes[sid] = list
	# 建立知识点 → 题目 id/题目对象 的索引（供关卡抽题与进度条使用）
	for q in GrammarData.questions():
		var qid := String(q.get("id", ""))
		_q_by_id[qid] = q
		var nk := String(_topic_to_node.get(String(q.get("topic", "")), ""))
		if nk == "":
			continue
		if not _node_qids.has(nk):
			_node_qids[nk] = []
		_node_qids[nk].append(qid)

static func chapter_bg(sid: String) -> String:
	return "res://data/sprites/route/chapter_%s.jpg" % sid

static func regions() -> Array:
	return REGIONS

static func region_by_id(rid: String) -> Dictionary:
	for r in REGIONS:
		if String(r["id"]) == rid:
			return r
	return {}

## 界面展示用区域标题：显示该板块的语法内容（如「词法与动词」），不显示游戏地名。
static func region_title(r: Dictionary) -> String:
	var sub := String(r.get("subtitle", ""))
	return sub if sub != "" else String(r.get("name", ""))

## 区域语法内容概览：标题 + 下辖章节名，用于悬浮提示。
static func region_tooltip(r: Dictionary) -> String:
	var names: Array = []
	for sid in r.get("scopes", []):
		var sc := GrammarData.scope_by_id(String(sid))
		if not sc.is_empty():
			names.append(String(sc.get("title", sid)))
	var head := region_title(r)
	if names.is_empty():
		return head
	return "%s：%s" % [head, "、".join(names)]

static func scopes_in_region(rid: String) -> Array:
	var r := region_by_id(rid)
	if r.is_empty():
		return []
	return r.get("scopes", []).duplicate()

static func nodes_for_scope(sid: String) -> Array:
	_build()
	return _nodes.get(sid, [])

static func node_by_id(sid: String, nid: String) -> Dictionary:
	_build()
	for n in _nodes.get(sid, []):
		if String(n["id"]) == nid:
			return n
	return {}

static func node_key(sid: String, nid: String) -> String:
	_build()
	return sid + "/" + nid

static func node_count(sid: String, nid: String) -> int:
	var n := node_by_id(sid, nid)
	return int(n.get("count", 0))

static func scope_node_count(sid: String) -> int:
	return nodes_for_scope(sid).size()

static func region_node_count(rid: String) -> int:
	var total := 0
	for sid in scopes_in_region(rid):
		total += scope_node_count(String(sid))
	return total

static func region_id_for_scope(sid: String) -> String:
	for r in REGIONS:
		if r.get("scopes", []).has(sid):
			return String(r["id"])
	return ""

static func scope_mastery(sid: String) -> Dictionary:
	var topics: Array = []
	for n in nodes_for_scope(sid):
		for tp in n.get("topics", []):
			topics.append(String(tp))
	return LearnData.grammar_mastery_topics(topics)

static func region_mastery(rid: String) -> Dictionary:
	var topics: Array = []
	for sid in scopes_in_region(rid):
		for n in nodes_for_scope(String(sid)):
			for tp in n.get("topics", []):
				topics.append(String(tp))
	return LearnData.grammar_mastery_topics(topics)

static func node_mastery(sid: String, nid: String) -> Dictionary:
	var n := node_by_id(sid, nid)
	if n.is_empty():
		return LearnData.grammar_mastery_topics([])
	var topics: Array = []
	for tp in n.get("topics", []):
		topics.append(String(tp))
	return LearnData.grammar_mastery_topics(topics)

static func scope_cleared_count(sid: String) -> int:
	var c := 0
	for n in nodes_for_scope(sid):
		if LearnData.level_cleared(node_key(sid, String(n["id"]))):
			c += 1
	return c

static func region_cleared_count(rid: String) -> int:
	var c := 0
	for sid in scopes_in_region(rid):
		c += scope_cleared_count(String(sid))
	return c

## 不是真游戏关卡，所有知识点关卡都可自由选择，不再有解锁门槛。
static func node_unlocked(sid: String, index: int) -> bool:
	var nodes := nodes_for_scope(sid)
	return index >= 0 and index < nodes.size()

static func node_question_ids(sid: String, nid: String) -> Array:
	_build()
	var ids: Array = _node_qids.get(node_key(sid, nid), [])
	return ids.duplicate()

static func node_questions(sid: String, nid: String) -> Array:
	_build()
	var out: Array = []
	for qid in _node_qids.get(node_key(sid, nid), []):
		var q = _q_by_id.get(String(qid), {})
		if typeof(q) == TYPE_DICTIONARY and not q.is_empty():
			out.append(q)
	return out

static func node_progress(sid: String, nid: String) -> Dictionary:
	var ids := node_question_ids(sid, nid)
	return LearnData.level_progress_summary(node_key(sid, nid), ids)

static func node_question_states(sid: String, nid: String) -> Array:
	return node_progress(sid, nid).get("states", [])

static func _summarize_states(states: Array) -> Dictionary:
	var green := 0
	var red := 0
	var yellow := 0
	var empty := 0
	for st in states:
		match String(st):
			"green":
				green += 1
			"red":
				red += 1
			"yellow":
				yellow += 1
			_:
				empty += 1
	var total := states.size()
	return {
		"total": total, "green": green, "red": red, "yellow": yellow, "empty": empty,
		"states": states, "cleared": total > 0 and green == total,
	}

static func scope_question_states(sid: String) -> Array:
	var out: Array = []
	for n in nodes_for_scope(sid):
		out.append_array(node_question_states(sid, String(n["id"])))
	return out

static func scope_progress(sid: String) -> Dictionary:
	return _summarize_states(scope_question_states(sid))

static func region_question_states(rid: String) -> Array:
	var out: Array = []
	for sid in scopes_in_region(rid):
		out.append_array(scope_question_states(String(sid)))
	return out

static func region_progress(rid: String) -> Dictionary:
	return _summarize_states(region_question_states(rid))

## 章节默认选中：优先第一个未通关的知识点，全部通关则选第 1 关。
static func next_unlocked_index(sid: String) -> int:
	var nodes := nodes_for_scope(sid)
	for i in nodes.size():
		if not LearnData.level_cleared(node_key(sid, String(nodes[i]["id"]))):
			return i
	return 0 if not nodes.is_empty() else -1

static func all_topics() -> Array:
	_build()
	return _topic_to_node.keys()
