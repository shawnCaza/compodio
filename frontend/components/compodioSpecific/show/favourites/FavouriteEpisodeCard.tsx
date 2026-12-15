import Link from 'next/link';
import { IoPlaySharp } from 'react-icons/io5';
import type { FavouriteEpisode } from '../../../../hooks/queries/favouriteEpisodes';
import { usePlaybackProgressStore } from '../../../../stores/playbackProgressStore';
import Heading from '../../../generic/layout/cardElements/heading/Heading';
import GradientBg from '../../../generic/commonElements/GradientBg';
import CardImgContainer from '../showCards/ImgContainer/CardImgContainer';
import EpDate from '../epDate/EpDate';
import { useEpisodePlayback } from '../episodePlayback/EpisodePlayback';
import styles from './FavouriteEpisodeCard.module.scss';

function formatLength(seconds: number, measured: boolean) {
  if (measured) {
    const total = Math.floor(seconds);
    const hours = Math.floor(total / 3600);
    const minutes = Math.floor(total / 60) % 60;
    const remainder = String(total % 60).padStart(2, '0');
    return hours ? `${hours}:${String(minutes).padStart(2, '0')}:${remainder}` : `${minutes}:${remainder}`;
  }
  const minutes = Math.max(1, Math.round(seconds / 60));
  const hours = Math.floor(minutes / 60);
  const remainder = minutes % 60;
  if (!hours) return `${minutes} min`;
  return remainder ? `${hours} hr ${remainder} min` : `${hours} hr`;
}

export default function FavouriteEpisodeCard({ currentCard: episode }: { currentCard: FavouriteEpisode }) {
  const progress = usePlaybackProgressStore(state => state.episodes[episode.id]);
  const playEpisode = useEpisodePlayback();
  const { show } = episode;
  const showUrl = show.slug ? `/shows/${show.slug}` : null;
  const length = progress?.duration ?? show.duration;
  const position = progress?.position ?? 0;
  const action = progress?.heard ? 'Play again' : position > 0 ? 'Resume' : 'Play';
  const percentage = !progress?.heard && progress?.duration && position > 0
    ? Math.min(100, position / progress.duration * 100)
    : null;

  return (
    <div className={styles.card}>
      <Heading>
        <div className={styles.date}><EpDate dtStr={episode.date} /></div>
        <h3 className={styles.title}>{showUrl ? <Link href={showUrl}>{show.showName}</Link> : show.showName}</h3>
      </Heading>
      <GradientBg colours={show.dom_colours}>
        {showUrl &&
          <Link href={showUrl} className={styles.artwork} aria-label={`Go to ${show.showName}`}>
            <CardImgContainer show={show} />
          </Link>
        }
        {!showUrl && <div className={styles.artwork} />}
      </GradientBg>
      <div className={styles.controls}>
        <button type="button" onClick={() => playEpisode({ ...episode, showId: show.id, showName: show.showName }, progress?.heard)}>
          <IoPlaySharp aria-hidden="true" /> {action}
          <span className="screen-reader-text"> {show.showName}, <EpDate dtStr={episode.date} /></span>
        </button>
        {length !== null && length > 0 &&
          <span>{formatLength(length, !!progress?.duration)}</span>
        }
      </div>
      <div className={styles.progressEdge}>
        {percentage !== null &&
          <progress aria-label="Episode played" value={percentage} max={100} />
        }
      </div>
    </div>
  );
}
