type EpisodeEventParameters = {
  show_id: string;
  episode_id: string;
};

type PlaybackEvent =
  | ['listen', EpisodeEventParameters]
  | ['continued_listening', EpisodeEventParameters & { position_seconds: number; completed: 0 | 1 }];

export const gaMeasurementId = process.env.NEXT_PUBLIC_GA_MEASUREMENT_ID;

export function trackPlaybackEvent(...event: PlaybackEvent) {
  if (!gaMeasurementId || typeof window === 'undefined') return;
  const { gtag } = window as Window & { gtag?: (command: 'event', ...event: PlaybackEvent) => void };
  if (typeof gtag !== 'function') return;

  try {
    gtag('event', ...event);
  } catch {
    // Analytics must not interrupt playback.
  }
}
