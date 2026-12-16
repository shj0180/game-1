extends RefCounted
## 过关秘籍：按知识点（游戏路线节点）或语法话题聚合考点、核心规则与例题。

const RouteData := preload("res://scripts/route_data.gd")
const GrammarData := preload("res://scripts/grammar_data.gd")

const TIPS := {
	"名词单复数与所有格": "名词变复数通常加 -s/-es；以辅音+y 结尾变 i+es；不规则复数需单独记。不可数名词（water, advice, bread 等）不加 a/an，也不加 -s；所有格：单数名词加 's，以 s 结尾的复数只加 '。",
	"冠词": "a/an 表示泛指一个，元音音素前用 an（an hour）；the 用于特指、上文提到、独一无二或最高级前；固定搭配要记（play the piano, in the morning）。",
	"人称代词与物主代词": "主格作主语（I/he/she），宾格作宾语（me/him/her）；形容词性物主代词后必须接名词（my book），名词性物主代词单独使用（mine）。",
	"反身代词": "主语与宾语指同一人时用反身代词（myself/yourself/himself/itself/ourselves/themselves）；enjoy oneself, teach oneself, by oneself 等为固定搭配。",
	"基数词与序数词": "基数词表示数量，序数词表示顺序（first, second, third...）；序数词前常加 the；时间、年龄、分数等有固定表达。",
	"比较级": "两者比较用比较级 + than；单音节词加 -er，多音节词前加 more；注意不规则变化（good→better, bad→worse, many/much→more）；比较对象要一致。",
	"最高级": "三者及以上比较用 the + 最高级 + in/of 范围；单音节加 -est，多音节用 most；范围用 in + 地点/群体 或 of + 同类。",
	"频度副词": "always > usually > often > sometimes > hardly > never；位置通常在实义动词前、be/助动词/情态动词后；how often 提问频率。",
	"时间、地点介词与介词短语": "in + 年/月/季节/较长时段；on + 具体某天/星期；at + 钟点；in 表示空间内部，on 表示表面接触，at 指一点；固定搭配需记忆。",
	"情态动词 can / must / have to": "can 表能力/许可，后接动词原形；must 表主观必须，have to 表客观必须；mustn't 禁止，don't have to 不必。",
	"情态动词表推测": "must 肯定推测（一定），can't 否定推测（不可能），may/might 可能性较小；对现在推测用情态动词+动词原形，对过去用+have done。",
	"should / could 表建议": "should + 动词原形表示建议/应该；could 表示委婉请求或建议（Could you...? / You could...）；Why don't you / How about 也是提建议句型。",
	"一般现在时": "表示习惯/事实/现在状态；主语第三人称单数动词加 -s/-es；be 动词 am/is/are；否定用 don't/doesn't + 动词原形，疑问用 Do/Does 提前。",
	"一般过去时（规则动词）": "过去发生的动作或状态，用动词过去式；规则动词加 -ed/d，注意双写和变 y 为 i 加 ed；否定/疑问用 did + 动词原形。",
	"一般过去时（不规则与综合）": "不规则动词过去式需记忆（go→went, buy→bought, see→saw）；时间标志词 yesterday, last..., ...ago, just now 等；注意与过去进行时区分。",
	"现在进行时": "表示正在发生或现阶段进行的动作：be (am/is/are) + doing；时间词 now, look, listen, at the moment；go/come/leave 等可用现在进行时表将来。",
	"过去进行时": "表示过去某一时刻/某段时间正在进行的动作：was/were + doing；常与 when/while/at that time 连用。",
	"一般将来时": "will + 动词原形表示将来；be going to 表示计划打算或有迹象发生；否定 will not/won't，疑问 Will 提前；注意主将从现。",
	"现在完成时": "have/has + 过去分词；表示过去发生对现在有影响或从过去持续到现在；标志词 already, yet, ever, never, since, for, just；注意与一般过去时区别。",
	"过去完成时": "过去的过去：had + 过去分词；发生在过去某动作/时刻之前；常与 by the end of、when 从句等连用。",
	"一般过去时与过去进行时的区别": "一般过去时叙述完成的动作；过去进行时强调过去某一时刻正在进行的动作；结合 when/while 与语境判断。",
	"被动语态（一般现在时）": "结构 am/is/are + 过去分词；动作承受者作主语；by 引出执行者；注意 be 动词的数。",
	"被动语态（一般过去时）": "结构 was/were + 过去分词；注意主语单复数与时态一致；疑问/否定借助 be 动词变化。",
	"含情态动词的被动语态": "结构 can/must/should + be + 过去分词；情态动词后用 be 原形；注意主语与 be 的一致。",
	"被动语态综合（进行 / 完成）": "进行时被动：is/are/was/were + being + 过去分词；完成时被动：has/have/had + been + 过去分词。",
	"疑问句": "一般疑问句 be/助动词/情态动词提前，回答 Yes/No；特殊疑问句用 疑问词 + 一般疑问句语序；注意陈述语序与疑问词选择。",
	"祈使句": "祈使句省略主语 you，以动词原形开头；否定用 Don't + 动词原形；Let's + 动词原形 表建议。",
	"感叹句": "What + (a/an) + 形容词 + 名词 + 主谓！ How + 形容词/副词 + 主谓！可数名词单数要加 a/an。",
	"提出建议的句式": "Let's + 动词原形 / Why not + 动词原形 / Why don't you + 动词原形 / How about + doing / Shall we + 动词原形。",
	"否定句、There be 与主谓一致": "实义动词否定用 don't/doesn't/didn't + 动词原形；There be 就近一致；主谓一致注意 each、the number of、时间/金钱看作整体、neither...nor 就近原则。",
	"提建议与表达许可": "提建议：Why not...? / You'd better... / Shall we...?；请求许可：Can/Could/May I...? 答语常用 Sure/Of course/Yes, please 或 Sorry, you can't。",
	"礼貌请求与问路指路": "Could you please...? / Would you mind doing...? 表礼貌请求；问路用 Excuse me, where is.../how can I get to...；指路用 go along, turn left/right, on your right。",
	"表达偏好、提出邀请与回应": "邀请：Would you like to...? / Let's... / How about...?；接受：Sure, I'd love to；拒绝：Sorry, I'd love to but I'm busy / I'm afraid not。",
	"表达遗憾、祝愿与道别": "道别：Goodbye/See you later；祝愿：Good luck!/Have a nice trip!/Best wishes；遗憾：What a pity!/I'm sorry to hear that.",
	"问候、介绍与告别": "Nice to meet you / How do you do? 问候；This is... 介绍；How are you? Fine, thanks；告别用 Goodbye/See you/Bye。",
	"宾语从句（that 引导）": "that 在宾语从句中常可省略；从句用陈述语序；主句一般现在时从句时态灵活，主句过去时从句多用相应过去时。",
	"宾语从句（疑问词引导）与陈述语序": "疑问词引导宾语从句时必须用陈述语序（主语+谓语），不能倒装；注意连接词选择（what/which/whether/if/how...）。",
	"定语从句（that / which / who）": "先行词指物用 that/which，指人用 who/that；关系代词在从句中作主语或宾语；作宾语时可省略；介词后不用 that。",
	"关系代词的选择与省略": "先行词是不定代词、被最高级/序数词修饰或既有人又有物时常用 that；先行词指物时 which 可用于非限制性定语从句；作宾语可省略。",
	"时间状语从句（when / while）": "when 引导的从句动作可长可短；while 强调同时进行或对比，后常接进行时；主将从现：主句将来时，时间/条件状语从句用一般现在时。",
	"动词不定式作宾语": "常见接 to do 的动词：want, hope, decide, plan, agree, learn, refuse, promise, would like 等；want/ask/tell sb. to do 中不定式作宾补。",
	"by + doing 表方式方法": "by + doing 表示通过某种方式/手段；回答 How do you...?；by 后接动名词，主语与动作关系要对应。",
	"make 使役结构": "make sb. do sth.；被动语态中变 be made to do；make + 宾语 + 形容词 表示使……处于某种状态。",
	"动名词与分词": "enjoy/mind/finish/stop/look forward to 等后接 doing；现在分词表主动/进行，过去分词表被动/完成；分词可作定语/表语/宾补。",
	"used to / be supposed to": "used to do 过去常常做（现在不做）；be supposed to do 应该做；be expected to do 被期望做；注意与 be used to doing 区分。",
	"比较结构": "原级比较 as...as；比较级 than，much/far/a little 修饰比较级；最高级 the + -est/most；the + 比较级, the + 比较级 表越……越……。",
	"短语动词与宾语位置": "动副短语如 put on/take off/turn on/off，代词作宾语要放中间（put it on）；名词既可中间也可后面；动介短语代词放介词后。",
	"构词法与语境猜词": "常见前缀 un-/dis-/re-/im-，后缀 -er/-or/-tion/-ment/-ness/-ful/-less/-ly/-ing/-ed 等；根词 + 词缀猜词义与词性；语境中注意词性转换。",
}

