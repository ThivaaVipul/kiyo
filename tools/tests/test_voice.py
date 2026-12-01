import shutil
from pathlib import Path

import numpy as np
import pytest

from kiyo_tools import voice
from kiyo_tools.clips import ASSETS, load_lock, needed_clips, stale_clips
from kiyo_tools.content import load_course

needs_ffmpeg = pytest.mark.skipif(shutil.which("ffmpeg") is None, reason="needs ffmpeg on PATH")

KOHOMADA = "\u0d9a\u0ddc\u0dc4\u0ddc\u0db8\u0daf"


class FakeVoice:
    """Says any phrase as a short buzz with two syllables, and remembers what it last said."""

    rate = 22050

    def __init__(self) -> None:
        self.seeds: list[int] = []
        self.last = ""

    def __call__(self, si: str, seed: int) -> np.ndarray:
        self.seeds.append(seed)
        self.last = si
        t = np.arange(round(0.6 * self.rate)) / self.rate
        buzz = 0.2 * np.sin(2 * np.pi * (140 + 10 * seed) * t) * np.sin(np.pi * 3.3 * t) ** 2
        quiet = np.zeros(self.rate // 2)
        return np.concatenate([quiet, buzz, quiet]).astype(np.float32)


def test_cer_counts_only_sinhala_letters() -> None:
    assert voice.cer(KOHOMADA + "?", f" {KOHOMADA} ") == 0.0
    assert voice.letters("\u0dc1\u0dca\u200d\u0dbb\u0dd3 !") == "\u0dc1\u0dca\u0dbb\u0dd3"


def test_cer_is_edits_over_the_phrase_length() -> None:
    assert voice.cer(KOHOMADA, KOHOMADA[:-1]) == pytest.approx(1 / 6)
    assert voice.cer(KOHOMADA, "\u0d9c" + KOHOMADA[1:]) == pytest.approx(1 / 6)
    assert voice.cer(KOHOMADA, "") == 1.0


@needs_ffmpeg
def test_a_good_first_take_is_kept() -> None:
    fake = FakeVoice()
    take = voice.voice_clip(KOHOMADA, fake, lambda _: KOHOMADA)
    assert fake.seeds == [1] and take.seed == 1 and take.cer == 0.0
    assert take.ogg[:4] == b"OggS"
    assert take.mouth[0] == take.mouth[-1] == "0" and "3" in take.mouth
    assert take.peak <= -1.5 and take.lufs == pytest.approx(-16.0, abs=0.5)
    assert take.ms == pytest.approx(720, abs=25)


@needs_ffmpeg
def test_a_misheard_clip_is_voiced_again_with_new_seeds() -> None:
    fake = FakeVoice()
    heard = iter(["", KOHOMADA[:3], KOHOMADA])
    take = voice.voice_clip(KOHOMADA, fake, lambda _: next(heard))
    assert fake.seeds == [1, 2, 3] and take.seed == 3 and take.cer == 0.0


@needs_ffmpeg
def test_the_best_take_is_kept_when_all_are_misheard() -> None:
    heard = iter([KOHOMADA[:2], KOHOMADA[:3], ""])
    take = voice.voice_clip(KOHOMADA, FakeVoice(), lambda _: next(heard))
    assert take.seed == 2 and take.cer == 0.5


def test_dry_run_lists_a_new_course(root: Path, capsys: pytest.CaptureFixture[str]) -> None:
    assert voice.run(root, dry_run=True) == 0
    count = len(needed_clips(load_course(root)))
    out = capsys.readouterr().out
    assert f"{count} clip(s) to voice" in out and "not voiced yet" in out


def test_a_current_course_needs_nothing(voiced: Path, capsys: pytest.CaptureFixture[str]) -> None:
    assert voice.run(voiced) == 0
    assert "0 clip(s) to voice" in capsys.readouterr().out


def test_only_voices_the_clips_asked_for_even_when_current(voiced: Path) -> None:
    needs = needed_clips(load_course(voiced))
    assert voice.select(needs, lambda _: None, [needs[1].key]) == [(needs[1], "asked for")]


def test_only_refuses_a_clip_the_course_does_not_need(root: Path) -> None:
    with pytest.raises(SystemExit, match="m2/no.such"):
        voice.run(root, only=["m2/no.such"], dry_run=True)


@needs_ffmpeg
def test_voicing_writes_the_clips_and_the_lock(root: Path) -> None:
    fake = FakeVoice()
    assert voice.run(root, synth_for=lambda _: fake, hear=lambda _: fake.last) == 0
    course = load_course(root)
    lock = load_lock(root)
    for need in needed_clips(course):
        assert (root / ASSETS / need.file).read_bytes()[:4] == b"OggS"
        assert lock[need.key].sha == need.sha and lock[need.key].cer == 0.0
    assert stale_clips(root, course) == []
