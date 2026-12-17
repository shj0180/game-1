extends RefCounted
## 语法保卫：题库加载、兵种/种族/怪物定义与答题匹配。

const DATA_PATH := "res://data/grammar/grammar.json"

const RACES := [
	{"id": "human", "name": "人族", "sub": "守城军团", "desc": "步兵 · 弓手 · 牧师 · 术士 · 咒术师", "available": true,
		"emblem": "res://data/sprites/grammar/race_human.svg"},
	{"id": "orc", "name": "兽族", "sub": "部落", "desc": "后续开放", "available": false,
		"emblem": "res://data/sprites/grammar/race_orc.svg"},
	{"id": "undead", "name": "亡灵", "sub": "天灾", "desc": "后续开放", "available": false,
		"emblem": "res://data/sprites/grammar/race_undead.svg"},
	{"id": "nightelf", "name": "暗夜精灵", "sub": "哨兵", "desc": "后续开放", "available": false,
		"emblem": "res://data/sprites/grammar/race_nightelf.svg"},
]

const UNITS := [
	{
		"id": "swordsman", "name": "步兵", "role": "近战", "role_key": "melee",
		"role_desc": "重甲前排，贴身肉搏",
		"scope": "lexical", "qtype": "choice", "hint": "词法与动词 · 选择题",
		"back": "res://data/sprites/grammar/unit_swordsman_back.svg",
		"tex": "res://data/sprites/grammar/unit_swordsman_back.svg",
		"hp": 30.0, "atk": 4.0, "range": 42.0, "interval": 0.9, "speed": 62.0,
	},
	{
		"id": "archer", "name": "弓手", "role": "远程", "role_key": "ranged",
		"role_desc": "远程射击，箭矢点杀",
		"scope": "tense", "qtype": "choice", "hint": "时态与语态 · 选择题",
		"back": "res://data/sprites/grammar/unit_archer_back.svg",
		"tex": "res://data/sprites/grammar/unit_archer_back.svg",
		"hp": 16.0, "atk": 3.6, "range": 160.0, "interval": 0.95, "speed": 55.0,
	},
	{
		"id": "cleric", "name": "牧师", "role": "治疗", "role_key": "healer",
		"role_desc": "治疗友军，也能发射圣光弹",
		"scope": "sentence", "qtype": "fill", "hint": "句子与交际 · 填空题",
		"back": "res://data/sprites/grammar/unit_cleric_back.svg",
		"tex": "res://data/sprites/grammar/unit_cleric_back.svg",
		"hp": 20.0, "atk": 2.2, "range": 185.0, "interval": 1.6, "speed": 50.0,
		"heal": 6.0,
	},
	{
		"id": "warlock", "name": "术士", "role": "削弱", "role_key": "debuff",
		"role_desc": "奥术弹削弱敌人攻击力",
		"scope": "clause", "qtype": "choice", "hint": "从句 · 选择题",
		"back": "res://data/sprites/grammar/unit_warlock_back.svg",
		"tex": "res://data/sprites/grammar/unit_warlock_back.svg",
		"hp": 16.0, "atk": 2.8, "range": 150.0, "interval": 1.05, "speed": 54.0,
		"debuff_mult": 0.55, "debuff_time": 4.0,
	},
	{
		"id": "curse", "name": "咒术师", "role": "诅咒", "role_key": "curse",
		"role_desc": "诅咒敌人持续掉血",
		"scope": "special", "qtype": "fill", "hint": "非谓语与特殊结构 · 填空题",
		"back": "res://data/sprites/grammar/unit_curse_back.svg",
		"tex": "res://data/sprites/grammar/unit_curse_back.svg",
		"hp": 15.0, "atk": 2.2, "range": 160.0, "interval": 1.15, "speed": 52.0,
		"dot_dps": 1.5, "dot_time": 4.0,
	},
]

const MONSTERS := [
	{
		"id": "grunt", "name": "兽人步兵", "role": "melee",
		"tex": "res://data/sprites/grammar/mon_grunt.svg", "shot": "none",
		"hp": 20.0, "atk": 3.0, "range": 38.0, "interval": 1.15, "speed": 30.0,
	},
	{
		"id": "troll", "name": "巨魔投矛手", "role": "ranged",
		"tex": "res://data/sprites/grammar/mon_troll.svg", "shot": "spear",
		"hp": 15.0, "atk": 2.8, "range": 150.0, "interval": 1.35, "speed": 26.0,
	},
	{
		"id": "ghoul", "name": "食尸鬼", "role": "melee",
		"tex": "res://data/sprites/grammar/mon_ghoul.svg", "shot": "none",
		"hp": 14.0, "atk": 2.6, "range": 34.0, "interval": 0.8, "speed": 44.0,
	},
	{
		"id": "gargoyle", "name": "石像鬼", "role": "melee",
		"tex": "res://data/sprites/grammar/mon_gargoyle.svg", "shot": "none",
		"hp": 17.0, "atk": 2.7, "range": 36.0, "interval": 1.0, "speed": 40.0, "fly": true,
	},
	{
		"id": "necromancer", "name": "亡灵巫师", "role": "ranged",
		"tex": "res://data/sprites/grammar/mon_necromancer.svg", "shot": "orb",
		"hp": 14.0, "atk": 2.4, "range": 155.0, "interval": 1.5, "speed": 22.0,
	},
	{
		"id": "ogre", "name": "食人魔", "role": "elite",
		"tex": "res://data/sprites/grammar/mon_ogre.svg", "shot": "none",
		"hp": 48.0, "atk": 4.6, "range": 44.0, "interval": 1.5, "speed": 20.0,
	},
	{
		"id": "overlord", "name": "深渊领主", "role": "elite",
		"tex": "res://data/sprites/grammar/mon_ogre.svg", "shot": "none",
		"hp": 68.0, "atk": 5.5, "range": 48.0, "interval": 1.15, "speed": 26.0,
	},
]

