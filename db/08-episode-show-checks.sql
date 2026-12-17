CREATE TABLE IF NOT EXISTS episode_show_checks (
    show_id INT UNSIGNED NOT NULL,
    last_attempt_at DATETIME(6) NOT NULL,
    last_success_at DATETIME(6) DEFAULT NULL,
    retry_after DATETIME(6) DEFAULT NULL,
    PRIMARY KEY (show_id),
    CONSTRAINT episode_show_checks_show_fk FOREIGN KEY (show_id) REFERENCES shows (id)
        ON DELETE CASCADE
) ENGINE=InnoDB;
