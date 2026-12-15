import type { Chunk, EndingDef, EventDef, Manifest } from './types.ts';

export type ChunkLoader = (name: string) => Promise<Chunk>;

/** Kho nội dung: manifest luôn có sẵn, lời kể sự kiện tải theo gói khi cần. */
export class Content {
  readonly manifest: Manifest;
  readonly endings: Record<string, EndingDef>;
  private readonly loader: ChunkLoader;
  private readonly loaded = new Map<string, Chunk>();
  private readonly pending = new Map<string, Promise<void>>();

  constructor(manifest: Manifest, endings: Record<string, EndingDef>, loader: ChunkLoader) {
    this.manifest = manifest;
    this.endings = endings;
    this.loader = loader;
  }

  has(id: string): boolean {
    return id in this.manifest.where;
  }

  /** Sự kiện đã tải; gọi ensure() trước nếu chưa chắc. */
  event(id: string): EventDef {
    const chunk = this.manifest.where[id];
    const ev = chunk ? this.loaded.get(chunk)?.[id] : undefined;
    if (!ev) throw new Error(`Sự kiện chưa tải hoặc không tồn tại: ${id}`);
    return ev;
  }

  ensure(id: string): Promise<void> {
    const chunk = this.manifest.where[id];
    if (!chunk) return Promise.reject(new Error(`Sự kiện không tồn tại: ${id}`));
    return this.ensureChunk(chunk);
  }

  ensureChunk(name: string): Promise<void> {
    if (this.loaded.has(name)) return Promise.resolve();
    let p = this.pending.get(name);
    if (!p) {
      p = this.loader(name).then(
        (chunk) => { this.loaded.set(name, chunk); this.pending.delete(name); },
        (err: unknown) => { this.pending.delete(name); throw err; },
      );
      this.pending.set(name, p);
    }
    return p;
  }

  async ensureAll(): Promise<void> {
    await Promise.all(this.manifest.chunks.map((c) => this.ensureChunk(c)));
  }

  /** Mọi sự kiện đã tải (dùng cho kiểm thử và mô phỏng). */
  *allLoaded(): Iterable<[string, EventDef]> {
    for (const chunk of this.loaded.values()) yield* Object.entries(chunk);
  }
}
