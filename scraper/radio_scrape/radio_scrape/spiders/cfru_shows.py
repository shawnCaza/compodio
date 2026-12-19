import re
import scrapy
from radio_scrape.radio_scrape.description_format import format_description
from radio_scrape.radio_scrape.items import ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import show_pipelines


DESCRIPTION_WRAPPERS = {"page", "section", "layoutArea", "column"}
NON_DESCRIPTION = re.compile(
    r"^(?:host(?:ed)?\s+by\b|hosts?\s*:|present(?:ed)?\s+by\b|"
    r"contact\b|e-?mail\b|website\b|follow\s+us\b|social\s+media\b|"
    r"archives?\b|schedule\b|genres?\s*:|categor(?:y|ies)\s*:|themes?\s*:|"
    r"tags?\s*:|(?:listen|tune in)\s+(?:live|now|at|on)\b)\s*",
    re.IGNORECASE,
)
METADATA_CLASS = re.compile(
    r"^(?:hosts?|presenters?|genres?|categor(?:y|ies)|themes?|tags?|"
    r"show[-_]time|schedule|links?|social|contact|email|widget|player|"
    r"navigation|button|hidden)(?:[-_]|$)", re.IGNORECASE,
)
HOST_LABEL = re.compile(r"^(?:hosted\s+by\b|hosts?\s*:)\s*", re.IGNORECASE)


def hidden_markup(element):
    style = element.attrib.get("style", "")
    return (
        "hidden" in element.attrib
        or element.attrib.get("aria-hidden", "").lower() == "true"
        or re.search(r"(?:^|;)\s*(?:display\s*:\s*none|visibility\s*:\s*hidden)\b", style, re.I)
    )


def non_prose_markup(element):
    return hidden_markup(element) or any(
        METADATA_CLASS.match(name) for name in element.attrib.get("class", "").split()
    )


def description_blocks(container):
    """Walk only the known prose structures within CFRU's description box."""
    for child in container.xpath("./*"):
        if non_prose_markup(child):
            continue
        tag = child.root.tag
        if tag == "p":
            yield child
        elif tag == "div":
            classes = set(child.attrib.get("class", "").split())
            direction = child.attrib.get("dir")
            if classes and not classes <= DESCRIPTION_WRAPPERS:
                continue
            if not classes and direction not in {"auto", "ltr", "rtl"}:
                continue
            if child.xpath("./p | ./div"):
                yield from description_blocks(child)
            elif direction in {"auto", "ltr", "rtl"}:
                yield child


def cfru_description(show):
    paragraphs = []
    for container in show.css("div.description"):
        if non_prose_markup(container):
            continue
        for block in description_blocks(container):
            # Permit inline typography, but not embedded widgets/navigation.
            if block.xpath(".//*[not(self::span or self::b or self::strong or self::i "
                           "or self::em or self::u or self::br or self::a or self::small "
                           "or self::sup or self::sub or self::s)]"):
                continue
            if any(non_prose_markup(element) for element in block.xpath(".//*")):
                continue
            value = format_description([block])
            if not value or "http" in value.lower() or NON_DESCRIPTION.match(value) or re.fullmatch(
                r"(?:www\.\S+|\S+@\S+\.\S+)", value, re.IGNORECASE
            ):
                continue
            # A standalone anchor is a link, not descriptive prose.
            if block.xpath(".//a") and not block.xpath(
                ".//text()[normalize-space() and not(ancestor::a)]"
            ):
                continue
            # A <br>-separated metadata label isn't part of a prose paragraph.
            lines = [line for line in value.splitlines() if not NON_DESCRIPTION.match(line)]
            value = "\n".join(lines).strip()
            if value and value not in paragraphs:
                paragraphs.append(value)
    return "\n\n".join(paragraphs)


def cfru_hosts(show):
    """Use the dedicated station host field, not names mentioned in prose."""
    names = []
    for element in show.css("div.hosts"):
        if hidden_markup(element):
            continue
        value = format_description([element], omit=[
            child for child in element.xpath(".//*") if hidden_markup(child) or any(
                METADATA_CLASS.match(name) and not re.match(r"^(?:hosts?|presenters?)(?:[-_]|$)", name, re.I)
                for name in child.attrib.get("class", "").split()
            )
        ])
        value = HOST_LABEL.sub("", " ".join(value.split())).strip(" :")
        if value and value.lower() != "hosted by" and value not in names:
            names.append(value)
    return ", ".join(names)[:150] or None


