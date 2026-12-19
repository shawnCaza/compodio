import unittest

from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.spiders.cfru_shows import CfruShowsSpider, cfru_description, cfru_hosts


class CfruShowsTests(unittest.TestCase):
    def test_host_field_uses_visible_marked_hosts_only(self):
        page = HtmlResponse("https://www.cfru.ca/shows/", encoding="utf-8", body="""
            <div class="description"><p>Hosted by Someone Else.</p></div>
            <div class="hosts" style="display: none">Hidden host</div>
            <div class="hosts">HOSTED BY <span class="host">DJ A</span>
                and <span class="host">DJ B</span><span hidden>Hidden</span></div>
        """)
        self.assertEqual(cfru_hosts(page), "DJ A and DJ B")
        self.assertEqual(cfru_description(page), "")

    def test_verified_structures_are_supported_without_unrelated_blocks(self):
        page = HtmlResponse("https://www.cfru.ca/shows/", encoding="utf-8", body="""
            <div class="description">
              <div dir="ltr">New music from Canadian artists.</div>
              <p><span>Indie music and <i>alternative</i> rock.</span></p>
              <div class="page"><div class="section"><div class="layoutArea">
                <div class="column"><p>Rock and shoegaze.</p></div>
              </div></div></div>
              <p>Old-fashioned direct prose.</p>
              <div dir="auto">Interviews with musicians.</div>
              <p><span>Hosted by DJ Test</span></p>
              <p><a href="https://example.com">Website</a></p>
              <p>https://example.com</p>
              <p>Contact our presenter.</p>
              <p>Genre: Jazz</p>
              <p>Theme: Music</p>
              <p class="category_15">Alternative Rock</p>
              <p><span class="genre-label">Pop</span></p>
              <div dir="auto" class="show-time">Monday at 4 pm</div>
              <p style="display: none">Hidden inline text.</p>
              <p><span>Local artist interviews.</span><br>Category: Talk</p>
              <p>dj@example.com</p>
              <p hidden>Hidden text.</p>
              <div class="widget"><p>Unrelated ad.</p></div>
              <div class="page"><div class="social"><p>Follow this account.</p></div></div>
              <p><iframe src="https://example.com"></iframe>Player content</p>
            </div>
            <div class="hosts">DJ Test</div><p>Outside the description.</p>
        """)
        self.assertEqual(cfru_description(page), "\n\n".join([
            "New music from Canadian artists.", "Indie music and alternative rock.",
            "Rock and shoegaze.", "Old-fashioned direct prose.", "Interviews with musicians.",
            "Local artist interviews.",
        ]))

    def test_later_schedule_slot_can_fill_missing_description_and_explicit_hosts(self):
        def show(description, host):
            return f"""
                <div class="schedule-showWrapper">
                    <a class="showTitle">Example</a>
                    <div class="description">{description}</div>
                    <div class="hosts">{host}</div>
                    <div class="links"><a href="/archives">archives</a>
                        <a href="">website</a><a href="mailto:">email</a></div>
                </div>
            """
        page = HtmlResponse("https://www.cfru.ca/shows/", encoding="utf-8", body=
            '<div class="schedule-day">' + show("", "") + "</div>" +
            '<div class="schedule-day">' + show("<p><b>Jazz.</b></p>", "Hosted by <span>A</span> and <span>B</span>") + "</div>"
        )
        item, = CfruShowsSpider().parse(page)
        self.assertEqual(item["desc"], "Jazz.")
        self.assertEqual(item["host"], "A and B")
