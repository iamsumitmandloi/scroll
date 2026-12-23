# scroll-sync: money-SMS sync + MCP

One Cloudflare Worker that:

- takes **money SMS only** from the Scroll app (`POST /v1/sms`, device token in the
  `Authorization: Bearer` header),
- stores them in D1 (`money_sms`), and
- serves an **MCP server** at `/mcp` behind OAuth 2.1 so an agent can read them and
  write transactions into `analysis`.

What never leaves the phone: anything the app's bank/UPI filter drops (OTPs, personal
chats, login alerts, promos). The app re-checks every row with that filter right before
upload, and the worker refuses pure OTPs as a second net. Full backup of all SMS is a
separate thing (encrypted dump to your own Drive) and is **not** in here.

## Why Cloudflare (Worker + D1)

- Same account the app already uses for Workers AI, and your tracker MCP already runs on
  a Worker, so nothing new to learn.
- Free plan (Cloudflare pricing page, read 23 Dec 2026): D1 gives 5M rows read/day,
  100k rows written/day, 5 GB total; limits reset 00:00 UTC. Your SMS volume is tiny next
  to that.
- Cloudflare's own OAuth library (`@cloudflare/workers-oauth-provider` 1.5) does the
  hard OAuth parts (PKCE, dynamic registration, hashed tokens in KV).
- Firestore: your tracker already hit its free read quota (429s), so no.
- Supabase: would work too (Postgres + edge functions), but it's a second vendor and its
  free projects get paused when idle (from memory, not re-checked today).

## Tables

- `devices`: one row per phone; only the sha256 of the device token is stored.
- `money_sms`: raw SMS (sender, body, time) + `device_extraction` (what the phone's AI
  said) + `analysis_status` (`pending` / `analysed` / `not_transaction`).
- `analysis`: transactions the agent worked out: amount (paise), debit/credit/transfer,
  kind, account last 4, ref id, merchant, category, txn time, source SMS ids,
  `dedupe_group` (one real payment = one row), `analysed_by`, confidence, notes,
  reviewed.

## MCP tools

| tool | what it does |
| --- | --- |
| `get_unanalysed_sms(from?, to?, limit?)` | pending money SMS, oldest first |
| `save_analysis(items[], not_transaction_sms_ids?)` | save/update transactions; amount must appear in a source SMS or it's rejected |
| `get_analysis(from?, to?, category?, only_unreviewed?, limit?)` | saved transactions |
| `mark_reviewed(analysis_ids[], reviewed?)` | tick them off |

Scopes: `sms:read` (needed for anything), `analysis:write` (save + mark). The consent
page asks for your owner passphrase, so nobody else can connect even if they find the URL.

## Deploy (you run these; nothing is created until you do)

```sh
cd sync-worker
npm install

# 1. resources
npx wrangler d1 create scroll-sync          # copy database_id into wrangler.jsonc
npx wrangler kv namespace create OAUTH_KV   # copy id into wrangler.jsonc

# 2. tables
npm run migrate:remote

# 3. owner passphrase for the consent page (pick a long one)
npx wrangler secret put OWNER_PASSPHRASE

# 4. deploy, then put the printed https://scroll-sync.<you>.workers.dev URL
#    into "PUBLIC_URL" in wrangler.jsonc and deploy once more
npx wrangler deploy

# 5. phone token: prints the token once + the SQL that registers its hash
node scripts/new-device-token.mjs pixel owner
# run the printed `npx wrangler d1 execute ... --remote` command
```

Then in Scroll: Settings > Money SMS sync: turn it on, paste the worker URL and the
device token, Save, Sync now.

If someone else deploys it through the Cloudflare API instead of wrangler, they need:
the single bundled script `dist/worker.js` (ES module, rebuild with `npm run bundle`),
compatibility date `2026-12-23` with flag `global_fetch_strictly_public`, bindings
`DB` (D1, run `migrations/0001_init.sql` on it) and `OAUTH_KV` (KV), vars `PUBLIC_URL`
and `OWNER_USER_ID=owner`, secret `OWNER_PASSPHRASE`.

## Add it to Claude

MCP URL: `https://scroll-sync.<you>.workers.dev/mcp`

- Claude (web/app): add a custom connector with that URL. It opens the consent page;
  enter your passphrase and Allow.
- Claude Code: `claude mcp add --transport http scroll-sms https://scroll-sync.<you>.workers.dev/mcp`
  then authenticate from `/mcp` inside Claude Code.

No token ever goes in the URL.

## Test locally

```sh
npm test                                     # unit tests (node:sqlite stand-in for D1)
printf 'OWNER_PASSPHRASE=test-pass-123\n' > .dev.vars
npm run migrate:local && npm run dev         # http://localhost:8787
node scripts/new-device-token.mjs e2e owner  # run its SQL with --local instead of --remote
DEVICE_TOKEN=<token> node test/e2e-local.mjs # upload -> OAuth -> MCP, end to end
```