class CfruShowsSpider(scrapy.Spider):
    name = "cfru_shows"
    custom_settings = {"ITEM_PIPELINES": show_pipelines()}
    allowed_domains = ["cfru.ca"]
    start_urls = ["https://www.cfru.ca/shows/"]

    def parse(self, response):
        shows_to_skip = [
            "A Fill-In Broadcast",
            "Your Show Here",
            "CFRU Rebroadcast",
            "BBC News",
            "Rebroadcast",
        ]
        shows = {}

        for day_column in response.css("div.schedule-day"):
            for show in day_column.css("div.schedule-showWrapper"):
                current_show = ShowItem()

                # print(show.xpath(".//div[@class='links']/a[text()='archives']/@href").get())
                current_show["showName"] = show.xpath(
                    ".//a[@class='showTitle']/text()"
                ).get()

                if (
                    current_show["showName"] and all(
                        skip_show not in current_show["showName"]
                        for skip_show in shows_to_skip
                    )
                ):
                    current_show["img"] = show.xpath(
                        ".//div[@class='show_image']/img/@src"
                    ).get()

                    current_show["desc"] = cfru_description(show)
                    current_show["host"] = cfru_hosts(show)
                    current_show["internal_link"] = show.xpath(
                        ".//div[@class='links']/a[text()='archives']/@href"
                    ).get()
                    current_show["ext_link"] = show.xpath(
                        ".//div[@class='links']/a[text()='website']/@href"
                    ).get()
                    current_show["email"] = (
                        show.xpath(".//div[@class='links']/a[text()='email']/@href")
                        .get(default="")
                        .replace("mailto:", "")
                    )
                    current_show["source"] = "cfru"
                    current_show["duration"] = (
                        60 * 60
                    )  # all eps are broken into 1hr segments

                    previous = shows.setdefault(current_show["showName"], current_show)
                    # Repeated schedule slots may have different metadata. Keep the
                    # first slot, but fill missing fields from subsequent slots.
                    for field in ("desc", "host", "img", "ext_link", "email"):
                        if not previous.get(field) and current_show.get(field):
                            previous[field] = current_show[field]

        yield from shows.values()

    {
        # <div class="category-box category_15 showtime" style="height:70.450097847358px ">
        #                                              <a class="showTitle">The Kookoo Bananas Variety Hour</a>
        #                                              <div class="hover show">
        #                                                  <button type="button" class="close" data-dismiss="alert">×</button>
        #                                                  <div class="show_image">
        #                                                      <img src="https://www.cfru.ca/wp-content/uploads/2018/04/The-Kookoo-Bananas-Variety-Hour.jpg" alt="The Kookoo Bananas Variety Hour">
        #                                                  </div>
        #                                                  <div class="copy">
        #                                                      <h2>The Kookoo Bananas Variety Hour</h2>
        #                                                      <div class="show_time">
        #                                                          <span> sunday </span>
        #                                                          <span> 10:00 am to </span>
        #                                                          <span> 11:00 am </span>
        #                                                      </div>
        #                                                      <div class="hosts">
        #                                                          hosted by
        #                                                          Curtis Walker &amp; kids                                                     </div>
        #                                                      <div class="description"><p>The Kookoo Bananas Variety Hour is a family-friendly show jam-packed with kiddie records, weirdo pop culture, and songs sung by robots, animals, and even kids! Hosted by Cap’n Kookoo &amp; The Banana Brats.</p>
        # </div>
        #                                                      <div class="links">
        #                                                          <a target="_blank" href="https://www.cfru.ca/?s=The%20Kookoo%20Bananas%20Variety%20Hour&amp;posttype_search=mcm_recording">archives</a>
        #                                                          <a target="_blank" href="https://www.cfru.ca/www.facebook.com/KookooBananas">website</a>
        #                                                          <a target="_blank" href="mailto:kookookoobananas@gmail.com">email</a>
        #                                                      </div>
        #                                                      <div class="category_15 category_icon"></div>
        #                                                  </div>
        #                                              </div>
        #                                             </div>
    }

    def get_cat():
        """Returns dict which acts as a map of category ids:category names. Made from scaping the category legend on the page. Needed to map show category ids to actual categories"""
        pass
