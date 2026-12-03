"""One test per refusal of kiyo_tools.check, each on an edited copy of the sample course."""

import shutil
import unicodedata
from collections.abc import Callable
from pathlib import Path

import pytest

from kiyo_tools.check import main, problems
from kiyo_tools.clips import load_lock, save_lock

HELLO = "content/lessons/01-hello.yaml"
SHOP = "content/lessons/02-shop.yaml"
CAST = "content/cast.yaml"
LOCK = "content/audio.lock.json"
LETTERS = "content/letters.yaml"
SIGNS = "content/signs.yaml"
ZWJ = chr(0x200D)
ZWNJ = chr(0x200C)
SINHALA_RULE = "Sinhala text allows its own letters, space and . , ? !"
TAMIL_RULE = "Tamil text allows its own letters, space and . , ? !"

Edit = Callable[..., None]  # the edit fixture in conftest.py


def found(root: Path, audio: bool = False) -> list[str]:
    return [str(problem) for problem in problems(root, audio=audio)]


def change_phrase(edit: Edit, path: str, index: int, field: str, change: Callable) -> None:
    """Sets one field of a phrase to change(its value)."""
    edit(path, lambda d: d["phrases"][index].update({field: change(d["phrases"][index][field])}))


def test_the_sample_course_passes(voiced: Path) -> None:
    assert found(voiced, audio=True) == []


def test_a_malformed_field(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d.update(dialogue="none"))
    assert found(root) == [f"{HELLO}: dialogue: must be a list, not text"]


def test_a_bad_lesson_id(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d.update(id="Hello"))
    assert f"{HELLO}: id: bad lesson id; use [a-z][a-z0-9-]*" in found(root)


def test_a_lesson_id_that_doesnt_match_its_file_name(root: Path) -> None:
    (root / HELLO).rename(root / "content/lessons/01-hi.yaml")
    message = "doesn't match the file name NN-<lesson id>.yaml"
    assert found(root) == [f"content/lessons/01-hi.yaml: id: {message}"]


def test_a_duplicated_lesson_id(root: Path) -> None:
    shutil.copy(root / HELLO, root / "content/lessons/03-hello.yaml")
    copy = "content/lessons/03-hello.yaml"
    assert f"{copy}: id: lesson 'hello' is defined twice" in found(root)
    assert f"{copy}: phrases[0].id: phrase 'hello.ayubowan' is defined twice" in found(root)


def test_a_duplicated_lesson_number(root: Path) -> None:
    (root / SHOP).rename(root / "content/lessons/01-shop.yaml")
    assert found(root) == ["content/lessons/01-shop.yaml: file: lesson number 01 is used twice"]


def test_a_bad_unit_id(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d.update(unit="First words"))
    assert found(root) == [f"{HELLO}: unit: bad id; use [a-z][a-z0-9-]*"]


def test_a_bad_phrase_slug(root: Path, edit: Edit) -> None:
    change_phrase(edit, SHOP, 4, "id", lambda _: "shop.Thee")
    message = "bad phrase id; use shop.<slug>, the slug [a-z0-9][a-z0-9-]*"
    assert found(root) == [f"{SHOP}: phrases[4].id: {message}"]


def test_a_phrase_id_from_another_lesson(root: Path, edit: Edit) -> None:
    change_phrase(edit, SHOP, 4, "id", lambda _: "hello.thee")
    assert found(root)[0].startswith(f"{SHOP}: phrases[4].id: bad phrase id; use shop.<slug>")


def test_a_duplicated_phrase_id(root: Path, edit: Edit) -> None:
    change_phrase(edit, SHOP, 4, "id", lambda _: "shop.kiyada")
    assert found(root) == [f"{SHOP}: phrases[4].id: phrase 'shop.kiyada' is defined twice"]


def test_an_unknown_speaker(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d["dialogue"][0].update(speaker="stranger"))
    assert found(root) == [f"{HELLO}: dialogue[0].speaker: unknown speaker 'stranger'"]


