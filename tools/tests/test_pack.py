"""The packed lesson files and pack --check, on the sample course."""

import json
from collections.abc import Callable
from pathlib import Path
from typing import Any

import pytest

from kiyo_tools.clips import load_lock, save_lock
from kiyo_tools.content import load_course
from kiyo_tools.letters import helpers
from kiyo_tools.pack import main

OUT = "app/assets/content"
HELLO = "content/lessons/01-hello.yaml"

Edit = Callable[..., None]  # the edit fixture in conftest.py


def pack(root: Path, *flags: str) -> int:
    return main(["--root", str(root), *flags])


def read(root: Path, name: str) -> Any:
    return json.loads((root / OUT / name).read_text(encoding="utf-8"))


def snapshot(root: Path) -> dict[Path, bytes]:
    return {path: path.read_bytes() for path in sorted((root / OUT).rglob("*.json"))}


def test_the_index_lists_the_lessons_in_order(voiced: Path) -> None:
    assert pack(voiced) == 0
    hello, shop = load_course(voiced).lessons
    index = read(voiced, "index.json")
    assert {"version": index["version"], "lessons": index["lessons"]} == {
        "version": 1,
        "lessons": [
            {
                "id": "hello",
                "unit": "first-words",
                "order": 1,
                "title": {"ta": hello.title.ta, "en": "Hello, thanks and sorry"},
                "phrases": 6,
            },
            {
                "id": "shop",
                "unit": "first-words",
                "order": 2,
                "title": {"ta": shop.title.ta, "en": "At the shop"},
                "phrases": 7,
            },
        ],
    }


def test_a_lesson_file_holds_its_fields_cast_and_dialogue(voiced: Path) -> None:
    pack(voiced)
    course = load_course(voiced)
    lesson = read(voiced, "lessons/shop.json")
    keys = ["id", "unit", "order", "title", "scene", "narrator", "cast", "dialogue", "phrases"]
    assert list(lesson) == keys
    assert (lesson["id"], lesson["order"], lesson["scene"], lesson["narrator"]) == (
        "shop",
        2,
        "shop",
        "kavya",
    )
    assert lesson["cast"] == {
        "kavya": {"name": {"ta": course.cast["kavya"].name.ta, "en": "Kavya"}, "voice": "f2"},
        "nuwan": {"name": {"ta": course.cast["nuwan"].name.ta, "en": "Nuwan"}, "voice": "m2"},
    }
    assert lesson["dialogue"][2] == {"speaker": "nuwan", "phrase": "hello.ow"}
    assert [phrase["id"] for phrase in lesson["phrases"]] == [
        phrase.id for phrase in course.lessons[1].phrases
    ]


def test_the_cast_holds_only_the_speakers_and_the_narrator(root: Path, edit: Edit) -> None:
    def only_nuwan_speaks(data: dict) -> None:
        for line in data["dialogue"]:
            line["speaker"] = "nuwan"

    edit("content/cast.yaml", lambda d: d["cast"].update(guide=d["cast"]["nuwan"]))
    edit(HELLO, only_nuwan_speaks)
    assert pack(root, "--no-audio") == 0
    # kavya never speaks in it, but she reads the phrase cards.
    assert list(read(root, "lessons/hello.json")["cast"]) == ["kavya", "nuwan"]


def test_each_phrase_has_its_letters_tip_and_clips(voiced: Path) -> None:
    pack(voiced)
    course = load_course(voiced)
    lock = load_lock(voiced)
    phrases = read(voiced, "lessons/hello.json")["phrases"]
    hello = course.phrase("hello.ayubowan")
    assert hello.tip is not None
    letters = helpers(hello.si)
    assert phrases[0] == {
        "id": "hello.ayubowan",
        "si": hello.si,
        "ta": hello.ta,
        "en": "Hello",
        "tip": {"ta": hello.tip.ta, "en": "Said at any time of day."},
        "letters": {"ta": letters.tamil, "en": letters.latin},
        "clips": {
            voice: {
                "file": f"audio/{voice}/hello.ayubowan.ogg",
                "ms": lock[f"{voice}/hello.ayubowan"].ms,
                "mouth": "0123210",
            }
            for voice in ("f2", "m2")
        },
    }
    assert "tip" not in phrases[1]
    # nuwan says hello.ow in the shop lesson; the clip is packed with the lesson that teaches it.
    assert list(phrases[5]["clips"]) == ["f2", "m2"]


