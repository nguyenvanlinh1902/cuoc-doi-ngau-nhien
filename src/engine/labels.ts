import type { FlagKey, StatKey } from './types.ts';

export const STAT_LABEL: Record<StatKey, string> = {
  hp: 'Sức khỏe',
  int: 'Trí tuệ',
  cash: 'Tiền',
  bond: 'Tình cảm',
  joy: 'Hạnh phúc',
  luck: 'May mắn',
};

export const STAT_ICON: Record<StatKey, string> = {
  hp: '❤',
  int: '🧠',
  cash: '💰',
  bond: '🤝',
  joy: '😊',
  luck: '🍀',
};

/** Tên dấu ấn hiện ở màn "Nhìn lại" (theo thứ tự của bản gốc). */
export const MARK_LABEL: [FlagKey | 'art', string][] = [
  ['f_kind', 'Tử tế'],
  ['f_friends', 'Bạn bè'],
  ['f_skill', 'Tay nghề'],
  ['f_rep', 'Uy tín'],
  ['f_debt', 'Nợ nần'],
  ['f_habit', 'Thói quen tốt'],
  ['f_vice', 'Thói xấu'],
  ['f_risk', 'Liều lĩnh'],
  ['f_fame', 'Nổi tiếng'],
  ['f_faith', 'Ý nghĩa sống'],
  ['f_home', 'Gắn bó nhà'],
  ['art', 'Nghệ thuật'],
];
