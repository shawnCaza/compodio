import { useEffect, useMemo, useState } from 'react';
import { type Show } from './queries/shows';
import { shuffleArray } from '../functions/utility/shuffleArray';
import { pendingInteractions, recordInteraction } from '../functions/showInteractions';

const torontoCalendar = new Intl.DateTimeFormat('en-CA', {
  timeZone: 'America/Toronto', year: 'numeric', month: '2-digit', day: '2-digit',
});

export function useSuggestions(shows?: Show[], current?: string | null) {
  const [result, setResult] = useState<{ current?: string | null; cards?: Show[] }>();
  useEffect(() => {
    if (current === null) return; // The show route is still resolving its canonical ID.
    const controller = new AbortController();
    let started = false;
    const load = async () => {
      if (started || document.visibilityState !== 'visible') return;
      started = true;
      if (current) recordInteraction(current, 'view');
      await pendingInteractions();
      if (controller.signal.aborted) return;
      try {
        const query = current ? `?showId=${encodeURIComponent(current)}` : '';
        const response = await fetch('/api/suggestions' + query, { signal: controller.signal });
        if (!response.ok) throw new Error();
        const cards: Show[] = await response.json();
        if (!controller.signal.aborted) setResult({ current, cards });
      } catch {
        if (!controller.signal.aborted) setResult({ current });
      }
    };
    // Defer until after mount so a discarded Strict Mode effect cannot record a view.
    void Promise.resolve().then(() => { if (!controller.signal.aborted) void load(); });
    document.addEventListener('visibilitychange', load);
    return () => {
      controller.abort();
      document.removeEventListener('visibilitychange', load);
    };
  }, [current]);
  const fallback = useMemo(() => {
    if (!shows) return [];
    const parts = Object.fromEntries(torontoCalendar.formatToParts(new Date()).map(({ type, value }) => [type, value]));
    const today = Date.parse(`${parts.year}-${parts.month}-${parts.day}T00:00:00Z`);
    const cutoff = today - 90 * 24 * 60 * 60 * 1000;
    const candidates = shows.filter(show => {
      const day = Date.parse(`${show.newestEpDate?.slice(0, 10)}T00:00:00Z`);
      return show.id !== current && !!show.slug && Number(show.recommended) === 1 && day >= cutoff && day <= today;
    });
    return shuffleArray(candidates).slice(0, 15);
  }, [shows, current]);
  const settled = result !== undefined && result.current === current;
  return { cards: (settled && result.cards) || fallback, isLoading: !settled };
}
