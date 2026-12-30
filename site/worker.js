// grenzi. Webseite: liefert Landingpage, Web-App und den Deals-Proxy aus.
// Der Proxy umgeht CORS: aktionis.ch erlaubt keinen direkten Browser-Abruf.

const UPSTREAM_DEALS = 'https://www.aktionis.ch/deals';

const CORS_HEADERS = {
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET, OPTIONS',
  'access-control-allow-headers': 'content-type, accept',
};

function asset(env, url, path) {
  return env.ASSETS.fetch(new Request(new URL(path, url).toString(), { method: 'GET' }));
}

async function dealsProxy() {
  try {
    const upstream = await fetch(UPSTREAM_DEALS, {
      headers: {
        'User-Agent': 'Mozilla/5.0 (compatible; Grenzi/1.2; +https://grenzi.app)',
        'Accept': 'text/html,application/xhtml+xml',
      },
      cf: { cacheTtl: 600, cacheEverything: true },
    });
    if (!upstream.ok) {
      return new Response(JSON.stringify({ error: 'Aktionis nicht erreichbar' }), {
        status: 502,
        headers: { 'content-type': 'application/json; charset=utf-8', ...CORS_HEADERS },
      });
    }
    const html = await upstream.text();
    return new Response(html, {
      status: 200,
      headers: {
        'content-type': 'text/html; charset=utf-8',
        'cache-control': 'public, max-age=300, s-maxage=600',
        ...CORS_HEADERS,
      },
    });
  } catch (e) {
    return new Response(JSON.stringify({ error: 'Aktionis nicht erreichbar' }), {
      status: 502,
      headers: { 'content-type': 'application/json; charset=utf-8', ...CORS_HEADERS },
    });
  }
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;

    if (path === '/api/deals') {
      if (request.method === 'OPTIONS') {
        return new Response(null, { status: 204, headers: CORS_HEADERS });
      }
      if (request.method !== 'GET' && request.method !== 'HEAD') {
        return new Response('Method Not Allowed', { status: 405, headers: CORS_HEADERS });
      }
      return dealsProxy();
    }

    // Landingpage und Datenschutz
    if (path === '/' || path === '/index.html') return asset(env, url, '/landing.html');
    if (path === '/datenschutz' || path === '/datenschutz/') return asset(env, url, '/privacy.html');

    // Flutter-Web-App unter /app/ (base-href /app/)
    if (path === '/app') {
      return Response.redirect(new URL('/app/', url).toString(), 308);
    }
    if (path === '/app/') return asset(env, url, '/index.html');
    if (path.startsWith('/app/')) {
      const stripped = path.slice(4) || '/';
      return asset(env, url, stripped);
    }

    return env.ASSETS.fetch(request);
  },
};
