import { evalCond, num, type Vars } from './cond.ts';
import type { Content } from './content.ts';
import { Rng } from './rng.ts';
import { RULES, STAT_RULES } from './rules.ts';
import { FLAGS, STATS, type Choice, type NextKind, type Op, type Outcome, type StatKey } from './types.ts';

export const TALENTS = ['âm nhạc', 'toán học', 'kể chuyện', 'thể thao', 'nấu ăn', 'hội họa'];
const BFF = ['Minh', 'An', 'Linh', 'Khánh', 'Phương', 'Hải', 'Thảo', 'Dương'];
const RIVAL = ['Quân', 'Trang', 'Việt', 'Ngân', 'Tuấn', 'Mai'];
const CRUSH = ['Vy', 'Bách', 'Nhi', 'Long', 'Thư', 'Khoa'];

export type Scene =
  | { k: 'birth'; dice: number; family: 0 | 1 | 2 }
  | { k: 'event'; id: string }
  | { k: 'game'; id: string; choice: number; game: string }
  | {
      k: 'outcome'; id: string; choice: number; next: NextKind;
      /** Có khi lựa chọn có rủi ro: điểm xúc xắc (hoặc mini game) và kết quả. */
      roll?: { dice?: number; th: number; win: boolean };
      /** Thay đổi chỉ số hiển thị cho người chơi (dấu ấn thì ẩn). */
      deltas: [StatKey, number][];
    }
  | { k: 'groups' }
  | { k: 'careers'; group: number }
  | { k: 'death' }
  | { k: 'ending'; id: string }
  | { k: 'recap' };

export interface State {
  v: Vars;
  seen: string[];
  log: string[];
  rng: number;
  seed: number;
  scene: Scene;
  /** Tổng số bước đời đã đi (không đặt lại theo chặng). */
  steps: number;
  /** Bước gần nhất có sự kiện kéo theo chỉ số / có mini game. */
  cool: number;
  lastGame: number;
  ending: string | null;
}

export interface GameOptions {
  /** Cho phép mini game thay cú xúc xắc ở những lựa chọn có gắn game. */
  miniGames?: boolean;
}

/**
 * Engine thuần logic, không đụng DOM. Giao diện và bot mô phỏng cùng gọi một bộ
 * lệnh: begin / choose / resolveGame / next / openGroup / backToGroups / pickCareer.
 */
export class Game {
  readonly content: Content;
  readonly opts: GameOptions;
  s: State;
  private rng: Rng;

  constructor(content: Content, seed: number, opts: GameOptions = {}) {
    this.content = content;
    this.opts = opts;
    this.rng = new Rng(seed);
    this.s = this.birth(seed);
  }

  static restore(content: Content, saved: State, opts: GameOptions = {}): Game {
    const g = new Game(content, saved.seed, opts);
    g.s = structuredClone(saved);
    g.rng = new Rng(0);
    g.rng.state = saved.rng;
    return g;
  }

  /** Ảnh chụp trạng thái để lưu; khôi phục bằng Game.restore. */
  snapshot(): State {
    return structuredClone({ ...this.s, rng: this.rng.state });
  }

  // ---------- sinh ra ----------

  private birth(seed: number): State {
    const r = this.rng;
    const v: Vars = {
      age: 0, hp: 90, int: 10, cash: 5, bond: 10, joy: 10, luck: r.int(1, 10),
      stage: 1, count: 0, step: 2,
      partner: false, kids: 0, gave: false, art: 0,
      qnext: '', career: '', job: 'học sinh',
    };
    for (const f of FLAGS) v[f] = 0;
    v.talent = r.pick(TALENTS);
    const dice = r.int(1, 100);
    // Bản Twine chỉ bốc ba cái tên một lần lúc mở trang; ở đây bốc lại mỗi cuộc đời.
    v.bff = r.pick(BFF);
    v.rival = r.pick(RIVAL);
    v.crush = r.pick(CRUSH);

    const log: string[] = [];
    let family: 0 | 1 | 2;
    if (dice <= 35) {
      family = 0;
      v.cash = 5; add(v, 'bond', 15); add(v, 'joy', 5); add(v, 'hp', 5);
      log.push('Tuổi 0: Sinh ra trong một gia đình nghèo nhưng đầy tiếng cười.');
    } else if (dice <= 85) {
      family = 1;
      v.cash = 30; add(v, 'int', 5); add(v, 'bond', 5);
      log.push('Tuổi 0: Sinh ra trong một gia đình bình thường, đủ ăn đủ học.');
    } else {
      family = 2;
      v.cash = 200; add(v, 'int', 10); add(v, 'bond', -5);
      log.push('Tuổi 0: Sinh ra trong một gia đình giàu có nhưng ít khi có bố mẹ bên cạnh.');
    }
    return {
      v, seen: [], log, rng: 0, seed, scene: { k: 'birth', dice, family },
      steps: 0, cool: -99, lastGame: -99, ending: null,
    };
  }

