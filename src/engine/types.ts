/** Kiểu dữ liệu dùng chung giữa bộ chuyển (tools/convert.ts), engine và giao diện. */

export const STATS = ['hp', 'int', 'cash', 'bond', 'joy', 'luck'] as const;
export type StatKey = (typeof STATS)[number];

export const FLAGS = [
  'f_study', 'f_friends', 'f_skill', 'f_rep', 'f_debt', 'f_love', 'f_habit', 'f_vice',
  'f_kind', 'f_risk', 'f_fame', 'f_faith', 'f_home',
  'f_betray', 'f_secret', 'f_scandal', 'f_rival', 'f_twist', 'f_forgive',
] as const;
export type FlagKey = (typeof FLAGS)[number];

export type Value = number | string | boolean;

export type CmpOp = '>' | '>=' | '<' | '<=' | 'is' | 'isnt';

/** Điều kiện dạng cây, đủ cho mọi biểu thức trong bản Twine. */
export type Cond =
  | ['and' | 'or', ...Cond[]]
  | [CmpOp, string, Value]
  | ['truthy', string];

/** Một phép đổi trạng thái: cộng dồn ('+') hoặc đặt giá trị ('='). */
export type Op = [name: string, kind: '+' | '=', value: Value];

export interface Outcome {
  text: string;
  ops: Op[];
  /** Dòng nhật ký; engine tự thêm "Tuổi N: " phía trước. */
  log?: string;
}

/** d = round(U(1,100) + Σ biến × hệ số); thành công khi d > th. */
export interface Roll {
  th: number;
  terms: [name: string, coef: number][];
}

export interface Choice {
  label: string;
  roll?: Roll;
  win?: Outcome;
  lose?: Outcome;
  /** Kết quả chắc chắn, khi lựa chọn không có xúc xắc. */
  out?: Outcome;
  /** Mini game thay cú xúc xắc (gắn bằng content/overlays/minigames.json). */
  game?: string;
}

export type TextPart = string | { cases: [Cond, string][]; else?: string };

/** Sau khi xem kết quả thì đi đâu: bước đời kế, bốc thẳng, hay màn chọn nghề. */
export type NextKind = 'step' | 'draw' | 'career';

export interface EventDef {
  intro: TextPart[];
  choices: Choice[];
  next: NextKind;
}

export interface EndingDef {
  title: string;
  text: string;
}

export interface CareerDef {
  name: string;
  /** Sự kiện "Ngày đầu", xếp vào hàng chờ ngay khi chọn nghề. */
  first: string;
  /** Sự kiện nghề theo chặng. */
  pool: Record<string, string[]>;
}

export interface CareerGroup {
  name: string;
  chunk: string;
  careers: CareerDef[];
}

export interface Manifest {
  /** Bể sự kiện thường theo chặng 1..5. */
  pools: Record<string, string[]>;
  /** Sự kiện chỉ vào bể khi điều kiện đúng. */
  reqs: { stage: number; cond: Cond; id: string }[];
  big: string[];
  wild: string[];
  fallback: string;
  gates: Record<string, string>;
  /** Phép gán chạy khi vào sự kiện (các cổng ngã rẽ đổi chặng, tuổi, nhịp). */
  enter: Record<string, Op[]>;
  groups: CareerGroup[];
  /** Chuỗi kết cục theo độ ưu tiên; điều kiện đúng đầu tiên thắng. */
  endings: { cond: Cond; id: string }[];
  endingFallback: string;
  /** Sự kiện nằm ở gói dữ liệu nào. */
  where: Record<string, string>;
  chunks: string[];
}

export type Chunk = Record<string, EventDef>;
