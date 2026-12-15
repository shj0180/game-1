# 单词防线（Godot 4.8 原型，自用）

背单词小游戏合集。当前已上线的玩法是 **异形来袭**：
上方是可左右滑动的游戏类型窗口，选中「异形来袭」后下方显示玩法说明，确认后进入**词书选择**（选词书、单元、每局题量、出题类型、难度），再进入战斗。

## 词书与分类

游戏开始前选择单词书和单元（`data/words/books/*.json`）；单元较多时右侧单元面板可上下滚动，不会与下方选项重叠：

- **核心词**：初中重点词汇（中考英语词汇表，含短语）共 1896 条，按字母分 6 组（A–D / E–H / I–L / M–P / Q–T / U–Z），不按年级分类（按年级刷词用下面 8 册词书）
- **上海初中（牛津英语）**：共 8 册、2073 词，按「年级 + 学期」分书，每册按模块/单元分类（同一本书内单词不重复）：
  - 上海初中预备班（上）：六年级第一学期，3 个模块、10 个单元、163 词
  - 上海初中预备班（下）：六年级第二学期，3 个模块、11 个单元、261 词
  - 上海初中七年级（上）：3 个模块、10 个单元、206 词
  - 上海初中七年级（下）：3 个模块、10 个单元、211 词
  - 上海初中八年级（上）：3 个模块、7 个单元、237 词
  - 上海初中八年级（下）：3 个模块、7 个单元、322 词
  - 上海初中九年级（上）：3 个模块、7 个单元、371 词
  - 上海初中九年级（下）：2 个模块、5 个单元、302 词
  - 注：7A/7B 数据源只收录 Unit 1–10（教材另有 Unit 11 暂缺）。

新增词书只需在 `data/words/books/` 放一个 JSON，格式见 `shanghai_prep_1a.json`。

## 玩法：异形来袭

- 异形、恶魔、幽灵、骷髅从上方入口沿一条**弯曲道路**排队走来（塔防式路径），底部机枪手自动瞄准射击。
- 画面更远景：妖魔 64×64、机枪手 96×96；战场整体缩放到 88%，顶部血条缩为 200×18 更紧凑。
- 开局在词书选择界面选定**出题类型**、**难度**与**每局题量**（不再混合随机）：
  - 每局题量：**20 / 30 / 40 / 50 / 全部**（超出所选单元词数的选项会置灰；同一局题目按洗牌后的题池顺序出现、不重复，答错重练的题不在题池内重复抽取）；答完本局题目即弹出「本局完成」结算
  - 出题类型：**看英文选中文**（4 选 1）或 **看中文拼写**，答对均囤积 **1 颗**子弹（拼写作答期间妖魔移动速度减半）
  - 难度（开局选定后全程固定，不会中途提升）：

	| 难度 | 基础移速 | 刷新间隔 |
	|---|---|---|
	| 简单 | ×0.85 | 4.2s |
	| 普通 | ×1.0 | 3.6s |
	| 困难 | ×1.12 | 3.25s |
- 机枪手每消耗 1 颗子弹击杀 1 只妖魔：命中处喷血，妖魔流血倒地，停留约 1 秒后闪烁消失。
- 妖魔沿道路走到机枪手身边会扣 **20 点**血，共 100 点生命，归零游戏失败。
- **发音与音标**：题目区显示单词音标（IPA，使用 DejaVu Sans 字体渲染，Noto Sans SC 缺少 IPA 字形）；单词发音用神经网络语音预生成（edge-tts `en-US-EmmaNeural`，24kHz 单声道，比 macOS 自带 `say` 自然），所有词书共 1949 个不重复单词各有音频：6A 原 163 词为 `data/audio/<word>.wav`，其余 1756 词为 `data/audio/<word>.mp3`（个别带括号/省略号的词条在 JSON 中指定 `audio` 字段）；答对时自动朗读该单词；答错弹窗里显示音标并带「听发音」小喇叭按钮，点「已记住 · 继续」关闭时会再朗读一次。
- **错题重练**：答错的词会进入错题队列，隔 3 道题后自动重新出现；连续答错会重新计时。新词出完后若还有未到期错题，会顺延复习直至清空。
- **答错暂停**：答错后弹出记忆小窗并暂停游戏（妖魔、刷怪、时间都停止），显示正确单词、音标与释义，点「已记住 · 继续」后关闭并换下一题；不扣血、不给子弹。
- 路径定义在 `scripts/path_data.gd`（`POINTS` 路点），绘制在 `scripts/path_visual.gd`。
- 后续计划：根据单词难度升级武器。

## 打开方式

1. 打开 `/Applications/Godot.app`
2. 项目管理器点 **导入**，选择 `project.godot`
3. 点 **运行项目**（F5）

命令行启动：
`/Applications/Godot.app/Contents/MacOS/Godot --path .`

## 字体

