import type { ShowEpisode } from '../../../../hooks/queries/showEpisodes';
import EpDate from './EpDate';

export default function EpisodeLabel({ episode }: { episode: ShowEpisode }) {
  if (episode.title) return <>{episode.title}</>;
  if (episode.broadcastDate) {
    return <><span className="screen-reader-text">Aired </span><EpDate dtStr={episode.broadcastDate} /></>;
  }
  return <EpDate dtStr={episode.publishedAt ?? episode.date} />;
}
