import type { QueryClient } from 'react-query';
import { getTags, tagsStaleTime, type TagMap } from '../hooks/queries/tags';

type Action = 'view' | 'station' | 'subscribe';

let pending: Promise<void> = Promise.resolve();

export function pendingInteractions() {
  return pending;
}

export function recordInteraction(showId: string, action: Action) {
  enqueue(async () => ({ showId, action }));
}

export function recordTagClick(tagId: number) {
  enqueue(async () => ({ action: 'tag', tagId }));
}

export function interactionId() {
  const bytes = crypto.getRandomValues(new Uint8Array(16));
  return Array.from(bytes, byte => byte.toString(16).padStart(2, '0')).join('');
}

export function recordListen(episodeId: string, sessionId: string, seconds: number) {
  enqueue(async () => ({ action: 'listen', episodeId, sessionId, seconds }));
}

function normalizeTag(value: string) {
  return value.trim().replace(/\s+/g, ' ').toLowerCase();
}

export function recordSearch(term: string, client: QueryClient) {
  enqueue(async () => {
    const tags = await client.fetchQuery<TagMap>('tags', getTags, { staleTime: tagsStaleTime() });
    const normalized = normalizeTag(term);
    const match = Object.values(tags).find(tag => normalizeTag(tag.tag) === normalized);
    if (!match) return;
    return { action: 'search', tagId: match.id, submission: interactionId() };
  });
}

function enqueue(payload: () => Promise<object | undefined>) {
  // Let the first write establish the cookie before sending later interactions.
  pending = pending.then(async () => {
    const body = await payload();
    if (!body) return;
    await fetch('/api/show-interactions', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
      keepalive: true,
    });
  }).catch(() => {
    // Tracking is best effort. Links and clipboard actions finish independently.
  });
}
