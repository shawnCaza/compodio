import { createContext, useCallback, useContext, useEffect, useRef, useState } from 'react';
import type { ReactNode } from 'react';
import { IoCloseSharp } from 'react-icons/io5';
import type { ShowEpisode } from '../../../../hooks/queries/showEpisodes';
import { trackPlaybackEvent } from '../../../../functions/googleAnalytics';
import { interactionId, recordListen } from '../../../../functions/showInteractions';
import { usePlaybackProgressStore } from '../../../../stores/playbackProgressStore';
import EpisodeLabel from '../epDate/EpisodeLabel';
import FavouriteButton from '../favourites/FavouriteButton';
import styles from './EpisodePlayback.module.scss';

type PlaybackEpisode = ShowEpisode & { showId: string; showName: string };
type PlayEpisode = (episode: PlaybackEpisode, restart?: boolean) => void;
type PlaybackStatus = 'loading' | 'started' | 'failed';

const EpisodePlaybackContext = createContext<PlayEpisode>(() => {});
const checkpointInterval = 30_000;

type PlaybackSession = {
  id: string;
  showId: string;
  hasPlayed: boolean;
  checkpoint: number;
  listenId?: string;
  listened: number;
  reported: number;
  sample?: { time: number; position: number; rate: number };
};

function playbackSample(audio: HTMLAudioElement) {
  return { time: performance.now(), position: audio.currentTime, rate: audio.playbackRate };
}

function sampleListening(session: PlaybackSession, audio: HTMLAudioElement) {
  const previous = session.sample;
  if (!previous || audio.seeking) return;
  const current = playbackSample(audio);
  session.sample = current;
  const elapsed = (current.time - previous.time) / 1000;
  const progress = (current.position - previous.position) / previous.rate;
  // Count wall time backed by playback progress. Buffering and jumps add no listening time.
  if (previous.rate > 0 && progress > 0 && progress <= elapsed + 0.5) {
    session.listened += Math.min(elapsed, progress);
  }
}

function recordingDuration(audio: HTMLAudioElement) {
  return Number.isFinite(audio.duration) && audio.duration > 0 ? audio.duration : null;
}

export function useEpisodePlayback() {
  return useContext(EpisodePlaybackContext);
}

