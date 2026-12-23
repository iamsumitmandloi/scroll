// POST /v1/sms : the phone uploads money SMS here.
// Auth: `Authorization: Bearer <device token>` (never a ?token= in the URL).
import { looksLikePureOtp, sha256Hex, toEpochMs } from './util.js';

const MAX_ITEMS = 100;
const MAX_BODY_CHARS = 2000;

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
  });
}

async function authDevice(request, env) {
  const header = request.headers.get('Authorization') || '';
  const m = /^Bearer\s+(\S{20,})$/.exec(header);
  if (!m) return null;
  const hash = await sha256Hex(m[1]);
  return env.DB.prepare('SELECT id, user_id FROM devices WHERE token_hash = ?')
    .bind(hash)
    .first();
}

export async function handleIngest(request, env) {
  if (request.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);
  const device = await authDevice(request, env);
  if (!device) {
    return new Response(JSON.stringify({ error: 'unauthorized' }), {
      status: 401,
      headers: { 'Content-Type': 'application/json', 'WWW-Authenticate': 'Bearer' },
    });
  }

  let payload;
  try {
    payload = await request.json();
  } catch {
    return json({ error: 'invalid_json' }, 400);
  }
  const items = Array.isArray(payload?.sms) ? payload.sms : null;
  if (!items) return json({ error: 'expected {"sms": [...]}' }, 400);
  if (items.length > MAX_ITEMS) return json({ error: `max ${MAX_ITEMS} per request` }, 413);

  const now = Date.now();
  const accepted = [];
  const skipped = [];
  const stmts = [];
  for (const it of items) {
    const smsId = Number(it?.sms_id);
    const sender = typeof it?.sender === 'string' ? it.sender.slice(0, 64) : null;
    const body = typeof it?.body === 'string' ? it.body : null;
    const smsTime = toEpochMs(it?.sms_time);
    if (!Number.isSafeInteger(smsId) || !sender || !body || smsTime === null) {
      skipped.push({ sms_id: it?.sms_id ?? null, reason: 'invalid' });
      continue;
    }
    if (looksLikePureOtp(body)) {
      skipped.push({ sms_id: smsId, reason: 'otp_refused' });
      continue;
    }
    const extraction =
      it.device_extraction && typeof it.device_extraction === 'object'
        ? JSON.stringify(it.device_extraction).slice(0, 4000)
        : null;
    stmts.push(
      env.DB.prepare(
        `INSERT INTO money_sms
           (user_id, device_id, sms_id, thread_id, sender, body, sms_time, device_extraction, received_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT (user_id, device_id, sms_id) DO UPDATE SET
           device_extraction = COALESCE(excluded.device_extraction, money_sms.device_extraction)`,
      ).bind(
        device.user_id,
        device.id,
        smsId,
        Number.isSafeInteger(Number(it.thread_id)) ? Number(it.thread_id) : null,
        sender,
        body.slice(0, MAX_BODY_CHARS),
        smsTime,
        extraction,
        now,
      ),
    );
    accepted.push(smsId);
  }
  stmts.push(
    env.DB.prepare('UPDATE devices SET last_seen_at = ? WHERE id = ?').bind(now, device.id),
  );
  await env.DB.batch(stmts);
  return json({ accepted, skipped });
}
