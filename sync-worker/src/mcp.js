// Minimal stateless MCP server (Streamable HTTP, JSON responses only).
// Mounted under /mcp behind OAuth; `props.userId` scopes every query.
import { amountsInText, isoIst, rupeesToPaise, toEpochMs } from './util.js';

const SERVER_INFO = { name: 'scroll-money-sms', version: '1.0.0' };
const SUPPORTED_VERSIONS = ['2026-07-28', '2025-11-25', '2025-06-18', '2025-03-26', '2024-11-05'];
const DIRECTIONS = new Set(['debit', 'credit', 'transfer']);
const KINDS = new Set(['debit', 'credit', 'refund', 'reversal', 'failed', 'upcoming']);
const WRITE_TOOLS = new Set(['save_analysis', 'mark_reviewed']);

export const TOOLS = [
  {
    name: 'get_unanalysed_sms',
    description:
      'Bank/UPI SMS from the phone that no agent has analysed yet, oldest first. ' +
      'Each row has id (use it in save_analysis), sender, body, sms_time (IST) and ' +
      "device_extraction (the phone's own AI guess, may be null or wrong).",
    inputSchema: {
      type: 'object',
      properties: {
        from: { type: 'string', description: 'ISO date/time, inclusive (optional)' },
        to: { type: 'string', description: 'ISO date/time, exclusive (optional)' },
        limit: { type: 'integer', minimum: 1, maximum: 200, default: 50 },
      },
    },
  },
  {
    name: 'save_analysis',
    description:
      'Save transactions you worked out from money SMS. One item per REAL transaction: ' +
      'if a bank SMS and a UPI-app SMS describe the same payment, put both ids in ' +
      'source_sms_ids of ONE item. amount_rupees must appear in at least one source SMS. ' +
      'Same dedupe_group again = update that transaction. List SMS that are not ' +
      'transactions (promos, balance alerts) in not_transaction_sms_ids.',
    inputSchema: {
      type: 'object',
      properties: {
        items: {
          type: 'array',
          maxItems: 100,
          items: {
            type: 'object',
            required: ['source_sms_ids', 'amount_rupees', 'direction', 'txn_time'],
            properties: {
              source_sms_ids: { type: 'array', items: { type: 'integer' }, minItems: 1 },
              amount_rupees: { type: 'string', description: 'e.g. "1250.50"' },
              direction: { type: 'string', enum: ['debit', 'credit', 'transfer'] },
              kind: { type: 'string', enum: [...KINDS] },
              account_last4: { type: 'string' },
              ref_id: { type: 'string' },
              merchant: { type: 'string' },
              category: { type: 'string' },
              txn_time: { type: 'string', description: 'ISO date-time' },
              dedupe_group: { type: 'string', description: 'stable key, e.g. UPI ref' },
              confidence: { type: 'number', minimum: 0, maximum: 1 },
              notes: { type: 'string' },
            },
          },
        },
        not_transaction_sms_ids: { type: 'array', items: { type: 'integer' } },
        analysed_by: { type: 'string', default: 'claude-daily' },
      },
    },
  },
  {
    name: 'get_analysis',
    description: 'Saved transactions in a time range, newest first, with their source SMS ids.',
    inputSchema: {
      type: 'object',
      properties: {
        from: { type: 'string' },
        to: { type: 'string' },
        category: { type: 'string' },
        only_unreviewed: { type: 'boolean', default: false },
        limit: { type: 'integer', minimum: 1, maximum: 500, default: 100 },
      },
    },
  },
  {
    name: 'mark_reviewed',
    description: 'Mark saved transactions as reviewed (or un-review them).',
    inputSchema: {
      type: 'object',
      required: ['analysis_ids'],
      properties: {
        analysis_ids: { type: 'array', items: { type: 'integer' }, minItems: 1, maxItems: 500 },
        reviewed: { type: 'boolean', default: true },
      },
    },
  },
];

class ToolError extends Error {}

const clampInt = (v, lo, hi, dflt) => {
  const n = Number.isInteger(v) ? v : dflt;
  return Math.max(lo, Math.min(hi, n));
};

async function getUnanalysed(db, userId, args) {
  const limit = clampInt(args.limit, 1, 200, 50);
  const from = toEpochMs(args.from) ?? 0;
  const to = toEpochMs(args.to) ?? Number.MAX_SAFE_INTEGER;
  const { results } = await db
    .prepare(
      `SELECT id, sender, body, sms_time, device_extraction FROM money_sms
       WHERE user_id = ? AND analysis_status = 'pending' AND sms_time >= ? AND sms_time < ?
       ORDER BY sms_time ASC LIMIT ?`,
    )
    .bind(userId, from, to, limit)
    .all();
  const remaining = await db
    .prepare(`SELECT COUNT(*) AS n FROM money_sms WHERE user_id = ? AND analysis_status = 'pending'`)
    .bind(userId)
    .first();
  return {
    sms: results.map((r) => ({
      id: r.id,
      sender: r.sender,
      body: r.body,
      sms_time: isoIst(r.sms_time),
      device_extraction: r.device_extraction ? JSON.parse(r.device_extraction) : null,
    })),
    pending_total: remaining?.n ?? 0,
  };
}

