CREATE TABLE IF NOT EXISTS tag_searches (
    browser_hash BINARY(32) NOT NULL,
    submission_id BINARY(16) NOT NULL,
    tag_id INT UNSIGNED NOT NULL,
    last_seen DATETIME(6) NOT NULL,
    PRIMARY KEY (browser_hash, submission_id),
    KEY shared_tag (tag_id, last_seen, browser_hash),
    KEY expiry (last_seen)
) ENGINE=InnoDB;

CREATE EVENT IF NOT EXISTS purge_expired_tag_searches
    ON SCHEDULE EVERY 1 DAY
    DO DELETE FROM tag_searches WHERE last_seen <= UTC_TIMESTAMP(6) - INTERVAL 365 DAY;
