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
    assert read(voiced, "index.json") == {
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
    assert len(capsys.readouterr().out.splitlines()) == 3  # wrote index.json and two lessons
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
