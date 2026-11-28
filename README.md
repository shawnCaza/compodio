# compodio

Work in progress, currently online at [https://www.compodio.com](https://www.compodio.com).

Some community radio stations post audio recordings of their shows online, but do not provide a podcast feed. This project provides RRS feeds for radio shows along side a UI with search and categorization features.

## Overview

### frontend folder

Contains a next.js project using react-query for server state, CSS modules for styling, and fuse.js for search.

### scraper folder

Contains a Python Scrapy project with [spiders](scraper/radio_scrape/radio_scrape/spiders) that scrapes show data from radio station websites.

In addition:

[scrape_images.py](scraper/radio_scrape/radio_scrape/image_colour.py) downloads show images and uses Pillow to generate a set of responsive images for the UI.

OpenAI Whisper is used to transcribe audio files, identify language, and Open source summarization models are used to create episode summaries in ai_ep_summary.py

Sci-kit learn is used to:

- Generate tags for shows based on their descriptions in show_keywords.py
- Perform k-means clustering on show image colours in [image_colour.py](scraper/radio_scrape/radio_scrape/image_colour.py) in order to generate the show-specific CSS gradients used in the UI.

### api folder

Contains a php api, and the podcast feed generator.

The api fetches data from a mysql database and returns it as json for the UI to consume.

`data/public/index.php` is the entry point for podcast feeds. It includes `data/private/feed_retreiver.php` to fetch data from the database and generates rss feeds for each show.

### db folder

Contains database schema and sample data

## Development

### Prerequisites

Using docker is recommended to simplify development setup.

- [Docker Desktop](https://www.docker.com/products/docker-desktop/)
- [docker-compose](https://docs.docker.com/compose/install/) (if not included with Docker Desktop)

<### Quick Start

1. Set up your .env file

   - Duplicate .env.example to .env
   - In most cases, the default values are all you need.

2. **Start all services:**

   ```bash
   docker-compose up -d --build
   ```

3. **Access the services:**
   - **Frontend:** [http://localhost:3000](http://localhost:3000)
   - **API:** [http://localhost:8000](http://localhost:8000)
   - **Database:** MySQL is available on the port specified in your `.env` file (default 3307)

4. **Stopping services:**

   ```bash
   docker-compose down
   ```

### CJLO archive

Run the CJLO scraper against the local Compose database with:

```bash
docker compose exec scraper python -m radio_scrape.radio_scrape.spiders.show_scrape_sequencer --cjlo-only
```

The scraper discovers shows from CJLO's station-wide episode archive. It imports recordings with playable MP3 links and skips shows whose normalized titles match another station in Compodio. Shows with their own podcasts are eligible, and the separate external-feed lookup can attach those links. CJLO requests are spaced at least 10 seconds apart, so the first archive import can take several hours. Running the sequencer without `--cjlo-only` updates all supported stations.

### CKUT media redirects

The local API publishes checked redirects for *The Montreal Sessions* and *International Radio Report*. `CKUT_MEDIA_ORIGIN` sets the public API origin and defaults to `http://localhost:8000` in Compose and `https://api.compodio.com` on the server. Apply the media rewrite rule from [the server template](api/.htaccess-server-default) to the deployed Apache configuration before serving pilot feeds.

Check for missing pilot enclosure lengths with the following command. Add `--apply` to verify and save them. Each run reports the last episode ID it selected. Pass that value with `--after-id` to continue the batch scan. Use `--show <slug>` for specific feeds or `--all` for the wider rollout.

```bash
docker compose exec scraper python -m radio_scrape.radio_scrape.repair_ckut_lengths
```

For rollout, `CKUT_MEDIA_SHOWS` accepts a comma-separated list of show slugs, `*` for all CKUT feeds, or an empty value to disable the redirects in RSS. Expand after an existing Apple Podcasts subscription plays and seeks on a pilot episode again following confirmed expiration of its CKUT file.

### Rinse UK archive

Run the standard all-station scrape, which includes Rinse UK, against the local Compose database:

```bash
docker compose exec scraper python -m radio_scrape.radio_scrape.spiders.show_scrape_sequencer
```

The scraper discovers Rinse UK shows through the station's artist directory and imports archived broadcasts with playable MP3s and a verified byte length. It skips rebroadcasts, previously imported broadcasts, and matching show titles already covered by another station. The first archive import can take several hours.

The standard sequence also imports Rinse France and Bristol's SWU FM as separate stations. The crawls share the archive parser and use their own catalogue filters and replay paths. Rinse France uses Paris broadcast times. Rinse UK and SWU FM use UK broadcast times.

### WMBR archive

The standard scrape also imports WMBR's rolling two-week archive. It uses WMBR's schedule for show details when available, skips rebroadcasts and show titles already covered by another station, and leaves artwork empty for shows without verified artwork. Run the existing image job to generate frontend sizes for any imported artwork.

WMBR lists direct MP3 links on its archive page and excludes the media paths in its crawler rules. The scraper uses the listed URLs and records enclosure length as unknown. The feeds and frontend stop linking to recordings after 14 days.

### Vancouver Co-op Radio (CFRO)

The standard scrape discovers CFRO shows through the station's WordPress catalogue. It skips shows marked syndicated, titles already covered by another station, and episodes already imported. It verifies the direct MP3 and enclosure length with a two-byte range request. Requests to each host are spaced at least two seconds apart.

CFRO advertises three months of on-demand audio. Compodio publishes a rolling 90-day window. Show pages supply artwork where available. Shows without artwork have no cover.

### WCBN-FM Ann Arbor

The standard scrape discovers shows from WCBN's two-week audio archive and uses the public Spinitron calendar for show names and links when available. WCBN publishes one-hour files, so a longer broadcast appears as consecutive hourly items. The scraper skips station automation, files explicitly marked as rebroadcasts, and show titles already covered by another station. It verifies MP3 byte-range support and enclosure length before importing each file. RSS and frontend playback expire after 14 days.

### CKDU Halifax

The standard scrape uses CKDU's public show catalogue and imports dated, full-show MP3s uploaded for individual programs. New shows qualify when at least two recordings have air dates in the past 90 days. The scraper skips station-marked syndicated shows and titles already covered by another station. It verifies MP3 byte-range support and enclosure length and leaves artwork empty for known station placeholders.

### KGNU Boulder and Denver

The standard scrape discovers local music and news programs from KGNU's weekly schedule. It uses the public archive player to find recent MP3s and verifies byte-range support and enclosure length. It skips programs KGNU marks as syndicated and titles already covered by another station. Compodio publishes a two-week window for these archives.

### Refuge Worldwide Berlin

The standard scrape reads the station's public radio archive and groups recurring broadcasts by the series label before the vertical bar in their titles. It searches the latest 90 days and requires playable MP3 candidates on dates at least one week apart before adding a new series. Episode imports verify MP3 byte-range support and enclosure length. Compodio uses artwork only when the archive lists the same image across recordings for a series.

### CFRC Kingston

The standard scrape discovers programs through CFRC's station directory and verifies the MP3s on individual show pages. CFRC provides hourly files. Compodio publishes broadcasts that start and end on hour boundaries, with separate items for each hour of a longer show. Each recording is checked after its hour has finished. The station advertises four months of archives, and live audio checks found the files rotating out after roughly seven weeks. Compodio serves a conservative six-week window.

### 4ZZZ Brisbane

The standard scrape uses 4ZZZ's FM programme guide and dated show pages. It verifies the same HTTPS MP3 links used by the station's player. Broadcasts that start partway through an hour are skipped because the player URL identifies only the hour. The legacy player lists six programmes per show and older MP3s still played in the sample, so Compodio keeps verified catalogued episodes.

### KFAI Minneapolis and Saint Paul

The standard scrape matches shows in KFAI's catalogue to dated broadcasts in its two-week on-demand archive. It resolves the station's public player URL, uses the direct HTTPS MP3, and validates the reported byte length and range support before import. RSS and the frontend expire recordings after 14 days.

### Radio Universidad de Chile

The standard scrape discovers active shows in the Santiago station's Volver a Escuchar catalogue and reads episode dates and direct MP3s from individual show pages. It scans up to 180 days of recordings, verifies MP3 byte-range support and enclosure length, and uses show-specific artwork when the station supplies it.

### KZSU Stanford

The standard scrape matches actual airings from KZSU's Zookeeper playlists to completed hours in its two-week FM archive. It skips automation, rebroadcasts, overlapping log entries, and hours that include only part of a show. Longer broadcasts appear as consecutive hourly items. The scraper verifies each MP3's byte range and enclosure length.

### LYL Radio Lyon

The standard scrape uses the station's public archive and show catalogue. It looks back 150 days so monthly and bimonthly shows can qualify, skipping one-off and terminated series for discovery. Episode imports use the station's direct MP3s, verify byte ranges and enclosure lengths, and keep verified recordings in RSS.

### Radio Dreyeckland Freiburg

The standard scrape reads dated, full-show recordings from the station's Mediathek. It makes per-show feeds from the station's durable MP3 downloads, using the first listed airtime when a recording also has a repeat slot. The station's time-limited recordings are excluded from the import.

### Notes

- All SQL files in the `db` folder will be executed on database startup. This seeds the database with sample data.
- For development, code changes in the `frontend`, `api`, and `scraper` folders will be reflected in the running containers due to volume mounts.
- If you encounter issues with environment variables, try restarting your terminal and running `docker-compose down` before `docker-compose up`.
