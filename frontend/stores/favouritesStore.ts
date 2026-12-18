import { create } from 'zustand';
import { recordInteraction } from '../functions/showInteractions';

export const favouritesStorageKey = 'compodio:favourites';

function isShowId(id: unknown): id is string {
  return typeof id === 'string' && /^[1-9][0-9]{0,9}$/.test(id) && Number(id) <= 4294967295;
}

interface SavedFavourites {
  showIds: string[];
  hasSeenNotice: boolean;
}

interface FavouritesState extends SavedFavourites {
  isHydrated: boolean;
  noticeOpen: boolean;
  hydrate: () => void;
  toggleFavourite: (showId: string) => void;
  closeNotice: () => void;
}

export const useFavouritesStore = create<FavouritesState>((set, get) => ({
  showIds: [],
  hasSeenNotice: false,
  isHydrated: false,
  noticeOpen: false,

  hydrate: () => {
    if (get().isHydrated) return;

    let saved: Partial<SavedFavourites> | null = null;
    try {
      saved = JSON.parse(window.localStorage.getItem(favouritesStorageKey) ?? 'null');
    } catch {
      // The controls still work for the current session when storage is unavailable.
    }
    const showIds = saved?.showIds;
    set({
      showIds: Array.isArray(showIds) ? Array.from(new Set(showIds.filter(isShowId))) : [],
      hasSeenNotice: saved?.hasSeenNotice === true,
      isHydrated: true,
    });
  },

  toggleFavourite: (showId) => {
    const state = get();
    if (!state.isHydrated) return;

    const isFavourite = state.showIds.includes(showId);
    const firstSave = !isFavourite && !state.hasSeenNotice;
    const saved: SavedFavourites = {
      showIds: isFavourite ? state.showIds.filter(id => id !== showId) : [...state.showIds, showId],
      hasSeenNotice: state.hasSeenNotice || firstSave,
    };
    set({ ...saved, noticeOpen: state.noticeOpen || firstSave });
    if (!isFavourite) recordInteraction(showId, 'subscribe');
    try {
      window.localStorage.setItem(favouritesStorageKey, JSON.stringify(saved));
    } catch {
      // Keep the in-memory favourites when storage is unavailable.
    }
  },

  closeNotice: () => set({ noticeOpen: false }),
}));
