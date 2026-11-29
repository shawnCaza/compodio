import Head from 'next/head'
import { usePageShows } from '../hooks/queries/shows';
import { useRecommendedShows } from '../hooks/useRecommendedShows';
import { getTags } from '../hooks/queries/tags'; 
import { dehydrate, QueryClient} from 'react-query';
import { Server, Client } from "react-hydration-provider";
import ContentSection from '../components/generic/layout/ContentSection/contentSection';
import CardContent from '../components/compodioSpecific/show/showCards/cardContent/CardContent';
import CardCollection from '../components/generic/layout/cardElements/cardCollection/CardCollection';
 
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

export default function Home() {
  const { data: shows, isLoading, isError, retry } = usePageShows('home');

  // if (!shows ){
  //   return;
  // }

  const recommendedShows = useRecommendedShows(shows);
  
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
        
        {recommendedShows.length > 0 &&
          <ContentSection heading='Recommended' tag='h2'>
            <CardCollection cardDataCollection={recommendedShows} CardContent={CardContent} singleRow={true} />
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