async function saveAnalysis(db, userId, args) {
  const items = Array.isArray(args.items) ? args.items : [];
  const notTxn = Array.isArray(args.not_transaction_sms_ids) ? args.not_transaction_sms_ids : [];
  if (items.length > 100) throw new ToolError('max 100 items per call');
  const analysedBy = String(args.analysed_by || 'claude-daily').slice(0, 40);

  const allIds = [...new Set([...items.flatMap((i) => i.source_sms_ids || []), ...notTxn])]
    .filter(Number.isSafeInteger);
  const bodies = new Map();
  for (let i = 0; i < allIds.length; i += 90) {
    const chunk = allIds.slice(i, i + 90);
    const { results } = await db
      .prepare(
        `SELECT id, body FROM money_sms WHERE user_id = ? AND id IN (${chunk.map(() => '?').join(',')})`,
      )
      .bind(userId, ...chunk)
      .all();
    for (const r of results) bodies.set(r.id, r.body);
  }

  const now = Date.now();
  const saved = [];
  const rejected = [];
  const stmts = [];
  const analysedIds = new Set();
  items.forEach((it, index) => {
    const reject = (reason) => rejected.push({ index, reason });
    const ids = Array.isArray(it.source_sms_ids) ? it.source_sms_ids.filter(Number.isSafeInteger) : [];
    if (ids.length === 0) return reject('source_sms_ids missing');
    const unknown = ids.filter((id) => !bodies.has(id));
    if (unknown.length) return reject(`unknown sms ids: ${unknown.join(',')}`);
    const paise = rupeesToPaise(it.amount_rupees);
    if (!paise || paise <= 0) return reject('amount_rupees not a valid amount');
    const inText = ids.some((id) => amountsInText(bodies.get(id)).has(paise));
    if (!inText) return reject('amount not found in any source SMS');
    if (!DIRECTIONS.has(it.direction)) return reject('direction must be debit|credit|transfer');
    if (it.kind && !KINDS.has(it.kind)) return reject('bad kind');
    const txnTime = toEpochMs(it.txn_time);
    if (txnTime === null) return reject('txn_time not a date');
    const group = it.dedupe_group ? String(it.dedupe_group).slice(0, 120) : null;
    const conf = typeof it.confidence === 'number' ? Math.max(0, Math.min(1, it.confidence)) : null;
    const s = (v, n) => (v === undefined || v === null || v === '' ? null : String(v).slice(0, n));
    const values = [
      userId, paise, it.direction, s(it.kind, 20), s(it.account_last4, 8), s(it.ref_id, 64),
      s(it.merchant, 120), s(it.category, 40), txnTime, JSON.stringify(ids.sort((a, b) => a - b)),
      group, analysedBy, conf, s(it.notes, 500), now, now,
    ];
    const insert = `INSERT INTO analysis
      (user_id, amount_paise, direction, kind, account_last4, ref_id, merchant, category, txn_time,
       source_sms_ids, dedupe_group, analysed_by, confidence, notes, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`;
    stmts.push(
      group
        ? db.prepare(
            `${insert} ON CONFLICT (user_id, dedupe_group) WHERE dedupe_group IS NOT NULL DO UPDATE SET
               amount_paise = excluded.amount_paise, direction = excluded.direction,
               kind = excluded.kind, account_last4 = excluded.account_last4,
               ref_id = excluded.ref_id, merchant = excluded.merchant,
               category = excluded.category, txn_time = excluded.txn_time,
               source_sms_ids = excluded.source_sms_ids, analysed_by = excluded.analysed_by,
               confidence = excluded.confidence, notes = excluded.notes,
               updated_at = excluded.updated_at, reviewed_at = NULL`,
          ).bind(...values)
        : db.prepare(insert).bind(...values),
    );
    ids.forEach((id) => analysedIds.add(id));
    saved.push({ index, dedupe_group: group });
  });

  const markStatus = (ids, status) => {
    for (let i = 0; i < ids.length; i += 90) {
      const chunk = ids.slice(i, i + 90);
      stmts.push(
        db
          .prepare(
            `UPDATE money_sms SET analysis_status = ?, analysed_at = ?
             WHERE user_id = ? AND id IN (${chunk.map(() => '?').join(',')})`,
          )
          .bind(status, now, userId, ...chunk),
      );
    }
  };
  markStatus([...analysedIds], 'analysed');
  const notTxnKnown = notTxn.filter((id) => bodies.has(id) && !analysedIds.has(id));
  markStatus(notTxnKnown, 'not_transaction');

  if (stmts.length) await db.batch(stmts);
  return { saved: saved.length, rejected, marked_not_transaction: notTxnKnown.length };
}

