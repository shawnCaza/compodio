import unittest

from radio_scrape.radio_scrape.description_format import plain_description


class PlainDescriptionTests(unittest.TestCase):
    def test_preserves_typed_guillemets_while_removing_html(self):
        cases = (
            "<<OBUNTU>>",
            "&lt;&lt;OBUNTU&gt;&gt;",
            "<p><<OBUNTU>></p>",
            "<p>&#60;&#x3c;OBUNTU&#62;&gt;</p>",
            "&amp;lt;&amp;lt;OBUNTU&amp;gt;&amp;gt;",
        )
        for value in cases:
            with self.subTest(value=value):
                self.assertEqual(plain_description(value), "«OBUNTU»")

        self.assertEqual(
            plain_description("<p><<OBUNTU>> <b>en français</b><br>Suite.</p><p>«Ubuntu»</p>"),
            "«OBUNTU» en français\nSuite.\n\n«Ubuntu»",
        )
