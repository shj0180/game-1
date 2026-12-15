extends SceneTree
## 词书加载测试：godot --headless --path . -s res://tests/test_word_books.gd

var failed := false

func expect(cond: bool, msg: String) -> void:
	if not cond:
		failed = true
		print("FAIL: ", msg)

func _init() -> void:
	var WB = load("res://scripts/word_bank.gd")
	var books: Array = WB.load_books()
	expect(books.size() >= 2, "at least 2 books, got %d" % books.size())
	var sh: Dictionary = {}
	for b in books:
		if String(b.get("id", "")) == "shanghai_prep_1a":
			sh = b
	expect(not sh.is_empty(), "shanghai prep book exists")
	expect(sh.get("units", []).size() == 10, "shanghai book has 10 units")
	var all_words: Array = WB.book_words(sh, "all")
	expect(all_words.size() == 163, "shanghai book has 163 words, got %d" % all_words.size())
	var u1: Array = WB.book_words(sh, "u1")
	expect(u1.size() == 16, "unit 1 has 16 words, got %d" % u1.size())
	var seen := {}
	for w in all_words:
		expect(String(w.get("word", "")) != "" and String(w.get("meaning", "")) != "", "word+meaning non-empty")
		expect(String(w.get("unit", "")) != "", "unit tag present")
		var key := String(w.get("word", "")).to_lower()
		expect(not seen.has(key), "duplicate word across units: " + key)
		seen[key] = true
	var core: Dictionary = {}
	for b in books:
		if String(b.get("id", "")) == "core":
			core = b
	expect(not core.is_empty(), "core book exists")
	expect(WB.book_words(core, "all").size() == 30, "core book has 30 words")

	# 模拟选择：书+单元 → 战斗用词
	var Selection = load("res://scripts/selection.gd")
	Selection.book_id = "shanghai_prep_1a"
	Selection.unit_id = "u10"
	expect(Selection.unit_id == "u10", "selection static var works")
	print("Book tests: ", "FAILED" if failed else "passed")
	quit(1 if failed else 0)