async function getAnalysis(db, userId, args) {
  const limit = clampInt(args.limit, 1, 500, 100);
  const from = toEpochMs(args.from) ?? 0;
  const to = toEpochMs(args.to) ?? Number.MAX_SAFE_INTEGER;
  let sql = `SELECT * FROM analysis WHERE user_id = ? AND txn_time >= ? AND txn_time < ?`;
  const binds = [userId, from, to];
  if (args.category) {
    sql += ' AND category = ?';
    binds.push(String(args.category));
  }
  if (args.only_unreviewed) sql += ' AND reviewed_at IS NULL';
  sql += ' ORDER BY txn_time DESC LIMIT ?';
  binds.push(limit);
  const { results } = await db.prepare(sql).bind(...binds).all();
  return {
    transactions: results.map((r) => ({
      id: r.id,
      amount_rupees: (r.amount_paise / 100).toFixed(2),
      direction: r.direction,
      kind: r.kind,
      account_last4: r.account_last4,
      ref_id: r.ref_id,
      merchant: r.merchant,
      category: r.category,
      txn_time: isoIst(r.txn_time),
      source_sms_ids: JSON.parse(r.source_sms_ids),
      dedupe_group: r.dedupe_group,
      analysed_by: r.analysed_by,
      confidence: r.confidence,
      notes: r.notes,
      reviewed: r.reviewed_at !== null,
    })),
  };
}

async function markReviewed(db, userId, args) {
  const ids = (Array.isArray(args.analysis_ids) ? args.analysis_ids : [])
    .filter(Number.isSafeInteger)
    .slice(0, 500);
  if (!ids.length) throw new ToolError('analysis_ids required');
  const value = args.reviewed === false ? null : Date.now();
  let changed = 0;
  for (let i = 0; i < ids.length; i += 90) {
    const chunk = ids.slice(i, i + 90);
    const res = await db
      .prepare(
        `UPDATE analysis SET reviewed_at = ? WHERE user_id = ? AND id IN (${chunk.map(() => '?').join(',')})`,
      )
      .bind(value, userId, ...chunk)
      .run();
    changed += res.meta?.changes ?? 0;
  }
  return { updated: changed };
}

const HANDLERS = {
  get_unanalysed_sms: getUnanalysed,
  save_analysis: saveAnalysis,
  get_analysis: getAnalysis,
  mark_reviewed: markReviewed,
};

/** Runs one JSON-RPC message; returns a response object or null (notification). */
export async function handleRpc(msg, { db, userId, scopes }) {
  const id = msg?.id;
  const isNotification = id === undefined || id === null;
  const reply = (result) => (isNotification ? null : { jsonrpc: '2.0', id, result });
  const fail = (code, message) =>
    isNotification ? null : { jsonrpc: '2.0', id, error: { code, message } };

  if (!msg || msg.jsonrpc !== '2.0' || typeof msg.method !== 'string') {
    return fail(-32600, 'Invalid Request');
  }
  switch (msg.method) {
    case 'initialize': {
      const asked = msg.params?.protocolVersion;
      return reply({
        protocolVersion: SUPPORTED_VERSIONS.includes(asked) ? asked : SUPPORTED_VERSIONS[2],
        capabilities: { tools: { listChanged: false } },
        serverInfo: SERVER_INFO,
        instructions:
          'Money SMS (bank/UPI only) synced from the owner\'s phone. Daily job: ' +
          'get_unanalysed_sms, work out real transactions (merge duplicate SMS for one payment), ' +
          'save_analysis, then get_analysis to review the day.',
      });
    }
    case 'notifications/initialized':
    case 'notifications/cancelled':
      return null;
    case 'ping':
      return reply({});
    case 'tools/list':
      return reply({ tools: TOOLS });
    case 'tools/call': {
      const name = msg.params?.name;
      const handler = HANDLERS[name];
      if (!handler) return fail(-32602, `Unknown tool: ${name}`);
      if (WRITE_TOOLS.has(name) && !scopes.includes('analysis:write')) {
        return reply({
          isError: true,
          content: [{ type: 'text', text: 'This connection only has read access (sms:read).' }],
        });
      }
      try {
        const data = await handler(db, userId, msg.params?.arguments || {});
        return reply({
          content: [{ type: 'text', text: JSON.stringify(data) }],
          structuredContent: data,
        });
      } catch (e) {
        if (e instanceof ToolError) {
          return reply({ isError: true, content: [{ type: 'text', text: e.message }] });
        }
        throw e;
      }
    }
    default:
      return fail(-32601, `Method not found: ${msg.method}`);
  }
}
