-- Also apply this file to existing databases before deploying the API.
CREATE TABLE IF NOT EXISTS show_interactions (
    browser_hash BINARY(32) NOT NULL,
    show_id INT UNSIGNED NOT NULL,
    action_type ENUM('view', 'station', 'subscribe') NOT NULL,
    last_seen DATETIME(6) NOT NULL,
    PRIMARY KEY (browser_hash, show_id, action_type),
    KEY audience_viewers (show_id, action_type, last_seen, browser_hash),
    KEY expiry (last_seen)
) ENGINE=InnoDB;

CREATE EVENT IF NOT EXISTS purge_expired_show_interactions
    ON SCHEDULE EVERY 1 DAY
    DO DELETE FROM show_interactions
       WHERE last_seen <= UTC_TIMESTAMP(6) - INTERVAL 365 DAY;