const DIFFICULTY_LABELS := {"easy": "简单", "normal": "普通", "hard": "困难"}

static var _cache: Dictionary = {}

static func load_all() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		return {"scopes": [], "questions": []}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"scopes": [], "questions": []}
	_cache = parsed
	return _cache

static func scopes() -> Array:
	return load_all().get("scopes", [])

static func questions() -> Array:
	return load_all().get("questions", [])

static func scope_title(scope_id: String) -> String:
	for s in scopes():
		if String(s.get("id", "")) == scope_id:
			return String(s.get("title", scope_id))
	return scope_id

static func scope_by_id(scope_id: String) -> Dictionary:
	for s in scopes():
		if String(s.get("id", "")) == scope_id:
			return s
	return {}

static func unit_by_id(uid: String) -> Dictionary:
	for u in UNITS:
		if String(u["id"]) == uid:
			return u
	return {}

static func scope_unit(scope_id: String) -> String:
	for s in scopes():
		if String(s.get("id", "")) == scope_id:
			return String(s.get("unit", ""))
	return ""

static func qtype_for_scope(scope_id: String) -> String:
	var u := unit_by_id(scope_unit(scope_id))
	if u.is_empty():
		return "choice"
	return String(u.get("qtype", "choice"))

static func scopes_for_unit(unit_id: String, enabled_scopes: Array = []) -> Array:
	var out: Array = []
	for s in scopes():
		var sid := String(s.get("id", ""))
		if String(s.get("unit", "")) != unit_id:
			continue
		if enabled_scopes.is_empty() or enabled_scopes.has(sid):
			out.append(sid)
	return out

static func unit_enabled(unit_id: String, enabled_scopes: Array) -> bool:
	if enabled_scopes.is_empty():
		return true
	return not scopes_for_unit(unit_id, enabled_scopes).is_empty()

static func units_for_scopes(enabled_scopes: Array) -> Array:
	var out: Array = []
	for u in UNITS:
		if unit_enabled(String(u["id"]), enabled_scopes):
			out.append(u)
	return out

static func scope_for_topic(topic: String) -> String:
	for q in questions():
		if String(q.get("topic", "")) == topic:
			return String(q.get("scope", ""))
	return ""

static func _scope_matches(scope_filter, q: Dictionary) -> bool:
	var sc := String(q.get("scope", ""))
	if scope_filter is Array:
		return scope_filter.has(sc)
	return sc == String(scope_filter)

static func _topic_matches(topic_filter: Array, q: Dictionary) -> bool:
	if topic_filter.is_empty():
		return true
	return topic_filter.has(String(q.get("topic", "")))

static func pool_for(scope_filter, qtype: String, difficulty: String, topic_filter: Array = []) -> Array:
	var out: Array = []
	for q in questions():
		if _scope_matches(scope_filter, q) and _topic_matches(topic_filter, q) and String(q.get("type", "")) == qtype and String(q.get("difficulty", "")) == difficulty:
			out.append(q)
	return out

static func pick_question(scope_filter, qtype: String, difficulty: String, used_ids: Array, topic_filter: Array = []) -> Dictionary:
	var pool := pool_for(scope_filter, qtype, difficulty, topic_filter)
	var unused: Array = []
	for q in pool:
		if not used_ids.has(String(q.get("id", ""))):
			unused.append(q)
	if unused.is_empty():
		# 当前难度已抽完：先换同范围同题型其它难度的未用题，避免提前重复
		var all_pool: Array = []
		for q in questions():
			if _scope_matches(scope_filter, q) and _topic_matches(topic_filter, q) and String(q.get("type", "")) == qtype and not used_ids.has(String(q.get("id", ""))):
				all_pool.append(q)
		unused = all_pool
	if unused.is_empty():
		# 全部难度都抽完了才重置本范围本知识点的已用记录
		var reset_pool: Array = []
		for q in questions():
			if _scope_matches(scope_filter, q) and _topic_matches(topic_filter, q) and String(q.get("type", "")) == qtype:
				reset_pool.append(q)
		if reset_pool.is_empty():
			return {}
		for q in reset_pool:
			used_ids.erase(String(q.get("id", "")))
		unused = reset_pool
	var chosen: Dictionary = unused[randi() % unused.size()]
	used_ids.append(String(chosen.get("id", "")))
	return chosen

static func normalize_answer(text: String) -> String:
	var s := text.strip_edges().to_lower()
	s = s.replace("’", "'").replace("‘", "'")
	while s.length() > 0 and ".?!,;:".find(s[s.length() - 1]) != -1:
		s = s.substr(0, s.length() - 1)
	var parts := s.split(" ", false)
	var joined := ""
	for p in parts:
		if joined != "":
			joined += " "
		joined += p
	return joined

static func is_answer_correct(question: Dictionary, input: String) -> bool:
	if question.is_empty():
		return false
	if String(question.get("type", "")) == "choice":
		return false
	var target := normalize_answer(input)
	if target == "":
		return false
	if target == normalize_answer(String(question.get("answer", ""))):
		return true
	for a in question.get("accept", []):
		if target == normalize_answer(String(a)):
			return true
	return false
