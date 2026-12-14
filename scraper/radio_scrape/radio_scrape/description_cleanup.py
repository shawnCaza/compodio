"""Shared boundaries for show description cleanup."""

import re

BOILERPLATE = re.compile(
    r"(?ix)"
    r"\b(?:https?://|www\.)[^\s<>]+"
    r"|\b[\w.+-]+@[\w.-]+\.[a-z]{2,}\b"
    r"|\[\s*email\s+protected\s*\]"
    r"|\(\s*(?:re)?airs?\b[^()\n]*\)"
    r"|\b(?:re)?airs?\s+(?:the\s+(?:first|second)\s+of\s+)?every\s+"
    r"(?:other\s+|two\s+)?(?:weeks?|mondays?|tuesdays?|wednesdays?|thursdays?|"
    r"fridays?|saturdays?|sundays?)\b"
    r"|\b\d{1,2}(?::\d{2})?\s*[ap]m\b"
    r"|\b\d{2,4}(?:\.\d+)?\s*(?:am|fm)\b"
    r"|\b(?:cfrus?|cfros?|ciuts?|cjlos?|ckuts?|wmbrs?|wwozs?|tbd)\b"
)
MARKUP = re.compile(r"<(?:/?(?:p|div|li)\b|br\b)[^>]*>|<[^>]+>", re.IGNORECASE)