界面使用 Noto Sans SC（SIL OFL 1.1，见 `assets/fonts/OFL.txt`），打包进 Web 版本以保证浏览器里中文正常显示。音标用 DejaVu Sans（Bitstream Vera 许可证，见 `assets/fonts/LICENSE_DEJAVU.txt`）渲染，因为 Noto Sans SC 缺少 IPA 字形。

## 操作

- 选择界面：鼠标拖动/点击箭头/键盘左右键切换游戏类型，点「确认进入正式游戏」。
- 战斗界面：选择题点选项；拼写题输入英文按回车或点「确认」提交。拼写题作答期间妖魔移动速度减半。答错会暂停并弹出记忆窗，确认后继续。
- 答对得子弹：选择题 +1，拼写题 +1；子弹飞行有拖尾，命中时喷血、妖魔流血倒地，约 1 秒后闪烁消失。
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
| select.wav | 切换书/单元/出题类型/难度等选择 |
| swipe.wav | 左右滑动切换游戏 |
| spawn.wav | 妖魔出现 |
| levelup.wav | 本局完成结算 |

界面动效（`scripts/ui_style.gd`）：按钮统一悬停放大 1.03、按下缩到 0.95、松开回弹；答对时子弹数字脉冲并弹出「+1 子弹」提示；答错弹窗/游戏结束弹窗淡入 + 面板脉冲；机枪手掉血时血条闪红；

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
- `phonetic`：音标（IPA，如 `əˈbændən`），题面/答错弹窗显示
- 可选：其余字段保留兼容，当前战斗用 word / meaning / phonetic。

## 目录结构

- `project.godot` — 项目配置（GL Compatibility，1200×760）
- `scenes/main.tscn` — 游戏类型选择场景
- `scenes/book_select.tscn` — 词书与单元选择场景
- `scenes/battle.tscn` — 异形来袭战斗场景
- `scripts/game_select.gd` — 可滑动的游戏类型选择窗口 + 玩法详情 + 进入词书选择
- `scripts/book_select.gd` — 词书卡片 + 模块/单元分类 + 题量/出题类型/难度选择 + 开始战斗
- `scripts/selection.gd` — 跨场景保存所选词书/单元/题量/出题类型/难度
- `scripts/battle.gd` — 洗牌题池（不重复出题）、错题重练、子弹、妖魔移动/射击、血量、通关/游戏结束
- `scripts/ui_style.gd` — 配色与通用 UI 样式
- `scripts/sfx.gd` — 音效轮播播放
- `scripts/monster_visual.gd` — 妖魔序列帧动画（行走 4 帧、攻击 3 帧，靠近防线自动切攻击帧）
- `scripts/gunner_visual.gd` — 机枪手（旋转枪管、枪口火光）
- `scripts/bullet_visual.gd` — 子弹发光弹丸 + 拖尾
- `data/sprites/*.svg` — 异形/恶魔/幽灵/骷髅、机枪手、UI 图标、夜空战场与菜单背景
- `data/sprites/frames/*.svg` — 由 `tools/gen_monster_frames.py` 生成的妖魔行走/攻击序列帧（4 种妖魔 × 7 帧）
- `tools/gen_monster_frames.py` — 序列帧生成脚本（重新生成：`python3 tools/gen_monster_frames.py`）
- `scripts/word_bank.gd` — 词库扫描
- `scripts/audio_helper.gd` — 播放单词发音：优先 `data/audio/<word>.wav`（193 个词均有），缺失时回退 macOS 系统 TTS；`tools/gen_audio.py` 可重新生成（已支持 `data/words/books/*.json`）
- `tools/gen_audio.py` — 发音生成：默认 edge-tts 神经网络语音 `en-US-EmmaNeural`（`pip install edge-tts` 后 `TTS_VOICE=en-US-AriaNeural python3 tools/gen_audio.py --force` 可换声音，如 `en-US-AriaNeural` / `en-US-AvaNeural` / `en-US-AndrewNeural` / `en-GB-SoniaNeural`）；未装 edge-tts 时自动回退 macOS `say`
- `data/words/core.json` — 30 个示例词（旧格式，battle 兜底词库）
- `data/words/books/*.json` — 词书（含单元分类）：`core.json` 初中重点词汇 1896 条 + 8 本上海初中词书（shanghai_prep_1a/1b、grade7_1a/1b、grade8_1a/1b、grade9_1a/1b）共 2073 词
- `data/sfx/*.wav` — 音效
- `tools/gen_sfx.py` — 音效合成脚本
- `tests/` — 无头测试（`-s res://tests/test_bank.gd`、`-s res://tests/test_battle.gd`、`-s res://tests/test_word_books.gd`）


## Web 预览与缓存

每次重新导出 Web 版后，浏览器可能缓存旧的 `index.pck`（表现为音标乱码、界面没更新等）。请强制刷新（Mac：Cmd+Shift+R），或在开发者工具 Network 勾选 Disable cache 后再刷新；也可给地址加版本参数如 `http://127.0.0.1:8008/?v=2`。
