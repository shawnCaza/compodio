import Head from 'next/head'
import { useRouter } from 'next/router'
import { dehydrate, QueryClient} from 'react-query';
import ContentSection from '../../components/generic/layout/ContentSection/contentSection';
import CardCollection from '../../components/generic/layout/cardElements/cardCollection/CardCollection';
import CardContent from '../../components/compodioSpecific/show/showCards/cardContent/CardContent';
import { usePageShows } from '../../hooks/queries/shows';
import { useTagsQuery } from '../../hooks/queries/tags';

export default function TagPage() {
  const router = useRouter();
  const queryTag = router.query.tag as string | undefined;
  const tags = useTagsQuery();
  const { data, isFullCatalog, isLoading, isError, retry } = usePageShows('tag', queryTag, !!tags);
  const pageTag = Object.values(tags ?? {}).find(tag => tag.tag === queryTag);
  // Scoped responses already contain only shows for this tag. A warm catalog needs filtering.
  const tagShows = isFullCatalog
    ? data && tags ? data.filter(show => pageTag && show.tagIds && JSON.parse(show.tagIds).includes(pageTag.id)) : undefined
    : data;

  return (
    <>
      <Head>
        <title>{queryTag ? `#${queryTag} | compodio` : 'Tags | compodio'}</title>
        <meta name="description" content="Community Radio Podcasts tagged with {pageTag.tag}" />

      </Head>
      <main>
        <ContentSection heading={`Tag: #${queryTag ?? ''}`} tag='h1'>
            {(isLoading || (!!data && isFullCatalog && !tags)) && <p>Loading shows...</p>}
            {isError && <p>Could not load shows. <button onClick={retry}>Retry</button></p>}
            {tagShows && tagShows.length > 0 &&
              <CardCollection cardDataCollection={tagShows} CardContent={CardContent} />         
            }
             {!isLoading && !isError && tagShows?.length === 0 &&
              <p>No shows found for this tag</p>
            }

        </ContentSection>    
      </main>
    </>
  )
}
