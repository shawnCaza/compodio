import { recordInteraction } from '../../../../../functions/showInteractions';
interface extFeed{
    showId: string;
    extFeed: {link: string, feedType: string}
}

import styles from '../subscribeOptionButton.module.scss'
import { PiSpotifyLogoFill } from "react-icons/pi";
import { PiApplePodcastsLogoFill } from "react-icons/pi";
import { PiGooglePodcastsLogo } from "react-icons/pi";

function ExtLink({extFeed, showId}:extFeed) {
 

    return (
        <>  
            <span className={styles.subscribeOptionButtonContainer}>

                <span className="screen-reader-text">Subscribe on {extFeed.feedType}</span>
                    <a onClick={() => recordInteraction(showId, 'subscribe')}
                       onAuxClick={event => { if (event.button === 1) recordInteraction(showId, 'subscribe'); }}
                       className='button' href={extFeed.link} target='_blank' rel='noreferrer' title={'Subscribe on ' + extFeed.feedType.charAt(0).toUpperCase() + extFeed.feedType.slice(1)}>
                        {extFeed.feedType === 'spotify' &&
                            <PiSpotifyLogoFill/>
                        }
                        {extFeed.feedType === 'apple' &&
                            <PiApplePodcastsLogoFill/>
                        }
                        {extFeed.feedType === 'google' &&
                            <PiGooglePodcastsLogo/>
                        }
                    </a>

            </span>
        </>
    )
} 

export default ExtLink;