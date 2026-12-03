"""Loading content/ into the course dataclasses, and refusing files out of shape."""

from collections.abc import Callable
from pathlib import Path

import pytest

from kiyo_tools.content import ContentError, Line, Sign, Voicing, load_course

HELLO = "content/lessons/01-hello.yaml"
SHOP = "content/lessons/02-shop.yaml"
CAST = "content/cast.yaml"
VOICES = "content/voices.yaml"
LETTERS = "content/letters.yaml"
SIGNS = "content/signs.yaml"
KA = chr(0x0D9A)
AELA_PILLA = chr(0x0DCF)  # the vowel sign for "aa"
AL_LAKUNA = chr(0x0DCA)

Edit = Callable[..., None]  # the edit fixture in conftest.py


def refusal(root: Path) -> str:
    with pytest.raises(ContentError) as error:
        load_course(root)
    return str(error.value)


def path_ids(root: Path) -> list[str]:
    return [item.id for item in load_course(root).path()]


def test_loads_the_sample_course(root: Path) -> None:
    course = load_course(root)
    assert [lesson.id for lesson in course.lessons] == ["hello", "shop"]
    hello = course.lessons[0]
    assert (hello.unit, hello.order, hello.scene, hello.path) == ("first-words", 1, "street", HELLO)
    assert hello.title.en == "Hello, thanks and sorry"
    assert hello.dialogue[0] == Line(speaker="nuwan", phrase="hello.ayubowan")
    assert (len(hello.dialogue), len(hello.phrases)) == (4, 6)
    first = hello.phrases[0]
    assert (first.id, first.en, first.checked) == (
        "hello.ayubowan",
        "Hello",
        ("wiktionary", "glosbe"),
    )
    assert first.lesson == "hello"
    assert first.tip is not None and first.tip.en == "Said at any time of day."
    assert hello.phrases[1].tip is None
    assert course.narrator == "kavya"
    assert (course.cast["nuwan"].voice, course.cast["nuwan"].name.en) == ("m2", "Nuwan")
    assert course.voices == {"f2": Voicing(0.3, 0.2, 15.0), "m2": Voicing(0.3, 0.2, 15.0)}
    assert set(course.sources) == {"wiktionary", "glosbe", "madura"}


def test_finds_phrases_by_id_and_in_course_order(root: Path) -> None:
    course = load_course(root)
    ids = [phrase.id for phrase in course.phrases()]
    assert len(ids) == 13
    assert ids[:2] == ["hello.ayubowan", "hello.sthuthi"]
    assert ids[-1] == "shop.prashnayak-na"
    assert course.phrase("shop.thee").en == "Tea"
    with pytest.raises(KeyError):
        course.phrase("shop.nothing")


def test_lessons_follow_their_file_numbers(root: Path) -> None:
    (root / HELLO).rename(root / "content/lessons/03-hello.yaml")
    course = load_course(root)
    assert [(lesson.id, lesson.order) for lesson in course.lessons] == [("shop", 2), ("hello", 3)]


def test_missing_voices_and_sources_load_empty(root: Path) -> None:
    (root / VOICES).unlink()
    (root / "content/sources.yaml").unlink()
    course = load_course(root)
    assert (course.voices, course.sources) == ({}, {})


def test_voices_and_sources_may_list_their_ids_at_the_top(root: Path) -> None:
    settings = "{noise_scale: 0.5, duration_noise_scale: 1, pitch_centre_st: -2}"
    (root / VOICES).write_text(f"f2: {settings}\nm2: {settings}\n", encoding="utf-8")
    voicing = Voicing(0.5, 1.0, -2.0)
    assert load_course(root).voices == {"f2": voicing, "m2": voicing}


@pytest.mark.parametrize(
    ("change", "message"),
    [
        (lambda v: v.pop("noise_scale"), "voices.m2.noise_scale: missing"),
        (
            lambda v: v.update(noise_scale="0.3"),
            "voices.m2.noise_scale: must be a number from 0 to 1, not '0.3'",
        ),
        (
            lambda v: v.update(duration_noise_scale=True),
            "voices.m2.duration_noise_scale: must be a number from 0 to 1, not True",
        ),
        (
            lambda v: v.update(duration_noise_scale=2),
            "voices.m2.duration_noise_scale: must be a number from 0 to 1, not 2",
        ),
        (
            lambda v: v.update(pitch_centre_st=241),
            "voices.m2.pitch_centre_st: must be a number from -12 to 36, not 241",
        ),
    ],
)
def test_voice_settings_out_of_shape_are_refused(
    root: Path, edit: Edit, change: Callable, message: str
) -> None:
    edit(VOICES, lambda d: change(d["voices"]["m2"]))
    assert refusal(root) == f"{VOICES}: {message}"


def test_a_missing_cast_is_refused(root: Path) -> None:
    (root / CAST).unlink()
    assert refusal(root) == f"{CAST}: file: missing"


def test_a_missing_field_is_refused(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d["phrases"][2].pop("si"))
    assert refusal(root) == f"{HELLO}: phrases[2].si: missing"


def test_an_unknown_field_is_refused(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d["phrases"][0].update(tips="a typo"))
    assert refusal(root) == f"{HELLO}: phrases[0].tips: unknown field"


def test_a_field_of_the_wrong_kind_is_refused(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d.update(title="Hello"))
    assert refusal(root) == f"{HELLO}: title: must be a mapping, not text"


