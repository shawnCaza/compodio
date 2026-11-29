import { useMemo } from 'react';
import { type Show } from './queries/shows';
import { shuffleArray } from '../functions/utility/shuffleArray';

const torontoCalendar = new Intl.DateTimeFormat('en-CA', {
  timeZone: 'America/Toronto', year: 'numeric', month: '2-digit', day: '2-digit',
});

export function useRecommendedShows(shows?: Show[]): Show[] {
  return useMemo(() => {
    if (!shows) return [];
    const parts = Object.fromEntries(torontoCalendar.formatToParts(new Date()).map(({ type, value }) => [type, value]));
    const today = Date.parse(`${parts.year}-${parts.month}-${parts.day}T00:00:00Z`);
    const cutoff = today - 90 * 24 * 60 * 60 * 1000;
    const candidates = shows.filter(show => {
      const day = Date.parse(`${show.newestEpDate?.slice(0, 10)}T00:00:00Z`);
      return Number(show.recommended) === 1 && day >= cutoff && day <= today;
    });
    return shuffleArray(candidates).slice(0, 15);
  }, [shows]);
}
