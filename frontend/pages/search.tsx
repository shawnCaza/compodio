import Head from 'next/head';
import ContentSection from '../components/generic/layout/ContentSection/contentSection';
import CardCollection from '../components/generic/layout/cardElements/cardCollection/CardCollection';
import CardContent from '../components/compodioSpecific/show/showCards/cardContent/CardContent';
import { useCatalog } from '../hooks/queries/shows';
import { getShowSearch } from '../hooks/useShowSearch';
import { useSearchParams } from 'next/navigation';

export default function SearchPage() {
  const searchTerm = useSearchParams().get('s');
  const { data: shows, isLoading, isError, refetch } = useCatalog();
  const title = <Head><title>Search | compodio</title></Head>;
  if (!searchTerm) return title;
  const results = shows ? getShowSearch(shows).search(searchTerm).map(result => result.item) : [];
  return (
    <>
      {title}
      <ContentSection heading={`Searching for: ${searchTerm}`} tag='h1'>
        {isLoading && <p>Loading shows...</p>}
        {isError && <p>Could not load shows. <button onClick={() => refetch()}>Retry</button></p>}
        {shows && (results.length ? <CardCollection cardDataCollection={results} CardContent={CardContent} /> : <p>No shows found.</p>)}
      </ContentSection>
    </>
  );
}
