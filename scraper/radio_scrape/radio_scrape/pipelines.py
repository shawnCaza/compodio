# Define your item pipelines here
#
# Don't forget to add your pipeline to the ITEM_PIPELINES setting
# See: https://docs.scrapy.org/en/latest/topics/item-pipeline.html


# useful for handling different item types with a single interface
from itemadapter import ItemAdapter
from radio_scrape.radio_scrape.scraper_MySQL import MySQL

import requests
import urllib.parse

from slugify import slugify


class SaveEpisode:
    def process_item(self, episode, spider):
        if episode:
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


class SaveShow:
    def process_item(self, show, spider):
        mySQL = MySQL()
        mySQL.insert_show(show)
        if show['source'] == 'cfru':
            from radio_scrape.radio_scrape.cfru_live import (CANONICAL_NAME, CANONICAL_SLUG, BROADCAST_NAME, BROADCAST_SLUG, is_live_performance, is_live_broadcast)
            if is_live_performance(show['showName']) or is_live_broadcast(show['showName']):
                name, slug = (BROADCAST_NAME, BROADCAST_SLUG) if is_live_broadcast(show['showName']) else (CANONICAL_NAME, CANONICAL_SLUG)
                conn, cursor = mySQL.connect()
                try:
                    cursor.execute("INSERT INTO shows (showName, source, slug, host, duration, internal_link) VALUES (%s, 'cfru', %s, 'CFRU Live Team', 3600, %s) ON DUPLICATE KEY UPDATE id = id", (name, slug, 'https://www.cfru.ca/?s=CFRU%20Live&posttype_search=mcm_recording'))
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