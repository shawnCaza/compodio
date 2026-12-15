from datetime import datetime, timezone
import unittest

from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.spiders.radiox import programme_info, replay


class RadioxTests(unittest.TestCase):
    def test_unique_replay_paths_and_station_profile_identity(self):
        now = datetime(2026, 12, 10, 17, tzinfo=timezone.utc)
        body = '<div id="component"><a href="/sendungen/alfa-beet">α-beet</a><audio><source src="http://www.radiox.de/plus7/resources/recordings/rx-2026-12-09-22-r1dz51rxy7u3.mp3"></audio></div>'
        response = HtmlResponse('https://www.radiox.de/plus7/ajax/player/50052', body=body.encode(), encoding='utf-8')
        profile, date, url = replay(response, now)
        self.assertEqual(profile, 'https://www.radiox.de/sendungen/alfa-beet')
        self.assertEqual(date, datetime(2026, 12, 9, 16))
        self.assertTrue(url.startswith('https://'))
        self.assertIsNone(replay(response, datetime(2026, 12, 20, tzinfo=timezone.utc)))
        self.assertIsNone(replay(response.replace(body=body.replace('rx-2026-12-09-22-r1dz51rxy7u3.mp3', 'latest.mp3').encode()), now))

    def test_profile_description_omits_scripts_and_disallowed_images(self):
        body = '<div class="page-header"><h1>alfa-beet</h1></div><div itemprop="articleBody"><p>Recurring music quiz</p><img src="/images/photo.jpg"><script>hiddenEmail();</script></div>'
        response = HtmlResponse('https://www.radiox.de/sendungen/alfa-beet', body=body.encode(), encoding='utf-8')
        title, description = programme_info(response)
        self.assertEqual(title, 'alfa-beet')
        self.assertIn('Recurring music quiz', description)
        self.assertNotIn('hiddenEmail', description)
        self.assertNotIn('<img', description)

    def test_profile_drops_cloaked_email_notice_and_keeps_surrounding_text(self):
        body = """
            <h1 class="page-header">TRAP Radio</h1>
            <div itemprop="articleBody">
                <p>Musik und Gespräche.</p>
                <p>→ <span id="cloak123">Diese E-Mail-Adresse ist vor Spambots geschützt!<br>
                    Zur Anzeige muss JavaScript eingeschaltet sein!</span><script>cloak();</script></p>
                <p>→ <a href="https://example.com/trap">www.example.com/trap</a></p>
                <p>Bild: Redaktion.</p>
            </div>
        """
        response = HtmlResponse("https://www.radiox.de/sendungen/trap-radio", body=body, encoding="utf-8")
        self.assertEqual(
            programme_info(response),
            ("TRAP Radio", "Musik und Gespräche.\n\n→ www.example.com/trap\n\nBild: Redaktion."),
        )
