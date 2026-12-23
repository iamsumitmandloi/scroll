// End-to-end against `wrangler dev --local` (default http://localhost:8787):
// device upload -> OAuth (DCR + PKCE + consent) -> MCP tools.
// Needs: local migrations applied, OWNER_PASSPHRASE in .dev.vars, and the
// device row from DEVICE_SQL inserted locally (the script prints it).
import { createHash, randomBytes } from 'node:crypto';
import assert from 'node:assert/strict';

const BASE = process.env.BASE || 'http://localhost:8787';
const PASS = process.env.PASS || 'test-pass-123';
const DEVICE_TOKEN = process.env.DEVICE_TOKEN;
const b64u = (b) => Buffer.from(b).toString('base64url');

// 1. Device upload
assert.equal((await fetch(`${BASE}/v1/sms`, { method: 'POST', body: '{}' })).status, 401);
const up = await fetch(`${BASE}/v1/sms`, {
  method: 'POST',
  headers: { Authorization: `Bearer ${DEVICE_TOKEN}`, 'Content-Type': 'application/json' },
  body: JSON.stringify({
    sms: [
      { sms_id: 101, sender: 'AD-HDFCBK', body: 'Rs.349.00 debited from A/C XX1234 to VPA swiggy@icici UPI Ref 435612987654', sms_time: Date.UTC(2026, 11, 22, 4), device_extraction: { amount_rupees: '349.00', merchant: 'Swiggy' } },
      { sms_id: 102, sender: 'AD-PHNEPE', body: 'Paid ₹349.00 to Swiggy via PhonePe. UPI Transaction ID: 435612987654', sms_time: Date.UTC(2026, 11, 22, 4, 1) },
      { sms_id: 103, sender: 'AD-HDFCBK', body: '482913 is your OTP to log in. Do not share it.', sms_time: Date.UTC(2026, 11, 22, 5) },
    ],
  }),
});
const upJson = await up.json();
assert.equal(up.status, 200, JSON.stringify(upJson));
assert.deepEqual(upJson.accepted, [101, 102]);
assert.equal(upJson.skipped[0].reason, 'otp_refused');
console.log('ingest ok', upJson);

// 2. OAuth: discovery, dynamic registration, authorize with PKCE, token
const prm = await (await fetch(`${BASE}/.well-known/oauth-protected-resource/mcp`)).json();
const asMeta = await (await fetch(`${prm.authorization_servers[0]}/.well-known/oauth-authorization-server`)).json();
const redirect = 'http://127.0.0.1:33418/callback';
const reg = await (await fetch(asMeta.registration_endpoint, {
  method: 'POST', headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ client_name: 'e2e', redirect_uris: [redirect], token_endpoint_auth_method: 'none' }),
})).json();
const verifier = b64u(randomBytes(32));
const challenge = b64u(createHash('sha256').update(verifier).digest());
const authUrl = new URL(asMeta.authorization_endpoint);
Object.entries({
  response_type: 'code', client_id: reg.client_id, redirect_uri: redirect, state: 'xyz',
  code_challenge: challenge, code_challenge_method: 'S256',
  scope: 'sms:read analysis:write', resource: prm.resource,
}).forEach(([k, v]) => authUrl.searchParams.set(k, v));
const consent = await fetch(authUrl, { redirect: 'manual' });
assert.equal(consent.status, 200);
const cookies = consent.headers.getSetCookie().map((c) => c.split(';')[0]).join('; ');
const html = await consent.text();
const handle = /name="handle" value="([^"]+)"/.exec(html)[1].replace(/&#(\d+);/g, (_, n) => String.fromCharCode(n));

// Wrong passphrase is refused.
const badForm = new URLSearchParams({ handle, decision: 'approve', passphrase: 'nope', scope: 'sms:read' });
const bad = await fetch(authUrl, { method: 'POST', body: badForm, headers: { Cookie: cookies }, redirect: 'manual' });
assert.equal(bad.status, 403);

// Fresh page, right passphrase.
const consent2 = await fetch(authUrl, { redirect: 'manual' });
const cookies2 = consent2.headers.getSetCookie().map((c) => c.split(';')[0]).join('; ');
const handle2 = /name="handle" value="([^"]+)"/.exec(await consent2.text())[1].replace(/&#(\d+);/g, (_, n) => String.fromCharCode(n));
const form = new URLSearchParams([['handle', handle2], ['decision', 'approve'], ['passphrase', PASS], ['scope', 'sms:read'], ['scope', 'analysis:write']]);
const approved = await fetch(authUrl, { method: 'POST', body: form, headers: { Cookie: cookies2 }, redirect: 'manual' });
assert.equal(approved.status, 302, await approved.text());
const code = new URL(approved.headers.get('Location')).searchParams.get('code');
const tok = await (await fetch(asMeta.token_endpoint, {
  method: 'POST',
  body: new URLSearchParams({ grant_type: 'authorization_code', code, redirect_uri: redirect, client_id: reg.client_id, code_verifier: verifier, resource: prm.resource }),
})).json();
assert.ok(tok.access_token, JSON.stringify(tok));
console.log('oauth ok, scope:', tok.scope);

// Token must go in the header; ?token= in the URL does nothing.
assert.equal((await fetch(`${BASE}/mcp?token=${tok.access_token}`, { method: 'POST', body: '{}' })).status, 401);

// 3. MCP
const rpc = async (method, params, id = 1) => {
  const r = await fetch(`${BASE}/mcp`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${tok.access_token}`, 'Content-Type': 'application/json', Accept: 'application/json, text/event-stream' },
    body: JSON.stringify({ jsonrpc: '2.0', id, method, params }),
  });
  return r.json();
};
const init = await rpc('initialize', { protocolVersion: '2025-06-18', capabilities: {}, clientInfo: { name: 'e2e', version: '1' } });
assert.equal(init.result.serverInfo.name, 'scroll-money-sms');
const list = await rpc('tools/list', {});
assert.equal(list.result.tools.length, 4);
const pending = (await rpc('tools/call', { name: 'get_unanalysed_sms', arguments: {} })).result.structuredContent;
assert.equal(pending.sms.length, 2);
const ids = pending.sms.map((s) => s.id);
const saved = (await rpc('tools/call', { name: 'save_analysis', arguments: { items: [
  { source_sms_ids: ids, amount_rupees: '349', direction: 'debit', merchant: 'Swiggy', category: 'food', txn_time: '2026-12-22T04:00:00Z', dedupe_group: 'upi:435612987654' },
] } })).result.structuredContent;
assert.equal(saved.saved, 1, JSON.stringify(saved));
const txns = (await rpc('tools/call', { name: 'get_analysis', arguments: {} })).result.structuredContent.transactions;
assert.equal(txns.length, 1);
console.log('mcp ok', txns[0]);
console.log('E2E PASSED');
