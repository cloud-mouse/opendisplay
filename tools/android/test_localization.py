"""Check receiver UI resources without an emulator or the Android SDK."""
import re
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path


RES = Path(__file__).resolve().parents[2] / "Android/app/src/main/res"


def strings(folder):
    entries = ET.parse(RES / folder / "strings.xml").findall("string")
    return {entry.attrib["name"]: "".join(entry.itertext()) for entry in entries}


class ReceiverLocalizationTests(unittest.TestCase):
    def test_chinese_translates_every_string_and_preserves_format_arguments(self):
        default = strings("values")
        chinese = strings("values-zh")
        self.assertEqual(default.keys(), chinese.keys())
        for key, source in default.items():
            with self.subTest(string=key):
                self.assertTrue(chinese[key].strip())
                argument = r"%\d+\$(?:\.\d+)?[dfs]"
                self.assertCountEqual(re.findall(argument, source), re.findall(argument, chinese[key]))

    def test_language_picker_includes_english_and_simplified_chinese(self):
        locales = ET.parse(RES / "xml/locales_config.xml").findall("locale")
        names = {item.attrib["{http://schemas.android.com/apk/res/android}name"] for item in locales}
        self.assertTrue({"en", "zh-Hans"} <= names)
