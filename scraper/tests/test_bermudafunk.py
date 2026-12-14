from datetime import datetime, timezone
import unittest
from scrapy.http import HtmlResponse
from radio_scrape.radio_scrape.spiders.bermudafunk import archive_groups, programme_info


def document(body):
    return HtmlResponse('https://bermudafunk.org/', body=body.encode(), encoding='utf-8')


class BermudafunkTests(unittest.TestCase):
    def test_finished_dated_hours_only_and_no_syndicated_or_open_slots(self):
        now = datetime(2026, 12, 10, 17, tzinfo=timezone.utc)
        def entry(title='Local Music', hour='14', date='2026-12-10'):
            return f'<div class="singlesendung"><h3><a href="https://bermudafunk.org/hoeren/sendungen/local-music">{title}</a></h3><audio src="https://bermudafunk.org/fileadmin/mp3_uploads/{date}_{hour}.mp3"></audio></div>'
        group = next(iter(archive_groups(document(entry()), now).values()))
        self.assertEqual(group[0][0], datetime(2026, 12, 10, 8))
        for body in [entry('Sonar'), entry('bermuda.music'), entry(hour='17'), entry(date='2026-12-01')]:
            self.assertEqual(archive_groups(document(body), now), {})

    def test_profile_description_is_used_instead_of_episode_sidebar(self):
        body = '<main><h1>Local Music</h1><div style="display:none"><p>A recurring local programme</p></div><div id="sendung1"></div><aside><p>Last episode details</p></aside></main>'
        self.assertEqual(programme_info(document(body)), ('Local Music','<p>A recurring local programme</p>'))
        self.assertIsNone(programme_info(document('<main><h1>Blank</h1><div></div></main>')))
