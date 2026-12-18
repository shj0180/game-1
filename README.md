# 单词防线（Godot 4.8 原型，自用）

背单词小游戏合集。当前已上线的玩法有 **异形来袭**（背单词）与 **语法保卫**（语法题 + 兵种对抗）：
首页把「开始游戏」与「学习中心」分开：游戏入口里是左右滑动的游戏类型窗口（异形来袭 / 语法保卫），学习入口里是知识地图与错题库，避免所有选择挤在一个界面。

## 首页与学习中心（错题库、知识地图）

- **首页**（`scenes/main.tscn` / `scripts/home.gd`）：两个入口——「开始游戏」→ `scenes/game_select.tscn`；「学习中心」→ `scenes/learn_center.tscn`。
- **学习中心**（`scripts/learn_center.gd`）：进入「知识地图」与「错题库」，顶部显示当前错题总数与已到期数量。
- **错题库**（`scripts/wrong_book.gd`）：答错的语法题与单词自动收录，记录知识点、难度、错误次数、连续答对次数与下次复习时间；可筛选 全部 / 语法题 / 单词。
  - 复习规则（`scripts/learn_data.gd`）：按错误次数定基础间隔——1 次 10 分钟、2 次 1 小时、3 次 4 小时、4 次 1 天、5 次 2 天、6 次 4 天、7 次 7 天（更多次每多错 1 次 +1 天，最长 30 天）；到期后若在对应范围/词书的战斗里出现会优先抽出复习；复习答对间隔翻倍（×2^连对次数），连续答对 3 次移出错题库。
  - 数据保存在 `user://learn_data.json`（每次答题后自动写入），无网络依赖。
- **统一交互**：所有页面的「返回上一页」按钮统一放在左下角。
- **知识地图**（`scripts/learn_map.gd`）：与「游戏路线」共用同一套精细地图体系（`scripts/route_world_map.gd` + `scripts/route_data.gd`）：世界总地图使用用户提供的世界地图图片（`data/sprites/route/world_map_user.jpg`，等比显示在 1160×560 地图框内），图上 5 块大陆对应 5 个游戏区域（卡利姆多→弓手密林、东部王国→步兵平原、北裂境→术士高塔、潘达利亚→牧师圣殿、破碎群岛→咒术师荒原），悬停区域出现高亮框、点击区域或名牌进入 `scenes/route_region.tscn`（区域章节地图，章节关卡节点沿道路串联），点章节进入 `scenes/route_scope.tscn`（章节关卡地图，WoW 风格区域底图，知识点小关卡节点按底图道路/地标手选位置摆放，不额外画线；编号/颜色=掌握等级，无星级）。顶层数字：5 大区域是兵种领域，13 章节是语法板块，共 48 个知识点关卡。
  - 关卡选择：所有知识点关卡均可自由选择，不再锁定；每关需把本关全部题目都做到「答对次数≥6 且正确率≥90%」（进度条全部变绿）才算通关；未达标（含曾经达标后答错掉到 90% 以下）为黄色、未做为空，红色已并入黄色；通关记录保存在 `user://learn_data.json` 的 `levels` 字段，每道题的答对次数/总次数保存在 `level_progress` 字段。
  - 知识点掌握度按同一教学主题聚合多个原始 topic（例如「名词单复数与不可数名词 + 名词 + 名词所有格」合并为「名词单复数与所有格」），知识地图与游戏路线数据完全一致。
  - 掌握度 = 难度加权正确率 × 答题覆盖度（加权答题量 / 30），满分 100；难度权重 简单 1 / 普通 1.5 / 困难 2。
  - 等级（门槛已提高）：**未接触**（未作答）→ **初步了解**（答过题，但未达熟悉）→ **熟悉**（加权答题量 ≥ 10 且正确率 ≥ 60%）→ **精通**（加权答题量 ≥ 30、正确率 ≥ 85% 且掌握度 ≥ 75）。
- 异形来袭与语法保卫答题时都会记录：答对/答错计入知识点统计，答错写入错题库并按上述规则安排复习。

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

