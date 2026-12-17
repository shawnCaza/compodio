import { useQuery } from 'react-query';

export interface ShowEpisode {
  id: string;
  date: string;
  title?: string | null;
  broadcastDate?: string | null;
  publishedAt?: string | null;
  audioUrl: string;
}

interface ShowEpisodesResponse {
  episodes: ShowEpisode[];
  hasMore: boolean;
}

export function useShowEpisodes(showId: string, all = false, enabled = true) {
  return useQuery<ShowEpisodesResponse>(['showEpisodes', showId, all], async () => {
    const params = new URLSearchParams({ showId });
    if (all) params.set('all', '1');
    const response = await fetch(`${process.env.NEXT_PUBLIC_API_URI}/get_show_episodes.php?${params}`);
    if (!response.ok) throw new Error('Could not load episodes');
    return response.json();
  }, { enabled, retry: 1 });
}
