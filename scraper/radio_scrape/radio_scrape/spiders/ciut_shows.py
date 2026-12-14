from html import escape
import re
from typing import Generator

import scrapy

from radio_scrape.radio_scrape.description_format import format_description
from radio_scrape.radio_scrape.items import ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import show_pipelines


class CiutShowsSpider(scrapy.Spider):
    name = "ciut_shows"
    custom_settings = {
        "ITEM_PIPELINES": show_pipelines(),
        "HTTPERROR_ALLOWED_CODES": [404],
    }
    allowed_domains = ["ciut.fm"]
    start_urls = ["https://ciut.fm/show-list/"]

    def parse(
        self, response: scrapy.http.Response
    ) -> Generator[scrapy.Request, None, None]:
        for show_url in response.xpath("//p/a/@href"):
            yield scrapy.Request(show_url.get(), callback=self.parse_show)

    def parse_show(
        self, response: scrapy.http.Response
    ) -> Generator[ShowItem, None, None]:

        if response.status == 404:
            return

        shows_to_skip = ["Rainbow Country", "Democracy Now", "Canadaland", "Shows"]

        show = ShowItem()

        show["showName"] = show_name(response)

        if any(skip_show in show["showName"] for skip_show in shows_to_skip):
            return

        show["img"] = img_url(response)

        show["desc"] = desc(response)

        host = response.xpath("//p/strong[contains(text(),'Host')]/text()").get()
        show["host"] = host.split(":")[1] if host != None else None

        show["internal_link"] = response.url

        show["ext_link"] = response.xpath(
            "//h1/../p[contains(text(),'Web')]/a/@href"
        ).get()

        email = response.xpath("//h1/../p[contains(text(),'Contact')]/a/@href").get()
        show["email"] = email.replace("mailto:", "") if email != None else None

        show["source"] = "ciut"

        try:
            sched = schedule(response)
            show["duration"] = calculate_duration(sched)
        except:
            show["duration"] = 0

        yield show


def img_url(response) -> str | None:
    # Different pages use different methods to include images. Some are more likely to be the show image than others.

    img_bg = response.xpath(
        "//div[contains(@style,'image') and contains(@style,'padding')]"
    ).get()

    img_wrapper = response.xpath(
        "//div[contains(@class,'image_wrapper')]/img/@data-src"
    ).get()

    img_wrapper_alt = response.xpath(
        "//div[contains(@class,'image_wrapper')]/img/@src"
    ).get()

    img_tag = response.xpath(
        "//div[@id='Content']//img[not (contains(@alt, 'parallax'))]/@data-src"
    ).get()

    if img_bg:
        # extract image link out of style definition
        return img_bg.split("background-image:url(")[1].split(")")[0]
    elif img_wrapper:
        return img_wrapper
    elif img_wrapper_alt:
        return img_wrapper_alt
    elif img_tag:
        return img_tag
    else:
        return None


DESCRIPTION_METADATA = re.compile(
    r"^(?:hosts?\s*:|contact\s*:|web(?:site)?\s*:|e-?mail\s*:|"
    r"(?:twitter|instagram|facebook)\s*:|technical production by\b)|"
    r"^(?:(?:airing |repeats? )?(?:mon|tues|wednes|thurs|fri|satur|sun)days?\s+)?"
    r"\d{1,2}(?::\d{2})?\s*(?:am|pm)?\s*[-–—]\s*\d{1,2}(?::\d{2})?\s*(?:am|pm)\b",
    re.IGNORECASE,
)


def desc(response) -> str:
    heading = response.css(".column_attr h1") or response.css("h1")
    paragraphs = []
    if heading:
        title = heading[0].xpath("normalize-space(.)").get(default="").casefold().rstrip("!.")
        for block in heading[0].xpath("following-sibling::*"):
            text = block.xpath("normalize-space(.)").get(default="").strip()
            if paragraphs and re.fullmatch(
                r"hosts?\s*:|listen to (?:the latest episode|past shows)[\s:.!]*",
                text, re.IGNORECASE,
            ):
                break
            if (block.root.tag in {"p", "div"} and text
                    and text.casefold().rstrip("!.") != title
                    and not DESCRIPTION_METADATA.search(text)):
                paragraphs.append(block)
    if description := format_description(paragraphs):
        return description

    # Some older templates put the biography outside the title's container.
    fallback = response.xpath("(//p[string-length(normalize-space(.)) > 100])[1]")
    if description := format_description(fallback):
        return description

    meta = response.css('meta[name="description"]::attr(content)').get(default="").strip()
    if not meta or meta == "Just another WordPress site":
        return ""
    # Feed the fallback through the same escaping and length limit as visible text.
    return format_description([scrapy.Selector(text=f"<p>{escape(meta, quote=False)}</p>").css("p")[0]])


def schedule(response) -> str:
    return response.xpath(
        "//p/*[self::strong or self::b][contains(translate(text(), 'AM', 'am'),'am-') or contains(translate(text(), 'PM', 'pm'),'pm-')]/text()"
    ).get()


def calculate_duration(sched) -> int:

    # create tuple of just the start and end hours for show (assumes all shows in schedule start on the hour.)
    hours = tuple(
        int(time) for time in re.findall(r"(\d{1,2})(?::00)?(?:\s)?(?:am|pm)", sched)
    )
    if len(hours) != 2:
        # If we can't find two times in the schedule, then we can't calculate the duration.
        # Use zero to indicate length is unknown.
        return 0

    # assumes no show is > 12 hours in length
    duration_hours = (
        hours[1] - hours[0] if hours[1] - hours[0] > 0 else hours[1] - hours[0] + 12
    )

    duration_seconds = duration_hours * 60 * 60

    return duration_seconds


def show_name(response) -> str:

    # Usually the show title is in the H1 tag
    if response.xpath("//h1/text()").get():
        name = response.xpath("//h1/text()").get()
    else:
        # if no H1 tag, then let's try the title tag
        name = response.xpath("//title/text()").get().split(" - ")[0]

    return name


if __name__ == "__main__":
    from scrapy.crawler import CrawlerProcess

    process = CrawlerProcess(
        {"USER_AGENT": "Mozilla/4.0 (compatible; MSIE 7.0; Windows NT 5.1)"}
    )

    process.crawl(CiutShowsSpider)
    process.start()
