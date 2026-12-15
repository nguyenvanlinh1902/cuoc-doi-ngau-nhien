/**
 * Chuyển bản Twine (Twee 3, Harlowe) sang JSON cho engine TypeScript.
 *
 *   node tools/convert.ts
 *
 * Bộ chuyển cố ý khắt khe: gặp dòng lạ là dừng và báo tên đoạn, để không âm thầm
 * làm rơi nội dung. Cuối cùng nó đếm lại số liệu từ JSON và so với số đếm độc lập
 * trên văn bản Twee gốc.
 */
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import type {
  CareerGroup, Choice, Chunk, Cond, EndingDef, EventDef, Manifest, NextKind, Op, Outcome, Roll,
  TextPart, Value,
} from '../src/engine/types.ts';
import { STAT_LABEL } from '../src/engine/labels.ts';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const SRC = join(ROOT, 'content/source/cuoc-doi-ngau-nhien.twee');
const OUT = join(ROOT, 'src/data');

// ---------- đọc Twee ----------

const raw = readFileSync(SRC, 'utf8').replace(/\r\n/g, '\n');
const passages = new Map<string, string>();
for (const part of raw.split(/^:: /m).slice(1)) {
  const nl = part.indexOf('\n');
  const head = part.slice(0, nl);
  const m = /^(.*?)(?:\s*\[[^\]]*\])?(?:\s*\{.*\})?\s*$/.exec(head);
  const name = m![1]!.trim();
  if (passages.has(name)) throw new Error(`Trùng tên đoạn: ${name}`);
  passages.set(name, part.slice(nl + 1).trim());
}

const need = (name: string): string => {
  const p = passages.get(name);
  if (p === undefined) throw new Error(`Thiếu đoạn: ${name}`);
  return p;
};

// ---------- điều kiện ----------

function parseCond(src: string): Cond {
  const TOKEN = /\(|\)|>=|<=|>|<|"[^"]*"|'[^']*'|\$\w+|-?\d+|[a-z]+/g;
  const toks = src.match(TOKEN);
  if (!toks || src.replace(TOKEN, '').trim() !== '') throw new Error(`Điều kiện lạ: ${src}`);
  let i = 0;
  const peek = () => toks[i];
  const eat = () => toks[i++]!;

  const atom = (): Cond => {
    if (peek() === '(') {
      eat();
      const c = or();
      if (eat() !== ')') throw new Error(`Thiếu ngoặc: ${src}`);
      return c;
    }
    const v = eat();
    if (!v.startsWith('$')) throw new Error(`Chờ biến, gặp "${v}" trong: ${src}`);
    const name = v.slice(1);
    const op = peek();
    if (op === '>' || op === '>=' || op === '<' || op === '<=') {
      eat();
      return [op, name, Number(eat())];
    }
    if (op === 'is') {
      eat();
      let neg = false;
      if (peek() === 'not') { eat(); neg = true; }
      return [neg ? 'isnt' : 'is', name, literal(eat())];
    }
    return ['truthy', name];
  };
  const and = (): Cond => {
    const parts = [atom()];
    while (peek() === 'and') { eat(); parts.push(atom()); }
    return parts.length === 1 ? parts[0]! : ['and', ...parts];
  };
  const or = (): Cond => {
    const parts = [and()];
    while (peek() === 'or') { eat(); parts.push(and()); }
    return parts.length === 1 ? parts[0]! : ['or', ...parts];
  };
  const c = or();
  if (i !== toks.length) throw new Error(`Thừa ký hiệu trong điều kiện: ${src}`);
  return c;
}