export function EpisodePlayback({ children }: { children: ReactNode }) {
  const audioRef = useRef<HTMLAudioElement>(null);
  const tracking = useRef<PlaybackSession | null>(null);
  const playRequest = useRef(0);
  const [episode, setEpisode] = useState<PlaybackEpisode | null>(null);
  const [playbackStatus, setPlaybackStatus] = useState<PlaybackStatus>('loading');
  const statusMessage = episode && {
    loading: 'Loading episode…',
    started: '',
    failed: 'This recording couldn’t play here.',
  }[playbackStatus];

  const reportListening = useCallback((stop = false) => {
    const session = tracking.current;
    const audio = audioRef.current;
    if (!session || !audio) return;
    sampleListening(session, audio);
    if (stop) session.sample = undefined;
    const seconds = Math.floor(session.listened);
    if (seconds <= session.reported) return;
    session.listenId ??= interactionId();
    session.reported = seconds;
    recordListen(session.id, session.listenId, seconds);
  }, []);

  const savePosition = useCallback((heard = false) => {
    const session = tracking.current;
    const audio = audioRef.current;
    if (!audio || !session?.hasPlayed || audio.error || audio.seeking || (audio.ended && !heard)) return;

    session.checkpoint = performance.now();
    const { episodes, save } = usePlaybackProgressStore.getState();
    const previous = episodes[session.id];
    const position = audio.currentTime;
    save(session.id, {
      position,
      duration: recordingDuration(audio),
      heard,
    });
    const progress = usePlaybackProgressStore.getState().episodes[session.id];
    if (progress.position === (previous?.position ?? 0) && progress.heard === (previous?.heard ?? false)) return;

    trackPlaybackEvent('continued_listening', {
      show_id: session.showId,
      episode_id: session.id,
      position_seconds: position,
      completed: progress.heard ? 1 : 0,
    });
  }, []);

  useEffect(() => {
    const { hydrate, syncFromStorage } = usePlaybackProgressStore.getState();
    hydrate();
    const onPageHide = () => {
      reportListening();
      savePosition();
    };
    const onVisibilityChange = () => {
      if (document.visibilityState === 'hidden') onPageHide();
    };
    window.addEventListener('storage', syncFromStorage);
    window.addEventListener('pagehide', onPageHide);
    document.addEventListener('visibilitychange', onVisibilityChange);
    return () => {
      window.removeEventListener('storage', syncFromStorage);
      window.removeEventListener('pagehide', onPageHide);
      document.removeEventListener('visibilitychange', onVisibilityChange);
    };
  }, [reportListening, savePosition]);

  function playEpisode(nextEpisode: PlaybackEpisode, restart = false) {
    const audio = audioRef.current;
    if (!audio) return;

    const request = ++playRequest.current;
    const changed = tracking.current?.id !== nextEpisode.id || audio.getAttribute('src') !== nextEpisode.audioUrl;
    const reload = playbackStatus === 'failed' || !!audio.error;
    setEpisode(nextEpisode);
    if (changed || reload) setPlaybackStatus('loading');

    if (changed || reload) {
      reportListening(true);
      savePosition();
      tracking.current = {
        id: nextEpisode.id,
        showId: nextEpisode.showId,
        hasPlayed: false,
        checkpoint: performance.now(),
        listened: 0,
        reported: 0,
      };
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
      reportListening(true);
      audio.currentTime = 0;
    }

    audio.play().then(
      () => {
        if (playRequest.current === request && !audio.error) setPlaybackStatus('started');
      },
      () => {
        if (playRequest.current === request) setPlaybackStatus('failed');
      },
    );
  }

  function closePlayer() {
    reportListening(true);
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
    setPlaybackStatus('loading');
  }

  return (
    <EpisodePlaybackContext.Provider value={playEpisode}>
      {children}
      <div className="screen-reader-text" role="status">{statusMessage}</div>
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
            hidden={playbackStatus !== 'started'}
            controls
            preload="none"
            onLoadedMetadata={event => {
              const session = tracking.current;
              const duration = recordingDuration(event.currentTarget);
              if (session && duration !== null) usePlaybackProgressStore.getState().save(session.id, { duration });
            }}
            onError={() => {
              reportListening(true);
              if (tracking.current && audioRef.current?.error) setPlaybackStatus('failed');
            }}
            onPlaying={event => {
              const session = tracking.current;
              if (session) {
                session.sample = playbackSample(event.currentTarget);
                if (!session.hasPlayed) {
                  session.hasPlayed = true;
                  session.checkpoint = performance.now();
                  trackPlaybackEvent('listen', { show_id: session.showId, episode_id: session.id });
                }
              }
            }}
            onTimeUpdate={event => {
              const session = tracking.current;
              if (!session || event.currentTarget.paused) return;
              sampleListening(session, event.currentTarget);
              if (session.listened - session.reported >= checkpointInterval / 1000) reportListening();
              if (performance.now() - session.checkpoint >= checkpointInterval) savePosition();
            }}
            onWaiting={() => reportListening(true)}
            onPause={() => {
              reportListening(true);
              savePosition();
            }}
            onSeeking={() => {
              if (tracking.current) tracking.current.sample = undefined;
            }}
            onSeeked={event => {
              const audio = event.currentTarget;
              if (tracking.current && !audio.paused && audio.readyState >= HTMLMediaElement.HAVE_FUTURE_DATA) {
                tracking.current.sample = playbackSample(audio);
              }
              savePosition();
            }}
            onEnded={event => {
              if (event.currentTarget.ended) {
                reportListening(true);
                savePosition(true);
              }
            }}
          />
          {episode && statusMessage &&
            <div className={styles.status}>
              <p aria-hidden="true">{statusMessage}</p>
              {playbackStatus === 'failed' && <button type="button" onClick={() => playEpisode(episode)}>Retry</button>}
            </div>
          }
          <button type="button" onClick={closePlayer} aria-label="Close episode player">
            <IoCloseSharp aria-hidden="true" />
          </button>
        </div>
      </footer>
    </EpisodePlaybackContext.Provider>
  );
}