def test_an_unknown_phrase(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d["dialogue"][0].update(phrase="hello.nothing"))
    assert found(root) == [f"{HELLO}: dialogue[0].phrase: unknown phrase 'hello.nothing'"]


def test_a_phrase_taught_in_a_later_lesson(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d["dialogue"][0].update(phrase="shop.wathura"))
    message = "'shop.wathura' is taught later, in 'shop'"
    assert found(root) == [f"{HELLO}: dialogue[0].phrase: {message}"]


def test_too_few_phrases(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d["phrases"].pop(2))
    assert found(root) == [f"{HELLO}: phrases: teaches 5; a lesson teaches 6 to 10"]


def test_too_many_phrases(root: Path, edit: Edit) -> None:
    edit(
        HELLO,
        lambda d: d["phrases"].extend(
            [{**d["phrases"][1], "id": f"hello.extra-{n}"} for n in range(5)]
        ),
    )
    assert found(root) == [f"{HELLO}: phrases: teaches 11; a lesson teaches 6 to 10"]


def test_too_few_dialogue_lines(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d["dialogue"].pop())
    assert found(root) == [f"{HELLO}: dialogue: has 3 lines; a dialogue has 4 to 8"]


def test_too_many_dialogue_lines(root: Path, edit: Edit) -> None:
    edit(SHOP, lambda d: d["dialogue"].extend(d["dialogue"][:4]))
    assert found(root) == [f"{SHOP}: dialogue: has 9 lines; a dialogue has 4 to 8"]


def test_fewer_than_two_sources(root: Path, edit: Edit) -> None:
    change_phrase(edit, HELLO, 0, "checked", lambda _: ["wiktionary", "wiktionary"])
    assert found(root) == [f"{HELLO}: phrases[0].checked: needs at least two different sources"]


def test_a_source_missing_from_sources_yaml(root: Path, edit: Edit) -> None:
    change_phrase(edit, HELLO, 0, "checked", lambda _: ["wiktionary", "hearsay"])
    message = "not in content/sources.yaml: hearsay"
    assert found(root) == [f"{HELLO}: phrases[0].checked: {message}"]


def test_sinhala_that_is_not_nfc(root: Path, edit: Edit) -> None:
    change_phrase(edit, HELLO, 0, "si", lambda si: unicodedata.normalize("NFD", si))
    assert found(root) == [f"{HELLO}: phrases[0].si: is not NFC"]


def test_sinhala_with_latin_letters(root: Path, edit: Edit) -> None:
    change_phrase(edit, HELLO, 0, "si", lambda si: si + "a")
    assert found(root) == [f"{HELLO}: phrases[0].si: holds Latin letters"]


@pytest.mark.parametrize(
    "change",
    [lambda si: ZWJ + si, lambda si: si + ZWJ, lambda si: si.replace(" ", " " + ZWJ)],
    ids=["at the start", "at the end", "after a space"],
)
def test_sinhala_with_a_joiner_outside_a_word(root: Path, edit: Edit, change: Callable) -> None:
    change_phrase(edit, SHOP, 6, "si", change)
    assert found(root) == [f"{SHOP}: phrases[6].si: holds a joiner outside a word"]


@pytest.mark.parametrize(
    ("change", "name"),
    [
        (lambda si: si.replace(ZWJ, ZWNJ), "U+200C ZERO WIDTH NON-JOINER"),
        (lambda si: si + "2", "U+0032 DIGIT TWO"),
    ],
)
def test_sinhala_with_other_characters(root: Path, edit: Edit, change: Callable, name: str) -> None:
    change_phrase(edit, SHOP, 6, "si", change)
    assert found(root) == [f"{SHOP}: phrases[6].si: holds {name}; {SINHALA_RULE}"]


