"""Helper lines for a line of Sinhala: the same words in English letters and in Tamil letters.

The letter tables are data (data/letters.psv); this module only applies them. Rules are in
docs/ARCHITECTURE.md (Helper letters). Run `python -m kiyo_tools.letters "<sinhala>"` to try one.
"""

from __future__ import annotations

import sys
import unicodedata
from dataclasses import dataclass, field
from functools import cache
from pathlib import Path

TABLE = Path(__file__).parent / "data" / "letters.psv"

VIRAMA = "\u0dca"
JOINERS = ("\u200d", "\u200c")
TAMIL_PULLI = "\u0bcd"
TAMIL_NA_DENTAL = "\u0ba8"
SINHALA_NA = "\u0db1"
# ta, tha, da, dha: a na before these is spelled with the dental na in Tamil.
SINHALA_DENTALS = ("\u0dad", "\u0dae", "\u0daf", "\u0db0")
VOICED_MARK = "\u00b3"
AE_MARK = "\u1d43"


@dataclass(frozen=True)
class Entry:
    latin: str
    tamil: str
    voiced: bool
    ae: bool


@dataclass
class Table:
    cons: dict[str, Entry] = field(default_factory=dict)
    vowels: dict[str, Entry] = field(default_factory=dict)
    signs: dict[str, Entry] = field(default_factory=dict)
    special: dict[str, Entry] = field(default_factory=dict)


@dataclass(frozen=True)
class Helpers:
    latin: str
    tamil: str


@cache
def load_table(path: Path = TABLE) -> Table:
    table = Table()
    groups = {
        "cons": table.cons,
        "vowel": table.vowels,
        "sign": table.signs,
        "special": table.special,
    }
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line or line.startswith("#"):
            continue
        kind, si, latin, tamil, voiced, ae = line.split("|")
        groups[kind][si] = Entry(latin, tamil, voiced == "1", ae == "1")
    return table


def is_sinhala(ch: str) -> bool:
    return "\u0d80" <= ch <= "\u0dff"


def helpers(text: str, table: Table | None = None) -> Helpers:
    """English-letter and Tamil-letter lines for Sinhala text; other characters pass through."""
    table = table or load_table()
    text = "".join(ch for ch in text if ch not in JOINERS)
    latin: list[str] = []
    tamil: list[str] = []
    i = 0
    while i < len(text):
        ch = text[i]
        nxt = text[i + 1] if i + 1 < len(text) else ""
        if ch in table.cons:
            lat, tam, step = _syllable(text, i, nxt, table)
            latin.append(lat)
            tamil.append(tam)
            i += step
        elif ch in table.vowels:
            vowel = table.vowels[ch]
            latin.append(vowel.latin)
            tamil.append(vowel.tamil + (AE_MARK if vowel.ae else ""))
            i += 1
        elif ch in table.special:
            latin.append(table.special[ch].latin)
            tamil.append(table.special[ch].tamil)
            i += 1
        elif is_sinhala(ch):
            name = unicodedata.name(ch, "?")
            raise ValueError(f"no rule for Sinhala character U+{ord(ch):04X} {name}")
        else:
            latin.append(ch)
            tamil.append(ch)
            i += 1
    return Helpers("".join(latin), "".join(tamil))


def _syllable(text: str, i: int, nxt: str, table: Table) -> tuple[str, str, int]:
    """One consonant with its vowel sign or vowel killer: (latin, tamil, characters used)."""
    cons = table.cons[text[i]]
    base = cons.tamil
    if text[i] == SINHALA_NA:
        word_start = i == 0 or not is_sinhala(text[i - 1])
        after = text[i + 2] if nxt == VIRAMA and i + 2 < len(text) else ""
        if word_start or after in SINHALA_DENTALS:
            base = TAMIL_NA_DENTAL
    ae = False
    if nxt == VIRAMA:
        lat, tam, step = cons.latin, base + TAMIL_PULLI, 2
    elif nxt in table.signs:
        sign = table.signs[nxt]
        lat, tam, ae, step = cons.latin + sign.latin, base + sign.tamil, sign.ae, 2
    else:
        lat, tam, step = cons.latin + "a", base, 1
    if cons.voiced:
        tam += VOICED_MARK
    if ae:
        tam += AE_MARK
    return lat, tam, step


if __name__ == "__main__":
    result = helpers(sys.argv[1])
    sys.stdout.reconfigure(encoding="utf-8")
    print(result.latin)
    print(result.tamil)
