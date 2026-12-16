#!/usr/bin/env python3
"""把语法题库从 5 个大范围细分为 13 个语法范围（保留原题，仅改 scope / 规则化 2 道选择题为填空题）。"""
import json
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data/grammar/grammar.json"

SCOPES = [
    {"id": "noun_article", "title": "名词与冠词", "unit": "swordsman",
     "desc": "名词单复数 · 不可数名词 · 冠词 · 名词所有格"},
    {"id": "pronoun_numeral", "title": "代词与数词", "unit": "swordsman",
     "desc": "人称/物主/反身代词 · 代词辨析 · 基数词与序数词"},
    {"id": "adj_adv", "title": "形容词与副词", "unit": "swordsman",
     "desc": "比较级 · 最高级 · 频度副词"},
    {"id": "prep_conj", "title": "介词与连词", "unit": "swordsman",
     "desc": "时间/地点介词 · 介词短语 · 连词"},
    {"id": "verb_modal", "title": "动词与情态动词", "unit": "swordsman",
     "desc": "情态动词 can/must/have to · 表推测/建议"},
    {"id": "tense", "title": "时态", "unit": "archer",
     "desc": "一般现在/过去/将来 · 进行时 · 完成时 · 时态呼应"},
    {"id": "passive", "title": "被动语态", "unit": "archer",
     "desc": "一般现在/过去被动 · 含情态动词被动 · 综合"},
    {"id": "sentence_kind", "title": "句子种类", "unit": "cleric",
     "desc": "疑问句 · 否定句 · 祈使句 · 感叹句 · There be · 主谓一致"},
    {"id": "communication", "title": "交际用语", "unit": "cleric",
     "desc": "问候/介绍/告别 · 提建议/邀请/回应 · 许可/请求"},
    {"id": "object_clause", "title": "宾语从句", "unit": "warlock",
     "desc": "that 引导 · 疑问词引导 · 陈述语序"},
    {"id": "relative_adverbial_clause", "title": "定语与状语从句", "unit": "warlock",
     "desc": "关系代词的选择与省略 · 时间/状语从句"},
    {"id": "nonfinite", "title": "非谓语动词", "unit": "curse",
     "desc": "不定式 · 动名词 · 分词 · by + doing · 使役结构"},
    {"id": "special_structure", "title": "特殊结构", "unit": "curse",
     "desc": "比较结构 · 特殊句型 · used to / be supposed to · 短语动词 · 构词法"},
]

