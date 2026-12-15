"""Convert extracted descriptions to plain text with paragraph and line breaks."""

from html import unescape
import re

from lxml import html


MARKUP = re.compile(r"</?[a-z][\w:.-]*(?=[\s/>]|$)|<!--|<!doctype\b", re.IGNORECASE)
LEFT_ANGLE = r"(?:<|&lt;|&#0*60;|&#x0*3c;)"
RIGHT_ANGLE = r"(?:>|&gt;|&#0*62;|&#x0*3e;)"
ANGLE_QUOTES = re.compile(
    rf"{LEFT_ANGLE}{{2}}((?:(?!{LEFT_ANGLE}|{RIGHT_ANGLE})[^\r\n])+){RIGHT_ANGLE}{{2}}",
    re.IGNORECASE,
)
PROTECTED_EMAIL = re.compile(r"\[email\s+protected\]", re.IGNORECASE)
SENTENCE_BREAK = re.compile(r"(?<=[.!?])[ \t]+")
CONTACT_LEAD_IN = re.compile(r"\b(?:contact|e-?mail|reach|send|write)\b.*(?:\b(?:at|to)\s*:?|:)$", re.IGNORECASE)
RADIOX_EMAIL_NOTICE = re.compile(
    r"(?:→[ \t]*)?Diese\s+E-Mail-Adresse\s+ist\s+vor\s+Spambots\s+geschützt!\s*"
    r"Zur\s+Anzeige\s+muss\s+JavaScript\s+eingeschaltet\s+sein!",
    re.IGNORECASE,
)


def omit_radiox_email_notice(description):
    """Drop Radio X's stock email notice while keeping nearby links and credits."""
    if not description:
        return description
    cleaned, count = RADIOX_EMAIL_NOTICE.subn("", description)
    if not count:
        return description
    return re.sub(r"\n(?:[ \t]*\n){2,}", "\n\n", cleaned).strip()


def omit_protected_email_sentences(description):
    """Drop sentences with an obscured address and any dangling contact lead-in."""
    if not description or not PROTECTED_EMAIL.search(description):
        return description

    lines = []
    last_nonempty = None
    for line in description.splitlines():
        if PROTECTED_EMAIL.search(line):
            if not PROTECTED_EMAIL.sub("", line).strip(" <>.:;") and last_nonempty is not None:
                previous = SENTENCE_BREAK.split(lines[last_nonempty])
                if CONTACT_LEAD_IN.search(previous[-1]):
                    lines[last_nonempty] = " ".join(previous[:-1])
            line = " ".join(
                sentence for sentence in SENTENCE_BREAK.split(line)
                if not PROTECTED_EMAIL.search(sentence)
            )
            if not line:
                continue
        if line:
            last_nonempty = len(lines)
        lines.append(line)

    return re.sub(r"\n{3,}", "\n\n", "\n".join(lines)).strip()


def plain_description(value, *, preserve_newlines=False):
    """Normalize legacy HTML, encoded HTML, and already-plain descriptions."""
    if value is None:
        return None
    while True:
        # Double angles can be typed guillemets, even inside scraped HTML.
        value = ANGLE_QUOTES.sub(r"«\1»", value)
        if MARKUP.search(value):
            cleaned = _format_elements(
                [html.fragment_fromstring(value, create_parent="div")],
                preserve_newlines=preserve_newlines,
            )
            preserve_newlines = True
        else:
            cleaned = unescape(value)
        if cleaned == value:
            break
        value = cleaned
    value = value.replace("\r\n", "\n").replace("\r", "\n").replace("\xa0", " ")
    value = "\n".join(line.strip() for line in value.split("\n"))
    return re.sub(r"\n{3,}", "\n\n", value).strip()[:4000].rstrip()


def format_description(elements, *, omit=()):
    text = _format_elements(
        (selector.root for selector in elements), {selector.root for selector in omit},
    )
    return plain_description(text, preserve_newlines=True)


def _format_elements(elements, excluded=(), *, preserve_newlines=False):
    blocks = {
        "p", "div", "blockquote", "li", "h1", "h2", "h3", "h4", "h5", "h6",
        "section", "article", "center", "ul", "ol", "table", "tr",
    }
    paragraphs = []
    lines = []
    text = []

    def end_line():
        raw = "".join(text)
        parts = raw.split("\n") if preserve_newlines else [raw]
        lines.extend(" ".join(part.split()) for part in parts)
        text.clear()

    def end_paragraph():
        end_line()
        if any(lines):
            paragraphs.append("\n".join(lines).strip())
        lines.clear()

    def read(element):
        tag = element.tag
        if element in excluded or not isinstance(tag, str) or tag in {
            "script", "style", "template", "iframe", "form",
        }:
            return
        if tag == "br" or tag == "hr":
            end_line()
            return
        if tag in blocks:
            end_paragraph()
        if tag in {"td", "th"}:
            text.append(" ")
        text.append(element.text or "")
        for child in element:
            read(child)
            text.append(child.tail or "")
        if tag in blocks:
            end_paragraph()

    for element in elements:
        read(element)
        end_paragraph()

    return "\n\n".join(paragraphs)