def test_yes_and_no_must_be_quoted(root: Path) -> None:
    file = root / HELLO
    file.write_text(file.read_text(encoding="utf-8").replace('en: "Yes"', "en: Yes"), "utf-8")
    message = "must be text; YAML read it as true or false, so put it in quotes"
    assert refusal(root) == f"{HELLO}: phrases[5].en: {message}"


def test_a_repeated_key_is_refused(root: Path) -> None:
    # YAML itself would keep the second kavya and quietly drop the first.
    file = root / CAST
    text = file.read_text(encoding="utf-8")
    file.write_text(text + "  kavya: {name: {ta: x, en: x}, voice: f2, about: x}\n", "utf-8")
    line = len(text.splitlines()) + 1
    assert refusal(root) == f"{CAST}: line {line}: bad YAML: repeated key 'kavya'"


def test_bad_yaml_names_the_line(root: Path) -> None:
    file = root / HELLO
    file.write_text(
        file.read_text(encoding="utf-8").replace("scene: street", "scene: a: b"), "utf-8"
    )
    assert refusal(root) == f"{HELLO}: line 5: bad YAML: mapping values are not allowed here"


def test_a_lesson_file_needs_its_number(root: Path) -> None:
    (root / SHOP).rename(root / "content/lessons/shop.yaml")
    assert refusal(root) == "content/lessons/shop.yaml: file: name must be NN-<lesson id>.yaml"


def test_loads_the_letter_sets_and_signs(root: Path) -> None:
    course = load_course(root)
    first, second = course.letter_sets
    assert (first.id, first.after, first.title.en) == ("letters-1", "hello", "First letters")
    assert (len(first.letters), first.letters[3]) == (4, KA + AELA_PILLA)
    assert (second.after, second.letters[4]) == ("shop", KA + AL_LAKUNA)
    galle, chilaw = second.words
    assert (galle.id, galle.en, galle.checked) == (
        "letters-2.galla",
        "Galle",
        ("wiktionary", "madura"),
    )
    assert (galle.lesson, galle.tip) == ("letters-2", None)
    assert chilaw.tip is not None and chilaw.tip.en == "A town on the coast."
    assert course.signs == (
        Sign(id="bus-matara", kind="bus", word="letters-1.mathara", extra="2"),
        Sign(id="bus-galle", kind="bus", word="letters-2.galla", extra=None),
        Sign(id="street-chilaw", kind="street", word="letters-2.halawatha", extra=None),
    )


def test_finds_sign_words_by_id_apart_from_the_phrases(root: Path) -> None:
    course = load_course(root)
    ids = ["letters-1.mathara", "letters-2.galla", "letters-2.halawatha"]
    assert [word.id for word in course.words()] == ids
    assert course.phrase("letters-2.galla").en == "Galle"
    assert not set(ids) & {phrase.id for phrase in course.phrases()}


def test_missing_letters_and_signs_load_empty(root: Path) -> None:
    (root / LETTERS).unlink()
    (root / SIGNS).unlink()
    course = load_course(root)
    assert (course.letter_sets, course.signs) == ((), ())
    assert path_ids(root) == ["hello", "shop"]


def test_the_path_puts_each_set_right_after_its_lesson(root: Path) -> None:
    assert path_ids(root) == ["hello", "letters-1", "shop", "letters-2"]


def test_a_set_can_follow_an_earlier_set(root: Path, edit: Edit) -> None:
    edit(LETTERS, lambda d: d["sets"][1].update(after="letters-1"))
    assert path_ids(root) == ["hello", "letters-1", "letters-2", "shop"]


def test_sets_after_the_same_item_keep_their_file_order(root: Path, edit: Edit) -> None:
    def three_sets(data: dict) -> None:
        data["sets"][1]["after"] = "hello"
        data["sets"].append({**data["sets"][0], "id": "letters-3", "after": "letters-1"})

    edit(LETTERS, three_sets)
    # letters-3 comes right after letters-1, and letters-2, hello's second set, after both.
    assert path_ids(root) == ["hello", "letters-1", "letters-3", "letters-2", "shop"]


def test_a_set_that_follows_nothing_is_left_off_the_path(root: Path, edit: Edit) -> None:
    edit(LETTERS, lambda d: d["sets"][0].update(after="nowhere"))
    assert path_ids(root) == ["hello", "shop", "letters-2"]


@pytest.mark.parametrize(
    ("path", "change", "message"),
    [
        (LETTERS, lambda d: d.pop("sets"), "sets: missing"),
        (LETTERS, lambda d: d["sets"][1].update(level=2), "sets[1].level: unknown field"),
        (
            LETTERS,
            lambda d: d["sets"][0].update(letters="ma"),
            "sets[0].letters: must be a list, not text",
        ),
        (
            LETTERS,
            lambda d: d["sets"][1]["words"][1].pop("checked"),
            "sets[1].words[1].checked: missing",
        ),
        (SIGNS, lambda d: d["signs"][1].pop("kind"), "signs[1].kind: missing"),
        (
            SIGNS,
            lambda d: d["signs"][0].update(extra=2),
            "signs[0].extra: must be text; YAML read it as a number, so put it in quotes",
        ),
    ],
)
def test_letter_sets_and_signs_out_of_shape_are_refused(
    root: Path, edit: Edit, path: str, change: Callable, message: str
) -> None:
    edit(path, change)
    assert refusal(root) == f"{path}: {message}"


def test_signs_are_listed_under_signs(root: Path) -> None:
    (root / SIGNS).write_text("- {id: bus, kind: bus, word: letters-2.galla}\n", "utf-8")
    assert refusal(root) == f"{SIGNS}: file: must be a mapping, not a list"
