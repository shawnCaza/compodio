import { create } from 'zustand';

const storageKey = 'compodio:favourites';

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
      saved = JSON.parse(window.localStorage.getItem(storageKey) ?? 'null');
    } catch {
      // The controls still work for the current session when storage is unavailable.
    }
    const showIds = saved?.showIds;
    set({
      showIds: Array.isArray(showIds) ? showIds.filter(id => typeof id === 'string') : [],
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
    try {
      window.localStorage.setItem(storageKey, JSON.stringify(saved));
    } catch {
      // Keep the in-memory favourites when storage is unavailable.
    }
  },

  closeNotice: () => set({ noticeOpen: false }),
}));
