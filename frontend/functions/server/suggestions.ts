import { createHash, randomBytes } from 'crypto';
import type { NextApiRequest, NextApiResponse } from 'next';

const cookieName = 'compodio_suggestions';

export function suggestionHandler(method: 'GET' | 'POST') {
  return async (req: NextApiRequest, res: NextApiResponse) => {
    res.setHeader('Cache-Control', 'private, no-store');
    if (req.method !== method) {
      res.setHeader('Allow', method);
      return res.status(405).end();
    }
    const secure = process.env.NODE_ENV === 'production';
    if (method === 'POST') {
      const origin = req.headers.origin;
      const expected = `${secure ? 'https' : 'http'}://${req.headers.host}`;
      if (origin !== expected || req.headers['sec-fetch-site'] === 'cross-site') {
        return res.status(403).end();
      }
    }
    const token = req.cookies[cookieName] ?? '';
    const recognized = /^[a-f0-9]{64}$/.test(token);
    const hash = recognized ? createHash('sha256').update(token).digest('hex') : 'anonymous';
    try {
      const base = process.env.INTERNAL_API_URI || process.env.NEXT_PUBLIC_API_URI;
      const url = new URL(`${base}/show_suggestions.php`);
      if (method === 'GET' && req.query.showId !== undefined) {
        if (typeof req.query.showId !== 'string') return res.status(400).end();
        url.searchParams.set('showId', req.query.showId);
      }
      const upstream = await fetch(url, {
        method,
        headers: { 'X-Suggestion-Browser': hash, 'Content-Type': 'application/json' },
        body: method === 'POST' ? JSON.stringify(req.body) : undefined,
        signal: AbortSignal.timeout(8000),
      });
      if (method === 'POST' && (upstream.status === 202 || upstream.status === 204)) {
        const value = recognized ? token : randomBytes(32).toString('hex');
        res.setHeader('Set-Cookie', `${cookieName}=${value}; Path=/api; Max-Age=31536000; HttpOnly; SameSite=Lax${secure ? '; Secure' : ''}`);
      }
      if (method === 'GET' && upstream.ok) return res.status(200).json(await upstream.json());
      return res.status(upstream.status).end();
    } catch {
      return res.status(503).end();
    }
  };
}