def test_packed_files_are_compact_json_with_text_as_is(voiced: Path) -> None:
    pack(voiced)
    for raw in snapshot(voiced).values():
        text = raw.decode("utf-8")
        assert b"\r" not in raw
        assert raw.count(b"\n") == 1 and raw.endswith(b"\n")
        assert (
            text == json.dumps(json.loads(text), ensure_ascii=False, separators=(",", ":")) + "\n"
        )
    si = load_course(voiced).phrase("shop.prashnayak-na").si
    assert si in (voiced / OUT / "lessons/shop.json").read_text(encoding="utf-8")


def test_packing_again_changes_nothing(voiced: Path, capsys: pytest.CaptureFixture[str]) -> None:
    assert pack(voiced) == 0
    # wrote index.json, two lessons, two letter sets and signs.json
    assert len(capsys.readouterr().out.splitlines()) == 6
    before = snapshot(voiced)
    assert pack(voiced) == 0
    assert capsys.readouterr().out == ""
    assert snapshot(voiced) == before
    assert pack(voiced, "--check") == 0


def test_pack_removes_the_files_of_lessons_that_are_gone(
    voiced: Path, capsys: pytest.CaptureFixture[str]
) -> None:
    pack(voiced)
    gone = voiced / OUT / "lessons/bye.json"
    gone.write_text("{}\n", encoding="utf-8")
    capsys.readouterr()
    assert pack(voiced) == 0
    assert not gone.exists()
    assert capsys.readouterr().out == f"removed {OUT}/lessons/bye.json\n"


def test_check_names_the_stale_files_and_writes_nothing(
    voiced: Path, capsys: pytest.CaptureFixture[str]
) -> None:
    pack(voiced)
    (voiced / OUT / "index.json").unlink()
    (voiced / OUT / "lessons/hello.json").write_text("{}\n", encoding="utf-8")
    (voiced / OUT / "lessons/bye.json").write_text("{}\n", encoding="utf-8")
    before = snapshot(voiced)
    capsys.readouterr()
    assert pack(voiced, "--check") == 1
    hint = "run python -m kiyo_tools.pack"
    assert capsys.readouterr().out.splitlines() == [
        f"{OUT}/index.json: file: missing; {hint}",
        f"{OUT}/lessons/hello.json: file: out of date; {hint}",
        f"{OUT}/lessons/bye.json: file: no longer a lesson; {hint}",
    ]
    assert snapshot(voiced) == before


def test_a_missing_clip_stops_the_pack(voiced: Path, capsys: pytest.CaptureFixture[str]) -> None:
    lock = load_lock(voiced)
    del lock["m2/hello.ow"]
    save_lock(voiced, lock)
    assert pack(voiced) == 1
    assert capsys.readouterr().out == "content/audio.lock.json: m2/hello.ow: not voiced yet\n"
    assert not (voiced / OUT).exists()


def test_a_course_that_fails_the_checks_is_not_packed(root: Path, edit: Edit) -> None:
    edit(HELLO, lambda d: d["dialogue"][0].update(speaker="stranger"))
    assert pack(root, "--no-audio") == 1
    assert not (root / OUT).exists()


def test_no_audio_packs_empty_clip_maps(root: Path) -> None:
    assert pack(root, "--no-audio") == 0
    for lesson in ("hello", "shop"):
        assert all(
            phrase["clips"] == {} for phrase in read(root, f"lessons/{lesson}.json")["phrases"]
        )
    assert all(word["clips"] == {} for word in read(root, "letters/letters-2.json")["words"])


