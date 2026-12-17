import { Fragment, useState } from 'react';
import Head from 'next/head';
import { useRouter } from 'next/router'
import { dehydrate, QueryClient} from 'react-query';
import { Server, Client } from "react-hydration-provider";

import {GoGlobe, GoLinkExternal} from 'react-icons/go';
import {CiClock2} from 'react-icons/ci';
import {IoPeopleSharp, IoPlaySharp} from 'react-icons/io5';
import {IoTimeSharp} from 'react-icons/io5';

import ShowImgContainer from '../../components/compodioSpecific/show/showPage/ImgContainer/ShowImgContainer';
import { useShowLength } from '../../components/compodioSpecific/show/hooks/useShowLength';
import { recordInteraction } from '../../functions/showInteractions';
import { useSuggestions } from '../../hooks/useSuggestions';
import ContentSection from '../../components/generic/layout/ContentSection/contentSection';
import CardCollection from '../../components/generic/layout/cardElements/cardCollection/CardCollection';
import CardContent from '../../components/compodioSpecific/show/showCards/cardContent/CardContent';
import FeedLinks from '../../components/compodioSpecific/show/podcastFeedLinks/feedLinks/FeedLinks'
import EpDate from '../../components/compodioSpecific/show/epDate/EpDate';
import EpisodeLabel from '../../components/compodioSpecific/show/epDate/EpisodeLabel';
import { useEpisodePlayback } from '../../components/compodioSpecific/show/episodePlayback/EpisodePlayback';
import { ShowEpisode, useShowEpisodes } from '../../hooks/queries/showEpisodes';
import { usePageShows } from '../../hooks/queries/shows';
import { usePlaybackProgressStore } from '../../stores/playbackProgressStore';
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

interface ShowPageProps {
  initialShowName: string | null;
}