static func note_for_node(scope_id: String, node_id: String) -> Dictionary:
	var node := RouteData.node_by_id(scope_id, node_id)
	if node.is_empty():
		return {}
	var topics: Array = Array(node.get("topics", []))
	return {
		"title": String(node.get("title", "")),
		"topics": topics,
		"tip": String(TIPS.get(String(node.get("title", "")), "")),
		"examples": _examples_for(scope_id, topics),
	}

static func note_for_topic(scope_id: String, topic: String) -> Dictionary:
	var title := topic
	var tip := ""
	for n in RouteData.nodes_for_scope(scope_id):
		if Array(n.get("topics", [])).has(topic):
			title = String(n.get("title", topic))
			tip = String(TIPS.get(title, ""))
			break
	return {
		"title": "%s · %s" % [GrammarData.scope_title(scope_id), title],
		"topics": [topic],
		"tip": tip,
		"examples": _examples_for(scope_id, [topic]),
	}

static func _examples_for(scope_id: String, topics: Array) -> Array:
	var out: Array = []
	var qtype := GrammarData.qtype_for_scope(scope_id)
	for diff in ["easy", "normal", "hard"]:
		var picked := {}
		for q in GrammarData.questions():
			if String(q.get("scope", "")) != scope_id or String(q.get("type", "")) != qtype or String(q.get("difficulty", "")) != diff:
				continue
			if not topics.has(String(q.get("topic", ""))):
				continue
			if out.has(q) or picked == q:
				continue
			picked = q
			var ans_text := ""
			if qtype == "choice":
				var idx := int(q.get("answer", 0))
				var opts: Array = Array(q.get("options", []))
				if idx >= 0 and idx < opts.size():
					ans_text = "%s. %s" % [String.chr(65 + idx), String(opts[idx])]
			else:
				ans_text = String(q.get("answer", ""))
			out.append({"stem": String(q.get("stem", "")), "answer": ans_text, "explain": String(q.get("explain", "")), "difficulty": diff})
			break
	return out
