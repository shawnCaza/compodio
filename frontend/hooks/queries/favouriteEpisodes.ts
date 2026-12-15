import { useInfiniteQuery } from 'react-query';
import type { Show } from './shows';
import type { ShowEpisode } from './showEpisodes';

type EpisodeShow = Pick<Show, 'id' | 'showName' | 'slug' | 'source' | 'duration' | 'dom_colours' | 'sizes'>;
type FavouriteShow = Pick<Show, 'id' | 'showName'>;

export interface FavouriteEpisode extends ShowEpisode {
  show: EpisodeShow;
}

interface EpisodeCursor {
  date: string;
  id: string;
}

export interface FavouriteEpisodePage {
  episodes: FavouriteEpisode[];
  nextCursor: EpisodeCursor | null;
  shows?: FavouriteShow[];
}

export function useFavouriteEpisodePages(favouriteIds: string[], options: {
  showId?: string;
  after?: EpisodeCursor | null;
  enabled: boolean;
}) {
  const ids = favouriteIds.slice().sort().join(',');
  const { showId, after, enabled } = options;

  return useInfiniteQuery(
    ['favouriteEpisodes', ids, showId, after?.date, after?.id],
    async ({ pageParam = after, signal }): Promise<FavouriteEpisodePage> => {
      const body = new URLSearchParams({ favourite_ids: ids });
      if (showId) body.set('show_id', showId);
      if (pageParam) {
        body.set('before_date', pageParam.date);
        body.set('before_id', pageParam.id);
      }
      const response = await fetch(`${process.env.NEXT_PUBLIC_API_URI}/get_favourite_episodes.php`, {
        method: 'POST', body, signal,
      });
      if (!response.ok) throw new Error('Could not load favourite episodes');
      return response.json();
    },
    { enabled: enabled && !!ids, retry: 1, getNextPageParam: lastPage => lastPage.nextCursor ?? undefined }
  );
}
