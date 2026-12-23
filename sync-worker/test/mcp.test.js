import assert from 'node:assert/strict';
import { beforeEach, test } from 'node:test';
import { handleRpc } from '../src/mcp.js';
import { makeD1 } from './d1-shim.js';

let db;
const call = (name, args, scopes = ['sms:read', 'analysis:write'], userId = 'owner') =>
  handleRpc(
    { jsonrpc: '2.0', id: 1, method: 'tools/call', params: { name, arguments: args } },
    { db, userId, scopes },
  ).then((r) => r.result);

function seed(rows) {
  const ins = db.raw.prepare(
    `INSERT INTO money_sms (user_id, device_id, sms_id, sender, body, sms_time, received_at)
     VALUES (?, 'dev1', ?, ?, ?, ?, 0)`,
  );
  rows.forEach(([user, smsId, sender, body, t]) => ins.run(user, smsId, sender, body, t));
}

beforeEach(() => {
  db = makeD1();
  seed([
    ['owner', 1, 'AD-HDFCBK', 'Rs.349.00 debited from A/C XX1234 to VPA swiggy@icici UPI Ref 435612987654', Date.UTC(2026, 11, 22, 4)],
    ['owner', 2, 'AD-PHNEPE', 'Paid ₹349.00 to Swiggy via PhonePe. UPI Transaction ID: 435612987654', Date.UTC(2026, 11, 22, 4, 1)],
    ['owner', 3, 'AD-HDFCBK', 'Get a pre-approved loan of Rs.5,00,000 today!', Date.UTC(2026, 11, 22, 5)],
    ['someone-else', 4, 'AD-SBIINB', 'Rs.99 debited', Date.UTC(2026, 11, 22, 6)],
  ]);
});

test('initialize + tools/list', async () => {
  const init = await handleRpc(
    { jsonrpc: '2.0', id: 1, method: 'initialize', params: { protocolVersion: '2025-06-18' } },
    { db, userId: 'owner', scopes: ['sms:read'] },
  );
  assert.equal(init.result.protocolVersion, '2025-06-18');
  const list = await handleRpc({ jsonrpc: '2.0', id: 2, method: 'tools/list' }, { db, userId: 'owner', scopes: [] });
  assert.deepEqual(list.result.tools.map((t) => t.name), ['get_unanalysed_sms', 'save_analysis', 'get_analysis', 'mark_reviewed']);
  assert.equal(await handleRpc({ jsonrpc: '2.0', method: 'notifications/initialized' }, { db }), null);
});

test('only the caller\'s pending SMS come back', async () => {
  const r = await call('get_unanalysed_sms', {});
  assert.deepEqual(r.structuredContent.sms.map((s) => s.id), [1, 2, 3]);
  assert.equal(r.structuredContent.pending_total, 3);
  assert.match(r.structuredContent.sms[0].sms_time, /\+05:30$/);
});

test('save_analysis merges duplicates, validates amounts, marks SMS', async () => {
  const r = await call('save_analysis', {
    items: [
      { source_sms_ids: [1, 2], amount_rupees: '349', direction: 'debit', merchant: 'Swiggy',
        category: 'food', txn_time: '2026-12-22T04:00:00Z', dedupe_group: 'upi:435612987654', ref_id: '435612987654' },
      { source_sms_ids: [1], amount_rupees: '999', direction: 'debit', txn_time: '2026-12-22T04:00:00Z' },
      { source_sms_ids: [4], amount_rupees: '99', direction: 'debit', txn_time: '2026-12-22T06:00:00Z' },
    ],
    not_transaction_sms_ids: [3],
  });
  const out = r.structuredContent;
  assert.equal(out.saved, 1);
  assert.equal(out.marked_not_transaction, 1);
  assert.deepEqual(out.rejected.map((x) => x.index), [1, 2]);
  assert.match(out.rejected[0].reason, /not found/);
  assert.match(out.rejected[1].reason, /unknown/); // other user's SMS

  const pending = await call('get_unanalysed_sms', {});
  assert.equal(pending.structuredContent.pending_total, 0);

  // Same dedupe_group updates instead of duplicating.
  await call('save_analysis', {
    items: [{ source_sms_ids: [1, 2], amount_rupees: '349.00', direction: 'debit', merchant: 'Swiggy',
      category: 'food-delivery', txn_time: '2026-12-22T04:00:00Z', dedupe_group: 'upi:435612987654' }],
  });
  const a = (await call('get_analysis', {})).structuredContent.transactions;
  assert.equal(a.length, 1);
  assert.equal(a[0].category, 'food-delivery');
  assert.equal(a[0].amount_rupees, '349.00');
  assert.deepEqual(a[0].source_sms_ids, [1, 2]);

  const mr = await call('mark_reviewed', { analysis_ids: [a[0].id] });
  assert.equal(mr.structuredContent.updated, 1);
  const unrev = await call('get_analysis', { only_unreviewed: true });
  assert.equal(unrev.structuredContent.transactions.length, 0);
});

test('read-only tokens cannot write', async () => {
  const r = await call('save_analysis', { items: [] }, ['sms:read']);
  assert.equal(r.isError, true);
});
