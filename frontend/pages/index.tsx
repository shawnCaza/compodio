import Head from 'next/head';
import type { ReactNode } from 'react';
import { useHomeShows } from '../hooks/queries/shows';
import type { Show } from '../hooks/queries/shows';
import { useSuggestions } from '../hooks/useSuggestions';
import ContentSection from '../components/generic/layout/ContentSection/contentSection';
import CardContent from '../components/compodioSpecific/show/showCards/cardContent/CardContent';
import CardCollection from '../components/generic/layout/cardElements/cardCollection/CardCollection';
import { useFavouritesStore } from '../stores/favouritesStore';
import styles from './Home.module.scss';

function ShowRow({ title, shows, loading, error }: {
  title: string;
  shows: Show[];
  loading: boolean;
  error?: ReactNode;
}) {
  return (
    <ContentSection heading={title} tag="h2">
      <div className={styles.row}>
        {shows.length > 0 && <CardCollection cardDataCollection={shows} CardContent={CardContent} singleRow />}
        {loading && shows.length === 0 &&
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
        {error}
      </div>
    </ContentSection>
  );
}

export default function Home() {
  const favouriteIds = useFavouritesStore(state => state.showIds);
  const favouritesHydrated = useFavouritesStore(state => state.isHydrated);
  const home = useHomeShows(favouriteIds, favouritesHydrated);
  const { cards: suggestions, isLoading: suggestionsLoading } = useSuggestions(home.data?.shows);

  const ids = new Set(favouriteIds);
  // Cards already visible on the homepage can move into Favourites on the same click.
  const favouritesById = new Map<string, Show>();
  for (const show of [...suggestions, ...(home.data?.shows ?? []), ...(home.data?.favourites ?? [])]) {
    const id = String(show.id);
    if (ids.has(id)) favouritesById.set(id, show);
  }
  const favourites = Array.from(favouritesById.values()).sort((a, b) =>
    b.newestEpDate.localeCompare(a.newestEpDate) || Number(b.id) - Number(a.id)
  );
  const homeLoading = !home.data && !home.isError;
  const favouritesLoading = !favouritesHydrated || (favouriteIds.length > 0 && homeLoading);
  const favouritesError = favouriteIds.length > favourites.length && home.isError;
  const showFavourites = favourites.length > 0 || favouritesLoading || favouritesError;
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
            <ShowRow
              title="Favourites"
              shows={favourites}
              loading={favouritesLoading}
              error={favouritesError &&
                <p role="status">
                  Could not load favourites. <button type="button" onClick={() => home.refetch()}>Retry</button>
                </p>
              }
            />
          </div>
        }

        {showSuggestions &&
          <ShowRow title="Suggestions" shows={suggestions} loading={suggestionsLoading || homeLoading} />
        }

        <ShowRow
          title="Recently Updated"
          shows={home.data?.shows.slice(0, 15) ?? []}
          loading={homeLoading}
          error={home.isError && !home.data &&
            <p role="status">Could not load shows. <button type="button" onClick={() => home.refetch()}>Retry</button></p>
          }
        />
      </main>
    </>
  );
}
