/**
 * Bộ sinh số ngẫu nhiên có hạt giống (mulberry32). Trạng thái chỉ là một số nguyên,
 * nên lưu được cùng ván chơi và chạy lại y hệt khi cần so sánh hay mô phỏng.
 */
export class Rng {
  state: number;

  constructor(seed: number) {
    this.state = seed >>> 0;
  }

  /** Số thực trong [0, 1). */
  next(): number {
    this.state = (this.state + 0x6d2b79f5) >>> 0;
    let t = this.state;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }

  /** Số nguyên trong [lo, hi], như (random: lo, hi) của Harlowe. */
  int(lo: number, hi: number): number {
    return lo + Math.floor(this.next() * (hi - lo + 1));
  }

  /** Bốc đều một phần tử, như (either: ...). */
  pick<T>(items: readonly T[]): T {
    if (!items.length) throw new Error('Bốc từ danh sách rỗng');
    return items[Math.floor(this.next() * items.length)]!;
  }

  /** Đúng với xác suất pct phần trăm, như (random: 1, 100) <= pct. */
  chance(pct: number): boolean {
    return this.int(1, 100) <= pct;
  }
}

export function randomSeed(): number {
  return (Math.random() * 4294967296) >>> 0;
}
