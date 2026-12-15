extends RefCounted
## 跨场景共享的选择（静态变量，切场景不丢失）。

static var book_id := "core"
static var unit_id := "all"
## 出题类型："choice"=看英文选中文 / "spell"=看中文拼写
static var question_mode := "choice"
## 难度："easy"=简单 / "normal"=普通 / "hard"=困难
static var difficulty := "normal"
## 每局题量：0=全部，或 20 / 30 / 40 / 50
static var question_count := 0
