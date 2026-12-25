import pg from 'pg';
import { vi } from 'vitest';

// The SQL a read sends, in order, counted on the pool's own connections: a
// statement inside a transaction counts too, another pool's does not.
export async function statementsOf(pool: pg.Pool, read: () => Promise<unknown>): Promise<string[]> {
  const used = new Set<unknown>();
  const acquired = (client: pg.PoolClient) => used.add(client);
  pool.on('acquire', acquired);
  const query = vi.spyOn(pg.Client.prototype, 'query');
  try {
    await read();
    return query.mock.calls.flatMap(([statement], call) =>
      used.has(query.mock.contexts[call]) ? [textOf(statement)] : [],
    );
  } finally {
    query.mockRestore();
    pool.off('acquire', acquired);
  }
}

// Of those, the ones that read restaurants' operating states: only a state
// read looks at the pauses.
export const stateReads = (statements: string[]) =>
  statements.filter((text) => text.includes('"merchants"."pauses"')).length;

function textOf(statement: unknown): string {
  if (typeof statement === 'string') return statement;
  return (statement as { text?: string } | undefined)?.text ?? '';
}