- **单词掌握进度条**：每张词书卡片和每个分类单元卡片都显示三态比例进度条——绿＝已掌握、黄＝未掌握、灰＝未接触，并写出三项百分比；同一界面右上角有图例。规则：**同一玩法下连续答对 3 次 = 已掌握**，答错清零；答过但未满 3 连 = 未掌握；没答过 = 未接触。**看英文选中文**与**看中文拼写**各自独立统计（会选不代表会拼），切换「出题类型」时全部进度条立即切换；进度按词书 + 单词记录在 `user://learn_data.json` 的 `word_progress` 字段（`book_id → 小写单词 → 玩法 → attempts/correct/streak`）。

## 玩法：异形来袭

- 异形、恶魔、幽灵、骷髅从上方入口沿一条**弯曲道路**排队走来（塔防式路径），底部机枪手自动瞄准射击。
- 画面更远景：妖魔 64×64、机枪手 96×96；战场整体缩放到 88%，顶部血条缩为 200×18 更紧凑。
- 开局在词书选择界面选定**出题类型**、**难度**与**每局题量**（不再混合随机）：
  - 每局题量：**20 / 30 / 40 / 50 / 全部**（超出所选单元词数的选项会置灰）。20/30/40/50 = 答满 N 题即弹出「本局完成」结算；**全部** = 本单元所有单词都至少出现过一次、且没有待重练的题才算通关。候选池不按题量截断、**同一局内允许重复出现**（不会连续两次出同一题），抽题按当前玩法下的掌握状态加权：**已掌握 5 / 未掌握 25 / 未接触 30**（同状态内等概率），越不熟越常出现。答错的词进入待重练队列，**隔 3 道其他题后优先重练**（期间不参与加权抽取）；重练再错就再顺延 3 题，答对才移出队列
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
- **错题重练**：答错的词会进入本局错题队列（隔 3 道题后重新出现，连续答错重新计时），同时写入**持久错题库**；之后在相同词书/单元开始新一局时，到期未复习的错词会优先出现（复习时连对 3 次移出错题库）。新词出完后若还有未到期错题，会顺延复习直至清空。
- **答错暂停**：答错后弹出记忆小窗并暂停游戏（妖魔、刷怪、时间都停止），显示正确单词、音标与释义，点「已记住 · 继续」后关闭并换下一题；不扣血、不给子弹。
- 路径定义在 `scripts/path_data.gd`（`POINTS` 路点），绘制在 `scripts/path_visual.gd`。
- 后续计划：根据单词难度升级武器。

## 3D 战场原型

`scenes/grammar_battle_3d.tscn`（从语法保卫界面「3D 预览」进入）是 45° 俯视、轻微斜向上的 3D 战场原型（镜头偏航 -15°、俯仰 45°、距离 29，可拖拽旋转/滚轮缩放）：程序化地面/道路/树石/城堡 + 光照阴影；单位行走有程序化步伐动画（腿/手臂摆动、身体起伏与侧摆、落脚步尘）；兵种默认用程序化低多边形模型（`scripts/lowpoly3d_factory.gd`），我方步兵已替换为用官方 Warcraft Rumble 3D 打印模型（`assets.warcraftrumble.blizzard.com/blueprints/warcraft_rumble_alliance_footmen.zip` 的 STL）在 Blender 中正式绑定导出的 `data/models/footmen_rigged.glb`：约 2.7 万三角面、23 根骨骼（root/hips/spine/chest/neck/head/shoulder/upper_arm/forearm/hand/shield/thigh/shin/foot/toe）、基于骨骼链弧长投影的程序化权重（盾牌/剑/剑鞘刚性绑定，膝盖与脚踝平滑过渡）、5 段动画 Idle（2.04s 循环）/ Walk（1.04s 循环）/ Attack（1.04s）/ Hit（0.54s）/ Death（1.29s），各帧按变形网格最低点自动接地。Godot 中由 AnimationPlayer 播放，脚本把 Idle/Walk 设为循环、其余为单次播放，Walk 随移速调速，左下角按钮（待机/行走/攻击/受击/倒地）可演示 5 段动作。生成脚本：`tools/blender_rig_footman.py`（Blender 4.5 headless，输出 `tools/blender/footman_rigged.blend`，该目录带 `.gdignore` 避免 Godot 导入 .blend；GLB 输出到 `data/models/`）；预览脚本：`tools/blender_preview_footman.py`（环境变量 GLB/OUT/ACTIONS/FRAMES/VIEWS/RES/SAMPLES 控制）；旧静态版本 `data/models/footmen_lowpoly.glb`、旧脚本 `tools/blender_build_footman.py` 与 `tools/convert_stl_to_glb.py` 保留备用。

