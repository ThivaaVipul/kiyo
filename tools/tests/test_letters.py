from pathlib import Path

import pytest

from kiyo_tools.letters import AE_MARK, VOICED_MARK, helpers

GOLDEN = Path(__file__).parent / "data" / "letters_golden.psv"


def golden_rows() -> list[tuple[str, str, str]]:
    lines = GOLDEN.read_text(encoding="utf-8").splitlines()
    return [tuple(line.split("|")) for line in lines if line and not line.startswith("#")]


@pytest.mark.parametrize(("sinhala", "latin", "tamil"), golden_rows())
def test_golden(sinhala: str, latin: str, tamil: str) -> None:
    result = helpers(sinhala)
    assert (result.latin, result.tamil) == (latin, tamil)


def test_golden_list_covers_the_rules() -> None:
    rows = golden_rows()
    assert len(rows) >= 120
    assert any(VOICED_MARK in tamil for _, _, tamil in rows)
    assert any(AE_MARK in tamil for _, _, tamil in rows)
    assert any("\u200d" in sinhala for sinhala, _, _ in rows)


def test_joiners_change_nothing_in_the_helpers() -> None:
    joined = "\u0dc1\u0dca\u200d\u0dbb\u0dd3"
    plain = "\u0dc1\u0dca\u0dbb\u0dd3"
    assert helpers(joined) == helpers(plain)


def test_unknown_sinhala_character_is_refused() -> None:
    with pytest.raises(ValueError, match="U\\+0DDF"):
        helpers("\u0d9a\u0ddf")


def test_other_scripts_pass_through() -> None:
    assert helpers("Bus 138!").latin == "Bus 138!"
