CREATE TABLE IF NOT EXISTS tag_clicks (
    browser_hash BINARY(32) NOT NULL,
    tag_id INT UNSIGNED NOT NULL,
    last_seen DATETIME(6) NOT NULL,
    PRIMARY KEY (browser_hash, tag_id),
    KEY expiry (last_seen)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS episode_listens (
    browser_hash BINARY(32) NOT NULL,
    episode_id INT UNSIGNED NOT NULL,
    session_id BINARY(16) NOT NULL,
    listened_seconds INT UNSIGNED NOT NULL,
    last_seen DATETIME(6) NOT NULL,
    PRIMARY KEY (browser_hash, episode_id, session_id),
    KEY expiry (last_seen)
) ENGINE=InnoDB;

CREATE EVENT IF NOT EXISTS purge_expired_tag_clicks
    ON SCHEDULE EVERY 1 DAY
    DO DELETE FROM tag_clicks WHERE last_seen <= UTC_TIMESTAMP(6) - INTERVAL 365 DAY;

CREATE EVENT IF NOT EXISTS purge_expired_episode_listens
    ON SCHEDULE EVERY 1 DAY
    DO DELETE FROM episode_listens WHERE last_seen <= UTC_TIMESTAMP(6) - INTERVAL 365 DAY;