## 玩法：语法保卫（第二关 · 人族守卫）

- 入口界面（`scenes/grammar_select.tscn`）分两页：
  - 第 1 页 **游戏设置**：选择**种族**（人族已开放，兽族/亡灵/暗夜精灵置灰敬请期待）；语法保卫不再设难度档（题目按知识点固定，统一普通基准参数），点「下一步：游戏路线」进入第 2 页。
  - 第 2 页 **游戏路线**：世界总地图使用用户提供的世界地图图片（`data/sprites/route/world_map_user.jpg`，等比显示在 1160×560 地图框内），5 块大陆分别对应 5 大区域并带可点击名牌（步兵平原 5 章 / 弓手密林 2 章 / 牧师圣殿 2 章 / 术士高塔 2 章 / 咒术师荒原 2 章）；主地图不画路，悬停区域高亮、点击区域或名牌进入区域章节地图（`scenes/route_region.tscn`，区域专属 WoW 风格地图底图 + 章节关卡节点，不画路），再点章节进入章节关卡地图（`scenes/route_scope.tscn`，章节专属 WoW 风格地图，知识点小关卡节点按地图特征手选位置摆放、不画线；编号/标题/星级/锁/选中光环，颜色=掌握等级）。页面底部还保留「自由守卫（全部范围）」按钮，可不走路线、直接按所选语法范围混搭练习（`scenes/grammar_battle.tscn`）。
  - 13 个语法范围（每区域对应 1–5 个章节）：名词与冠词、代词与数词、形容词与副词、介词与连词、动词与情态动词、时态、被动语态、句子种类、交际用语、宾语从句、定语与状语从句、非谓语动词、特殊结构；每章节拆成 2–9 个知识点关卡（共 48 关）。
  - 关卡模式：只考当前知识点下的全部题目，兵种自动锁定为该区域兵种；本关每题答对≥6次且正确率≥90%才变绿，全部题目变绿才算通关（未达标黄色、未做为空；曾经变绿后掉到 90% 以下会掉回黄色），弹窗可选「下一关 / 再刷一次 / 返回路线」；节点图与章节地图也去掉星级。
- 战场（`scenes/grammar_battle.tscn`）：**45° 俯视伪 3D** 横版战场——大道从左下延伸到右上；左侧我方大本营（蓝顶等轴城堡）与右侧敌方大本营（红顶要塞）都坐落在道路两端中心，阴影中心对准路面；怪物从敌方大本营涌出向左进攻（grunt 步兵、ghoul 食尸鬼、gargoyle 石像鬼、troll 巨魔、ogre 食人魔、necromancer 亡灵法师），答对题目从我方大本营派出对应兵种沿路向右进攻。双方大本营各 100 点血量（压缩成顶部栏内两条小血条）；自由守卫模式任一方血量归零即游戏结束（敌方归零战斗胜利，我方归零大本营失守），关卡模式敌方大本营归零只重置血量、不直接通关（仍须全部题目变绿），我方归零则失败。战场逻辑尺寸 1200×400，整体缩到 0.68（约 816×272）居中显示，人物/城堡在逻辑场内 0.46–0.68 近大远小，单位行军带轻微起伏；3 层横向雾带缓慢漂移营造景深。**下方整块都是题目与学习区**：题目面板全宽 1168×420（题干 24 号字、选项 22 号字、填空输入框 28 号字），答对后立即显示「✔ 正确！解析：…」并暂停战场，点击「下一题（Enter）」或按 Enter 才进入下一题（不再自动 1.6 秒跳题）；底部固定「学习提示」条显示当前知识点、掌握等级与规则要点；**出兵兵种栏移到右上方竖排**（130×50 卡片：图标+名称+近战/远程+选择/填空），左上空白处放简易战况提示；「过关秘籍」为顶部栏右侧金色显眼按钮。
- **出怪节奏（无难度档，统一普通基准）**：答题节奏 **10 秒一题**（选择题口径；填空题 ×1.25，范围系数：词法 1.0 / 时态 1.06 / 句子与交际 0.95 / 从句 1.12 / 非谓语与特殊结构 1.14，即每题耗时 = 10 秒 × 题型系数 × 范围系数；答对后手动进入下一题，不自动跳题）。首波等待 = 耗时 × 1.0，波间隔 = max(8, 耗时 × 1.7)，单只出怪间隔 = 耗时 × 0.48，每波数量 = clamp((1 + 波次/2，上限 6) × 0.85, 1, 7)；怪物血量/攻击/速度倍率 0.97/0.97/1.0，我方大本营受伤倍率 1.0；怪物每波 +6% 血量。
- **兵种/怪物数值平衡**：我方兵种（血/攻/攻速/射程/移速）：步兵 30/4.0/0.9s/42/62，弓手 16/3.6/0.95s/160/55，牧师 20/2.2/1.6s/185/50（治疗 6/s），术士 16/2.8/1.05s/150/54（减攻 45% 4s），咒术师 15/2.2/1.15s/160/52（诅咒 1.5×4s）；怪物（再次上调约 15%）：步兵 20/3.0/1.15s/38/30，巨魔 15/2.8/1.35s/150/26，食尸鬼 14/2.6/0.8s/34/44，石像鬼 17/2.7/1.0s/36/40，亡灵法师 14/2.4/1.5s/155/22，食人魔 48/4.6/1.5s/44/20。我方出兵无难度倍率，怪物按波次成长（每波 +6% 血量）。
- **解题派兵**：右上方竖排兵种栏可点击切换出兵兵种；每答对 1 题派出该兵种 1 个（兵种关联不同题型与语法知识范围）：
  - 步兵（近战 · 词法与动词：名词与冠词 / 代词与数词 / 形容词与副词 / 介词与连词 / 动词与情态动词 · 选择题）
  - 弓手（远程 · 时态与语态：时态 / 被动语态 · 选择题）
  - 牧师（治疗 · 句子与交际：句子种类 / 交际用语 · 填空题）
  - 术士（削弱 · 从句：宾语从句 / 定语与状语从句 · 选择题）
  - 咒术师（诅咒 · 非谓语与特殊结构：非谓语动词 / 特殊结构 · 填空题）
