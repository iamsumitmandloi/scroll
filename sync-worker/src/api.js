// /mcp handler behind OAuthProvider: ctx.props / ctx.auth come from the token.
import { insufficientScope } from '@cloudflare/workers-oauth-provider';
import { handleRpc } from './mcp.js';

/** apiHandler for OAuthProvider: ctx.props / ctx.auth come from the token. */
export const McpApiHandler = {
  async fetch(request, env, ctx) {
    if (request.method === 'GET' || request.method === 'DELETE') {
      // No server-initiated stream and no sessions.
      return new Response(null, { status: 405, headers: { Allow: 'POST' } });
    }
    if (request.method !== 'POST') return new Response(null, { status: 405 });
    const scopes = ctx.auth?.scope ?? [];
    if (!scopes.includes('sms:read')) return insufficientScope(ctx.auth, ['sms:read']);
    const userId = ctx.props?.userId;
    if (!userId) return new Response('no user', { status: 403 });

    let body;
    try {
      body = await request.json();
    } catch {
      return Response.json({ jsonrpc: '2.0', id: null, error: { code: -32700, message: 'Parse error' } });
    }
    const opts = { db: env.DB, userId, scopes };
    if (Array.isArray(body)) {
      const out = (await Promise.all(body.map((m) => handleRpc(m, opts)))).filter(Boolean);
      return out.length ? Response.json(out) : new Response(null, { status: 202 });
    }
    const out = await handleRpc(body, opts);
    return out ? Response.json(out) : new Response(null, { status: 202 });
  },
};
