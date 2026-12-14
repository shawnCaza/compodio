from datetime import datetime
import unittest

from scrapy.http import Response

from radio_scrape.radio_scrape.spiders.threed import ADELAIDE, AUDIO_HOST, ThreedEpisodesSpider, airtime, programme, recording


SCHEDULE = [{"week_of_the_day": "Monday", "week_option": week,
             "start_time": "2:00 pm", "end_time": "4:00 pm"} for week in ("odd", "even")]


def episode(**changes):
    return {"date": "2026-11-30", "has_recording": True,
            "recording_url": f"https://{AUDIO_HOST}/2026-11-30-Mon/Mondo%20Trasho-2026-11-30-Mon.mp3",
            "recording_size": 87022809, **changes}


class ThreedTests(unittest.TestCase):
    def test_finished_recordings_use_adelaide_airtime_and_preserve_encoded_url(self):
        result = recording(episode(), SCHEDULE, datetime(2026, 12, 10, tzinfo=ADELAIDE))
        self.assertEqual(result[0], datetime(2026, 11, 29, 22, 30))
        self.assertIn("Mondo%20Trasho", result[1])
        self.assertEqual(result[2:], (87022809, 7200))
        self.assertIsNone(recording(episode(), SCHEDULE, datetime(2026, 11, 30, 16, 2, tzinfo=ADELAIDE)))
        self.assertIsNone(recording(episode(), SCHEDULE, datetime(2027, 1, 1, tzinfo=ADELAIDE)))

    def test_ambiguous_schedules_external_urls_and_wrong_recording_dates_are_rejected(self):
        now = datetime(2026, 12, 10, tzinfo=ADELAIDE)
        ambiguous = SCHEDULE + [{"week_of_the_day": "Monday", "start_time": "3:00 pm", "end_time": "5:00 pm"}]
        self.assertIsNone(recording(episode(), ambiguous, now))
        for changes in ({"recording_size": "87022809"}, {"has_recording": False},
                        {"recording_url": "https://example.com/audio.mp3"},
                        {"recording_url": episode()["recording_url"].replace("/2026-11-30-Mon/", "/2026-11-23-Mon/")}):
            self.assertIsNone(recording(episode(**changes), SCHEDULE, now))
        self.assertIsNone(airtime(datetime(2026, 4, 5).date(), [{"week_of_the_day": "Sunday", "start_time": "2:00 am", "end_time": "4:00 am"}]))

    def test_reported_size_must_match_finished_file(self):
        spider = ThreedEpisodesSpider()
        response = Response(episode()["recording_url"], status=206, body=b"xx",
                            headers={"Content-Type": "audio/mpeg", "Content-Range": "bytes 0-1/12345"})
        self.assertEqual(len(list(spider.parse_audio(response, 1, datetime(2026, 11, 30), 12345))), 1)
        self.assertEqual(list(spider.parse_audio(response, 1, datetime(2026, 11, 30), 12346)), [])

    def test_generic_presenter_art_is_omitted(self):
        details = programme({"name": "Rock &amp; Roll", "slug": "rock-roll", "acf": {
            "shows_schedule": SCHEDULE, "program_featured_image": {
                "url": "https://threedradio.com/wp-content/uploads/Presenter-image-16_9.jpg"}}})
        self.assertEqual(details["title"], "Rock & Roll")
        self.assertIsNone(details["image"])

    def test_programme_excerpt_fills_empty_description_but_not_a_full_description(self):
        fields = {"shows_schedule": SCHEDULE, "show_description": "<p>&nbsp;</p>",
                  "show_excerpt": "An hour of blues & roots.\r\nLocal and international releases."}
        row = {"name": "Blues Power", "slug": "blues-power", "acf": fields}
        self.assertEqual(programme(row)["description"], "An hour of blues &amp; roots.<br>Local and international releases.")
        fields["show_description"] = "<p>Full programme description.</p>"
        self.assertEqual(programme(row)["description"], fields["show_description"])
