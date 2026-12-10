import { useRouter } from 'next/router'
import { dehydrate, QueryClient} from 'react-query';
import { Server, Client } from "react-hydration-provider";

import {GoGlobe} from 'react-icons/go';
import {CiClock2} from 'react-icons/ci';
import {IoPeopleSharp} from 'react-icons/io5';
import {IoTimeSharp} from 'react-icons/io5';

import ShowImgContainer from '../../components/compodioSpecific/show/showPage/ImgContainer/ShowImgContainer';
import { useShowLength } from '../../components/compodioSpecific/show/hooks/useShowLength';
import { recordInteraction } from '../../functions/showInteractions';
import { useSuggestions } from '../../hooks/useSuggestions';
import ContentSection from '../../components/generic/layout/ContentSection/contentSection';
import CardCollection from '../../components/generic/layout/cardElements/cardCollection/CardCollection';
import CardContent from '../../components/compodioSpecific/show/showCards/cardContent/CardContent';
import FeedLinks from '../../components/compodioSpecific/show/podcastFeedLinks/feedLinks/FeedLinks'
import { usePageShows } from '../../hooks/queries/shows';
import TagsContainer from '../../components/generic/layout/cardElements/TagsContainer/TagsContainer';

import styles from './showsPage.module.scss'



// export async function getServerSideProps() {
//     const queryClient = new QueryClient();

//     await Promise.all([
//       queryClient.prefetchQuery('tags', getTags),
//       queryClient.prefetchQuery('shows', getShows)
//     ]);
  
//     return {
//       props: {
//         dehydratedState: dehydrate(queryClient),
//       },
//     }
//   }

export async function getServerSideProps(context: { params?: { slug?: string } }) {
  const slug = context.params?.slug;
  const base = process.env.INTERNAL_API_URI || process.env.NEXT_PUBLIC_API_URI;
  if (slug && base) {
    try {
      const response = await fetch(`${base}/show_alias.php?slug=${encodeURIComponent(slug)}`);
      if (!response.ok) throw new Error('Alias lookup failed');
      const alias = await response.json();
      if (alias?.slug) return { redirect: { destination: `/shows/${encodeURIComponent(alias.slug)}`, permanent: true } };
    } catch (error) {
      console.error('Could not resolve show alias', error);
    }
  }
  return { props: {} };
}


interface LinkIconProps {
  icon: React.ReactNode;
  label: string;
  txt: string;
  link?: string;
  onActivate?: () => void;
}

function LinkIcon({icon, label, txt, link=undefined, onActivate }:LinkIconProps){
  return (
    <div className={styles.iconAndTextContainer}>
      
          <span className={styles.linkIcon} role='presentation'>{icon}</span>
          <span className='screen-reader-text'>{label}:</span> 
          {link && <a onClick={onActivate}
            onAuxClick={event => { if (event.button === 1) onActivate?.(); }}
            className={styles.iconTxt} href={link} target='_blank' rel="noreferrer">{txt}</a> }
          {!link && <span className={styles.iconTxt}>{txt}</span>}
         
    </div>
  )
}

export default function ShowPage() {
  const router = useRouter()
  const querySlug = router.query.slug as string
  const { data: shows, isLoading, isError, retry } = usePageShows('show', querySlug);
  const show = shows?.find(show => show.slug === querySlug);
  const showLength = useShowLength(show?.duration);
  // wrap show.desc in paragraph tags if not already present
  const htmlDesc = show?.desc && show.desc.match(/^<p>/) ? show.desc : `<p>${show?.desc}</p>`;
  
  const suggestions = useSuggestions(shows, show?.id ?? null);
  if (!show){
    if (isLoading) return <p>Loading show...</p>;
    if (isError) return <p>Could not load show. <button onClick={retry}>Retry</button></p>;
    return <p>Show not found.</p>;
  }

  return (
    <>
    <div className={styles.detailAndImageWrapper}>

      <div className={styles.showImgWrapper}>
          <ShowImgContainer show={show} />
      </div> 

      <div className={styles.showDetails}>
        
        <h1>{show.showName}</h1>
        
        <ContentSection heading='Subscribe:' tag='h5' centered={true} spacing='tight'>
            <FeedLinks
              showId={show.id}
              slug={show.slug}
              showName={show.showName}
              extFeeds={show.extFeeds}
            />
        </ContentSection>
        

        {show.desc &&

          <div className={styles.desc} dangerouslySetInnerHTML={{__html:htmlDesc}}  />
        }
        <div className={`${styles.iconDetailsList}${!show.desc ? ` ${styles.noDescription}` : ''}`}>
          {/* <LinkIcon icon={<IoCalendarClearSharp/>} label='Latest Episode' txt={<EpDate dtStr={show.newestEpDate}/>} /> */}
          
          
          {show.host && <LinkIcon icon={<IoPeopleSharp/>} label='Host' txt={show.host} />}
          
          <LinkIcon icon={<GoGlobe/>} label='Website' txt={`${show.source.toUpperCase()}`} link={show.internal_link} onActivate={() => recordInteraction(show.id, 'station')} />
      
          
          {showLength && 
          <LinkIcon icon={<IoTimeSharp/>} label={'Episode Length'} txt={showLength} />
          }
        </div>
        {show.tagIds &&
            <TagsContainer currentTagIds={JSON.parse(show.tagIds)} maxTags={null} rounded_corners={true} />
        }
      </div>



    </div>
    {suggestions.length > 0 &&
      <ContentSection heading='You might also like' tag='h2'>
        <CardCollection cardDataCollection={suggestions} CardContent={CardContent} singleRow={true} />
      </ContentSection>
    }
    </>
  )
}
