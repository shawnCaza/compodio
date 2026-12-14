import { useEffect } from 'react';
import { useQuery, useQueryClient } from 'react-query';

export const showsStaleTime = () => 600000;
const responseLifetimes = new WeakMap<Show[], number>();

export interface Show {
  desc: string | null;
  duration: number | null;
  email: string | null;
  ext_link: string | null;
  host: string | null;
  id: string;
  dom_colours: string | null;
  sizes: string | null;
  internal_link: string;
  mp3: string | null;
  latestEpisodeAudioUrl?: string | null;
  newestEpDate: string;
  showName: string;
  slug: string | null;
  source: string;
  tagIds: string | null;
  extFeeds: string | null;
  recommended: string | number;
}

async function fetchShows(view: string, parameter?: string): Promise<Show[]> {
  const params = new URLSearchParams({ view });
  if (parameter !== undefined) params.set(view === 'tag' ? 'tag' : 'slug', parameter);
  const response = await fetch(`${process.env.NEXT_PUBLIC_API_URI}/get_shows.php?${params}`);
  if (!response.ok) throw new Error('Could not load shows');
  const shows: Show[] = await response.json();
  const maxAge = response.headers.get('Cache-Control')?.match(/max-age=(\d+)/i);
  responseLifetimes.set(shows, maxAge ? Number(maxAge[1]) * 1000 : showsStaleTime());
  return shows;
}

export const getShows = () => fetchShows('catalog');

export function useCatalog(enabled = true) {
  const client = useQueryClient();
  const query = useQuery<Show[]>('shows', getShows, { enabled, staleTime: showsStaleTime(), cacheTime: Infinity });
  useEffect(() => {
    if (!query.data) return;
    const lifetime = responseLifetimes.get(query.data) ?? showsStaleTime();
    const delay = Math.max(1000, query.dataUpdatedAt + lifetime - Date.now());
    const timer = window.setTimeout(() => client.invalidateQueries('shows', { exact: true }), delay);
    return () => window.clearTimeout(timer);
  }, [client, query.data, query.dataUpdatedAt]);
  return query;
}

export function useShowsQuery() {
  return useCatalog().data;
}

export function usePageShows(view: 'home' | 'tag' | 'show', parameter?: string, allowCachedCatalog = true) {
  const client = useQueryClient();
  const catalog = useCatalog(false);
  const freshCatalog = allowCachedCatalog && catalog.data && !catalog.isStale ? catalog.data : undefined;
  const scoped = useQuery<Show[]>(['pageShows', view, parameter], () => fetchShows(view, parameter), {
    enabled: !freshCatalog && (view === 'home' || parameter !== undefined),
    staleTime: showsStaleTime(),
    retry: 1,
  });
  useEffect(() => {
    if (!scoped.data) return;
    const lifetime = responseLifetimes.get(scoped.data) ?? showsStaleTime();
    const delay = Math.max(1000, scoped.dataUpdatedAt + lifetime - Date.now());
    const timer = window.setTimeout(() => client.invalidateQueries(['pageShows', view, parameter], { exact: true }), delay);
    return () => window.clearTimeout(timer);
  }, [client, scoped.data, scoped.dataUpdatedAt, view, parameter]);
  const fallback = useCatalog(scoped.isError);
  // Keep the scoped data in place as the background catalog arrives.
  const useScoped = !!scoped.data && (!scoped.isStale || !freshCatalog);
  const data = useScoped ? scoped.data : freshCatalog ?? fallback.data;
  useEffect(() => {
    if (!data) return;
    const timer = window.setTimeout(() => {
      client.prefetchQuery('shows', getShows, { staleTime: showsStaleTime(), cacheTime: Infinity });
    }, 0);
    return () => window.clearTimeout(timer);
  }, [client, data]);
  return { data, isFullCatalog: !useScoped, isLoading: !data && (!scoped.isError || fallback.isLoading), isError: !data && scoped.isError && fallback.isError, retry: () => { scoped.refetch(); fallback.refetch(); } };
}
