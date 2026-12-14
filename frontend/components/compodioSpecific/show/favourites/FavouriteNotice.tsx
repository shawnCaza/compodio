import { useEffect } from 'react';
import Modal from 'react-modal';
import { useFavouritesStore } from '../../../../stores/favouritesStore';
import styles from './FavouriteNotice.module.scss';

export default function FavouriteNotice() {
  const hydrate = useFavouritesStore(state => state.hydrate);
  const noticeOpen = useFavouritesStore(state => state.noticeOpen);
  const closeNotice = useFavouritesStore(state => state.closeNotice);

  useEffect(() => {
    hydrate();
  }, [hydrate]);

  return (
    <Modal
      isOpen={noticeOpen}
      onRequestClose={closeNotice}
      aria={{ labelledby: 'favourite-notice-title', describedby: 'favourite-notice-description' }}
      overlayClassName={styles.overlay}
      className={styles.dialog}
    >
      <h2 id="favourite-notice-title">Added to favourites</h2>
      <p id="favourite-notice-description">You can find your favourite shows on the home page.</p>
      <button className="highlight-button" type="button" onClick={closeNotice}>Got it</button>
    </Modal>
  );
}
