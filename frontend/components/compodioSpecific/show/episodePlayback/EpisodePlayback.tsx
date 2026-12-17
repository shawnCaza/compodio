import { createContext, useCallback, useContext, useEffect, useRef, useState } from 'react';
import type { ReactNode } from 'react';
import { IoCloseSharp } from 'react-icons/io5';
import type { ShowEpisode } from '../../../../hooks/queries/showEpisodes';
import { usePlaybackProgressStore } from '../../../../stores/playbackProgressStore';
import EpisodeLabel from '../epDate/EpisodeLabel';
import FavouriteButton from '../favourites/FavouriteButton';
import styles from './EpisodePlayback.module.scss';

type PlaybackEpisode = ShowEpisode & { showId: string; showName: string };
type PlayEpisode = (episode: PlaybackEpisode, restart?: boolean) => void;

const EpisodePlaybackContext = createContext<PlayEpisode>(() => {});
const checkpointInterval = 30_000;

function recordingDuration(audio: HTMLAudioElement) {
  return Number.isFinite(audio.duration) && audio.duration > 0 ? audio.duration : null;
}

export function useEpisodePlayback() {
  return useContext(EpisodePlaybackContext);
}

export function EpisodePlayback({ children }: { children: ReactNode }) {
  const audioRef = useRef<HTMLAudioElement>(null);
  const tracking = useRef<{ id: string; hasPlayed: boolean; checkpoint: number } | null>(null);
  const playRequest = useRef(0);
  const [episode, setEpisode] = useState<PlaybackEpisode | null>(null);
  const [playbackFailed, setPlaybackFailed] = useState(false);

  const savePosition = useCallback((heard = false) => {
    const session = tracking.current;
    const audio = audioRef.current;
    if (!audio || !session?.hasPlayed || audio.error || audio.seeking || (audio.ended && !heard)) return;

    session.checkpoint = performance.now();
    usePlaybackProgressStore.getState().save(session.id, {
      position: audio.currentTime,
      duration: recordingDuration(audio),
      heard,
    });
  }, []);

  useEffect(() => {
    const { hydrate, syncFromStorage } = usePlaybackProgressStore.getState();
    hydrate();
    const onPageHide = () => savePosition();
    const onVisibilityChange = () => {
      if (document.visibilityState === 'hidden') savePosition();
    };
    window.addEventListener('storage', syncFromStorage);
    window.addEventListener('pagehide', onPageHide);
    document.addEventListener('visibilitychange', onVisibilityChange);
    return () => {
      window.removeEventListener('storage', syncFromStorage);
      window.removeEventListener('pagehide', onPageHide);
      document.removeEventListener('visibilitychange', onVisibilityChange);
    };
  }, [savePosition]);

  function playEpisode(nextEpisode: PlaybackEpisode, restart = false) {
    const audio = audioRef.current;
    if (!audio) return;

    const request = ++playRequest.current;
    const changed = tracking.current?.id !== nextEpisode.id || audio.getAttribute('src') !== nextEpisode.audioUrl;
    const reload = playbackFailed || !!audio.error;
    setEpisode(nextEpisode);
    setPlaybackFailed(false);

    if (changed || reload) {
      savePosition();
      tracking.current = { id: nextEpisode.id, hasPlayed: false, checkpoint: performance.now() };
      if (changed) audio.src = nextEpisode.audioUrl;
      else audio.load();

      const store = usePlaybackProgressStore.getState();
      store.hydrate();
      const saved = usePlaybackProgressStore.getState().episodes[nextEpisode.id];
      if (!restart && saved && saved.position > 0) {
        // Before metadata arrives, currentTime sets the requested initial playback position.
        audio.currentTime = saved.position;
      }
    } else if (restart || audio.ended) {
      audio.currentTime = 0;
    }

    audio.play().catch(error => {
      if (error.name !== 'AbortError' && playRequest.current === request) {
        setPlaybackFailed(true);
      }
    });
  }

  function closePlayer() {
    savePosition();
    tracking.current = null;
    playRequest.current++;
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
              <span id="playing-episode-date"><EpisodeLabel episode={episode} /></span>
            </div>
          }
          <audio
            ref={audioRef}
            aria-labelledby={episode ? 'playing-show-name playing-episode-date' : undefined}
            controls
            preload="none"
            onLoadedMetadata={event => {
              const session = tracking.current;
              const duration = recordingDuration(event.currentTarget);
              if (session && duration !== null) usePlaybackProgressStore.getState().save(session.id, { duration });
            }}
            onError={() => {
              if (tracking.current) setPlaybackFailed(true);
            }}
            onPlaying={() => {
              const session = tracking.current;
              if (session && !session.hasPlayed) {
                session.hasPlayed = true;
                session.checkpoint = performance.now();
              }
              setPlaybackFailed(false);
            }}
            onTimeUpdate={event => {
              const session = tracking.current;
              if (session && !event.currentTarget.paused
                && performance.now() - session.checkpoint >= checkpointInterval) savePosition();
            }}
            onPause={() => savePosition()}
            onSeeked={() => savePosition()}
            onEnded={event => {
              if (event.currentTarget.ended) savePosition(true);
            }}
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
