import Head from 'next/head';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import type { ComponentType, ReactNode } from 'react';
import { useHomeShows } from '../hooks/queries/shows';
import { useFavouriteEpisodePages } from '../hooks/queries/favouriteEpisodes';
import type { FavouriteEpisodePage } from '../hooks/queries/favouriteEpisodes';
import { useSuggestions } from '../hooks/useSuggestions';
import ContentSection from '../components/generic/layout/ContentSection/contentSection';
import FavouriteEpisodeCard from '../components/compodioSpecific/show/favourites/FavouriteEpisodeCard';
import CardContent from '../components/compodioSpecific/show/showCards/cardContent/CardContent';
import CardCollection from '../components/generic/layout/cardElements/cardCollection/CardCollection';
import { useFavouritesStore } from '../stores/favouritesStore';
import { usePlaybackProgressStore } from '../stores/playbackProgressStore';
import styles from './Home.module.scss';

function HomeRow<Card>({ title, cards, cardContent, loading, headingAction, children, episodeRow }: {
  title: string;
  cards: Card[];
  cardContent: ComponentType<{ currentCard: Card }>;
  loading: boolean;
  headingAction?: ReactNode;
  children?: ReactNode;
  episodeRow?: boolean;
}) {
  return (
    <ContentSection heading={title} headingAction={headingAction} tag="h2">
      <div className={episodeRow ? `${styles.row} ${styles.episodeRow}` : styles.row}>
        {cards.length > 0 && <CardCollection cardDataCollection={cards} CardContent={cardContent} singleRow />}
        {loading && cards.length === 0 &&
          <>
            <p className="screen-reader-text" role="status">Loading {title.toLowerCase()}…</p>
            <div className={styles.placeholders} aria-hidden="true">
              <span />
              <span />
              <span />
              <span />
            </div>
          </>
        }
        {children}
      </div>
    </ContentSection>
  );
}

function HomeFavouriteEpisodes({ favouriteIds, firstPage, loading, retry }: {
  favouriteIds: string[];
  firstPage: FavouriteEpisodePage | null;
  loading: boolean;
  retry?: () => void;
}) {
  const history = usePlaybackProgressStore(state => state.episodes);
  const historyReady = usePlaybackProgressStore(state => state.isHydrated);
  const [showHeard, setShowHeard] = useState(false);
  const limit = 20;
  const first = firstPage?.episodes ?? [];
  const after = firstPage?.nextCursor;
  const enoughInFirstPage = first.filter(episode => !history[episode.id]?.heard).length >= limit;
  const pages = useFavouriteEpisodePages(favouriteIds, { after, enabled: historyReady && !!after && !enoughInFirstPage });
  const episodes = [...first, ...(after ? pages.data?.pages.flatMap(page => page.episodes) ?? [] : [])];
  const unheard = episodes.filter(episode => !history[episode.id]?.heard);
  const moreAvailable = !!after && (!pages.data || !!pages.hasNextPage);
  const needsMore = historyReady && unheard.length < limit && moreAvailable;
  const { fetchNextPage, isFetching } = pages;
  const isError = needsMore && pages.isError;

  useEffect(() => {
    if (needsMore && pages.data && !isFetching && !isError) void fetchNextPage();
  }, [needsMore, pages.data, isFetching, isError, fetchNextPage]);

  const waiting = loading || !historyReady || (needsMore && !isError);
  const allHeard = episodes.length > 0 && unheard.length === 0 && !waiting && !retry && !isError;
  const unavailable = !waiting && !retry && !isError && episodes.length === 0;
  const cards = !historyReady ? [] : (allHeard && showHeard ? episodes : unheard).slice(0, limit);

  return (
    <HomeRow title="Latest from Favs" headingAction={<Link href="/favourites">See all</Link>}
      cards={cards} cardContent={FavouriteEpisodeCard} loading={waiting} episodeRow>
      {(retry || isError) &&
        <p role="status">
          Could not load favourite episodes.{' '}
          <button type="button" onClick={retry ?? (() => pages.data ? pages.fetchNextPage() : pages.refetch())}>Retry</button>
        </p>
      }
      {unavailable && <p className={styles.episodeMessage}>No playable episodes are available from your favourites.</p>}
      {allHeard &&
        <div className={showHeard ? styles.episodeTools : styles.episodeMessage}>
          {!showHeard && <p>You’ve heard all available episodes from your favourites. Would you like to see them again?</p>}
          <button type="button" onClick={() => setShowHeard(!showHeard)}>
            {showHeard ? 'Hide heard episodes' : 'Show heard episodes'}
          </button>
        </div>
      }
    </HomeRow>
  );
}

export default function Home() {
  const favouriteIds = useFavouritesStore(state => state.showIds);
  const favouritesHydrated = useFavouritesStore(state => state.isHydrated);
  const home = useHomeShows(favouriteIds, favouritesHydrated);
  const { cards: suggestions, isLoading: suggestionsLoading } = useSuggestions(home.data?.shows);

  const homeLoading = !home.data && !home.isError;
  const favouritesLoading = !favouritesHydrated || (!home.isError && (!home.data || home.isPreviousData));
  const showFavourites = !favouritesHydrated || favouriteIds.length > 0;
  const showSuggestions = suggestions.length > 0 || suggestionsLoading || homeLoading;

  return (
    <>
      <Head>
        <title>compodio</title>
        <meta name="description" content="Podcast feeds for community radio" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <link rel="icon" href="/favicon.ico" />
      </Head>
      <main>
        <ContentSection heading="Putting the Podcast in Community Radio" tag="h1" centered readingWidth>
          <p className="balanced">
            Compodio simplifies access to community radio online. We generate podcast feeds for shows in need, and provide search and categorization features.
          </p>
        </ContentSection>

        {showFavourites &&
          <div className={favouritesHydrated ? undefined : styles.pendingFavourites}>
            <HomeFavouriteEpisodes
              key={favouriteIds.join(',')}
              favouriteIds={favouriteIds}
              firstPage={home.isPreviousData ? null : home.data?.favouriteEpisodes ?? null}
              loading={favouritesLoading}
              retry={home.isError ? () => { void home.refetch(); } : undefined}
            />
          </div>
        }

        {showSuggestions &&
          <HomeRow title="Suggestions" cards={suggestions} cardContent={CardContent} loading={suggestionsLoading || homeLoading} />
        }

        <HomeRow
          title="Recently Updated"
          cards={home.data?.shows.slice(0, 15) ?? []}
          cardContent={CardContent}
          loading={homeLoading}
        >
          {home.isError && !home.data &&
            <p role="status">Could not load shows. <button type="button" onClick={() => home.refetch()}>Retry</button></p>
          }
        </HomeRow>
      </main>
    </>
  );
}
