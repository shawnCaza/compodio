import Fuse from 'fuse.js';
import { Show } from './queries/shows';

let indexedShows: Show[] | undefined;
let index: Fuse<Show> | undefined;

export function getShowSearch(shows: Show[]): Fuse<Show> {
  if (indexedShows !== shows || !index) {
    indexedShows = shows;
    index = new Fuse(shows, {
      keys: [{ name: 'showName', weight: 3 }, { name: 'desc', weight: 2 }, { name: 'host', weight: 1 }],
      threshold: 0.4,
      distance: 1000,
      includeScore: true,
    });
  }
  return index;
}