def test_sinhala_the_helper_letters_cant_convert(root: Path, edit: Edit) -> None:
    change_phrase(edit, HELLO, 0, "si", lambda si: si + chr(0x0DDF))
    message = "the helper letters can't convert it: no rule for Sinhala character U+0DDF"
    assert found(root)[0].startswith(f"{HELLO}: phrases[0].si: {message}")


@pytest.mark.parametrize(
    ("path", "change", "field"),
    [
        (HELLO, lambda d: d["phrases"][1].update(ta=d["phrases"][1]["ta"] + "1"), "phrases[1].ta"),
        (HELLO, lambda d: d["phrases"][0]["tip"].update(ta="1"), "phrases[0].tip.ta"),
        (HELLO, lambda d: d["title"].update(ta="1"), "title.ta"),
        (CAST, lambda d: d["cast"]["kavya"]["name"].update(ta="1"), "cast.kavya.name.ta"),
        (LETTERS, lambda d: d["sets"][0]["title"].update(ta="1"), "sets[0].title.ta"),
        (LETTERS, lambda d: d["sets"][1]["words"][0].update(ta="1"), "sets[1].words[0].ta"),
        (
            LETTERS,
            lambda d: d["sets"][1]["words"][1]["tip"].update(ta="1"),
            "sets[1].words[1].tip.ta",
        ),
    ],
)
def test_tamil_outside_the_tamil_block(
    root: Path, edit: Edit, path: str, change: Callable, field: str
) -> None:
    edit(path, change)
    assert found(root) == [f"{path}: {field}: holds U+0031 DIGIT ONE; {TAMIL_RULE}"]


def test_english_that_isnt_plain_ascii(root: Path, edit: Edit) -> None:
    change_phrase(edit, HELLO, 1, "en", lambda en: en.replace("o", chr(0xF6)))
    message = (
        "holds U+00F6 LATIN SMALL LETTER O WITH DIAERESIS; English text is plain printable ASCII"
    )
    assert found(root) == [f"{HELLO}: phrases[1].en: {message}"]


def test_text_with_stray_whitespace(root: Path, edit: Edit) -> None:
    change_phrase(edit, HELLO, 1, "en", lambda en: en.replace(" ", "  "))
    assert found(root) == [f"{HELLO}: phrases[1].en: has stray whitespace"]


def test_empty_text(root: Path, edit: Edit) -> None:
    change_phrase(edit, HELLO, 1, "ta", lambda _: "")
    assert found(root) == [f"{HELLO}: phrases[1].ta: is empty"]


def test_an_unknown_narrator(root: Path, edit: Edit) -> None:
    edit(CAST, lambda d: d.update(narrator="stranger"))
    assert found(root) == [f"{CAST}: narrator: unknown cast member 'stranger'"]


def test_a_bad_cast_id(root: Path, edit: Edit) -> None:
    edit(CAST, lambda d: d["cast"].update(Guide=d["cast"]["nuwan"]))
    assert found(root) == [f"{CAST}: cast.Guide: bad id; use [a-z][a-z0-9-]*"]


def test_a_bad_voice_id(root: Path, edit: Edit) -> None:
    edit(CAST, lambda d: d["cast"]["nuwan"].update(voice="m2/x"))
    assert found(root) == [f"{CAST}: cast.nuwan.voice: bad voice id; use [a-z0-9][a-z0-9-]*"]


def test_a_voice_missing_from_voices_yaml(root: Path, edit: Edit) -> None:
    edit(CAST, lambda d: d["cast"]["nuwan"].update(voice="m9"))
    assert found(root) == [f"{CAST}: cast.nuwan.voice: 'm9' is not in content/voices.yaml"]


def test_voices_go_unchecked_while_voices_yaml_is_missing(root: Path, edit: Edit) -> None:
    (root / "content/voices.yaml").unlink()
    edit(CAST, lambda d: d["cast"]["nuwan"].update(voice="m9"))
    assert found(root) == []


def test_a_clip_missing_from_the_lock(voiced: Path) -> None:
    lock = load_lock(voiced)
    del lock["m2/hello.ow"]
    save_lock(voiced, lock)
    assert found(voiced, audio=True) == [f"{LOCK}: m2/hello.ow: not voiced yet"]


