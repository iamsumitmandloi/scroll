// Pure helpers (no Workers APIs) so they can be unit-tested with node --test.

/** "1,250.50" / "Rs.250" / 250.5 -> paise (integer) or null. */
export function rupeesToPaise(raw) {
  if (raw === null || raw === undefined) return null;
  const cleaned = String(raw)
    .replace(/[₹,\s]/g, '')
    .replace(/^(?:INR|Rs\.?)/i, '');
  const m = /^(\d+)(?:\.(\d{1,2})\d*)?$/.exec(cleaned);
  if (!m) return null;
  const whole = Number(m[1]);
  const frac = m[2] ? Number(m[2].padEnd(2, '0')) : 0;
  if (!Number.isSafeInteger(whole)) return null;
  return whole * 100 + frac;
}

/** Every money amount literally written in an SMS, in paise. */
export function amountsInText(body) {
  const out = new Set();
  const text = String(body ?? '');
  const patterns = [
    /(?:rs\.?|inr|₹)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)/gi,
    /([0-9][0-9,]*(?:\.[0-9]{1,2})?)\s*(?:rs\.?|inr|₹|rupees)/gi,
  ];
  for (const re of patterns) {
    for (const m of text.matchAll(re)) {
      const p = rupeesToPaise(m[1]);
      if (p !== null && p > 0) out.add(p);
    }
  }
  return out;
}

const OTP_RE = /\b(otp|one[\s-]?time\s+pass(word|code)|verification\s+code|login\s+code)\b/i;
const MONEY_RE = /\b(debited|credited|spent|paid|received|withdrawn|refund(ed)?|transferred)\b/i;

/**
 * Server-side safety net on top of the phone's filter: pure OTP / login
 * codes are refused even if a buggy client sends them.
 */
export function looksLikePureOtp(body) {
  const t = String(body ?? '');
  return OTP_RE.test(t) && !MONEY_RE.test(t);
}

export async function sha256Hex(text) {
  const data = new TextEncoder().encode(text);
  const digest = await crypto.subtle.digest('SHA-256', data);
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

/** Constant-time string compare (same length check leaks only length). */
export function safeEqual(a, b) {
  const x = new TextEncoder().encode(String(a));
  const y = new TextEncoder().encode(String(b));
  if (x.length !== y.length) return false;
  let diff = 0;
  for (let i = 0; i < x.length; i++) diff |= x[i] ^ y[i];
  return diff === 0;
}

/** ISO string / epoch ms / epoch s -> epoch ms, or null. */
export function toEpochMs(v) {
  if (v === null || v === undefined || v === '') return null;
  if (typeof v === 'number') return v < 1e12 ? Math.round(v * 1000) : Math.round(v);
  const n = Date.parse(String(v));
  return Number.isNaN(n) ? null : n;
}

export function isoIst(ms) {
  if (ms === null || ms === undefined) return null;
  // Asia/Kolkata is UTC+05:30 with no DST.
  const d = new Date(ms + 330 * 60 * 1000);
  return d.toISOString().replace('Z', '+05:30');
}

export const escapeHtml = (s) =>
  String(s ?? '').replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);
