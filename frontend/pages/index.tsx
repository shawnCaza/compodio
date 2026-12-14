import Head from 'next/head'
import { useCatalog, usePageShows } from '../hooks/queries/shows';
import { useSuggestions } from '../hooks/useSuggestions';
import { getTags } from '../hooks/queries/tags'; 
import { dehydrate, QueryClient} from 'react-query';
import { Server, Client } from "react-hydration-provider";
import ContentSection from '../components/generic/layout/ContentSection/contentSection';
import CardContent from '../components/compodioSpecific/show/showCards/cardContent/CardContent';
import CardCollection from '../components/generic/layout/cardElements/cardCollection/CardCollection';
import { useFavouritesStore } from '../stores/favouritesStore';
 
// export async function getServerSideProps() {
//   const queryClient = new QueryClient();

//   await Promise.all([
//     queryClient.prefetchQuery('tags', getTags),
//     queryClient.prefetchQuery('shows', getShows)
//   ]);

//   return {
//     props: {
//       dehydratedState: dehydrate(queryClient),
//     },
//   }
// }

function FavouritesSection({ showIds }: { showIds: string[] }) {
  const catalog = useCatalog();
  const ids = new Set(showIds);
  // The catalogue is ordered by latest episode date, newest first.
  const favourites = catalog.data?.filter(show => ids.has(String(show.id)));

  if (favourites?.length === 0) return null;

  return (
    <ContentSection heading="Favourites" tag="h2">
      {catalog.isLoading && <p role="status">Loading favourites…</p>}
      {!favourites && catalog.isError &&
        <p role="status">Could not load favourites. <button type="button" onClick={() => catalog.refetch()}>Retry</button></p>
      }
      {favourites &&
        <CardCollection cardDataCollection={favourites} CardContent={CardContent} singleRow={true} />
      }
    </ContentSection>
  );
}

export default function Home() {
  const { data: shows, isLoading, isError, retry } = usePageShows('home');
  const favouriteIds = useFavouritesStore(state => state.showIds);

  // if (!shows ){
  //   return;
  // }

  const suggestions = useSuggestions(shows);
  
  return (
    <>
      <Head>
        <title>compodio</title>
        <meta name="description" content="Podcast feeds for community radio" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <link rel="icon" href="/favicon.ico" />
      </Head>
      <main>
      <ContentSection heading={'Putting the Podcast in Community Radio'} tag='h1' centered={true} readingWidth={true}>
            
            <p className='balanced'>
              Compodio simplifies access to community radio online. We generate podcast feeds for shows in need, and provide search and categorization features.
            </p>         
          
        </ContentSection> 

        {favouriteIds.length > 0 && <FavouritesSection showIds={favouriteIds} />}
        
        {suggestions.length > 0 &&
          <ContentSection heading='Suggestions' tag='h2'>
            <CardCollection cardDataCollection={suggestions} CardContent={CardContent} singleRow={true} />
          </ContentSection>
        }

        <ContentSection heading={'Recently Updated'} tag='h2'>
            {isLoading && <p>Loading shows...</p>}
            {isError && <p>Could not load shows. <button onClick={retry}>Retry</button></p>}
            <>
              {shows && 
                <CardCollection cardDataCollection={shows.slice(0,15)}  CardContent={CardContent}  singleRow={true}/>         
              }
            </>
        </ContentSection>    
      </main>
    </>
  )
}