def test_a_clip_voiced_from_other_text(voiced: Path, edit: Edit) -> None:
    edit(SHOP, lambda d: d["phrases"][4].update(si=d["phrases"][2]["si"]))
    message = "voiced from different text or settings"
    assert found(voiced, audio=True) == [f"{LOCK}: f2/shop.thee: {message}"]


def test_clips_cant_be_checked_while_voices_yaml_is_missing(voiced: Path) -> None:
    (voiced / "content/voices.yaml").unlink()
    message = "missing; clips are voiced with its settings"
    assert found(voiced, audio=True) == [f"content/voices.yaml: voices.m2: {message}"]


def test_a_clip_file_that_is_missing(voiced: Path) -> None:
    (voiced / "app/assets/audio/m2/hello.ow.ogg").unlink()
    message = "clip file app/assets/audio/m2/hello.ow.ogg is missing"
    assert found(voiced, audio=True) == [f"{LOCK}: m2/hello.ow: {message}"]


def test_a_malformed_lock(voiced: Path) -> None:
    (voiced / LOCK).write_text('{"version": 2, "clips": {}}\n', encoding="utf-8")
    assert found(voiced, audio=True) == [
        f'{LOCK}: file: must be {{"version": 1, "clips": {{...}}}}'
    ]


def test_no_audio_leaves_the_clips_out(root: Path) -> None:
    assert found(root, audio=False) == []
    assert len(found(root, audio=True)) == 19  # 16 for the lessons, 3 for the sign words


def test_the_command_prints_one_problem_a_line_and_fails(
    root: Path, edit: Edit, capsys: pytest.CaptureFixture[str]
) -> None:
    edit(CAST, lambda d: d.update(narrator="stranger"))
    edit(HELLO, lambda d: d["dialogue"][0].update(speaker="stranger"))
    assert main(["--root", str(root), "--no-audio"]) == 1
    assert capsys.readouterr().out.splitlines() == [
        f"{CAST}: narrator: unknown cast member 'stranger'",
        f"{HELLO}: dialogue[0].speaker: unknown speaker 'stranger'",
    ]


def test_the_command_passes_a_good_course_quietly(
    voiced: Path, capsys: pytest.CaptureFixture[str]
) -> None:
    assert main(["--root", str(voiced)]) == 0
    assert capsys.readouterr().out == ""


# Letter sets and signs (docs/ARCHITECTURE.md, Letters and signs).


def change_set(edit: Edit, index: int, **fields: object) -> None:
    edit(LETTERS, lambda d: d["sets"][index].update(fields))


def change_word(edit: Edit, index: int, word: int, **fields: object) -> None:
    edit(LETTERS, lambda d: d["sets"][index]["words"][word].update(fields))


def change_sign(edit: Edit, index: int, **fields: object) -> None:
    edit(SIGNS, lambda d: d["signs"][index].update(fields))


def test_a_course_without_letter_sets_or_signs_passes(root: Path) -> None:
    (root / LETTERS).unlink()
    (root / SIGNS).unlink()
    assert found(root) == []
    assert len(found(root, audio=True)) == 16


def test_a_bad_set_id(root: Path, edit: Edit) -> None:
    change_set(edit, 1, id="Letters-2")
    assert f"{LETTERS}: sets[1].id: bad set id; use [a-z][a-z0-9-]*" in found(root)


def test_a_set_id_that_is_a_lesson_id(root: Path, edit: Edit) -> None:
    change_set(edit, 1, id="shop")
    message = "'shop' is a lesson id; ids are unique across lessons and sets"
    assert f"{LETTERS}: sets[1].id: {message}" in found(root)


def test_a_duplicated_set_id(root: Path, edit: Edit) -> None:
    change_set(edit, 1, id="letters-1")
    assert f"{LETTERS}: sets[1].id: set 'letters-1' is defined twice" in found(root)


