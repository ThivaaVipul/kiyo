"""Sinhala as the SinhalaVITS voices read it: their own Sinhala-to-Roman front end.

The voices were trained on romanized Sinhala, so every phrase goes through the same mapping first.
The mapping is data (data/dialog_roman.psv, MPL-2.0, from the models' romanizer.py); this module
applies it with the same result as the original. Try one: python -m kiyo_tools.romanize "<sinhala>"
"""

from __future__ import annotations

import sys
import unicodedata
from dataclasses import dataclass
from functools import cache
from pathlib import Path

TABLE = Path(__file__).parent / "data" / "dialog_roman.psv"
ZWJ = "\u200d"


@dataclass(frozen=True)
class RomanTable:
    cons: dict[str, str]
    # Vowel signs and the vowel killer; the empty key is the vowel of a bare consonant.
    signs: dict[str, str]
    specials: dict[str, str]


@cache
def load_table(path: Path = TABLE) -> RomanTable:
    groups: dict[str, dict[str, str]] = {"cons": {}, "sign": {}, "special": {}}
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line or line.startswith("#"):
            continue
        kind, si, roman = line.split("|")
        groups[kind][si] = roman
    return RomanTable(groups["cons"], groups["sign"], groups["special"])


def romanize(text: str, table: RomanTable | None = None) -> str:
    """The romanized text a voice is given; characters without a rule pass through."""
    table = table or load_table()
    # The table knows only the composed vowel signs, which NFC guarantees.
    text = unicodedata.normalize("NFC", text).replace(ZWJ, "")
    out: list[str] = []
    i = 0
    while i < len(text):
        ch, pair = text[i], text[i : i + 2]
        if ch in table.cons:
            sign = pair[1:] if pair[1:] in table.signs else ""
            out.append(table.cons[ch] + table.signs[sign])
            i += 1 + len(sign)
        elif len(pair) == 2 and pair in table.specials:
            out.append(table.specials[pair])
            i += 2
        else:
            out.append(table.specials.get(ch, ch))
            i += 1
    return "".join(out)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    print(romanize(sys.argv[1]))