function literal(tok: string): Value {
  if (tok === 'true') return true;
  if (tok === 'false') return false;
  if (/^["']/.test(tok)) return tok.slice(1, -1);
  if (/^-?\d+$/.test(tok)) return Number(tok);
  throw new Error(`Giá trị lạ: ${tok}`);
}

// ---------- (set: ...) ----------

const LOG_RE = /^\(set: \$log to it \+ \(a: "Tuổi " \+ \(str: \$age\) \+ ": (.*)"\)\)$/;

function parseSet(line: string, where: string): Op[] {
  const m = /^\(set:(.*)\)$/.exec(line);
  if (!m) throw new Error(`[${where}] Không phải set: ${line}`);
  const body = m[1]!.trim();
  if (body === '') return [];
  return body.split(/,\s*(?=\$)/).map((part): Op => {
    const add = /^\$(\w+) to it ([+-]) (\d+)$/.exec(part);
    if (add) return [add[1]!, '+', (add[2] === '-' ? -1 : 1) * Number(add[3])];
    const set = /^\$(\w+) to (true|false|-?\d+|"[^"]*")$/.exec(part);
    if (set) return [set[1]!, '=', literal(set[2]!)];
    throw new Error(`[${where}] Phép gán lạ: ${part}`);
  });
}

function parseRoll(line: string, where: string): Roll['terms'] {
  const m = /^\(set: \$dice to \(round: \(random: 1, 100\)(.*)\)\)$/.exec(line);
  if (!m) throw new Error(`[${where}] Công thức xúc xắc lạ: ${line}`);
  const terms: Roll['terms'] = [];
  const rest = m[1]!;
  const re = / \+ \$(\w+) ([*/]) (\d+)/g;
  let used = 0;
  for (const t of rest.matchAll(re)) {
    terms.push([t[1]!, t[2] === '*' ? Number(t[3]) : 1 / Number(t[3])]);
    used += t[0].length;
  }
  if (used !== rest.length) throw new Error(`[${where}] Số hạng xúc xắc lạ: ${line}`);
  return terms;
}

// ---------- văn bản có điều kiện ----------

function parseText(line: string, where: string): TextPart[] {
  const parts: TextPart[] = [];
  let rest = line;
  while (rest.length) {
    const at = rest.indexOf('(if:');
    if (at < 0) { parts.push(rest); break; }
    if (at > 0) parts.push(rest.slice(0, at));
    rest = rest.slice(at);
    const node: { cases: [Cond, string][]; else?: string } = { cases: [] };
    for (;;) {
      const m = /^\((if|else-if): ([^[]*)\)\[([^\]]*)\]/.exec(rest);
      if (m) { node.cases.push([parseCond(m[2]!), m[3]!]); rest = rest.slice(m[0].length); continue; }
      const e = /^\(else:\)\[([^\]]*)\]/.exec(rest);
      if (e) { node.else = e[1]!; rest = rest.slice(e[0].length); }
      break;
    }
    if (!node.cases.length) throw new Error(`[${where}] Không đọc được (if:) trong văn bản: ${line}`);
    parts.push(node);
  }
  if (parts.some((p) => typeof p === 'string' && /\((if|else|set|goto|link)/.test(p))) {
    throw new Error(`[${where}] Còn macro trong văn bản: ${line}`);
  }
  return parts;
}

// ---------- sự kiện ----------

const HEADER_RE = /^(\|c>\[)?▸ \(link: "(.*)"\)\[\(replace: \?c\)\[$/;
const NEXT: Record<string, NextKind> = { 'Tiếp theo': 'step', 'Rút sự kiện': 'draw', 'Chọn nghề': 'career' };

let effectLineMismatch = 0;

function parseOutcome(lines: string[], where: string): Outcome {
  const text: string[] = [];
  const ops: Op[] = [];
  let log: string | undefined;
  let shown: string | undefined;
  for (const line of lines) {
    if (line === '') continue;
    const lg = LOG_RE.exec(line);
    if (lg) { log = lg[1]!; continue; }
    if (line.startsWith('(set:')) { ops.push(...parseSet(line, where)); continue; }
    const fx = /^\/\/\((.*)\)\/\/$/.exec(line);
    if (fx) { shown = fx[1]!; continue; }
    if (/^[([\]|]/.test(line)) throw new Error(`[${where}] Dòng lạ trong kết quả: ${line}`);
    text.push(line.replace(/^[✅❌]\s*/, ''));
  }
  if (!text.length) throw new Error(`[${where}] Kết quả không có lời kể`);
  // Dòng hiệu ứng in nghiêng trong bản gốc phải dựng lại được từ các phép gán.
  const rebuilt = effectLine(ops);
  if ((shown ?? '') !== rebuilt) {
    effectLineMismatch++;
    if (effectLineMismatch <= 5) console.warn(`  ! [${where}] dòng hiệu ứng lệch: "${shown}" ≠ "${rebuilt}"`);
  }
  const out: Outcome = { text: text.join('\n\n'), ops };
  if (log !== undefined) out.log = log;
  return out;
}

function effectLine(ops: Op[]): string {
  return ops
    .filter(([name, kind]) => kind === '+' && name in STAT_LABEL)
    .map(([name, , v]) => `${STAT_LABEL[name as keyof typeof STAT_LABEL]} ${(v as number) >= 0 ? '+' : ''}${v}`)
    .join(' · ');
}

function parseChoice(label: string, body: string[], where: string): Choice {
  const lines = body.filter((l) => l !== '');
  if (!lines[0]?.startsWith('(set: $dice')) return { label, out: parseOutcome(lines, where) };

  const terms = parseRoll(lines[0], where);
  const th = /^🎲 Xúc xắc số phận: \$dice - cần trên (\d+)$/.exec(lines[1] ?? '');
  const cond = /^\(if: \$dice > (\d+)\)\[$/.exec(lines[2] ?? '');
  if (!th || !cond || th[1] !== cond[1]) throw new Error(`[${where}] Khối xúc xắc lạ ở "${label}"`);
  const mid = lines.indexOf('](else:)[');
  if (mid < 0 || lines[lines.length - 1] !== ']') throw new Error(`[${where}] Thiếu nhánh thua ở "${label}"`);
  return {
    label,
    roll: { th: Number(th[1]), terms },
    win: parseOutcome(lines.slice(3, mid), `${where} › ${label} ✅`),
    lose: parseOutcome(lines.slice(mid + 1, -1), `${where} › ${label} ❌`),
  };
}

type ParsedEvent = EventDef & { enter?: Op[] };

function parseEvent(name: string, body: string): ParsedEvent {
  const lines = body.split('\n').map((l) => l.trim());
  const first = lines.findIndex((l) => l.startsWith('|c>['));
  const ev: ParsedEvent = { intro: [], choices: [], next: 'step' };

  const introLines: string[] = [];
  for (const line of lines.slice(0, first)) {
    if (line === '') continue;
    if (line.startsWith('(set:')) { ev.enter = [...(ev.enter ?? []), ...parseSet(line, name)]; continue; }
    introLines.push(line);
  }
  introLines.forEach((line, i) => {
    if (i > 0) ev.intro.push('\n\n');
    ev.intro.push(...parseText(line, name));
  });

  const nexts = new Set<NextKind>();
  let i = first;
  while (i < lines.length) {
    const line = lines[i]!;
    if (line === ']' || line === '') { i++; continue; }
    const h = HEADER_RE.exec(line);
    if (!h) throw new Error(`[${name}] Chờ đầu lựa chọn, gặp: ${line}`);
    const body: string[] = [];
    i++;
    for (;;) {
      const l = lines[i];
      if (l === undefined) throw new Error(`[${name}] Lựa chọn "${h[2]}" không có nút Tiếp tục`);
      const go = /^\[\[Tiếp tục->(.*)\]\]$/.exec(l);
      if (go) {
        const kind = NEXT[go[1]!];
        if (!kind) throw new Error(`[${name}] Đích lạ: ${go[1]}`);
        nexts.add(kind);
        i++;
        break;
      }
      body.push(l);
      i++;
    }
    // Sau nút Tiếp tục là hai dấu đóng: (replace:)[ và (link:)[.
    if (lines[i] !== ']' || lines[i + 1] !== ']') throw new Error(`[${name}] Thiếu dấu đóng sau "${h[2]}"`);
    i += 2;
    ev.choices.push(parseChoice(h[2]!, body, name));
  }
  if (nexts.size !== 1) throw new Error(`[${name}] Các lựa chọn dẫn đến nhiều đích khác nhau`);
  ev.next = [...nexts][0]!;
  if (ev.choices.length < 2) throw new Error(`[${name}] Ít hơn 2 lựa chọn`);
  return ev;
}

// ---------- luật bốc sự kiện, nghề, kết cục ----------

const strList = (s: string): string[] => [...s.matchAll(/"([^"]*)"/g)].map((m) => m[1]!);

function parseDraw() {
  const src = need('Rút sự kiện');
  // Khung điều khiển phải đúng như engine đang chép lại; đổi là dừng.
  const skeleton =
    /^\(if: \$qnext is not ""\)\[\(set: \$pick to \$qnext\)\(set: \$qnext to ""\)\(set: \$seen to it \+ \(a: \$pick\)\)\(goto: \$pick\)\]\(else-if: \$stage >= 3 and \(random: 1, 100\) <= 9\)\[\(goto: \(either: \.\.\.\(a: (.*?)\)\)\)\]\(else-if: \(random: 1, 100\) <= 15\)\[\(goto: \(either: \.\.\.\(a: (.*?)\)\)\)\]\(else:\)\[\n([\s\S]*)\n\]$/.exec(src);
  if (!skeleton) throw new Error('Khung đoạn "Rút sự kiện" đã đổi, cần xem lại src/engine/rules.ts');

  const pools: Manifest['pools'] = {};
  const reqs: Manifest['reqs'] = [];
  const careerPools = new Map<string, Record<string, string[]>>();
  const tail: string[] = [];
  for (const line of skeleton[3]!.split('\n')) {
    let m = /^\(if: \$stage is (\d)\)\[\(set: \$pool to \(a: (.*)\)\)\]$/.exec(line);
    if (m) { pools[m[1]!] = strList(m[2]!); continue; }
    m = /^\(if: \$stage is (\d) and \$career is "([^"]*)"\)\[\(set: \$cp to it \+ \(a: "([^"]*)"\)\)\]$/.exec(line);
    if (m) {
      const byStage = careerPools.get(m[2]!) ?? {};
      (byStage[m[1]!] ??= []).push(m[3]!);
      careerPools.set(m[2]!, byStage);
      continue;
    }
    m = /^\(if: \$stage is (\d) and \((.*)\)\)\[\(set: \$pool to it \+ \(a: "([^"]*)"\)\)\]$/.exec(line);
    if (m) { reqs.push({ stage: Number(m[1]), cond: parseCond(m[2]!), id: m[3]! }); continue; }
    tail.push(line);
  }
  const expectedTail = [
    '(set: $pool to (find: where $seen does not contain it, ...$pool))',
    '(set: $cp to (a:))',
    '(set: $cp to (find: where $seen does not contain it, ...$cp))',
    "(if: $cp's length > 0 and (random: 1, 100) <= 50)[(set: $pool to $cp)]",
    "(if: $pool's length is 0)[(set: $pool to (a: \"Một ngày xui\"))]",
    '(set: $pick to (either: ...$pool))',
    '(set: $seen to it + (a: $pick))',
    '(goto: $pick)',
  ];
  if (tail.join('\n') !== expectedTail.join('\n')) {
    throw new Error('Phần cuối đoạn "Rút sự kiện" đã đổi, cần xem lại src/engine/rules.ts');
  }
  return { big: strList(skeleton[1]!), wild: strList(skeleton[2]!), pools, reqs, careerPools };
}

function checkStepRules() {
  const expected = [
    '(set: $count to it + 1, $age to it + $step)',
    '(if: $hp > 100)[(set: $hp to 100)]',
    '(if: $luck > 10)[(set: $luck to 10)]',
    '(if: $luck < 0)[(set: $luck to 0)]',
    '(if: $int < 0)[(set: $int to 0)]',
    '(if: $bond < 0)[(set: $bond to 0)]',
    '(if: $joy < 0)[(set: $joy to 0)]',
    '(if: $hp <= 0)[(goto: "Chết sớm")](else-if: $stage is 1 and $count >= 4)[(goto: "Ngã rẽ lớp 9")](else-if: $stage is 2 and $count >= 5)[(goto: "Ngã rẽ sau tốt nghiệp")](else-if: $stage is 3 and $count >= 6)[(goto: "Ngã rẽ tuổi 30")](else-if: $stage is 4 and $count >= 6)[(goto: "Khủng hoảng giữa đời")](else-if: $stage is 5 and $count >= 4)[(goto: "Kết thúc")](else:)[(goto: "Rút sự kiện")]',
  ].join('\n');
  if (need('Tiếp theo') !== expected) {
    throw new Error('Đoạn "Tiếp theo" đã đổi, cần xem lại src/engine/rules.ts');
  }
}

function parseEndings() {
  const src = need('Kết thúc');
  const lines = src.split('\n');
  if (lines[0] !== '(set: $age to (round: 68 + (random: 0, 12) + $hp / 10))' || lines.length !== 2) {
    throw new Error('Đoạn "Kết thúc" đã đổi, cần xem lại src/engine/rules.ts');
  }
  const chain: Manifest['endings'] = [];
  let rest = lines[1]!;
  for (;;) {
    const m = /^\((?:if|else-if): (.*?)\)\[\(goto: "([^"]*)"\)\]/.exec(rest);
    if (!m) break;
    chain.push({ cond: parseCond(m[1]!), id: m[2]! });
    rest = rest.slice(m[0].length);
  }
  const last = /^\(else:\)\[\(goto: "([^"]*)"\)\]$/.exec(rest);
  if (!last) throw new Error(`Chuỗi kết cục không đọc hết: ${rest.slice(0, 80)}`);
  return { chain, fallback: last[1]! };
}

function parseEndingText(name: string): EndingDef {
  const lines = need(name).split('\n').map((l) => l.trim());
  const title = /^# (.*)$/.exec(lines[0] ?? '');
  if (!title) throw new Error(`[${name}] Kết cục thiếu tiêu đề`);
  if (lines[lines.length - 1] !== '[[Nhìn lại cuộc đời->Nhìn lại]]') throw new Error(`[${name}] Kết cục thiếu nút Nhìn lại`);
  const text = lines.slice(1, -1).join('\n').trim().replace(/\n{2,}/g, '\n\n');
  if (/\(\w+:/.test(text)) throw new Error(`[${name}] Kết cục còn macro`);
  return { title: title[1]!, text };
}

function parseCareers(careerPools: Map<string, Record<string, string[]>>): CareerGroup[] {
  const groups: CareerGroup[] = [];
  const menu = [...need('Chọn nghề').matchAll(/^▸ \[\[(.*?) \(\d+ nghề\)->(.*)\]\]$/gm)];
  menu.forEach((g, gi) => {
    const careers = [...need(g[2]!).matchAll(
      /^▸ \(link: "([^"]*)"\)\[\(set: \$career to "([^"]*)"\)\(set: \$qnext to "([^"]*)"\)\(goto: "Rút sự kiện"\)\]$/gm,
    )].map((c) => {
      if (c[1] !== c[2]) throw new Error(`Tên nghề lệch: ${c[1]} / ${c[2]}`);
      return { name: c[1]!, first: c[3]!, pool: careerPools.get(c[1]!) ?? {} };
    });
    const declared = need(g[2]!).split('\n').filter((l) => l.startsWith('▸')).length;
    if (careers.length !== declared || careers.length === 0) throw new Error(`Nhóm nghề "${g[1]}" đọc thiếu`);
    groups.push({ name: g[1]!, chunk: `career-${gi + 1}`, careers });
  });
  return groups;
}

// ---------- dựng dữ liệu ----------

checkStepRules();
const draw = parseDraw();
const endings = parseEndings();
const groups = parseCareers(draw.careerPools);

const events = new Map<string, ParsedEvent>();
const endingTexts: Record<string, EndingDef> = {};
const HAND_PORTED = new Set([
  'StoryTitle', 'StoryData', 'Story Stylesheet', 'Khởi tạo', 'Thanh trạng thái', 'Mở đầu', 'Cách chơi',
  'Sinh ra', 'Tiếp theo', 'Rút sự kiện', 'Kết thúc', 'Chết sớm', 'Nhìn lại', 'Chọn nghề',
  ...groups.map((g) => `Chọn nghề ${g.name}`),
]);
for (const [name, body] of passages) {
  if (HAND_PORTED.has(name)) continue;
  if (body.includes('|c>[')) events.set(name, parseEvent(name, body));
  else if (name.startsWith('Kết cục ')) endingTexts[name] = parseEndingText(name);
  else throw new Error(`Đoạn không thuộc loại nào: ${name}`);
}

const gates = {
  '1': 'Ngã rẽ lớp 9',
  '2': 'Ngã rẽ sau tốt nghiệp',
  '3': 'Ngã rẽ tuổi 30',
  '4': 'Khủng hoảng giữa đời',
};

// Chia gói: mỗi sự kiện vào gói đầu tiên cần đến nó, để tải theo chặng đời.
const where: Record<string, string> = {};
const place = (id: string, chunk: string, why: string) => {
  if (!events.has(id)) throw new Error(`${why} trỏ tới sự kiện không tồn tại: ${id}`);
  where[id] ??= chunk;
};
for (const s of ['1', '2', '3', '4', '5']) {
  for (const id of draw.pools[s] ?? []) place(id, `s${s}`, `Bể chặng ${s}`);
  for (const r of draw.reqs) if (String(r.stage) === s) place(r.id, `s${s}`, 'Điều kiện mở');
}
// Cổng vào chặng nào thì nằm cùng gói chặng đó.
for (const [from, id] of Object.entries(gates)) place(id, `s${Number(from) + 1}`, 'Cổng');
for (const id of draw.wild) place(id, 'wild', 'Bể hoang dại');
for (const id of draw.big) place(id, 'big', 'Bể sự kiện lớn');
for (const g of groups) {
  for (const c of g.careers) {
    place(c.first, g.chunk, `Nghề ${c.name}`);
    for (const ids of Object.values(c.pool)) for (const id of ids) place(id, g.chunk, `Nghề ${c.name}`);
  }
}
const careerNames = new Set(groups.flatMap((g) => g.careers.map((c) => c.name)));
for (const c of draw.careerPools.keys()) if (!careerNames.has(c)) throw new Error(`Bể nghề không có trong màn chọn nghề: ${c}`);

// Sự kiện chỉ đến qua hàng chờ đi theo gói của nơi gọi nó.
const queueTargets = (ev: EventDef): string[] =>
  ev.choices.flatMap((c) => [c.out, c.win, c.lose])
    .flatMap((o) => o?.ops ?? [])
    .filter(([name]) => name === 'qnext')
    .map(([, , v]) => String(v));
for (let changed = true; changed;) {
  changed = false;
  for (const [id, ev] of events) {
    const chunk = where[id];
    if (!chunk) continue;
    for (const t of queueTargets(ev)) {
      if (!events.has(t)) throw new Error(`[${id}] xếp hàng chờ sự kiện không tồn tại: ${t}`);
      if (!where[t]) { where[t] = chunk; changed = true; }
    }
  }
}
const orphans = [...events.keys()].filter((id) => !where[id]);
for (const id of orphans) where[id] = 'misc';

for (const e of [...endings.chain.map((x) => x.id), endings.fallback]) {
  if (!endingTexts[e]) throw new Error(`Chuỗi kết cục trỏ tới đoạn không tồn tại: ${e}`);
}
const usedEndings = new Set([...endings.chain.map((x) => x.id), endings.fallback]);
const unusedEndings = Object.keys(endingTexts).filter((e) => !usedEndings.has(e));

// Phép gán lúc vào sự kiện nằm ở manifest, để engine bốc và vào sự kiện mà chưa cần tải lời kể.
const enter: Manifest['enter'] = {};
const chunks: Record<string, Chunk> = {};
for (const [id, parsed] of events) {
  const { enter: onEnter, ...ev } = parsed;
  if (onEnter) enter[id] = onEnter;
  (chunks[where[id]!] ??= {})[id] = ev;
}

const manifest: Manifest = {
  pools: draw.pools,
  reqs: draw.reqs,
  big: draw.big,
  wild: draw.wild,
  fallback: 'Một ngày xui',
  gates,
  enter,
  groups,
  endings: endings.chain,
  endingFallback: endings.fallback,
  where,
  chunks: Object.keys(chunks).sort(),
};

rmSync(OUT, { recursive: true, force: true });
mkdirSync(join(OUT, 'chunks'), { recursive: true });
writeFileSync(join(OUT, 'manifest.json'), JSON.stringify(manifest));
writeFileSync(join(OUT, 'endings.json'), JSON.stringify(endingTexts));
for (const [name, chunk] of Object.entries(chunks)) {
  writeFileSync(join(OUT, 'chunks', `${name}.json`), JSON.stringify(chunk));
}

// ---------- đối chiếu với bản Twee ----------

type Tally = { choices: number; rolls: number; sum: Record<string, number>; writes: Record<string, number> };
const blank = (): Tally => ({ choices: 0, rolls: 0, sum: {}, writes: {} });

// (a) đếm trên JSON vừa sinh
const fromJson = blank();
const count = (ops: Op[] | undefined) => {
  for (const [name, kind, v] of ops ?? []) {
    if (kind !== '+') continue;
    fromJson.sum[name] = (fromJson.sum[name] ?? 0) + (v as number);
    fromJson.writes[name] = (fromJson.writes[name] ?? 0) + 1;
  }
};
for (const ev of events.values()) {
  count(ev.enter);
  for (const c of ev.choices) {
    fromJson.choices++;
    if (c.roll) fromJson.rolls++;
    for (const o of [c.out, c.win, c.lose]) count(o?.ops);
  }
}
// (b) đếm độc lập bằng biểu thức chính quy trên văn bản gốc
const fromTwee = blank();
for (const name of events.keys()) {
  const body = need(name);
  fromTwee.choices += body.match(/\(link: "/g)?.length ?? 0;
  fromTwee.rolls += body.match(/🎲/g)?.length ?? 0;
  for (const m of body.matchAll(/\$(\w+) to it ([+-]) (\d+)/g)) {
    fromTwee.sum[m[1]!] = (fromTwee.sum[m[1]!] ?? 0) + (m[2] === '-' ? -1 : 1) * Number(m[3]);
    fromTwee.writes[m[1]!] = (fromTwee.writes[m[1]!] ?? 0) + 1;
  }
}

const problems: string[] = [];
if (fromJson.choices !== fromTwee.choices) problems.push(`số lựa chọn ${fromJson.choices} ≠ ${fromTwee.choices}`);
if (fromJson.rolls !== fromTwee.rolls) problems.push(`số cú xúc xắc ${fromJson.rolls} ≠ ${fromTwee.rolls}`);
for (const k of new Set([...Object.keys(fromJson.sum), ...Object.keys(fromTwee.sum)])) {
  if (fromJson.sum[k] !== fromTwee.sum[k]) problems.push(`tổng ${k}: ${fromJson.sum[k]} ≠ ${fromTwee.sum[k]}`);
  if (fromJson.writes[k] !== fromTwee.writes[k]) problems.push(`số lần ghi ${k}: ${fromJson.writes[k]} ≠ ${fromTwee.writes[k]}`);
}
if (effectLineMismatch) problems.push(`${effectLineMismatch} dòng hiệu ứng in ra không khớp phép gán`);

const size = (o: unknown) => `${(JSON.stringify(o).length / 1024).toFixed(0)} KB`;
console.log(`Đoạn Twee: ${passages.size}  →  sự kiện ${events.size}, kết cục ${Object.keys(endingTexts).length}, chép tay ${HAND_PORTED.size}`);
console.log(`Lựa chọn ${fromJson.choices}, cú xúc xắc ${fromJson.rolls}, nghề ${careerNames.size} trong ${groups.length} nhóm`);
console.log(`Gói: ${Object.entries(chunks).map(([n, c]) => `${n} ${Object.keys(c).length} sk/${size(c)}`).join(' · ')}`);
console.log(`Tổng thay đổi: ${Object.entries(fromJson.sum).filter(([k]) => k in STAT_LABEL).map(([k, v]) => `${k} ${v}`).join(', ')}`);
if (orphans.length) console.log(`Sự kiện không ai gọi tới (${orphans.length}): ${orphans.join(', ')}`);
if (unusedEndings.length) console.log(`Kết cục không có trong chuỗi chọn (${unusedEndings.length}): ${unusedEndings.join(', ')}`);
if (problems.length) {
  console.error(`\nKHÔNG KHỚP với bản Twee:\n- ${problems.join('\n- ')}`);
  process.exit(1);
}
console.log('Đối chiếu với bản Twee: khớp.');