@pytest.mark.parametrize(
    ("after", "message"),
    [
        ("nowhere", "unknown lesson or set 'nowhere'"),
        ("letters-2", "'letters-2' is not an earlier set"),
    ],
    ids=["unknown", "itself"],
)
def test_a_set_that_follows_nothing_before_it(
    root: Path, edit: Edit, after: str, message: str
) -> None:
    # Off the path, its words aren't held to the letters taught by then as well.
    change_set(edit, 1, after=after)
    assert found(root) == [f"{LETTERS}: sets[1].after: {message}"]


def test_a_set_after_a_later_set(root: Path, edit: Edit) -> None:
    change_set(edit, 0, after="letters-2")
    assert f"{LETTERS}: sets[0].after: 'letters-2' is not an earlier set" in found(root)


def test_a_set_that_teaches_no_letters(root: Path, edit: Edit) -> None:
    change_set(edit, 1, letters=[])
    message = "teaches no letters; a set teaches at least one"
    assert f"{LETTERS}: sets[1].letters: {message}" in found(root)


@pytest.mark.parametrize(
    ("make", "message"),
    [
        (lambda letters: letters[0] + "a", "holds Latin letters"),
        (
            lambda letters: letters[4][-1],
            "the helper letters can't convert it: "
            "no rule for Sinhala character U+0DCA SINHALA SIGN AL-LAKUNA",
        ),
        (
            lambda letters: letters[0] + " " + letters[1],
            "holds a space or punctuation; a letter is Sinhala only",
        ),
        (
            lambda letters: letters[0] + "?",
            "holds a space or punctuation; a letter is Sinhala only",
        ),
        (lambda letters: letters[2], "repeats a letter this set already teaches"),
    ],
    ids=["latin", "a lone sign", "two letters", "punctuation", "repeated"],
)
def test_a_letter_that_isnt_one_new_sinhala_letter(
    root: Path, edit: Edit, make: Callable, message: str
) -> None:
    edit(LETTERS, lambda d: d["sets"][1]["letters"].append(make(d["sets"][1]["letters"])))
    assert found(root) == [f"{LETTERS}: sets[1].letters[5]: {message}"]


def test_a_bad_word_id(root: Path, edit: Edit) -> None:
    change_word(edit, 1, 1, id="letters-1.halawatha")
    message = "bad word id; use letters-2.<slug>, the slug [a-z0-9][a-z0-9-]*"
    assert found(root) == [
        f"{LETTERS}: sets[1].words[1].id: {message}",
        f"{SIGNS}: signs[2].word: unknown sign word 'letters-2.halawatha'",
    ]


def test_a_duplicated_word_id(root: Path, edit: Edit) -> None:
    change_word(edit, 1, 1, id="letters-2.galla")
    assert found(root) == [
        f"{LETTERS}: sets[1].words[1].id: word 'letters-2.galla' is defined twice",
        f"{SIGNS}: signs[2].word: unknown sign word 'letters-2.halawatha'",
    ]


def test_a_sign_word_with_latin_letters(root: Path, edit: Edit) -> None:
    edit(
        LETTERS, lambda d: d["sets"][0]["words"][0].update(si=d["sets"][0]["words"][0]["si"] + "a")
    )
    # Only once: its letters aren't held to the ones taught while it isn't Sinhala.
    assert found(root) == [f"{LETTERS}: sets[0].words[0].si: holds Latin letters"]


@pytest.mark.parametrize(
    ("checked", "message"),
    [
        (["wiktionary", "hearsay"], "not in content/sources.yaml: hearsay"),
        (["glosbe", "glosbe"], "needs at least two different sources"),
    ],
)
def test_a_sign_word_needs_two_known_sources(
    root: Path, edit: Edit, checked: list[str], message: str
) -> None:
    change_word(edit, 0, 0, checked=checked)
    assert found(root) == [f"{LETTERS}: sets[0].words[0].checked: {message}"]


