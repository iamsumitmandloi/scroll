// Makes a device upload token for the phone and the SQL that registers it.
// The token is shown ONCE; only its sha256 goes into D1.
//   node scripts/new-device-token.mjs [label] [user_id]
import { createHash, randomBytes, randomUUID } from 'node:crypto';

const label = process.argv[2] || 'phone';
const userId = process.argv[3] || 'owner';
const token = randomBytes(32).toString('base64url');
const hash = createHash('sha256').update(token).digest('hex');
const id = randomUUID();
const esc = (s) => s.replace(/'/g, "''");

console.log('Device token (paste into Scroll > Settings > Cloud sync, then forget it):');
console.log(token);
console.log('\nRegister it (remote):');
console.log(
  `npx wrangler d1 execute scroll-sync --remote --command "INSERT INTO devices (id, user_id, label, token_hash, created_at) VALUES ('${id}', '${esc(userId)}', '${esc(label)}', '${hash}', ${Date.now()})"`,
);
