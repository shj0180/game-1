extends RefCounted
## 词库加载与文本工具（可扩展：data/words/ 下任意 *.json 都会自动并入；
## 每条记录只需 word + meaning，其余字段可选，有哪个字段就能开哪类题型）。

const WORD_DIR := "res://data/words"
const BOOK_DIR := "res://data/words/books"

static func load_all(dir_path: String = WORD_DIR) -> Array:
	var result: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return result
	var files: Array = []
	for f in dir.get_files():
		if f.to_lower().ends_with(".json"):
			files.append(f)
	files.sort()
	for f in files:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(dir_path.path_join(f)))
		if typeof(parsed) == TYPE_ARRAY:
			_append_items(result, parsed)
		elif typeof(parsed) == TYPE_DICTIONARY:
			if parsed.has("words") and typeof(parsed["words"]) == TYPE_ARRAY:
				_append_items(result, parsed["words"])
			else:
				result.append(parsed)
	return result

static func _append_items(result: Array, arr: Array) -> void:
	for it in arr:
		if typeof(it) == TYPE_DICTIONARY and String(it.get("word", "")) != "":
			result.append(it)

## 归一化：只留字母/数字/汉字，转小写，用于判分
static func normalize(s: String) -> String:
	var out := ""
	for ch in s.to_lower():
		var c: int = ch.unicode_at(0)
		if (c >= 0x30 and c <= 0x39) or (c >= 0x61 and c <= 0x7a) or (c >= 0x4e00 and c <= 0x9fff):
			out += ch
	return out

## 从例句里挖空：返回 {sentence, answer, accepts}；挖不出返回 {}
static func cloze_blank(data: Dictionary) -> Dictionary:
	var example := String(data.get("example", "")).strip_edges()
	var word := String(data.get("word", "")).strip_edges().to_lower()
	if example == "" or word == "":
		return {}
	var target_form := String(data.get("blank", "")).strip_edges()
	var candidates := [word]
	if target_form != "":
		candidates.push_front(normalize(target_form))
	# 常见变形：词干 + 后缀（-ed/-s/-ing…）或去一个字母的词干（qualify→qualified）
	var stems: Array = []
	if word.length() >= 5:
		stems.append(word.substr(0, word.length() - 1))
		stems.append(word.substr(0, word.length() - 2))
	var re := RegEx.new()
	re.compile("[A-Za-z']+")
	for m in re.search_all(example):
		var tok := m.get_string()
		var norm := normalize(tok)
		var ok := false
		for c in candidates:
			if norm == c:
				ok = true
				break
		if not ok and target_form == "":
			for st in stems:
				if norm.begins_with(st) and norm.length() <= word.length() + 3:
					ok = true
					break
		if ok:
			var sentence := example.substr(0, m.get_start()) + "____" + example.substr(m.get_end())
			return {
				"sentence": sentence,
				"answer": tok,
				"accepts": [norm, word],
			}
	return {}

## 判分时可接受的答案集合（英文拼写题）
static func accepts_for_word(word: String) -> Array:
	var out: Array = [normalize(word)]
	var w := String(word).strip_edges().to_lower()
	if w.length() >= 4:
		out.append(w + "ed")
		out.append(w + "s")
		out.append(w + "d")
	return out


# ---------------- 词书（按书 / 模块 / 单元分类） ----------------

## 读取 data/words/books/*.json；每本书含 units: [{id, module, title, cn, words:[...]}]
static func load_books(dir_path: String = BOOK_DIR) -> Array:
	var books: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return books
	var files: Array = []
	for f in dir.get_files():
		if f.to_lower().ends_with(".json"):
			files.append(f)
	files.sort()
	for f in files:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(dir_path.path_join(f)))
		if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("units", null)) != TYPE_ARRAY:
			continue
		var units: Array = []
		var total := 0
		for u in parsed["units"]:
			if typeof(u) != TYPE_DICTIONARY:
				continue
			var ws: Array = []
			for it in u.get("words", []):
				if typeof(it) == TYPE_DICTIONARY and String(it.get("word", "")) != "":
					var d: Dictionary = it.duplicate()
					d["unit"] = String(u.get("id", ""))
					d["unit_title"] = String(u.get("title", ""))
					ws.append(d)
			total += ws.size()
			units.append({
				"id": String(u.get("id", "")),
				"module": String(u.get("module", "")),
				"title": String(u.get("title", "")),
				"cn": String(u.get("cn", "")),
				"words": ws,
			})
		books.append({
			"id": String(parsed.get("id", f.get_basename())),
			"order": int(parsed.get("order", 99)),
			"title": String(parsed.get("title", f.get_basename())),
			"subtitle": String(parsed.get("subtitle", "")),
			"desc": String(parsed.get("desc", "")),
			"count": total,
			"units": units,
		})
	books.sort_custom(func(a, b): return int(a.get("order", 99)) < int(b.get("order", 99)))
	return books

## 从一本书里取单元词表；unit_id = "all" 取整本书
static func book_words(book: Dictionary, unit_id: String = "all") -> Array:
	var out: Array = []
	for u in book.get("units", []):
		if unit_id != "all" and String(u.get("id", "")) != unit_id:
			continue
		for w in u.get("words", []):
			var d: Dictionary = w.duplicate()
			d["unit"] = String(u.get("id", ""))
			d["unit_title"] = String(u.get("title", ""))
			out.append(d)
	return out
