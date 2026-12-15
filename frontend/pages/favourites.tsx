import Head from 'next/head';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import FavouriteEpisodeCard from '../components/compodioSpecific/show/favourites/FavouriteEpisodeCard';
import ContentSection from '../components/generic/layout/ContentSection/contentSection';
import CardCollection from '../components/generic/layout/cardElements/cardCollection/CardCollection';
import { useFavouriteEpisodePages } from '../hooks/queries/favouriteEpisodes';
import type { FavouriteEpisodePage } from '../hooks/queries/favouriteEpisodes';
import { useFavouritesStore } from '../stores/favouritesStore';
import { usePlaybackProgressStore } from '../stores/playbackProgressStore';
import styles from './Favourites.module.scss';

type ListeningFilter = 'all' | 'unplayed' | 'in-progress' | 'heard';

export default function Favourites() {
  const favouriteIds = useFavouritesStore(state => state.showIds);
  const favouritesReady = useFavouritesStore(state => state.isHydrated);
  const history = usePlaybackProgressStore(state => state.episodes);
  const historyReady = usePlaybackProgressStore(state => state.isHydrated);
  const [showId, setShowId] = useState('');
  const [listening, setListening] = useState<ListeningFilter>('all');
  const [showOptions, setShowOptions] = useState<NonNullable<FavouriteEpisodePage['shows']>>([]);
  const selectedShow = favouriteIds.includes(showId) ? showId : '';
  const query = useFavouriteEpisodePages(favouriteIds, { showId: selectedShow, enabled: favouritesReady });
  const returnedShows = query.data?.pages[0]?.shows;

  useEffect(() => {
    if (returnedShows) setShowOptions(returnedShows);
  }, [returnedShows]);

  const episodes = (query.data?.pages.flatMap(page => page.episodes) ?? []).filter(episode => {
    const progress = history[episode.id];
    if (listening === 'heard') return progress?.heard === true;
    if (listening === 'in-progress') return !!progress && !progress.heard && progress.position > 0;
    if (listening === 'unplayed') return !progress?.heard && !progress?.position;
    return true;
  });
  const ready = favouritesReady && historyReady;
  const isEmpty = ready && favouriteIds.length === 0;
  const loading = !ready || (query.isLoading && !isEmpty);

  return (
    <>
      <Head><title>Favourite episodes | compodio</title></Head>
      <main>
        <ContentSection heading="Favourite episodes" tag="h1">
          {isEmpty &&
            <p>Save a show to see its episodes here. <Link href="/">Browse shows</Link></p>
          }
          {favouriteIds.length > 0 &&
            <div className={styles.filters}>
              <label>
                Show
                <select value={selectedShow} onChange={event => setShowId(event.target.value)}>
                  <option value="">All favourite shows</option>
                  {(returnedShows ?? showOptions).filter(show => favouriteIds.includes(String(show.id))).map(show =>
                    <option key={show.id} value={show.id}>{show.showName}</option>
                  )}
                </select>
              </label>
              <label>
                Listening status
                <select value={listening} onChange={event => setListening(event.target.value as ListeningFilter)}>
                  <option value="all">All episodes</option>
                  <option value="unplayed">Unplayed</option>
                  <option value="in-progress">In progress</option>
                  <option value="heard">Played</option>
                </select>
              </label>
            </div>
          }
          {loading && <p role="status">Loading favourite episodes…</p>}
          {!loading && episodes.length > 0 &&
            <CardCollection cardDataCollection={episodes} CardContent={FavouriteEpisodeCard} />
          }
          {!isEmpty && !loading && !query.isError && episodes.length === 0 &&
            <p role="status">{query.hasNextPage ? 'No matching episodes in the results loaded so far.' : 'No matching episodes.'}</p>
          }
          {query.isError &&
            <p role="status">
              Could not load favourite episodes.{' '}
              <button type="button" onClick={() => query.data ? query.fetchNextPage() : query.refetch()}>Retry</button>
            </p>
          }
          {query.hasNextPage && !query.isError &&
            <button className={styles.loadMore} type="button" disabled={query.isFetching}
              onClick={() => query.fetchNextPage()}>
              {query.isFetchingNextPage ? 'Loading more…' : 'Load more'}
            </button>
          }
        </ContentSection>
      </main>
    </>
  );
}