TOPIC_TO_SCOPE = {
    # 原 lexical
    "不定冠词与定冠词": "noun_article", "名词单复数与不可数名词": "noun_article",
    "冠词": "noun_article", "名词": "noun_article", "名词所有格": "noun_article",
    "基数词与序数词": "pronoun_numeral", "人称代词与物主代词": "pronoun_numeral",
    "反身代词的用法": "pronoun_numeral", "代词辨析": "pronoun_numeral",
    "频度副词与习惯活动词汇": "adj_adv", "形容词与副词的最高级": "adj_adv",
    "形容词与副词的比较级": "adj_adv", "形容词比较级": "adj_adv",
    "时间、地点介词与介词短语": "prep_conj",
    "情态动词表推测": "verb_modal", "should、could 表建议": "verb_modal",
    "情态动词 can、must、have to": "verb_modal",
    "will 表将来与 will 与 be going to 的区别": "tense", "be going to 表打算": "tense",
    "主谓一致": "sentence_kind", "感叹句": "sentence_kind",
    # 原 tense
    "一般过去时与过去进行时的区别": "tense", "一般过去时（不规则动词）": "tense",
    "一般过去时的综合运用": "tense", "过去完成时的构成与用法": "tense",
    "现在完成时与一般过去时的区别": "tense", "一般过去时（规则动词）": "tense",
    "be 动词与一般现在时": "tense", "过去进行时的构成与用法": "tense",
    "现在进行时的构成与用法": "tense", "现在完成时": "tense",
    "一般现在时": "tense", "现在进行时": "tense", "一般过去时": "tense",
    "一般将来时": "tense", "过去进行时": "tense", "时态呼应": "tense", "过去完成时": "tense",
    "被动语态与进行时、完成时的综合": "passive", "含情态动词的被动语态": "passive",
    "被动语态（一般现在时）": "passive", "被动语态（一般过去时）": "passive", "被动语态": "passive",
    # 原 sentence
    "疑问句": "sentence_kind", "否定句": "sentence_kind", "There be": "sentence_kind",
    "祈使句": "sentence_kind", "一般疑问句与特殊疑问句": "sentence_kind",
    "感叹句 what 与 how 的选择": "sentence_kind", "祈使句的肯定与否定": "sentence_kind",
    "提出建议的多种句式": "sentence_kind",
    "提建议与表达许可": "communication", "表达遗憾、祝愿与道别": "communication",
    "问候、介绍与告别的功能表达": "communication", "表达偏好、提出邀请与回应": "communication",
    "礼貌请求与问路指路": "communication",
    # 原 clause
    "宾语从句（疑问词引导）与陈述语序": "object_clause", "宾语从句（that 引导）": "object_clause",
    "宾语从句": "object_clause",
    "定语从句（that/which/who）": "relative_adverbial_clause", "关系代词的选择与省略": "relative_adverbial_clause",
    "when 与 while 引导的时间状语从句": "relative_adverbial_clause",
    "定语从句": "relative_adverbial_clause", "状语从句": "relative_adverbial_clause",
    # 原 special
    "不定式": "nonfinite", "动名词": "nonfinite", "分词": "nonfinite",
    "动词不定式作宾语": "nonfinite", "by + doing 表方式方法": "nonfinite", "make 使役结构": "nonfinite",
    "比较结构": "special_structure", "构词法初步：派生与合成": "special_structure",
    "构词法与语境猜词": "special_structure", "be supposed to 与 be expected to": "special_structure",
    "used to 表过去习惯": "special_structure", "短语动词的类型与宾语位置": "special_structure",
}

LEGACY_SCOPE = {"noun_article": "lexical", "pronoun_numeral": "lexical", "adj_adv": "lexical",
                "prep_conj": "lexical", "verb_modal": "lexical", "tense": "tense", "passive": "tense",
                "sentence_kind": "sentence", "communication": "sentence", "object_clause": "clause",
                "relative_adverbial_clause": "clause", "nonfinite": "special", "special_structure": "special"}


def convert_choice_to_fill(q: dict) -> None:
    opts = q.get("options", [])
    idx = int(q.get("answer", 0))
    ans = ""
    if 0 <= idx < len(opts):
        ans = str(opts[idx])
    q["type"] = "fill"
    q["options"] = []
    q["answer"] = ans
    q["accept"] = [ans] if ans else []


def main() -> None:
    d = json.loads(DATA.read_text(encoding="utf-8"))
    unmapped = 0
    converted: list[str] = []
    for q in d["questions"]:
        topic = str(q.get("topic", ""))
        ns = TOPIC_TO_SCOPE.get(topic)
        if ns is None:
            unmapped += 1
            continue
        old_scope = q.get("scope")
        want_type = "fill" if ns in ("sentence_kind", "communication", "nonfinite", "special_structure") else "choice"
        if q.get("type") != want_type:
            if q.get("type") == "choice" and want_type == "fill":
                convert_choice_to_fill(q)
                converted.append(str(q.get("id", "")))
            else:
                raise SystemExit(f"type mismatch for {q.get('id')} {old_scope}->{ns}: {q.get('type')} vs {want_type}")
        q["scope"] = ns
    if unmapped:
        raise SystemExit(f"unmapped topics: {unmapped}")
    d["scopes"] = SCOPES
    # 确保顶层顺序稳定：scopes + questions
    out = {"scopes": d["scopes"], "questions": d["questions"]}
    if "meta" in d:
        out["meta"] = d["meta"]
    DATA.write_text(json.dumps(out, ensure_ascii=False, indent=1), encoding="utf-8")
    counts = Counter(q["scope"] for q in out["questions"])
    print("questions:", len(out["questions"]), "scopes:", len(SCOPES), "converted:", converted)
    for s in SCOPES:
        print(f"  {s['id']:28s} {s['title']:12s} {counts[s['id']]:5d}")


if __name__ == "__main__":
    main()