  // ---------- lệnh ----------

  /** Từ màn sinh ra bước vào tuổi thơ. */
  begin(): void {
    this.expect('birth');
    this.s.v.age = 6;
    this.draw();
  }

  choose(index: number): void {
    const sc = this.expect('event');
    const choice = this.choiceOf(sc.id, index);
    if (choice.roll && choice.game && this.opts.miniGames
      && this.s.steps - this.s.lastGame >= RULES.miniGameGap) {
      this.s.lastGame = this.s.steps;
      this.s.scene = { k: 'game', id: sc.id, choice: index, game: choice.game };
      return;
    }
    if (!choice.roll) {
      this.settle(sc.id, index, choice.out!, undefined);
      return;
    }
    let dice = this.rng.int(1, RULES.diceSides);
    for (const [name, coef] of choice.roll.terms) dice += num(this.s.v, name) * coef;
    dice = Math.round(dice);
    const win = dice > choice.roll.th;
    this.settle(sc.id, index, win ? choice.win! : choice.lose!, { dice, th: choice.roll.th, win });
  }

  /** Mini game trả kết quả: thắng hay thua đi vào đúng nhánh của cú xúc xắc nó thay. */
  resolveGame(won: boolean): void {
    const sc = this.expect('game');
    const choice = this.choiceOf(sc.id, sc.choice);
    this.settle(sc.id, sc.choice, won ? choice.win! : choice.lose!, { th: choice.roll!.th, win: won });
  }

  /** Nút "Tiếp tục" ở màn kết quả, màn chết, màn kết cục. */
  next(): void {
    const sc = this.s.scene;
    if (sc.k === 'outcome') {
      if (sc.next === 'step') this.step();
      else if (sc.next === 'draw') this.draw();
      else this.s.scene = { k: 'groups' };
    } else if (sc.k === 'death' || sc.k === 'ending') {
      this.s.scene = { k: 'recap' };
    } else {
      throw new Error(`Không có "Tiếp tục" ở màn ${sc.k}`);
    }
  }

  openGroup(group: number): void {
    this.expect('groups');
    if (!this.content.manifest.groups[group]) throw new Error(`Không có nhóm nghề ${group}`);
    this.s.scene = { k: 'careers', group };
  }

  backToGroups(): void {
    this.expect('careers');
    this.s.scene = { k: 'groups' };
  }

  pickCareer(index: number): void {
    const sc = this.expect('careers');
    const career = this.content.manifest.groups[sc.group]!.careers[index];
    if (!career) throw new Error(`Không có nghề ${index} trong nhóm ${sc.group}`);
    this.s.v.career = career.name;
    this.s.v.qnext = career.first;
    this.draw();
  }

  // ---------- luật ----------

  private settle(id: string, index: number, out: Outcome, roll: { dice?: number; th: number; win: boolean } | undefined): void {
    const deltas = this.apply(out.ops);
    if (out.log !== undefined) this.s.log.push(`Tuổi ${this.s.v.age}: ${out.log}`);
    const scene: Scene = { k: 'outcome', id, choice: index, next: this.content.event(id).next, deltas };
    if (roll) scene.roll = roll;
    this.s.scene = scene;
  }

  private apply(ops: Op[]): [StatKey, number][] {
    const v = this.s.v;
    const deltas: [StatKey, number][] = [];
    for (const [name, kind, value] of ops) {
      if (kind === '=') { v[name] = value; continue; }
      add(v, name, value as number);
      if ((STATS as readonly string[]).includes(name)) deltas.push([name as StatKey, value as number]);
    }
    return deltas;
  }

