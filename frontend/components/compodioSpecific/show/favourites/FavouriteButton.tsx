import { IoHeart, IoHeartOutline } from 'react-icons/io5';
import { useFavouritesStore } from '../../../../stores/favouritesStore';
import styles from './FavouriteButton.module.scss';

export default function FavouriteButton({ showId, showName }: { showId: string; showName: string }) {
  const id = String(showId);
  const isFavourite = useFavouritesStore(state => state.showIds.includes(id));
  const isHydrated = useFavouritesStore(state => state.isHydrated);
  const toggleFavourite = useFavouritesStore(state => state.toggleFavourite);

  return (
    <button
      className={styles.favouriteButton}
      type="button"
      aria-label={`Favourite ${showName}`}
      aria-pressed={isFavourite}
      title={isFavourite ? 'Remove from favourites' : 'Add to favourites'}
      disabled={!isHydrated}
      onClick={event => {
        event.currentTarget.focus();
        toggleFavourite(id);
      }}
    >
      {isFavourite ? <IoHeart aria-hidden="true" /> : <IoHeartOutline aria-hidden="true" />}
    </button>
  );
}
