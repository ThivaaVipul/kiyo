import unicodedata
from pathlib import Path

import pytest

from kiyo_tools.romanize import load_table, romanize

GOLDEN = Path(__file__).parent / "data" / "dialog_roman_golden.psv"


def golden_rows() -> list[tuple[str, str]]:
    lines = GOLDEN.read_text(encoding="utf-8").splitlines()
    return [tuple(line.split("|")) for line in lines if line and not line.startswith("#")]


@pytest.mark.parametrize(("sinhala", "roman"), golden_rows())
def test_matches_the_original_front_end(sinhala: str, roman: str) -> None:
    assert romanize(sinhala) == roman


def test_golden_list_covers_the_tricky_parts() -> None:
    sinhala = "".join(si for si, _ in golden_rows())
    assert "\u200d" in sinhala
    assert "\u0d9e\u0dca" in sinhala
    assert len(golden_rows()) >= 30


def test_decomposed_vowel_signs_read_like_composed_ones() -> None:
    composed = "\u0d9a\u0ddc\u0dc4\u0ddc\u0db8\u0daf"
    decomposed = unicodedata.normalize("NFD", composed)
    assert decomposed != composed
    assert romanize(decomposed) == romanize(composed) == "kohomada"


def test_characters_without_a_rule_pass_through() -> None:
    assert romanize("Bus 138!") == "Bus 138!"


def test_table_keeps_the_first_spelling_only() -> None:
    table = load_table()
    assert table.signs[""] == "a"
    assert table.signs["\u0dca"] == ""
    assert table.cons["\u0dc2"] == "\u015f"
    assert len(table.cons) == 40
