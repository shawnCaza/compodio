-- Apply after the seed or to an existing database before deploying the readers and scraper.
ALTER TABLE episodes
    ADD COLUMN source_title TEXT DEFAULT NULL,
    ADD COLUMN broadcast_date DATE DEFAULT NULL,
    ADD COLUMN broadcast_time TIME DEFAULT NULL,
    ADD COLUMN published_at DATETIME DEFAULT NULL;
