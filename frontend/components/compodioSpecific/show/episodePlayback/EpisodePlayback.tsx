import { createContext, useContext, useRef, useState } from 'react';
import type { ReactNode } from 'react';
import { IoCloseSharp } from 'react-icons/io5';
import type { ShowEpisode } from '../../../../hooks/queries/showEpisodes';
import EpDate from '../epDate/EpDate';
import FavouriteButton from '../favourites/FavouriteButton';
import styles from './EpisodePlayback.module.scss';

type PlaybackEpisode = ShowEpisode & { showId: string; showName: string };
type PlayEpisode = (episode: PlaybackEpisode) => void;

const EpisodePlaybackContext = createContext<PlayEpisode>(() => {});

export function useEpisodePlayback() {
  return useContext(EpisodePlaybackContext);
}

export function EpisodePlayback({ children }: { children: ReactNode }) {
  const audioRef = useRef<HTMLAudioElement>(null);
  const [episode, setEpisode] = useState<PlaybackEpisode | null>(null);
  const [playbackFailed, setPlaybackFailed] = useState(false);

  function playEpisode(nextEpisode: PlaybackEpisode) {
    const audio = audioRef.current;
    if (!audio) return;

    setEpisode(nextEpisode);
    setPlaybackFailed(false);
    if (episode?.id !== nextEpisode.id || audio.getAttribute('src') !== nextEpisode.audioUrl) {
      audio.src = nextEpisode.audioUrl;
    } else if (playbackFailed || audio.error) {
      audio.load();
    }
    audio.play().catch(error => {
      if (error.name !== 'AbortError' && audio.getAttribute('src') === nextEpisode.audioUrl) {
        setPlaybackFailed(true);
      }
    });
  }

  function closePlayer() {
    const audio = audioRef.current;
    if (audio) {
      audio.pause();
      audio.removeAttribute('src');
      audio.load();
    }
    setEpisode(null);
    setPlaybackFailed(false);
  }

  return (
    <EpisodePlaybackContext.Provider value={playEpisode}>
      {children}
      <footer className={styles.player} hidden={!episode} aria-label="Episode player">
        <div className={styles.controls}>
          {episode &&
            <div className={styles.recording}>
              <div className={styles.recordingTitle}>
                <strong id="playing-show-name">{episode.showName}</strong>
                <FavouriteButton showId={episode.showId} showName={episode.showName} />
              </div>
              <span id="playing-episode-date"><EpDate dtStr={episode.date} /></span>
            </div>
          }
          <audio
            ref={audioRef}
            aria-labelledby={episode ? 'playing-show-name playing-episode-date' : undefined}
            controls
            preload="none"
            onError={() => setPlaybackFailed(true)}
            onPlaying={() => setPlaybackFailed(false)}
          />
          <button type="button" onClick={closePlayer} aria-label="Close episode player">
            <IoCloseSharp aria-hidden="true" />
          </button>
          {episode && playbackFailed &&
            <div className={styles.error}>
              <p role="status">This recording couldn’t play here.</p>
              <button type="button" onClick={() => playEpisode(episode)}>Retry</button>
            </div>
          }
        </div>
      </footer>
    </EpisodePlaybackContext.Provider>
  );
}
