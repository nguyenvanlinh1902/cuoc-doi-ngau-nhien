import type { Cond } from './types.ts';

/**
 * Các hằng số luật chơi. Phần "chép từ bản Twine" được tools/convert.ts kiểm lại
 * với đoạn "Tiếp theo" và "Rút sự kiện": nếu bản Twee đổi, bộ chuyển sẽ dừng và
 * nhắc sửa file này.
 */
export const RULES = {
  // ----- chép từ bản Twine -----
  /** Số bước của mỗi chặng trước khi tới cổng (chặng 5: tới kết thúc). */
  gateAt: { 1: 4, 2: 5, 3: 6, 4: 6, 5: 4 } as Record<number, number>,
  bigFromStage: 3,
  bigPct: 9,
  wildPct: 15,
  careerPct: 50,
  /** d = round(U(1,100) + ...), thành công khi d > ngưỡng. */
  diceSides: 100,

  // ----- mới, theo tài liệu thiết kế -----
  /** Một sự kiện kéo theo chỉ số phải cách lần trước ít nhất chừng này bước. */
  statCooldown: 3,
  /** Tối đa một mini game mỗi chừng này bước đời. */
  miniGameGap: 3,
};

export interface StatRule {
  cond: Cond;
  fromStage: number;
  pct: number;
  id: string;
}

/**
 * "Chỉ số ảnh hưởng sự kiện tiếp theo": xét sau hàng chờ, trước sự kiện lớn,
 * theo đúng thứ tự bảng. Quy tắc nào trỏ tới sự kiện chưa có trong dữ liệu thì
 * engine bỏ qua (không gieo xúc xắc), nên bảng này vô hại khi nội dung chưa viết.
 */
export const STAT_RULES: StatRule[] = [
  { cond: ['<', 'hp', 30], fromStage: 1, pct: 30, id: 'Cơ thể lên tiếng' },
  { cond: ['<', 'joy', 25], fromStage: 3, pct: 25, id: 'Đêm không ngủ' },
  { cond: ['<', 'cash', 5], fromStage: 3, pct: 25, id: 'Cuối tháng cạn ví' },
  { cond: ['<', 'bond', 25], fromStage: 4, pct: 20, id: 'Căn nhà vắng' },
  { cond: ['>=', 'cash', 80], fromStage: 4, pct: 20, id: 'Lời nhờ vả' },
  { cond: ['>=', 'luck', 7], fromStage: 3, pct: 15, id: 'Vận may gõ cửa' },
  { cond: ['>=', 'int', 60], fromStage: 4, pct: 15, id: 'Cơ hội cho người có hiểu biết' },
];
