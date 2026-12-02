"""Loading content/ into the course dataclasses, and refusing files out of shape."""

from collections.abc import Callable
from pathlib import Path

import pytest

from kiyo_tools.content import ContentError, Line, Voicing, load_course

HELLO = "content/lessons/01-hello.yaml"
SHOP = "content/lessons/02-shop.yaml"
CAST = "content/cast.yaml"
VOICES = "content/voices.yaml"

Edit = Callable[..., None]  # the edit fixture in conftest.py


def refusal(root: Path) -> str:
    with pytest.raises(ContentError) as error:
        load_course(root)
    return str(error.value)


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