- 小兵从左侧我方大本营沿路向右行军（侧面朝右），怪物从右侧敌方大本营沿路向左行军，两边走到一起自动对砍，血尽倒地消失（带紫色血泊/飞溅效果）；若路上没有敌人，兵种只推进到敌方大本营前停住防守、不会自动攻击大本营；怪物会继续前进并自动攻击我方大本营。
- **答题指挥**：不答题时部队只防守，敌方波次仍持续到来并变强；只有答对题目才触发一次**全军冲锋**，按全部存活友军攻击力之和（×0.5）削减敌方大本营血量（自由守卫模式击破大本营即胜利；关卡模式击破只重置大本营血量，仍须本关全部题目变绿才通关），避免靠剩余兵力自动推平、跳过答题。
- **答错惩罚**：答错弹出语法解析弹窗并暂停战场（可字音朗读），同时敌方大本营会立刻增援 1 个高级兵种「深渊领主」（血量 68 / 攻击 5.5 / 攻速 1.15s / 射程 48 / 移速 26，体型更大并带红色精英着色，明显强于常规怪物；随波次同样成长）。同时触发「敌方反扑」：全体存活敌军立刻攻击最近友军或我方大本营（无友军时直接打城门）。点「已记住 · 继续」恢复；答错不派兵。
- **过关秘籍**：语法保卫做题界面右上角有「过关秘籍」按钮，点击暂停并弹出当前知识点的语法细节（考点、核心规则、例题与解析），按「记住了 · 继续」关闭。答错题自动写入错题库，之后同一语法范围/题型到期时会优先作为「错题复习」出现；每道题（对/错）都计入对应知识点的掌握度统计。
- 兵种与语法题的对应关系见 `data/grammar/grammar.json` 与 `scripts/grammar_data.gd`（13 个语法范围 × 选择题/填空题题库，原难度字段仍保留作题库元数据但游戏内不再让玩家选择难度）；每个兵种可出多个语法范围的题（只出勾选范围内的题），没勾选到其范围时该兵种在战斗中置灰不可选。
- 角色设定图：`data/sprites/grammar/unit_*_{front,side,back}.svg`（全身正/侧/背面），`docs/design/unit_*_sheet.svg`（各兵种设定图），`docs/design/grammar_units_lineup.svg`（兵种站一排参考图）。
- 参考魔兽争霸兵种搭配思路（近战/远程/治疗/削弱/诅咒），种族入口预留 4 个。

