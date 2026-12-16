// Build data/grammar/grammar.json: 自编 60 题 + k12-question-bank 初中英语改编题（CC BY 4.0）。
// 用法：node tools/build_grammar_bank.mjs /tmp/k12_en.json.gz
import fs from 'node:fs';
import zlib from 'node:zlib';

const src = process.argv[2] || '/tmp/k12_en.json.gz';
const outPath = new URL('../data/grammar/grammar.json', import.meta.url).pathname;
const scopes = JSON.parse(fs.readFileSync(outPath, 'utf8')).scopes;
const original = JSON.parse(fs.readFileSync(outPath, 'utf8')).questions.filter(q => !String(q.id).startsWith('k12_'));

const TOPIC_MAP = {
  lexical: ['不定冠词与定冠词','名词单复数与不可数名词','人称代词与物主代词','反身代词的用法','基数词与序数词','形容词与副词的比较级','形容词与副词的最高级','时间、地点介词与介词短语','情态动词 can、must、have to','情态动词表推测','should、could 表建议','will 表将来与 will 与 be going to 的区别','be going to 表打算','频度副词与习惯活动词汇','短语动词的类型与宾语位置','构词法初步：派生与合成'],
  tense: ['be 动词与一般现在时','一般过去时（规则动词）','一般过去时（不规则动词）','一般过去时的综合运用','现在进行时的构成与用法','过去进行时的构成与用法','现在完成时与一般过去时的区别','过去完成时的构成与用法','一般过去时与过去进行时的区别','被动语态（一般现在时）','被动语态（一般过去时）','含情态动词的被动语态','被动语态与进行时、完成时的综合'],
  clause: ['宾语从句（that 引导）','宾语从句（疑问词引导）与陈述语序','定语从句（that/which/who）','关系代词的选择与省略','when 与 while 引导的时间状语从句'],
  sentence: ['一般疑问句与特殊疑问句','祈使句的肯定与否定','感叹句 what 与 how 的选择','提出建议的多种句式','提建议与表达许可','礼貌请求与问路指路','表达偏好、提出邀请与回应','表达遗憾、祝愿与道别','问候、介绍与告别的功能表达','打电话与请求帮助','问题求助与建议类语篇'],
  special: ['动词不定式作宾语','by + doing 表方式方法','make 使役结构','be supposed to 与 be expected to','used to 表过去习惯','短语动词的类型与宾语位置','构词法与语境猜词','构词法初步：派生与合成'],
};
const priority = ['sentence', 'special', 'clause', 'tense', 'lexical'];
const topicScope = {};
for (const [s, ts] of Object.entries(TOPIC_MAP)) for (const t of ts) { if (priority.indexOf(s) < priority.indexOf(topicScope[t] || 'zzz') || !(t in topicScope)) topicScope[t] = s; }

const data = JSON.parse(zlib.gunzipSync(fs.readFileSync(src)).toString());
const seen = new Set(original.map(q => String(q.stem).toLowerCase().replace(/\s+/g, ' ').trim()));
const added = [];
let n = 0;
for (const q of data) {
  const topic = q['知识点'];
  const scope = topicScope[topic];
  if (!scope) continue;
  const stem = String(q['题干'] || '').trim();
  if (!stem) continue;
  const ans = String(q['答案内容'] || '').trim();
  const choiceScope = ['lexical', 'tense', 'clause'].includes(scope);
  let item;
  if (choiceScope) {
    const options = [q['选项A'], q['选项B'], q['选项C'], q['选项D']].map(x => String(x ?? '').trim());
    if (options.some(o => !o) || options.length !== 4) continue;
    const letter = String(q['答案'] || '').trim().toUpperCase();
    const idx = 'ABCD'.indexOf(letter);
    if (idx < 0) continue;
    item = { id: 'k12_' + String(q['题目ID']).replace(/[^a-zA-Z0-9_]/g, ''), scope, topic, difficulty: String(q['难度']), type: 'choice', stem, options, answer: idx, explain: String(q['解析'] || '').trim(), source: 'k12-question-bank' };
  } else {
    const words = ans.split(/\s+/).filter(Boolean);
    if (words.length === 0 || words.length > 2 || ans.length > 30) continue;
    if (!/_{2,}/.test(stem)) continue;
    item = { id: 'k12_' + String(q['题目ID']).replace(/[^a-zA-Z0-9_]/g, ''), scope, topic, difficulty: String(q['难度']), type: 'fill', stem, answer: ans, accept: [ans.toLowerCase()], explain: String(q['解析'] || '').trim(), source: 'k12-question-bank' };
  }
  const key = stem.toLowerCase().replace(/\s+/g, ' ');
  if (seen.has(key)) continue;
  seen.add(key);
  const rawDiff = item.difficulty;
  const diffMap = { '容易': ['easy'], '中等': ['easy', 'normal'], '较难': ['normal', 'hard'], '难': ['hard'] };
  const targets = diffMap[rawDiff] || ['normal'];
  for (const d of targets) {
    added.push({ ...item, id: item.id + '_' + d, difficulty: d, raw_difficulty: rawDiff });
  }
  n++;
}
const all = original.concat(added);
fs.writeFileSync(outPath, JSON.stringify({ scopes, source: { k12: 'https://github.com/mtvtopcom/k12-question-bank', license: 'CC BY 4.0' }, questions: all }));
const count = {};
for (const q of all) { const k = `${q.scope}|${q.type}|${q.difficulty}`; count[k] = (count[k] || 0) + 1; }
console.log('original', original.length, 'converted-from', n, 'final', all.length);
console.log(count);
