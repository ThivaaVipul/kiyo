"""Needed clips, the clip lock and stale clips, on the sample course."""

import json
import unicodedata
from collections.abc import Callable
from dataclasses import replace
from pathlib import Path

import pytest

from kiyo_tools import clips
from kiyo_tools.clips import (
    ASSETS,
    LOCK,
    ClipNeed,
    ClipRecord,
    clip_sha,
    load_lock,
    needed_clips,
    save_lock,
    stale_clips,
)
from kiyo_tools.content import ContentError, Voicing, load_course

STILL = Voicing(noise_scale=0.3, duration_noise_scale=0.2, pitch_centre_st=15.0)
# The sha256 of this JSON, compact with sorted keys:
# {"text":"abc","voice":{"duration_noise_scale":0.2,"noise_scale":0.3,"pitch_centre_st":15.0},
# "voicing":3}
ABC_SHA = "e1c4ecf7db9ef230"

Edit = Callable[..., None]  # the edit fixture in conftest.py


def stale_keys(root: Path) -> list[str]:
    return [need.key for need in stale_clips(root, load_course(root))]


def test_clip_sha_is_the_start_of_the_sha256_of_text_settings_and_voicing(root: Path) -> None:
    assert clips.VOICING == 3
    assert clip_sha("abc", STILL) == ABC_SHA
    si = load_course(root).phrase("hello.ayubowan").si
    assert unicodedata.normalize("NFD", si) != si
    assert clip_sha(unicodedata.normalize("NFD", si), STILL) == clip_sha(si, STILL)


def test_clip_sha_changes_with_the_text_each_setting_and_the_voicing(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    others = {
        clip_sha("abd", STILL),
        clip_sha("abc", replace(STILL, noise_scale=0.4)),
        clip_sha("abc", replace(STILL, duration_noise_scale=0.3)),
        clip_sha("abc", replace(STILL, pitch_centre_st=15.1)),
    }
    monkeypatch.setattr(clips, "VOICING", clips.VOICING + 1)
    others.add(clip_sha("abc", STILL))
    assert len(others) == 5 and ABC_SHA not in others


def test_a_clip_need_names_its_key_sha_and_file() -> None:
    need = ClipNeed(voice="f2", phrase_id="hello.ow", si="abc", voicing=STILL)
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
        # letters-1, next on the path: its sign words in the narrator's voice
        "f2/letters-1.mathara",
        # shop: its dialogue reuses hello phrases, and only nuwan's hello.ow is new
        "f2/shop.wathura",
        "m2/hello.ow",
        "f2/shop.meka-keeyada",
        "f2/shop.mata-one",
        "f2/shop.kiyada",
        "f2/shop.thee",
        "f2/shop.denna",
        "f2/shop.prashnayak-na",
        # letters-2, after shop
        "f2/letters-2.galla",
        "f2/letters-2.halawatha",
    ]


def test_a_sign_word_is_voiced_like_a_phrase_in_the_narrators_voice(root: Path) -> None:
    course = load_course(root)
    need = next(need for need in needed_clips(course) if need.phrase_id == "letters-2.galla")
    assert (need.key, need.file) == ("f2/letters-2.galla", "audio/f2/letters-2.galla.ogg")
    assert need.voice == course.cast[course.narrator].voice
    assert need.sha == clip_sha(course.phrase("letters-2.galla").si, STILL)


def test_needed_clips_carry_their_phrase_text_and_voice_settings(root: Path) -> None:
    course = load_course(root)
    for need in needed_clips(course):
        assert need.si == course.phrase(need.phrase_id).si
        assert need.voicing == course.voices[need.voice] == STILL


def test_needed_clips_want_each_voice_in_voices_yaml(root: Path) -> None:
    (root / "content/voices.yaml").unlink()
    with pytest.raises(ContentError) as error:
        needed_clips(load_course(root))
    message = "content/voices.yaml: voices.m2: missing; clips are voiced with its settings"
    assert str(error.value) == message


def test_the_lock_round_trips(tmp_path: Path, root: Path) -> None:
    si = load_course(root).phrase("hello.ayubowan").si
    records = {
        "m2/hello.ayubowan": ClipRecord(clip_sha(si, STILL), 1240, "0012332100", si, 0.25, -16.5),
        "f2/hello.ayubowan": ClipRecord(clip_sha(si, STILL), 1180, "0123210", si, 0.0, -16.0),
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


def test_a_sign_words_new_text_makes_its_clip_stale(voiced: Path, edit: Edit) -> None:
    edit(
        "content/letters.yaml",
        lambda d: d["sets"][1]["words"][0].update(si=d["sets"][1]["words"][1]["si"]),
    )
    assert stale_keys(voiced) == ["f2/letters-2.galla"]


def test_new_voice_settings_make_its_clips_stale(voiced: Path, edit: Edit) -> None:
    edit("content/voices.yaml", lambda d: d["voices"]["m2"].update(duration_noise_scale=0.25))
    assert stale_keys(voiced) == ["m2/hello.ayubowan", "m2/hello.kohomada", "m2/hello.ow"]


def test_a_new_voicing_makes_every_clip_stale(
    voiced: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(clips, "VOICING", clips.VOICING + 1)
    course = load_course(voiced)
    assert stale_clips(voiced, course) == needed_clips(course)


def test_a_missing_lock_entry_or_clip_file_makes_a_clip_stale(voiced: Path) -> None:
    lock = load_lock(voiced)
    del lock["f2/shop.thee"]
    save_lock(voiced, lock)
    (voiced / ASSETS / "audio/m2/hello.kohomada.ogg").unlink()
    assert stale_keys(voiced) == ["m2/hello.kohomada", "f2/shop.thee"]
