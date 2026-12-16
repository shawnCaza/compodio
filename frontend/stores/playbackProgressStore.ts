import { create } from 'zustand';

const progressKeyPrefix = 'compodio:episode-progress:';

interface EpisodeProgress {
  position: number;
  duration: number | null;
  heard: boolean;
}

interface PlaybackProgressState {
  episodes: Record<string, EpisodeProgress>;
  isHydrated: boolean;
  hydrate: () => void;
  syncFromStorage: (event: StorageEvent) => void;
  save: (episodeId: string, update: Partial<EpisodeProgress>) => void;
}

function parseProgress(value: string | null): EpisodeProgress | undefined {
  try {
    const record = JSON.parse(value ?? 'null');
    if (!record || !Number.isFinite(record.position) || record.position < 0) return;
    return {
      position: record.position,
      duration: Number.isFinite(record.duration) && record.duration > 0 ? record.duration : null,
      heard: record.heard === true,
    };
  } catch {
    return;
  }
}

export const usePlaybackProgressStore = create<PlaybackProgressState>((set, get) => ({
  episodes: {},
  isHydrated: false,

  hydrate: () => {
    if (get().isHydrated) return;
    const episodes: Record<string, EpisodeProgress> = {};
    try {
      const storage = window.localStorage;
      for (let index = 0; index < storage.length; index++) {
        const key = storage.key(index);
        if (!key?.startsWith(progressKeyPrefix)) continue;
        const episodeId = key.slice(progressKeyPrefix.length);
        const record = parseProgress(storage.getItem(key));
        if (/^[1-9][0-9]*$/.test(episodeId) && record) episodes[episodeId] = record;
      }
    } catch {
      // Playback can still track progress in memory.
    }
    set({ episodes, isHydrated: true });
  },

  syncFromStorage: event => {
    if (event.key !== null && !event.key.startsWith(progressKeyPrefix)) return;

    try {
      const storage = window.localStorage;
      if (event.storageArea !== storage) return;
      if (event.key === null) {
        set({ episodes: {}, isHydrated: false });
        get().hydrate();
        return;
      }

      const episodeId = event.key.slice(progressKeyPrefix.length);
      if (!/^[1-9][0-9]*$/.test(episodeId)) return;
      const progress = parseProgress(storage.getItem(event.key));
      const episodes = { ...get().episodes };
      if (progress) episodes[episodeId] = progress;
      else delete episodes[episodeId];
      set({ episodes });
    } catch {
      // Keep the in-memory progress when storage is unavailable.
    }
  },

  save: (episodeId, update) => {
    const state = get();
    const previous = state.episodes[episodeId];
    const key = progressKeyPrefix + episodeId;
    let stored: EpisodeProgress | undefined;
    try {
      stored = parseProgress(window.localStorage.getItem(key));
    } catch {
      // The current session can still use the in-memory position.
    }
    const heard = previous?.heard || stored?.heard || update.heard === true;
    const record = {
      heard,
      duration: update.duration ?? previous?.duration ?? stored?.duration ?? null,
      position: heard ? 0 : update.position ?? stored?.position ?? previous?.position ?? 0,
    };
    if (previous?.heard === record.heard && previous.duration === record.duration
      && previous.position === record.position) return;
    set({ episodes: { ...state.episodes, [episodeId]: record } });
    try {
      window.localStorage.setItem(key, JSON.stringify(record));
    } catch {
      // Keep the most recent entry in memory when storage is unavailable.
    }
  },
}));
