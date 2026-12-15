import { recordInteraction } from '../../../../../functions/showInteractions';
interface extFeed{
    showId: string;
    extFeed: {link: string, feedType: string}
}

import styles from '../subscribeOptionButton.module.scss'
import { PiSpotifyLogoFill } from "react-icons/pi";
import { PiApplePodcastsLogoFill } from "react-icons/pi";
import { PiGooglePodcastsLogo } from "react-icons/pi";
import { FaPodcast, FaSoundcloud } from 'react-icons/fa';

const platforms = new Map([
    ['spotify', { name: 'Spotify', Icon: PiSpotifyLogoFill }],
    ['apple', { name: 'Apple Podcasts', Icon: PiApplePodcastsLogoFill }],
    ['google', { name: 'Google Podcasts', Icon: PiGooglePodcastsLogo }],
    ['podbean', { name: 'Podbean', Icon: FaPodcast }],
    ['soundcloud', { name: 'SoundCloud', Icon: FaSoundcloud }],
]);

function ExtLink({extFeed, showId}:extFeed) {
    const platform = platforms.get(extFeed.feedType);
    if (!platform) return null;
    const { name, Icon } = platform;
    const label = `Subscribe on ${name}`;

    return (
        <span className={styles.subscribeOptionButtonContainer}>
            <a onClick={() => recordInteraction(showId, 'subscribe')}
               onAuxClick={event => { if (event.button === 1) recordInteraction(showId, 'subscribe'); }}
               className='button' href={extFeed.link} target='_blank' rel='noreferrer' aria-label={label} title={label}>
                <Icon aria-hidden='true' />
            </a>
        </span>
    );
} 

export default ExtLink;
