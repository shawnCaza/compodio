import styles from './FeedLinks.module.scss';
import ExtLink from '../extLink/ExtLink';
import RssLink from '../rssLink/RssLink';
import optionButtonStyles from '../subscribeOptionButton.module.scss';
import { IoHeart, IoHeartOutline } from 'react-icons/io5';
import { useFavouritesStore } from '../../../../../stores/favouritesStore';
interface FlexRowProps{
    showId: string,
    slug: string | null,
    showName: string,
    extFeeds: string | null
}

function FavouriteButton({ showId, showName }: Pick<FlexRowProps, 'showId' | 'showName'>) {
    const id = String(showId);
    const isFavourite = useFavouritesStore(state => state.showIds.includes(id));
    const isHydrated = useFavouritesStore(state => state.isHydrated);
    const toggleFavourite = useFavouritesStore(state => state.toggleFavourite);

    return (
        <span className={optionButtonStyles.subscribeOptionButtonContainer}>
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
        </span>
    );
}

function FeedLinks({showId, slug, showName, extFeeds}:FlexRowProps) {
    return ( 
        <>
           <div className={styles.flexRow}>
                {/* map over show.extFeeds */ 
                  extFeeds && JSON.parse(extFeeds).map((extFeed:{link: string, feedType: string}) =>
                    // display extFeed only if it is not 'rss'
                    extFeed.feedType !== 'rss' && extFeed.feedType !== 'apple_video' &&
                        <ExtLink key={extFeed.link} showId={showId} extFeed={extFeed} />

                )}

                <div className={styles.favouriteAndRss}>
                    <FavouriteButton showId={showId} showName={showName} />
                    <RssLink showId={showId} slug={slug} showName={showName} />
                </div>
           </div>
        </>
    )
} 

export default FeedLinks;