def test_a_sign_word_uses_only_letters_taught_by_its_set_or_earlier(root: Path, edit: Edit) -> None:
    # Galle in letters-1, before letters-2 teaches its ga, la and the vowel killer.
    edit(LETTERS, lambda d: d["sets"][0]["words"][0].update(si=d["sets"][1]["words"][0]["si"]))
    names = (
        "U+0D9C SINHALA LETTER ALPAPRAANA GAYANNA, U+0DBD SINHALA LETTER DANTAJA LAYANNA, "
        "U+0DCA SINHALA SIGN AL-LAKUNA"
    )
    message = f"uses {names}, not taught by this set or an earlier one"
    assert found(root) == [f"{LETTERS}: sets[0].words[0].si: {message}"]


def test_letters_taught_by_now_follow_the_path_not_the_file(root: Path, edit: Edit) -> None:
    def swap(data: dict) -> None:
        data["sets"][0]["after"], data["sets"][1]["after"] = "shop", "hello"

    # letters-2 now comes first on the path, before letters-1 teaches the aa sign and tha.
    edit(LETTERS, swap)
    aa = "U+0DCF SINHALA VOWEL SIGN AELA-PILLA"
    tha = "U+0DAD SINHALA LETTER ALPAPRAANA TAYANNA"
    untaught = "not taught by this set or an earlier one"
    assert found(root) == [
        f"{LETTERS}: sets[1].words[0].si: uses {aa}, {untaught}",
        f"{LETTERS}: sets[1].words[1].si: uses {aa}, {tha}, {untaught}",
    ]


def test_joiners_spaces_and_punctuation_need_no_teaching(root: Path, edit: Edit) -> None:
    # ka with the vowel killer, a joiner and ra (the rakaransaya), then ma: all taught by now.
    krama = chr(0x0D9A) + chr(0x0DCA) + ZWJ + chr(0x0DBB) + chr(0x0DB8)

    def add_krama(data: dict) -> None:
        word = data["sets"][1]["words"][0]
        word["si"] = f"{krama} {word['si']}?"

    edit(LETTERS, add_krama)
    assert found(root) == []


def test_a_bad_sign_id(root: Path, edit: Edit) -> None:
    change_sign(edit, 0, id="Bus 2")
    assert found(root) == [f"{SIGNS}: signs[0].id: bad sign id; use [a-z][a-z0-9-]*"]


def test_a_duplicated_sign_id(root: Path, edit: Edit) -> None:
    change_sign(edit, 1, id="bus-matara")
    assert found(root) == [f"{SIGNS}: signs[1].id: sign 'bus-matara' is defined twice"]


def test_a_sign_of_an_unknown_kind(root: Path, edit: Edit) -> None:
    change_sign(edit, 0, kind="train")
    message = "unknown kind 'train'; use one of bus, street, shop, office, notice"
    assert found(root) == [f"{SIGNS}: signs[0].kind: {message}"]


def test_a_sign_showing_a_phrase_instead_of_a_sign_word(root: Path, edit: Edit) -> None:
    change_sign(edit, 0, word="hello.ayubowan")
    assert found(root) == [f"{SIGNS}: signs[0].word: unknown sign word 'hello.ayubowan'"]


def test_an_extra_line_that_isnt_plain_ascii(root: Path, edit: Edit) -> None:
    change_sign(edit, 0, extra="2" + chr(0x0DBB))
    message = (
        "holds U+0DBB SINHALA LETTER RAYANNA; "
        "a board's extra line is plain printable ASCII, such as a route number"
    )
    assert found(root) == [f"{SIGNS}: signs[0].extra: {message}"]


def test_a_sign_word_clip_missing_from_the_lock(voiced: Path) -> None:
    lock = load_lock(voiced)
    del lock["f2/letters-2.galla"]
    save_lock(voiced, lock)
    assert found(voiced, audio=True) == [f"{LOCK}: f2/letters-2.galla: not voiced yet"]
