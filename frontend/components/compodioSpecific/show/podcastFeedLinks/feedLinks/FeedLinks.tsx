import styles from './FeedLinks.module.scss';
import ExtLink from '../extLink/ExtLink';
import RssLink from '../rssLink/RssLink';
import optionButtonStyles from '../subscribeOptionButton.module.scss';
import FavouriteButton from '../../favourites/FavouriteButton';
interface FlexRowProps{
    showId: string,
    slug: string | null,
    showName: string,
    extFeeds: string | null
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
                    <span className={optionButtonStyles.subscribeOptionButtonContainer}>
                        <FavouriteButton showId={showId} showName={showName} />
                    </span>
                    <RssLink showId={showId} slug={slug} showName={showName} />
                </div>
           </div>
        </>
    )
} 

export default FeedLinks;