## 语法题库来源

语法保卫题库由两部分组成：自编示例题 60 道 + 从开源项目 [mtvtopcom/k12-question-bank](https://github.com/mtvtopcom/k12-question-bank) 的初中英语题库（CC BY 4.0）中筛选、改编为选择题/填空题的题目，使 13 个语法范围的题库覆盖完整（每范围题目互不重复）：原题库「容易/中等」标记为简单、「较难」标记为普通、「难」标记为困难，一道题只带一个难度标签（仅作题库元数据，语法保卫已取消难度选择），游戏内同一局可重复出题但不连续两次出同一题，按掌握状态加权（未接触 30 / 初识或熟悉 25 / 已掌握 5）；答错隔 3 道其他题后优先重练、重练再错顺延 3 题；关卡模式按本关每题状态加权（未做 30 / 黄 25 / 绿 5）。转换脚本：`tools/build_grammar_bank.mjs`（输入 `题库/初中/英语.json.gz`）；范围细分脚本：`tools/reclassify_grammar_scopes.py`。原题库许可 CC BY 4.0，署名 k12-question-bank。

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

## 3D 战场原型（实验）
- `scenes/grammar_battle_3d.tscn` + `scripts/grammar_battle_3d.gd`：真 3D 战场——地面/灯光/实时阴影/45° 等距俯视相机/拖拽旋转/滚轮缩放；兵种、怪物、大本营均为 `scripts/lowpoly3d_factory.gd` 程序化拼出的低多边形 3D 模型（真实体积，可随镜头看到侧面/背面），带行走动画（腿/手臂摆动 pivot + 身体起伏 + 落脚步尘），我方步兵为 `data/models/footmen_rigged.glb` 带骨骼动画的真实模型（23 骨骼、Idle/Walk/Attack/Hit/Death 五段动画，Walk 循环并随移速调速）。`tools/blender/footman_rigged.blend` 可在 Blender 中直接打开编辑。战斗界面左侧「3D 预览」按钮进入，左上角「返回战斗」回到 2D 战斗，左下角按钮可切换步兵演示动作。
- 地面贴图 `data/sprites/grammar/ground_3d.png`（程序生成）；后续可直接把单位/基地的 Sprite3D 换成 FBX/GLB 3D 模型，战斗逻辑与题目面板保持不变。

## 目录结构

- `project.godot` — 项目配置（GL Compatibility，1200×760）
- `scenes/main.tscn` — 首页（游戏 / 学习入口，`scripts/home.gd`）
- `scenes/game_select.tscn` — 游戏类型选择场景（`scripts/game_select.gd`）
- `scenes/book_select.tscn` — 词书与单元选择场景
- `scenes/battle.tscn` — 异形来袭战斗场景
- `scenes/grammar_select.tscn` — 语法保卫入口（游戏设置 / 游戏路线总地图）
- `scenes/route_region.tscn`、`scenes/route_scope.tscn` — 区域章节路线 / 章节知识点链路场景
- `scenes/grammar_battle.tscn` — 语法保卫战斗场景
- `scenes/grammar_battle_3d.tscn` — 3D 战场原型（2.5D 立牌占位，入口为战斗界面「3D 预览」按钮）
- `scripts/game_select.gd` — 可滑动的游戏类型选择窗口 + 玩法详情 + 进入词书/语法选择（含返回首页）
- `scenes/learn_center.tscn`、`scenes/learn_map.tscn`、`scenes/wrong_book.tscn` — 学习中心 / 知识地图 / 错题库场景
- `scripts/home.gd`、`scripts/learn_center.gd`、`scripts/learn_map.gd`、`scripts/wrong_book.gd` — 首页与学习相关界面
- `scripts/learn_data.gd` — 学习数据（错题库、复习调度、掌握度统计，存 `user://learn_data.json`）
- `scripts/book_select.gd` — 词书卡片 + 模块/单元分类 + 题量/出题类型/难度选择 + 开始战斗（含每书/每单元的玩法独立掌握进度条）
- `scripts/word_progress_bar.gd` — 单词三态比例进度条（绿=已掌握 / 黄=未掌握 / 灰=未接触）
- `scripts/selection.gd` — 跨场景保存所选词书/单元/题量/出题类型/难度
- `scripts/question_picker.gd` — 统一抽题器（按状态分桶加权、同局允许重复但不连续重复、答错隔 3 题重练、全部模式按覆盖+清空待重练判断完成），词书战斗与语法保卫共用
- `scripts/battle.gd` — 词书战斗（接入统一抽题器）、子弹、妖魔移动/射击、血量、通关/游戏结束
- `scripts/grammar_select.gd` — 种族选择 + 世界地图路线页
- `scripts/route_data.gd` — 游戏路线数据（5 区域 / 13 章节 / 48 知识点关卡、解锁与掌握度聚合）
- `scripts/route_world_map.gd` — 世界地图组件（用户提供的世界地图图片 + 5 区域可点击热区/名牌 + 悬停高亮）
- `scripts/grammar_notes.gd` — 过关秘籍数据（48 个知识点要点 + 例题聚合）
- `scripts/route_pin.gd` — 关卡节点控件（圆形徽章 / 星级 / 选中光环 / 锁定态 / 掌握等级配色）
- `scripts/route_region.gd`、`scripts/route_scope.gd` — 区域章节地图页 / 章节关卡地图页（地图为底 + 关卡节点 + 信息面板）
- `data/sprites/route/` — 地图素材：`world_map_user.jpg`（用户提供的世界地图，1517×1074）；5 张 `region_<id>.jpg` 与 13 张 `chapter_<scope>.jpg` 为魔兽世界风格区域地图（取自 warcraft.wiki.gg 的 `WorldMap-*.jpg`，仅作个人学习项目视觉参考）；旧的 `region_*.svg` / `chapter_*.svg` 与 `tools/gen_route_maps.py` 保留作备用；`tools/gen_route_art.py` 生成兵种/怪物/种族设定图（`data/sprites/grammar/`、`docs/design/`）
- `scripts/grammar_battle.gd` — 语法保卫战斗（波次怪物、兵种产出与对抗、语法题答题派兵、错题暂停解析、答题指挥冲锋/敌方反扑、答对后手动下一题；自由守卫与关卡模式均接入统一抽题器；关卡模式：锁定兵种/按知识点出题/全部题目答对≥6次且正确率≥90%变绿通关）
- `scripts/grammar_battle_3d.gd` — 3D 战场原型（俯视镜头/灯光阴影/低多边形 3D 单位与基地）
- `scripts/lowpoly3d_factory.gd` — 程序化低多边形 3D 模型工厂（5 兵种/6 怪物/双方基地；腿与手臂为可摆动节点 LegLeft/LegRight/ArmLeft/ArmRight）
- `tools/blender_build_footman.py` — 步兵模型正式绑定脚本（Blender 4.5 headless：降面 → 12 骨骼骨架与区域权重 → 24 帧 Walk 动画 → 导出 GLB）
- `scripts/grammar_data.gd` — 语法题库/兵种/怪物/种族数据与抽题逻辑
- `scripts/fighter_visual.gd`、`scripts/shot_visual.gd` — 兵种/怪物视觉与投射物
- `data/grammar/grammar.json` — 语法题库（3953 条去重后覆盖：13 范围 × 3 独立难度 × 选择/填空；自编 60 题 + 开源初中英语题库改编 + 107 道自编补充题，来源见下方「题库来源」）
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
- `tools/gen_grammar_art.py` — 语法保卫种族/兵种/怪物 SVG 与设定图生成脚本
- `tests/` — 无头测试（`-s res://tests/test_bank.gd`、`-s res://tests/test_battle.gd`、`-s res://tests/test_word_books.gd`、`-s res://tests/test_grammar.gd`、`-s res://tests/test_grammar_select.gd`、`-s res://tests/test_learn_data.gd`、`-s res://tests/test_book_select.gd`、`-s res://tests/test_route.gd`、`-s res://tests/test_question_picker.gd`）


## Web 预览与缓存

每次重新导出 Web 版后，浏览器可能缓存旧的 `index.pck`（表现为音标乱码、界面没更新等）。请强制刷新（Mac：Cmd+Shift+R），或在开发者工具 Network 勾选 Disable cache 后再刷新；也可给地址加版本参数如 `http://127.0.0.1:8008/?v=2`。