export async function getServerSideProps(context: { params?: { slug?: string } }) {
  const slug = context.params?.slug;
  const base = process.env.INTERNAL_API_URI || process.env.NEXT_PUBLIC_API_URI;
  if (slug && base) {
    try {
      const response = await fetch(`${base}/show_alias.php?slug=${encodeURIComponent(slug)}&includeTitle=1`);
      if (!response.ok) throw new Error('Alias lookup failed');
      const show = await response.json();
      if (typeof show?.slug === 'string' && show.slug) {
        return { redirect: { destination: `/shows/${encodeURIComponent(show.slug)}`, permanent: true } };
      }
      if (typeof show?.showName === 'string') return { props: { initialShowName: show.showName.trim() || null } };
    } catch (error) {
      console.error('Could not resolve show alias', error);
    }
  }
  return { props: { initialShowName: null } };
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

function websiteKey(value?: string | null) {
  if (!value) return undefined;
  try {
    const url = new URL(value);
    if (!['http:', 'https:'].includes(url.protocol) || url.username || url.password) return undefined;
    url.searchParams.sort();
    return `${url.host.replace(/^www\./, '')}${url.pathname.replace(/\/+$/, '')}${url.search}`;
  } catch {
    return undefined;
  }
}

function EpisodePlayRow({ episode, showId, showName }: { episode: ShowEpisode; showId: string; showName: string }) {
  const playEpisode = useEpisodePlayback();
  const progress = usePlaybackProgressStore(state => state.episodes[episode.id]);
  const action = progress?.heard ? 'Play again' : progress && progress.position > 0 ? 'Resume' : 'Play';
  const dateId = `episode-date-${episode.id}`;
  const playLabelId = `play-episode-${episode.id}`;

  return (
    <div className={styles.episodePlayRow}>
      <button type="button" aria-labelledby={`${playLabelId} ${dateId}`}
        onClick={() => playEpisode({ ...episode, showId, showName }, progress?.heard)}>
        <IoPlaySharp aria-hidden="true" />
        <span id={playLabelId} className={action === 'Play' ? 'screen-reader-text' : undefined}>{action}</span>
      </button>
      <div>
        <p id={dateId}><EpisodeLabel episode={episode} /></p>
        {episode.publishedAt && (episode.title || episode.broadcastDate) &&
          <p><small>Published <EpDate dtStr={episode.publishedAt} /></small></p>}
      </div>
    </div>
  );
}

function OlderEpisodes({ showId, showName, preview }: {
  showId: string;
  showName: string;
  preview: ReturnType<typeof useShowEpisodes>;
}) {
  const [expanded, setExpanded] = useState(false);
  const archive = useShowEpisodes(showId, true, expanded);
  const latest = preview.data?.episodes[0];
  const episodes = (archive.data?.episodes ?? preview.data?.episodes)
    ?.filter(episode => latest && episode.id !== latest.id);
  const hasMore = preview.data?.hasMore && !archive.data;

  if (episodes?.length === 0) return null;

  return (
    <section className={styles.episodes} aria-labelledby="show-episodes-heading">
      <h2 id="show-episodes-heading">Older episodes</h2>
      {preview.isLoading && <p role="status">Loading episodes…</p>}
      {!episodes && preview.isError &&
        <p role="status">Couldn’t load episodes. <button type="button" onClick={() => preview.refetch()}>Retry</button></p>
      }
      {episodes &&
        <ol className={styles.episodeList}>
          {episodes.map(episode => (
            <li key={episode.id} className={styles.episode}>
              <EpisodePlayRow episode={episode} showId={showId} showName={showName} />
            </li>
          ))}
        </ol>
      }
      {hasMore &&
        <button
          type="button"
          disabled={archive.isFetching}
          onClick={() => expanded ? archive.refetch() : setExpanded(true)}
        >
          {archive.isFetching ? 'Loading episodes…' : 'Show more'}
        </button>
      }
      {hasMore && archive.isError && <p role="status">Couldn’t load more episodes. Try again.</p>}
    </section>
  );
}

export default function ShowPage({ initialShowName }: ShowPageProps) {
  const router = useRouter()
  const querySlug = router.query.slug as string
  const { data: shows, isLoading, isError, retry } = usePageShows('show', querySlug);
  const show = shows?.find(show => show.slug === querySlug);
  const showLength = useShowLength(show?.duration);
  const episodePreview = useShowEpisodes(show?.id ?? '', false, Boolean(show));
  const latestEpisode = episodePreview.data?.episodes[0];
  
  const { cards: suggestions } = useSuggestions(shows, show?.id ?? null);
  const title = <Head><title>{`${show?.showName?.trim() || initialShowName || 'Show'} | compodio`}</title></Head>;
  if (!show) {
    let message = <p>Show not found.</p>;
    if (isLoading) message = <p>Loading show...</p>;
    else if (isError) message = <p>Could not load show. <button onClick={retry}>Retry</button></p>;
    return <>{title}{message}</>;
  }

  const description = show.desc?.replace(/\r\n?/g, '\n').trim();
  const paragraphs = description ? description.split(/\n(?:[^\S\n]*\n)+/) : [];
  const externalLink = show.ext_link?.trim();
  const externalWebsiteKey = websiteKey(externalLink);
  const showWebsite = externalWebsiteKey && externalWebsiteKey !== websiteKey(show.internal_link)
    ? externalLink
    : undefined;

  return (
    <>
    {title}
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

        {latestEpisode &&
          <section className={`${styles.episode} ${styles.latestEpisode}`} aria-labelledby="latest-episode-heading">
            <h2 id="latest-episode-heading">Latest episode</h2>
            <EpisodePlayRow episode={latestEpisode} showId={show.id} showName={show.showName} />
          </section>
        }

        {paragraphs.length > 0 &&
          <div className={styles.desc}>
            {paragraphs.map((paragraph, paragraphIndex) => (
              <p key={paragraphIndex}>
                {paragraph.split('\n').map((line, lineIndex) => (
                  <Fragment key={lineIndex}>
                    {lineIndex > 0 && <br />}
                    {line}
                  </Fragment>
                ))}
              </p>
            ))}
          </div>
        }
        <div className={styles.iconDetailsList}>
          {show.host && <LinkIcon icon={<IoPeopleSharp/>} label='Host' txt={show.host} />}
          
          <LinkIcon icon={<GoGlobe/>} label='Station website' txt={show.source.toUpperCase()} link={show.internal_link} onActivate={() => recordInteraction(show.id, 'station')} />
          {showWebsite && <LinkIcon icon={<GoLinkExternal/>} label='Show website' txt='Web' link={showWebsite} />}
      
          
          {showLength && 
          <LinkIcon icon={<IoTimeSharp/>} label={'Episode Length'} txt={showLength} />
          }
        </div>
        {show.tagIds &&
            <TagsContainer currentTagIds={JSON.parse(show.tagIds)} maxTags={null} rounded_corners={true} />
        }
        <OlderEpisodes key={show.id} showId={show.id} showName={show.showName} preview={episodePreview} />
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
