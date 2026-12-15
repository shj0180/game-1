# 单词防线（Godot 4.8 原型，自用）

背单词小游戏合集。当前已上线的玩法是 **异形来袭**：
上方是可左右滑动的游戏类型窗口，选中「异形来袭」后下方显示玩法说明，确认后进入**词书选择**，再进入战斗。

## 词书与分类

游戏开始前选择单词书和单元（`data/words/books/*.json`）：

- **核心示例词**：内置 30 词
- **上海初中预备班（上）**：牛津英语六年级第一学期，3 个模块、10 个单元、共 163 词
  - Module 1 Relationships：Unit 1 家庭与亲戚 / Unit 2 我有一个好朋友 / Unit 3 一起外出的一天
  - Module 2 My neighbourhood：Unit 4 你想成为什么？/ Unit 5 开放日 / Unit 6 上学路上
  - Module 3 Diet and health：Unit 7 身边的规则 / Unit 8 我们吃的食物 / Unit 9 野餐真有趣 / Unit 10 健康饮食

新增词书只需在 `data/words/books/` 放一个 JSON，格式见 `shanghai_prep_1a.json`。

## 玩法：异形来袭

- 异形、恶魔、幽灵、骷髅从夜空降下，底部机枪手自动瞄准射击。
- 右侧随机出题，两种题型：
  - **看英文选中文**（4 选 1）：答对囤积 **1 颗**子弹
  - **看中文拼写**：答对囤积 **2 颗**子弹（拼写较慢，多给子弹）
- 机枪手每消耗 1 颗子弹击杀 1 只妖魔（有弹道和击杀粒子）。
- 妖魔走到机枪手身边会扣 **20 点**血，共 100 点生命，归零游戏失败。
- 答错会显示正确答案并稍后换题，不扣血、不给子弹。
- 后续计划：根据单词难度升级武器。

## 打开方式

1. 打开 `/Applications/Godot.app`
2. 项目管理器点 **导入**，选择 `project.godot`
3. 点 **运行项目**（F5）

命令行启动：
`/Applications/Godot.app/Contents/MacOS/Godot --path .`

## 操作

- 选择界面：鼠标拖动/点击箭头/键盘左右键切换游戏类型，点「确认进入正式游戏」。
- 战斗界面：选择题点选项；拼写题输入英文按回车或点「确认」提交。
- 右上角「返回选择」可回到类型选择界面。

## 音效

`data/sfx/*.wav` 由 `tools/gen_sfx.py` 纯标准库合成（无需外部素材）：

| 文件 | 触发 |
|---|---|
| click.wav | 点击按钮 |
| correct.wav | 答对 |
| wrong.wav | 答错 |
| shot.wav | 机枪开火 |
| kill.wav | 击杀妖魔 |
| hurt.wav | 机枪手掉血 |
| gameover.wav | 游戏结束 |

重新生成：`python3 tools/gen_sfx.py`

## 词库（可扩展）

`data/words/*.json` 下任意文件都会自动加载（数组，或 `{"words": [...]}`）。
新增词库只需放一个 JSON：

```json
[
  {"word": "abandon", "meaning": "放弃；抛弃"},
  {"word": "maintain", "meaning": "维持；保养"}
]
```

- 必填：`word`、`meaning`
- 可选：其余字段保留兼容，当前战斗只用 word / meaning。

## 目录结构

- `project.godot` — 项目配置（GL Compatibility，1200×760）
- `scenes/main.tscn` — 游戏类型选择场景
- `scenes/book_select.tscn` — 词书与单元选择场景
- `scenes/battle.tscn` — 异形来袭战斗场景
- `scripts/game_select.gd` — 可滑动的游戏类型选择窗口 + 玩法详情 + 进入词书选择
- `scripts/book_select.gd` — 词书卡片 + 模块/单元分类 + 开始战斗
- `scripts/selection.gd` — 跨场景保存所选词书/单元
- `scripts/battle.gd` — 出题、子弹、妖魔移动/射击、血量、游戏结束
- `scripts/ui_style.gd` — 配色与通用 UI 样式
- `scripts/sfx.gd` — 音效轮播播放
- `scripts/monster_visual.gd` / `scripts/gunner_visual.gd` — SVG 贴图的妖魔与机枪手（旋转枪管、枪口火光）
- `data/sprites/*.svg` — 异形/恶魔/幽灵/骷髅、机枪手、UI 图标、夜空战场与菜单背景
- `scripts/word_bank.gd` — 词库扫描
- `scripts/audio_helper.gd` — 音频文件 / 系统 TTS（旧题型遗留，当前战斗未用）
- `data/words/core.json` — 30 个示例词（旧格式）
- `data/words/books/*.json` — 词书（含单元分类）；`data/words/books/shanghai_prep_1a.json` 为上海初中预备班（上）163 词
- `data/sfx/*.wav` — 音效
- `tools/gen_sfx.py` — 音效合成脚本
- `tests/` — 无头测试（`-s res://tests/test_bank.gd`、`-s res://tests/test_battle.gd`、`-s res://tests/test_word_books.gd`）
