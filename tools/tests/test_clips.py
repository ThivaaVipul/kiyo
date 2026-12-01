"""Needed clips, the clip lock and stale clips, on the sample course."""

import json
import unicodedata
from collections.abc import Callable
from pathlib import Path

import pytest

from kiyo_tools.clips import (
    ASSETS,
    LOCK,
    ClipNeed,
    ClipRecord,
    load_lock,
    needed_clips,
    save_lock,
    stale_clips,
    text_sha,
)
from kiyo_tools.content import ContentError, load_course

ABC_SHA = "ba7816bf8f01cfea"  # sha256 of "abc", a published test vector

Edit = Callable[..., None]  # the edit fixture in conftest.py


def stale_keys(root: Path) -> list[str]:
    return [need.key for need in stale_clips(root, load_course(root))]


def test_text_sha_is_the_start_of_the_sha256_of_the_nfc_text(root: Path) -> None:
    assert text_sha("abc") == ABC_SHA
    si = load_course(root).phrase("hello.ayubowan").si
    assert unicodedata.normalize("NFD", si) != si
    assert text_sha(unicodedata.normalize("NFD", si)) == text_sha(si)


def test_a_clip_need_names_its_key_sha_and_file() -> None:
    need = ClipNeed(voice="f2", phrase_id="hello.ow", si="abc")
    assert (need.key, need.sha, need.file) == ("f2/hello.ow", ABC_SHA, "audio/f2/hello.ow.ogg")


def test_needed_clips_come_once_each_in_course_order(root: Path) -> None:
    keys = [need.key for need in needed_clips(load_course(root))]
    assert keys == [
        # hello: its dialogue in the speakers' voices, then its phrases in the narrator's
        "m2/hello.ayubowan",
        "f2/hello.ayubowan",
        "m2/hello.kohomada",
        "f2/hello.hondin",
        "f2/hello.sthuthi",
        "f2/hello.samawenna",
        "f2/hello.kohomada",
        "f2/hello.ow",
        # shop: its dialogue reuses hello phrases, and only nuwan's hello.ow is new
        "f2/shop.wathura",
        "m2/hello.ow",
        "f2/shop.meka-keeyada",
        "f2/shop.mata-one",
        "f2/shop.kiyada",
        "f2/shop.thee",
        "f2/shop.denna",
        "f2/shop.prashnayak-na",
    ]


def test_needed_clips_carry_their_phrase_text(root: Path) -> None:
    course = load_course(root)
    assert all(need.si == course.phrase(need.phrase_id).si for need in needed_clips(course))


def test_the_lock_round_trips(tmp_path: Path, root: Path) -> None:
    si = load_course(root).phrase("hello.ayubowan").si
    records = {
        "m2/hello.ayubowan": ClipRecord(text_sha(si), 1240, "0012332100", si, 0.25, -16.5),
        "f2/hello.ayubowan": ClipRecord(text_sha(si), 1180, "0123210", si, 0.0, -16.0),
    }
    save_lock(tmp_path, records)
    assert load_lock(tmp_path) == records


def test_the_lock_is_sorted_readable_json(tmp_path: Path, root: Path) -> None:
    si = load_course(root).phrase("hello.ayubowan").si
    save_lock(
        tmp_path,
        {
            "m2/b": ClipRecord(ABC_SHA, 900, "010", si, 0.1, -16),
            "f2/a": ClipRecord(ABC_SHA, 800, "01", si, 0, -15.5),
        },
    )
    raw = (tmp_path / LOCK).read_bytes()
    text = raw.decode("utf-8")
    assert b"\r" not in raw
    assert text.endswith("}\n")
    assert si in text  # kept as text, not escaped
    assert text.startswith('{\n "clips": {\n  "f2/a": {\n   "cer": 0.0,\n   "heard": ')
    assert text.index('"f2/a"') < text.index('"m2/b"')
    assert json.loads(text)["version"] == 1


def test_a_missing_lock_is_empty(tmp_path: Path) -> None:
    assert load_lock(tmp_path) == {}


GOOD = '"sha": "ba7816bf8f01cfea", "heard": "", "cer": 0.0, "lufs": -16.0'


@pytest.mark.parametrize(
    ("text", "expected"),
    [
        ("not json", f"{LOCK}: file: not valid JSON"),
        ('{"version": 2, "clips": {}}', f'{LOCK}: file: must be {{"version": 1'),
        ('{"version": 1, "clips": {"f2/a": {"sha": "x"}}}', f"{LOCK}: f2/a: must hold exactly"),
        (
            '{"version": 1, "clips": {"f2/a": {' + GOOD + ', "ms": 0, "mouth": "01"}}}',
            f"{LOCK}: f2/a.ms: bad value 0",
        ),
        (
            '{"version": 1, "clips": {"f2/a": {' + GOOD + ', "ms": 900, "mouth": "014"}}}',
            f"{LOCK}: f2/a.mouth: bad value '014'",
        ),
    ],
)
def test_a_malformed_lock_is_refused(tmp_path: Path, text: str, expected: str) -> None:
    (tmp_path / "content").mkdir()
    (tmp_path / LOCK).write_text(text, encoding="utf-8")
    with pytest.raises(ContentError) as error:
        load_lock(tmp_path)
    assert str(error.value).startswith(expected)


def test_every_clip_is_stale_before_voicing(root: Path) -> None:
    course = load_course(root)
    assert stale_clips(root, course) == needed_clips(course)


def test_no_clip_is_stale_once_voiced(voiced: Path) -> None:
    assert stale_keys(voiced) == []


def test_new_text_makes_its_clips_stale(voiced: Path, edit: Edit) -> None:
    # hello.ow is spoken in both voices, so both of its clips go stale.
    edit(
        "content/lessons/01-hello.yaml", lambda d: d["phrases"][5].update(si=d["phrases"][1]["si"])
    )
    assert stale_keys(voiced) == ["f2/hello.ow", "m2/hello.ow"]


def test_a_missing_lock_entry_or_clip_file_makes_a_clip_stale(voiced: Path) -> None:
    lock = load_lock(voiced)
    del lock["f2/shop.thee"]
    save_lock(voiced, lock)
    (voiced / ASSETS / "audio/m2/hello.kohomada.ogg").unlink()
    assert stale_keys(voiced) == ["m2/hello.kohomada", "f2/shop.thee"]
