CREATE TABLE IF NOT EXISTS taddy_show_checks (
    show_id INT UNSIGNED NOT NULL,
    checked_at DATETIME(6) NOT NULL,
    PRIMARY KEY (show_id),
    CONSTRAINT taddy_show_checks_show_fk FOREIGN KEY (show_id) REFERENCES shows (id)
        ON DELETE CASCADE
) ENGINE=InnoDB;
