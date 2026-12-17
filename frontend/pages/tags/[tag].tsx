import Head from 'next/head'
import { useRouter } from 'next/router'
import ContentSection from '../../components/generic/layout/ContentSection/contentSection';
import CardCollection from '../../components/generic/layout/cardElements/cardCollection/CardCollection';
import CardContent from '../../components/compodioSpecific/show/showCards/cardContent/CardContent';
import { usePageShows } from '../../hooks/queries/shows';
import { useTagCatalog } from '../../hooks/queries/tags';
import { resolveTag } from '../../functions/tagUrls';

export default function TagPage() {
  const router = useRouter();
  const queryTag = router.query.tag as string | undefined;
  const catalog = useTagCatalog();
  const pageTag = catalog.data && queryTag ? resolveTag(catalog.data, queryTag) : undefined;
  const tagName = pageTag?.tag ?? queryTag;
  const { data, isFullCatalog, isLoading, isError, retry } = usePageShows('tag', pageTag?.tag, !!pageTag);
  const tagsUnavailable = catalog.isError && !catalog.data;
  const missingTag = router.isReady && !!catalog.data && !pageTag;
  // Scoped responses already contain only shows for this tag. A warm catalog needs filtering.
  const tagShows = isFullCatalog
    ? data && pageTag ? data.filter(show => show.tagIds && JSON.parse(show.tagIds).includes(pageTag.id)) : undefined
    : data;

  return (
    <>
      <Head>
        <title>{tagName ? `#${tagName} | compodio` : 'Tags | compodio'}</title>
        <meta name="description" content={`Community Radio Podcasts tagged with ${tagName ?? ''}`} />

      </Head>
      <main>
        <ContentSection heading={`Tag: #${tagName ?? ''}`} tag='h1'>
            {!missingTag && !tagsUnavailable && isLoading && <p>Loading shows...</p>}
            {tagsUnavailable && <p>Could not load tags. <button onClick={() => catalog.refetch()}>Retry</button></p>}
            {missingTag && <p>No shows found for this tag</p>}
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
