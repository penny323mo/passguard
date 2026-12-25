// Optional cloud copy of the local save. Not shipped until a Supabase project exists. Never awaited by the battle.
// api: { get(): row|null, insert(row): row|null, update(row, expectedRev): row|null }  ; null from insert/update means somebody else was first
export async function syncSave({ local, api, merge, store, build, tries = 4, wait = ms => new Promise(r => setTimeout(r, ms)) }) {
  for (let n = 0; n < tries; n++) {
    try {
      const mine = JSON.parse(local()), remote = await api.get();
      if (remote && remote.schema_version > mine.schema) return { state: 'app-too-old' };
      let next = mine;
      if (remote && remote.sum !== mine.sum) { next = merge(mine, { schema: remote.schema_version, sum: remote.sum, body: remote.body }); if (local() !== JSON.stringify(mine)) continue; await store(JSON.stringify(next)); }
      if (remote && remote.sum === next.sum) return { state: 'synced', rev: remote.rev };
      const row = { schema_version: next.schema, rev: remote ? remote.rev + 1 : 1, body: next.body, sum: next.sum, build };
      const done = remote ? await api.update(row, remote.rev) : await api.insert(row);
      if (done) return { state: 'synced', rev: row.rev };
    } catch (e) { if (n === tries - 1) return { state: 'waiting', error: String(e.message || e) }; await wait(Math.min(30000, 1000 * 2 ** n)); }
  }
  return { state: 'waiting', error: 'conflict' };
}
export function restApi({ url, key, token, user }) {
  const h = { apikey: key, Authorization: 'Bearer ' + token, 'Content-Type': 'application/json', Prefer: 'return=representation' };
  const call = async (method, query, body) => { const r = await fetch(`${url}/rest/v1/game_saves${query}`, { method, headers: h, body: body && JSON.stringify(body), signal: AbortSignal.timeout(10000) }); if (r.status === 409) return null; if (!r.ok) throw Error('cloud ' + r.status); const j = await r.json(); return j[0] || null; };
  return { get: () => call('GET', `?user_id=eq.${user}&slot=eq.1`), insert: row => call('POST', '', row), update: (row, rev) => call('PATCH', `?user_id=eq.${user}&slot=eq.1&rev=eq.${rev}`, row) };
}
