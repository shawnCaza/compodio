from datetime import datetime, timezone
import unittest
from scrapy.http import HtmlResponse, TextResponse, XmlResponse
from radio_scrape.radio_scrape.spiders.wfmu import archive_notices, broadcast_metadata, playlist_audio, programme_info, programme_codes


class WfmuTests(unittest.TestCase):
    def test_archive_notices_are_not_podcast_enclosures_and_are_resolved_through_m3u(self):
        body = b'''<rss><channel><item><title>Broadcast</title><link>http://www.wfmu.org/listen.m3u?archive=298772&amp;show=171431</link><pubDate>Thu, 10 Dec 2026 09:35:37 -0500</pubDate></item></channel></rss>'''
        response = XmlResponse('https://wfmu.org/archivefeed/mp3/WA.xml', body=body)
        result = list(archive_notices(response, datetime(2026,12,10,17,tzinfo=timezone.utc)))
        self.assertEqual(len(result), 1)
        notice = result[0]
        self.assertEqual(notice.episode_date, datetime(2026, 12, 10, 9, 35, 37))
        self.assertEqual(notice.published_at, datetime(2026, 12, 10, 14, 35, 37))
        self.assertEqual(notice.audio_playlist, 'https://wfmu.org/listen.m3u?show=171431&archive=298772')
        self.assertEqual(list(archive_notices(response, datetime(2026,12,10,14,40,tzinfo=timezone.utc))), [])
        self.assertEqual(list(archive_notices(response.replace(body=body.replace(b'archive=298772',b'archive=298772&amp;starttime=5')),datetime(2026,12,10,17,tzinfo=timezone.utc))), [])

    def test_playlist_can_supply_an_earlier_air_date_and_a_distinct_title(self):
        response = HtmlResponse("https://www.wfmu.org/playlists/shows/171431", body=b"""
            <h2>Wake with Clay Pigeon: Playlist from December 9, 2026</h2>
            <b>December 9, 2026: A broadcast title</b>
        """, encoding="utf-8")
        self.assertEqual(broadcast_metadata(response, "RSS title"),
                         (datetime(2026, 12, 9).date(), "A broadcast title"))
        self.assertEqual(broadcast_metadata(response.replace(body=b"<h2>Other page</h2>"), "RSS title"),
                         (None, "RSS title"))

    def test_only_single_station_published_audio_is_accepted(self):
        url = 'https://podcast.wfmu.org/kdb/mp3jump2010.mp3/0:6:34/0/WA/wa261210.mp3'
        response = TextResponse('https://wfmu.org/listen.m3u',body=(url+'\n').encode())
        self.assertEqual(playlist_audio(response),url)
        self.assertEqual(playlist_audio(response.replace(body=b'https://podcast.wfmu.org/JP/jp-20261207d.mp3\n')),
                         'https://podcast.wfmu.org/JP/jp-20261207d.mp3')
        self.assertIsNone(playlist_audio(response.replace(body=(url+'\n'+url).encode())))
        self.assertIsNone(playlist_audio(response.replace(body=(url+'?token=expiring').encode())))

    def test_programme_description_and_presenter_art_are_from_the_profile_header(self):
        body = b'''<div class="songs"><h2><span><img src="/star.png"></span>Wake with Clay Pigeon: Playlists and Archives</h2><table><tr><td><img src="https://www.wfmu.org/Gfx/user_images/clay.jpg"></td></tr></table><div class="everything"><p>Recurring morning programme</p><div>Monday 8pm <a href="/audiostream.shtml">Get help</a></div></div><div class="showlist">Episode details</div></div>'''
        body = body.replace(b'<div class="showlist">',b'<h2>Upcoming events:</h2><div class="showlist">')
        response = HtmlResponse('https://wfmu.org/playlists/WA',body=body,encoding='utf-8')
        title, description, image = programme_info(response)
        self.assertEqual(title,'Wake with Clay Pigeon')
        self.assertEqual(description,'Recurring morning programme')
        self.assertEqual(image,'https://wfmu.org/Gfx/user_images/clay.jpg')

    def test_profile_artwork_paragraph_does_not_hide_the_show_description(self):
        body = b'''<div class="songs"><h2>The Arbitrarium with Arb: Playlists and Archives</h2><table><tr><td><img src="/Gfx/user_images/arb.jpg"></td></tr></table><div class="everything"><p align="center"><img src="https://wfmu.org/Gfx/playlist_images/CJ/cover.jpg"></p><p><b>Haute speech for the counter couture.</b></p><p>More about the programme.</p><div>Schedule <a href="/audiostream.shtml">Get help</a></div></div></div>'''
        response = HtmlResponse('https://wfmu.org/playlists/A2',body=body,encoding='utf-8')
        title, description, image = programme_info(response)
        self.assertEqual(title,'The Arbitrarium with Arb')
        self.assertIn('Haute speech for the counter couture.',description)
        self.assertIn('More about the programme.',description)
        self.assertNotIn('<img',description)
        self.assertNotIn('Schedule',description)
        self.assertEqual(image,'https://wfmu.org/Gfx/playlist_images/CJ/cover.jpg')

    def test_legacy_center_and_font_bios_exclude_generated_schedule(self):
        body = b'''<div class="songs"><h2>Fringe Factory: Playlists and Archives</h2><div class="everything"><div><b>Wednesday 8pm <a href="/audiostream.shtml">Get help</a></b></div><font size="-1"></font><center><p>Sixties underground and new garage releases.</p></center><font size="-1">Hosted by Vikki.</font></div></div>'''
        response = HtmlResponse('https://wfmu.org/playlists/FY',body=body,encoding='utf-8')
        _, description, _ = programme_info(response)
        self.assertIn('Sixties underground',description)
        self.assertIn('Hosted by Vikki.',description)
        self.assertNotIn('Wednesday',description)
        self.assertNotIn('Get help',description)

    def test_archive_heading_variants_are_not_part_of_the_programme_title(self):
        for heading, title in [('Joe Frank:\nPlaylists', 'Joe Frank'), ("Krys O's Free-Form Roller Coaster:\nArchives", "Krys O's Free-Form Roller Coaster")]:
            body = f'<div class="songs"><h2>{heading}</h2><div><p>Recurring programme description.</p></div></div>'
            response = HtmlResponse('https://wfmu.org/playlists/JP',body=body.encode(),encoding='utf-8')
            self.assertEqual(programme_info(response)[0],title)

    def test_catalogue_excludes_programmes_explicitly_without_archives(self):
        body = b'''<td><span class="show-title"><a class="show-title-link" href="/playlists/JF">Joe Frank</a></span><span class="archive-link">(No archives)</span><span class="show-title"><a class="show-title-link" href="/playlists/JP">Jim Price</a></span><span class="archive-link"><a href="/listen.m3u?show=1&amp;archive=2">MP3</a></span></td>'''
        response = HtmlResponse('https://wfmu.org/recentarchives.php',body=body,encoding='utf-8')
        self.assertEqual(programme_codes(response),['JP'])
