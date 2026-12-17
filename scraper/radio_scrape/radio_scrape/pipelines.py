# Define your item pipelines here
#
# Don't forget to add your pipeline to the ITEM_PIPELINES setting
# See: https://docs.scrapy.org/en/latest/topics/item-pipeline.html


# useful for handling different item types with a single interface
from itemadapter import ItemAdapter
from radio_scrape.radio_scrape.episode_dates import broadcast_calendar
from radio_scrape.radio_scrape.scraper_MySQL import MySQL

import requests
import urllib.parse

from slugify import slugify


class RefreshCategoriesOnClose:
    def close_spider(self, spider):
        if not spider.settings.getbool("DEFER_CATEGORY_REFRESH"):
            from .show_categories import refresh
            refresh()


class SaveEpisode(RefreshCategoriesOnClose):
    def process_item(self, episode, spider):
        if episode:
            if episode.get("broadcast_date") is None:
                episode["broadcast_date"], episode["broadcast_time"] = broadcast_calendar(spider.name, episode["ep_date"])
            episode["source_title"] = " ".join((episode.get("source_title") or "").split()) or None
            print(episode, "\n\n")
            mySQL = MySQL()
            mySQL.insert_episode(episode)
        return episode

class EncodeURL:
    def process_item(self, episode, spider):
        episode['mp3'] = episode['mp3'].encode('utf-8')
        return episode
    
class GetFileSize:
    def process_item(self, episode, spider):
        
        if 'file_size' not in episode.keys():
            r = requests.head(episode['mp3'], stream=True)
            if r.status_code == 200:
                header = r.headers
                if 'Content-length' in header.keys():
                    episode['file_size'] = header['Content-length']
                else:
                    # 0 recomended when file size unknown (https://validator.w3.org/feed/docs/error/UseZeroForUnknown.html) 
                    episode['file_size'] = 0
            elif r.status_code >= 400:
                # File may not exist. Don't want to add it to DB
                episode = None
        
        return episode

class ShowSlug:
    def process_item(self, show, spider):
        slug = slugify(f"{show['source']}-{show['showName']}")
        show['slug'] = slug
        return show


class SaveShow(RefreshCategoriesOnClose):
    def process_item(self, show, spider):
        mySQL = MySQL()
        mySQL.insert_show(show)
        if show['source'] == 'cfru':
            from radio_scrape.radio_scrape import cfru_live as cfru

            title = show['showName']
            host = 'CFRU Live Team'
            link = 'https://www.cfru.ca/?s=CFRU%20Live&posttype_search=mcm_recording'
            if cfru.is_debate_variant(title):
                name, slug = cfru.DEBATE_NAME, cfru.DEBATE_SLUG
                host, link = 'CFRU', cfru.DEBATE_LINK
            elif cfru.is_live_broadcast(title):
                name, slug = cfru.BROADCAST_NAME, cfru.BROADCAST_SLUG
            elif cfru.is_live_performance(title):
                name, slug = cfru.CANONICAL_NAME, cfru.CANONICAL_SLUG
            else:
                return show

            conn, cursor = mySQL.connect()
            try:
                cursor.execute("INSERT INTO shows (showName, source, slug, host, duration, internal_link) VALUES (%s, 'cfru', %s, %s, 3600, %s) ON DUPLICATE KEY UPDATE id = id", (name, slug, host, link))
                cursor.execute("SELECT id FROM shows WHERE source = 'cfru' AND showName = %s", (name,))
                canonical_id = cursor.fetchone()['id']
                cursor.execute("UPDATE shows SET canonical_show_id = %s WHERE source = 'cfru' AND showName = %s AND (canonical_show_id IS NULL OR canonical_show_id = %s)", (canonical_id, show['showName'], canonical_id))
                conn.commit()
            finally:
                mySQL.close(cursor, conn)
        return show

class SaveExtFeedLink:
    def process_item(self, ext_feed, spider):
        mySQL = MySQL()
        mySQL.insert_ext_feed_link(ext_feed)
        return ext_feed
