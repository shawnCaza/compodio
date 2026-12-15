ALTER TABLE ext_feed_links
    MODIFY COLUMN feedType ENUM('apple','apple_video','spotify','google','rss','podbean','soundcloud')
        CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL;

UPDATE shows
SET ext_link = 'https://breezybreakfastradiohour.podbean.com/'
WHERE source = 'cfru' AND showName = 'Breezy Breakfast Radio'
    AND NULLIF(TRIM(ext_link), '') IS NULL;

INSERT INTO ext_feed_links (show_id, link, feedType)
SELECT id, 'https://breezybreakfastradiohour.podbean.com/', 'podbean'
FROM shows
WHERE source = 'cfru' AND showName = 'Breezy Breakfast Radio'
ON DUPLICATE KEY UPDATE link = ext_feed_links.link;

-- These CKUT show pages already exist in ext_link and identify the programs on SoundCloud.
INSERT INTO ext_feed_links (show_id, link, feedType)
SELECT id, ext_link, 'soundcloud'
FROM shows
WHERE source = 'ckut' AND canonical_show_id IS NULL AND (
    (showName = 'In The Motherhood' AND ext_link = 'https://soundcloud.com/inthemotherhood')
    OR (showName = 'Time Is 4 Clocks' AND ext_link = 'https://soundcloud.com/timeis4clocks')
)
ON DUPLICATE KEY UPDATE link = ext_feed_links.link;
