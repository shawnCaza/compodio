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

### WWOZ archive

To import all eligible WWOZ programs in Docker:

```sh
docker compose exec scraper python -m radio_scrape.radio_scrape.spiders.show_scrape_sequencer --wwoz-only
```

For a playback check before rollout, add `--wwoz-program traditional-jazz-with-jazz-police --wwoz-program morning-set-with-dave-dauterive`. The scraper matches recordings to recurring programs on WWOZ's schedule and logs unmatched recordings. It waits at least 10 seconds between requests to each host, so the initial archive crawl can take a while.

WWOZ feeds list the last 14 days of recordings. They use the MP3 URLs published in WWOZ's archive. Before the first production crawl, check playback and seeking for both sample feeds in Apple Podcasts, then repeat after the initial StreamGuys listening session has expired.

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

### WMBR archive

The standard scrape also imports WMBR's rolling two-week archive. It uses WMBR's schedule for show details when available, skips rebroadcasts and show titles already covered by another station, and leaves artwork empty for shows without verified artwork. Run the existing image job to generate frontend sizes for any imported artwork.

WMBR lists direct MP3 links on its archive page and excludes the media paths in its crawler rules. The scraper uses the listed URLs and records enclosure length as unknown. The feeds and frontend stop linking to recordings after 14 days.

### Vancouver Co-op Radio (CFRO)

The standard scrape discovers CFRO shows through the station's WordPress catalogue. It skips shows marked syndicated, titles already covered by another station, and episodes already imported. It verifies the direct MP3 and enclosure length with a two-byte range request. Requests to each host are spaced at least two seconds apart.

CFRO advertises three months of on-demand audio. Compodio publishes a rolling 90-day window. Show pages supply artwork where available. Shows without artwork have no cover.

### Notes

- All SQL files in the `db` folder will be executed on database startup. This seeds the database with sample data.
- For development, code changes in the `frontend`, `api`, and `scraper` folders will be reflected in the running containers due to volume mounts.
- If you encounter issues with environment variables, try restarting your terminal and running `docker-compose down` before `docker-compose up`.
