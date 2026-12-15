import type { Cond, Value } from './types.ts';

export type Vars = Record<string, Value>;

export function evalCond(c: Cond, v: Vars): boolean {
  switch (c[0]) {
    case 'and':
      return (c.slice(1) as Cond[]).every((x) => evalCond(x, v));
    case 'or':
      return (c.slice(1) as Cond[]).some((x) => evalCond(x, v));
    case 'truthy':
      return Boolean(v[c[1]]);
    case 'is':
      return v[c[1]] === c[2];
    case 'isnt':
      return v[c[1]] !== c[2];
    case '>':
      return num(v, c[1]) > (c[2] as number);
    case '>=':
      return num(v, c[1]) >= (c[2] as number);
    case '<':
      return num(v, c[1]) < (c[2] as number);
    case '<=':
      return num(v, c[1]) <= (c[2] as number);
  }
}

export function num(v: Vars, name: string): number {
  const x = v[name];
  if (typeof x !== 'number') throw new Error(`Biến "${name}" không phải số (${String(x)})`);
  return x;
}

/** Mọi biến mà điều kiện đọc tới (để đo cờ nào được đọc, cờ nào không). */
export function condVars(c: Cond, into: Set<string> = new Set()): Set<string> {
  if (c[0] === 'and' || c[0] === 'or') for (const x of c.slice(1) as Cond[]) condVars(x, into);
  else into.add(c[1] as string);
  return into;
}
