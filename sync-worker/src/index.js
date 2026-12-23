// Scroll money-SMS sync worker.
//   POST /v1/sms   phone upload (device Bearer token)
//   /mcp           MCP server (OAuth 2.1, scopes sms:read + analysis:write)
//   /authorize     owner sign-in + consent page for MCP clients
import OAuthProvider, { AuthorizationError, CimdFetchError } from '@cloudflare/workers-oauth-provider';
import { handleIngest } from './ingest.js';
import { McpApiHandler } from './api.js';
import { escapeHtml, safeEqual } from './util.js';

const SCOPES = ['sms:read', 'analysis:write', 'offline_access'];
const SCOPE_TEXT = {
  'sms:read': 'Read your synced bank/UPI SMS and saved transactions',
  'analysis:write': 'Save and edit transactions it works out',
  offline_access: 'Stay connected (refresh tokens)',
};

function page(title, inner, status = 200, headers = new Headers()) {
  headers.set('Content-Type', 'text/html; charset=utf-8');
  headers.set('Content-Security-Policy', "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'");
  headers.set('X-Frame-Options', 'DENY');
  return new Response(
    `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${escapeHtml(title)}</title>
<style>body{font:16px system-ui;max-width:32rem;margin:2rem auto;padding:0 1rem}input[type=password]{width:100%;padding:.5rem}button{padding:.5rem 1rem;margin-right:.5rem}.warn{color:#b00}</style>
${inner}`,
    { status, headers },
  );
}

function consentHtml(details, handle, error) {
  const name = escapeHtml(details.clientName);
  const origin = details.clientDomain
    ? `Published by <strong>${escapeHtml(details.clientDomain)}</strong>.`
    : 'This app registered itself; its name is not verified.';
  const scopes = details.scope
    .map(
      (s) =>
        `<label><input type="checkbox" name="scope" value="${escapeHtml(s)}" checked> ${escapeHtml(
          SCOPE_TEXT[s] || s,
        )}</label>`,
    )
    .join('<br>');
  return `<h1>Allow ${name} to use your Scroll money SMS?</h1>
<p>${origin} Access goes to <strong>${escapeHtml(details.redirectHost)}</strong>.</p>
${details.redirectIsLoopback ? '<p class="warn"><strong>This sends access to an app on your computer.</strong> Continue only if you just started connecting from it.</p>' : ''}
${error ? `<p class="warn">${escapeHtml(error)}</p>` : ''}
<form method="post">
<input type="hidden" name="handle" value="${escapeHtml(handle)}">
<p>${scopes}</p>
<p><label>Owner passphrase<br><input type="password" name="passphrase" autocomplete="current-password" required></label></p>
<p><button name="decision" value="approve">Allow</button><button name="decision" value="deny" formnovalidate>Deny</button></p>
</form>`;
}

async function authorize(request, env) {
  const oauth = env.OAUTH_PROVIDER;
  try {
    if (request.method === 'GET') {
      const authReq = await oauth.parseAuthRequest(request);
      const details = await oauth.describeConsent(authReq);
      const consent = await oauth.beginConsent(authReq);
      return page('Authorize', consentHtml(details, consent.handle), 200, consent.headers);
    }
    if (request.method === 'POST') {
      const form = await request.formData();
      const handle = String(form.get('handle') || '');
      if (form.get('decision') !== 'approve') {
        const denied = await oauth.denyConsent(request, handle);
        return new Response(null, { status: 302, headers: denied.headers });
      }
      const pass = String(form.get('passphrase') || '');
      if (!env.OWNER_PASSPHRASE || !safeEqual(pass, env.OWNER_PASSPHRASE)) {
        // Handle is single-use; a wrong passphrase means starting over.
        await oauth.denyConsent(request, handle).catch(() => {});
        return page('Wrong passphrase', '<h1>Wrong passphrase</h1><p>Start the connection again from your app.</p>', 403);
      }
      const approved = await oauth.approveConsent(request, handle, {
        scope: form.getAll('scope').map(String).filter((s) => SCOPES.includes(s)),
      });
      const userId = env.OWNER_USER_ID || 'owner';
      const { redirectTo } = await oauth.completeAuthorization({
        request: approved.request,
        userId,
        metadata: { via: 'owner-passphrase' },
        scope: approved.request.scope,
        props: { userId },
      });
      approved.headers.set('Location', redirectTo);
      return new Response(null, { status: 302, headers: approved.headers });
    }
    return new Response(null, { status: 405 });
  } catch (error) {
    if (error instanceof AuthorizationError && error.redirectTo) {
      return Response.redirect(error.redirectTo, 302);
    }
    if (error instanceof AuthorizationError || error instanceof CimdFetchError) {
      const msg = error instanceof AuthorizationError ? error.description : 'This app could not be verified.';
      return page('Error', `<h1>Can't authorize</h1><p>${escapeHtml(msg)}</p>`, 400);
    }
    throw error;
  }
}

const defaultHandler = {
  async fetch(request, env) {
    const { pathname } = new URL(request.url);
    if (pathname === '/authorize') return authorize(request, env);
    if (pathname === '/v1/sms') return handleIngest(request, env);
    if (pathname === '/health') return Response.json({ ok: true });
    return new Response('Not found', { status: 404 });
  },
};

// One provider per public origin (normally just one: PUBLIC_URL).
const providers = new Map();

function providerFor(origin) {
  let provider = providers.get(origin);
  if (!provider) {
    provider = new OAuthProvider({
      apiRoute: '/mcp',
      apiHandler: McpApiHandler,
      defaultHandler,
      authorizeEndpoint: '/authorize',
      tokenEndpoint: '/oauth/token',
      clientRegistrationEndpoint: '/oauth/register',
      scopesSupported: SCOPES,
      resourceMetadata: {
        resource: `${origin}/mcp`,
        authorization_servers: [origin],
      },
      requiredScopes: ['sms:read'],
      accessTokenTTL: 3600,
      // MCP 2026-07-28 clients identify themselves with a metadata URL (CIMD);
      // older ones use dynamic registration above.
      clientIdMetadataDocumentEnabled: true,
    });
    providers.set(origin, provider);
  }
  return provider;
}

export default {
  async fetch(request, env, ctx) {
    const origin = (env.PUBLIC_URL || new URL(request.url).origin).replace(/\/$/, '');
    return providerFor(origin).fetch(request, env, ctx);
  },
};