def test_the_index_lists_the_letter_sets_and_the_path(voiced: Path) -> None:
    assert pack(voiced) == 0
    first, second = load_course(voiced).letter_sets
    index = read(voiced, "index.json")
    assert list(index) == ["version", "lessons", "letters", "path"]
    assert index["letters"] == [
        {
            "id": "letters-1",
            "title": {"ta": first.title.ta, "en": "First letters"},
            "letters": 4,
            "words": 1,
        },
        {
            "id": "letters-2",
            "title": {"ta": second.title.ta, "en": "More letters"},
            "letters": 5,
            "words": 2,
        },
    ]
    assert index["path"] == [
        {"kind": "lesson", "id": "hello"},
        {"kind": "letters", "id": "letters-1"},
        {"kind": "lesson", "id": "shop"},
        {"kind": "letters", "id": "letters-2"},
    ]


def test_a_letter_set_file_holds_its_letters_and_words(voiced: Path) -> None:
    pack(voiced)
    course = load_course(voiced)
    lock = load_lock(voiced)
    letter_set = course.letter_sets[1]
    packed = read(voiced, "letters/letters-2.json")
    assert list(packed) == ["id", "title", "letters", "words"]
    assert (packed["id"], packed["title"]["en"]) == ("letters-2", "More letters")
    assert packed["letters"] == [
        {"si": letter, "ta": helpers(letter).tamil, "en": helpers(letter).latin}
        for letter in letter_set.letters
    ]
    assert packed["letters"][4]["en"] == "k"  # the vowel killer on ka leaves the consonant
    galle, chilaw = letter_set.words
    letters = helpers(galle.si)
    assert packed["words"][0] == {
        "id": "letters-2.galla",
        "si": galle.si,
        "ta": galle.ta,
        "en": "Galle",
        "letters": {"ta": letters.tamil, "en": letters.latin},
        "clips": {
            "f2": {
                "file": "audio/f2/letters-2.galla.ogg",
                "ms": lock["f2/letters-2.galla"].ms,
                "mouth": "0123210",
            }
        },
    }
    assert chilaw.tip is not None
    assert packed["words"][1]["tip"] == {"ta": chilaw.tip.ta, "en": "A town on the coast."}


def test_signs_json_lists_the_boards(voiced: Path) -> None:
    pack(voiced)
    assert read(voiced, "signs.json") == {
        "version": 1,
        "signs": [
            {"id": "bus-matara", "kind": "bus", "word": "letters-1.mathara", "extra": "2"},
            {"id": "bus-galle", "kind": "bus", "word": "letters-2.galla"},
            {"id": "street-chilaw", "kind": "street", "word": "letters-2.halawatha"},
        ],
    }


def test_a_course_without_letter_sets_packs_as_before_them(root: Path) -> None:
    (root / "content/letters.yaml").unlink()
    (root / "content/signs.yaml").unlink()
    assert pack(root, "--no-audio") == 0
    assert list(read(root, "index.json")) == ["version", "lessons"]
    assert not (root / OUT / "letters").exists()
    assert not (root / OUT / "signs.json").exists()


def test_pack_removes_the_files_of_sets_that_are_gone(
    voiced: Path, capsys: pytest.CaptureFixture[str]
) -> None:
    pack(voiced)
    (voiced / "content/letters.yaml").unlink()
    (voiced / "content/signs.yaml").unlink()
    capsys.readouterr()
    assert pack(voiced) == 0
    assert capsys.readouterr().out.splitlines() == [
        f"wrote {OUT}/index.json",
        f"removed {OUT}/letters/letters-1.json",
        f"removed {OUT}/letters/letters-2.json",
        f"removed {OUT}/signs.json",
    ]


def test_check_names_stale_letter_set_files(
    voiced: Path, capsys: pytest.CaptureFixture[str]
) -> None:
    pack(voiced)
    (voiced / OUT / "signs.json").unlink()
    (voiced / OUT / "letters/letters-1.json").write_text("{}\n", encoding="utf-8")
    (voiced / OUT / "letters/letters-9.json").write_text("{}\n", encoding="utf-8")
    capsys.readouterr()
    assert pack(voiced, "--check") == 1
    hint = "run python -m kiyo_tools.pack"
    assert capsys.readouterr().out.splitlines() == [
        f"{OUT}/letters/letters-1.json: file: out of date; {hint}",
        f"{OUT}/signs.json: file: missing; {hint}",
        f"{OUT}/letters/letters-9.json: file: no longer a letter set; {hint}",
    ]
