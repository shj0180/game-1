extends SceneTree
## 词书加载测试：godot --headless --path . -s res://tests/test_word_books.gd

var failed := false

func expect(cond: bool, msg: String) -> void:
	if not cond:
		failed = true
		print("FAIL: ", msg)

func _init() -> void:
	var WB = load("res://scripts/word_bank.gd")
	var AH = load("res://scripts/audio_helper.gd")
	var books: Array = WB.load_books()
	var expected := {
		"shanghai_prep_1a": [10, 163],
		"shanghai_prep_1b": [11, 261],
		"shanghai_grade7_1a": [10, 206],
		"shanghai_grade7_1b": [10, 211],
		"shanghai_grade8_1a": [7, 237],
		"shanghai_grade8_1b": [7, 322],
		"shanghai_grade9_1a": [7, 371],
		"shanghai_grade9_1b": [5, 302],
	}
	expect(books.size() == 9, "9 books expected, got %d" % books.size())
	var total := 0
	for id in expected:
		var book: Dictionary = {}
		for b in books:
			if String(b.get("id", "")) == id:
				book = b
		expect(not book.is_empty(), "book exists: " + id)
		if book.is_empty():
			continue
		var units: Array = book.get("units", [])
		expect(units.size() == int(expected[id][0]), "%s units=%d, got %d" % [id, int(expected[id][0]), units.size()])
		var all_words: Array = WB.book_words(book, "all")
		expect(all_words.size() == int(expected[id][1]), "%s words=%d, got %d" % [id, int(expected[id][1]), all_words.size()])
		total += all_words.size()
		var seen := {}
		for w in all_words:
			var word := String(w.get("word", ""))
			expect(word != "" and String(w.get("meaning", "")) != "", "word+meaning non-empty: " + word)
			expect(String(w.get("phonetic", "")).strip_edges() != "", "phonetic non-empty: " + word)
			expect(AH.audio_file(word, w) != "", "audio exists: " + word)
			expect(String(w.get("unit", "")) != "", "unit tag present: " + word)
			expect(not seen.has(word.to_lower()), "duplicate word across units: " + word)
			seen[word.to_lower()] = true
		if id == "shanghai_prep_1a":
			expect(WB.book_words(book, "u1").size() == 16, "6A unit 1 has 16 words")
		if id == "shanghai_grade8_1b":
			expect(WB.book_words(book, "u3").size() == 65, "8B unit 3 has 65 words")
	expect(total == 2073, "all shanghai books total 2073 words, got %d" % total)
	var core: Dictionary = {}
	for b in books:
		if String(b.get("id", "")) == "core":
			core = b
	expect(not core.is_empty(), "core book exists")
	var core_words: Array = WB.book_words(core, "all")
	expect(core_words.size() == 1896, "core book has 1896 words, got %d" % core_words.size())
	expect(core.get("units", []).size() == 6, "core book has 6 letter groups")
	var core_seen := {}
	for w in core_words:
		var word := String(w.get("word", ""))
		expect(word != "" and String(w.get("meaning", "")) != "", "core word+meaning non-empty: " + word)
		expect(String(w.get("phonetic", "")).strip_edges() != "", "core phonetic non-empty: " + word)
		expect(AH.audio_file(word, w) != "", "core audio exists: " + word)
		expect(not core_seen.has(word.to_lower()), "core duplicate word: " + word)
		core_seen[word.to_lower()] = true

	# 模拟选择：书+单元 → 战斗用词
	var Selection = load("res://scripts/selection.gd")
	Selection.book_id = "shanghai_grade8_1b"
	Selection.unit_id = "u3"
	expect(Selection.book_id == "shanghai_grade8_1b", "selection static var works")
	var picked: Array = []
	for b in books:
		if String(b.get("id", "")) == Selection.book_id:
			picked = WB.book_words(b, Selection.unit_id)
	expect(picked.size() == 65, "selected 8B unit 3 has 65 words, got %d" % picked.size())
	print("Book tests: ", "FAILED" if failed else "passed")
	quit(1 if failed else 0)