  /** Đoạn "Tiếp theo": thêm tuổi, kẹp chỉ số, rồi chết sớm / cổng chặng / bốc tiếp. */
  private step(): void {
    const v = this.s.v;
    this.s.steps++;
    add(v, 'count', 1);
    add(v, 'age', num(v, 'step'));
    if (num(v, 'hp') > 100) v.hp = 100;
    if (num(v, 'luck') > 10) v.luck = 10;
    if (num(v, 'luck') < 0) v.luck = 0;
    if (num(v, 'int') < 0) v.int = 0;
    if (num(v, 'bond') < 0) v.bond = 0;
    if (num(v, 'joy') < 0) v.joy = 0;

    const stage = num(v, 'stage');
    if (num(v, 'hp') <= 0) {
      this.s.ending = 'Chết sớm';
      this.s.scene = { k: 'death' };
    } else if (num(v, 'count') >= RULES.gateAt[stage]!) {
      const gate = this.content.manifest.gates[String(stage)];
      if (gate) this.enter(gate);
      else this.finish();
    } else {
      this.draw();
    }
  }

  /** Đoạn "Rút sự kiện": dừng ở bước đầu tiên thỏa. */
  private draw(): void {
    const m = this.content.manifest;
    const { v, seen } = this.s;
    const stage = num(v, 'stage');

    // 1. Hàng chờ
    if (v.qnext !== '') {
      const id = String(v.qnext);
      v.qnext = '';
      seen.push(id);
      this.enter(id);
      return;
    }
    // 2. Sự kiện kéo theo chỉ số (chỉ khi nội dung đã có)
    if (this.s.steps - this.s.cool >= RULES.statCooldown) {
      for (const rule of STAT_RULES) {
        if (stage < rule.fromStage || !this.content.has(rule.id) || !evalCond(rule.cond, v)) continue;
        if (this.rng.chance(rule.pct)) {
          this.s.cool = this.s.steps;
          this.enter(rule.id);
          return;
        }
      }
    }
    // 3. Sự kiện lớn, 4. sự kiện hoang dại: không ghi vào seen, nên có thể lặp
    if (stage >= RULES.bigFromStage && this.rng.chance(RULES.bigPct)) {
      this.enter(this.rng.pick(m.big));
      return;
    }
    if (this.rng.chance(RULES.wildPct)) {
      this.enter(this.rng.pick(m.wild));
      return;
    }
    // 5. Sự kiện thường
    let pool = [...(m.pools[String(stage)] ?? [])];
    for (const r of m.reqs) if (r.stage === stage && evalCond(r.cond, v)) pool.push(r.id);
    pool = pool.filter((id) => !seen.includes(id));

    const career = this.careerDef();
    const cp = (career?.pool[String(stage)] ?? []).filter((id) => !seen.includes(id));
    if (cp.length > 0 && this.rng.chance(RULES.careerPct)) pool = cp;
    if (pool.length === 0) pool = [m.fallback];

    const id = this.rng.pick(pool);
    seen.push(id);
    this.enter(id);
  }

  private enter(id: string): void {
    if (!this.content.has(id)) throw new Error(`Bốc phải sự kiện không tồn tại: ${id}`);
    const onEnter = this.content.manifest.enter[id];
    if (onEnter) this.apply(onEnter);
    this.s.scene = { k: 'event', id };
  }

  /** Đoạn "Kết thúc": tuổi thọ rồi chuỗi kết cục, điều kiện đúng đầu tiên thắng. */
  private finish(): void {
    const v = this.s.v;
    v.age = Math.round(68 + this.rng.int(0, 12) + num(v, 'hp') / 10);
    const m = this.content.manifest;
    const id = m.endings.find((e) => evalCond(e.cond, v))?.id ?? m.endingFallback;
    this.s.ending = id;
    this.s.scene = { k: 'ending', id };
  }

  // ---------- tiện ích ----------

  careerDef() {
    const name = this.s.v.career;
    if (!name) return undefined;
    for (const g of this.content.manifest.groups) {
      const c = g.careers.find((x) => x.name === name);
      if (c) return c;
    }
    return undefined;
  }

  private choiceOf(id: string, index: number): Choice {
    const choice = this.content.event(id).choices[index];
    if (!choice) throw new Error(`[${id}] Không có lựa chọn ${index}`);
    return choice;
  }

  private expect<K extends Scene['k']>(k: K): Extract<Scene, { k: K }> {
    const sc = this.s.scene;
    if (sc.k !== k) throw new Error(`Lệnh cần màn "${k}" nhưng đang ở "${sc.k}"`);
    return sc as Extract<Scene, { k: K }>;
  }
}

function add(v: Vars, name: string, delta: number): void {
  v[name] = num(v, name) + delta;
}
