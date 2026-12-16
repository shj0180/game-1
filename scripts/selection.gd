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
## 语法保卫：种族（当前仅 "human"）、难度、语法范围（可多选，空 = 全部）
static var grammar_race := "human"
static var grammar_difficulty := "normal"
static var grammar_scopes: Array = []

## 语法保卫 · 游戏路线：来源（game / learn）、当前区域、章节（scope）、知识点关卡（node id）
static var grammar_route_origin := "game"
static var grammar_route_region := "infantry"
static var grammar_route_scope := ""
static var grammar_route_level := ""
## 游戏路线第二页（总地图）是否展开：0=游戏设置，1=游戏路线
static var grammar_select_page := 0
