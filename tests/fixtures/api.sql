INSERT INTO all_tags (tag, freq) VALUES ('fixture-tag', 1);

INSERT INTO shows (id, showName, source, slug, internal_link, `desc`, canonical_show_id) VALUES
    (101, 'Fixture & Radio', 'ckut', 'fixture-radio', 'https://example.test/radio', '<p>Test description</p>', NULL),
    (102, 'Fixture Alias', 'ckut', 'fixture-alias', 'https://example.test/alias', '', 101);

INSERT INTO episodes (id, show_id, mp3, ep_date, source_title, published_at, file_size) VALUES
    (201, 101, 'https://archives.ckut.ca/128/20250101.10.00-11.00.mp3',
     '2025-01-01 10:00:00', 'First & Loud', '2025-01-01 15:00:00', 100),
    (202, 101, 'https://archives.ckut.ca/128/20241201.10.00-11.00.mp3',
     '2024-12-01 10:00:00', 'Unavailable episode', NULL, 100);
