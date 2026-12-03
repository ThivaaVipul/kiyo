import math
import shutil
from collections.abc import Callable
from pathlib import Path

import numpy as np
import pytest

from kiyo_tools import voice
from kiyo_tools.clips import ASSETS, load_lock, needed_clips, stale_clips
from kiyo_tools.content import Voicing, load_course
from kiyo_tools.models import RECOGNIZER_RATE

needs_ffmpeg = pytest.mark.skipif(shutil.which("ffmpeg") is None, reason="needs ffmpeg on PATH")

KOHOMADA = "\u0d9a\u0ddc\u0dc4\u0ddc\u0db8\u0daf"
SAMAWENNA = "\u0dc3\u0db8\u0dcf\u0dc0\u0dd9\u0db1\u0dca\u0db1"
OW = "\u0d94\u0dc0\u0dca"
GA = "\u0d9c"
MIDDLE = KOHOMADA[:2] + GA + KOHOMADA[3:]  # one letter wrong, as GA + KOHOMADA[1:] is
STRAY = "\u0da7\u0dca"  # a letter the recognizer can leave from the carrier's last word
CENTRE = 15.0  # both test voices' pitch_centre_st
# The fake voice's takes last about 0.72 s, so a longer sound is a hearing after the carrier.
CARRIED = RECOGNIZER_RATE

Script = Callable[[str, int], str]


class FakeVoice:
    """Says any text as a short two-syllable buzz, and remembers each (text, seed) it said."""

    rate = 22050

    def __init__(self) -> None:
        self.said: list[tuple[str, int]] = []

    def __call__(self, si: str, seed: int) -> np.ndarray:
        self.said.append((si, seed))
        t = np.arange(round(0.6 * self.rate)) / self.rate
        buzz = 0.2 * np.sin(2 * np.pi * (140 + 10 * seed) * t) * np.sin(np.pi * 3.3 * t) ** 2
        quiet = np.zeros(self.rate // 2)
        return np.concatenate([quiet, buzz, quiet]).astype(np.float32)


class FakeEars:
    """The recognizer and the pitch tracker for the fake voice's latest take, scripted by its text
    and seed: by default it is heard as said, alone and after the carrier, at the centre."""

    def __init__(
        self,
        speaker: FakeVoice,
        alone: Script | None = None,
        after: Script | None = None,
        pitch: Callable[[str, int], float] | None = None,
    ) -> None:
        self.speaker = speaker
        self.alone = alone or (lambda said, _: said)
        self.after = after or (lambda said, _: f"{voice.CARRIER} {said}")
        self.offset = pitch or (lambda *_: 0.0)
        self.hearings: list[tuple[str, int, str]] = []

    def hear(self, samples: np.ndarray) -> str:
        said, seed = self.speaker.said[-1]
        how = "after" if len(samples) > CARRIED else "alone"
        self.hearings.append((said, seed, how))
        return (self.after if how == "after" else self.alone)(said, seed)

    def pitch(self, samples: np.ndarray) -> float:
        return CENTRE + self.offset(*self.speaker.said[-1])

    def judge(self) -> voice.Judge:
        return voice.Judge(self.hear, self.pitch, np.zeros(CARRIED, np.float32), CENTRE)


def take(cer: float, right: bool, ending: bool, pitch: float) -> voice.Take:
    sound = voice.Sound(OW + ".", 1, b"OggS", 900, "010", -16.0, -2.0, np.zeros(1, np.float32))
    return voice.Take(sound, pitch, voice.Hearing(OW, cer, right, ending))


def test_cer_counts_only_sinhala_letters() -> None:
    assert voice.cer(KOHOMADA + "?", f" {KOHOMADA} ") == 0.0
    assert voice.letters("\u0dc1\u0dca\u200d\u0dbb\u0dd3 !") == "\u0dc1\u0dca\u0dbb\u0dd3"


def test_cer_is_edits_over_the_phrase_length() -> None:
    assert voice.cer(KOHOMADA, KOHOMADA[:-1]) == pytest.approx(1 / 6)
    assert voice.cer(KOHOMADA, GA + KOHOMADA[1:]) == pytest.approx(1 / 6)
    assert voice.cer(KOHOMADA, "") == 1.0


def test_a_statement_is_voiced_with_each_ending_and_a_question_as_written() -> None:
    assert voice.spoken(SAMAWENNA) == (SAMAWENNA + ".", SAMAWENNA + ",", SAMAWENNA)
    for end in "?.!":
        assert voice.spoken(KOHOMADA + end) == (KOHOMADA + end,)


def test_the_ending_is_heard_when_what_was_heard_ends_with_the_last_two_letters() -> None:
    assert voice.ending_heard(SAMAWENNA, SAMAWENNA)
    assert voice.ending_heard(KOHOMADA + "?", f"{GA} {KOHOMADA}")
    # "samawen" for "samawenna": the last syllable was cut.
    assert not voice.ending_heard(SAMAWENNA, SAMAWENNA[:-1])
    assert not voice.ending_heard(SAMAWENNA, f"{SAMAWENNA} {KOHOMADA}")


def test_the_carrier_is_taken_off_the_start_of_what_was_heard() -> None:
    assert voice.after_carrier(f"{voice.CARRIER}, {SAMAWENNA}.") == SAMAWENNA + "."
    assert voice.after_carrier(voice.CARRIER + SAMAWENNA) == SAMAWENNA
    assert voice.after_carrier(voice.CARRIER) == ""
    # Without the carrier at its start it is kept whole, so it can't pass for the phrase.
    assert voice.after_carrier(f"{GA} {SAMAWENNA}") == f"{GA} {SAMAWENNA}"


def test_a_phrase_heard_at_the_end_is_kept_from_its_first_letter() -> None:
    assert voice.phrase_at_end(f"{STRAY} {KOHOMADA}?", KOHOMADA + "?") == KOHOMADA + "?"
    assert voice.phrase_at_end(f"{STRAY} {SAMAWENNA}", KOHOMADA) == f"{STRAY} {SAMAWENNA}"


def test_a_hearing_is_right_only_with_exactly_the_phrase_s_letters() -> None:
    heard = f" {KOHOMADA}!"
    assert voice.compare(KOHOMADA + "?", heard) == voice.Hearing(heard, 0.0, True, True)
    cut = SAMAWENNA[:-1]
    assert voice.compare(SAMAWENNA, cut) == voice.Hearing(cut, 0.125, False, False)
    assert voice.compare(KOHOMADA, MIDDLE) == voice.Hearing(MIDDLE, 0.167, False, True)
    assert not voice.compare(KOHOMADA, f"{STRAY} {KOHOMADA}").right


def test_takes_rank_by_right_then_ending_then_error_then_pitch() -> None:
    takes = {
        "lost": take(0.1, False, False, 0.0),
        "ending": take(0.2, False, True, 0.0),
        "ending, fewer errors": take(0.1, False, True, 3.0),
        "right, off centre": take(0.0, True, True, -2.5),
        "right, unmeasured": take(0.0, True, True, math.nan),
        "right, near": take(0.0, True, True, 1.0),
        # Past an error rate of 1 every letter was wrong: pitch decides.
        "all wrong, nothing heard": take(1.0, False, False, 3.0),
        "all wrong, more heard": take(1.5, False, False, 0.5),
    }
    assert sorted(takes, key=lambda name: voice.rank(takes[name])) == [
        "right, near",
        "right, off centre",
        "right, unmeasured",
        "ending, fewer errors",
        "ending",
        "lost",
        "all wrong, more heard",
        "all wrong, nothing heard",
    ]


def test_a_take_heard_right_alone_is_not_heard_again() -> None:
    lengths: list[int] = []

    def hear(samples: np.ndarray) -> str:
        lengths.append(len(samples))
        return KOHOMADA

    judge = voice.Judge(hear, lambda _: CENTRE, np.zeros(8, np.float32), CENTRE)
    assert judge.listen(KOHOMADA, np.zeros(4, np.float32)).right
    assert lengths == [4]


def test_a_take_misheard_alone_is_heard_again_after_the_carrier() -> None:
    hearings = iter([KOHOMADA[:-1], f"{voice.CARRIER} {KOHOMADA}"])
    lengths: list[int] = []

    def hear(samples: np.ndarray) -> str:
        lengths.append(len(samples))
        return next(hearings)

    judge = voice.Judge(hear, lambda _: CENTRE, np.ones(8, np.float32), CENTRE)
    assert judge.listen(KOHOMADA, np.zeros(4, np.float32)) == voice.Hearing(
        KOHOMADA, 0.0, True, True
    )
    gap = round(voice.GAP_S * RECOGNIZER_RATE)
    assert lengths == [4, 8 + gap + 4 + gap]


def test_after_the_carrier_a_hearing_that_ends_with_the_phrase_is_right() -> None:
    hearings = iter([f"{STRAY} {KOHOMADA}", f"{voice.CARRIER}{STRAY} {KOHOMADA}"])
    judge = voice.Judge(lambda _: next(hearings), lambda _: CENTRE, np.zeros(8, np.float32), CENTRE)
    heard = judge.listen(KOHOMADA, np.zeros(4, np.float32))
    assert heard == voice.Hearing(KOHOMADA, 0.0, True, True)


@pytest.mark.parametrize(
    ("alone", "after", "kept"),
    [
        (KOHOMADA[:-1], KOHOMADA[2:], KOHOMADA[2:]),  # the ending heard beats fewer errors
        (KOHOMADA[2:], GA + KOHOMADA[1:], GA + KOHOMADA[1:]),  # then fewer errors win
        (GA + KOHOMADA[1:], MIDDLE, GA + KOHOMADA[1:]),  # and a tie keeps the take alone
    ],
)
def test_the_better_hearing_is_kept(alone: str, after: str, kept: str) -> None:
    hearings = iter([alone, f"{voice.CARRIER} {after}"])
    judge = voice.Judge(lambda _: next(hearings), lambda _: CENTRE, np.zeros(8, np.float32), CENTRE)
    assert judge.listen(KOHOMADA, np.zeros(4, np.float32)).heard == kept


@needs_ffmpeg
def test_the_search_stops_at_the_first_take_heard_right_near_the_centre() -> None:
    fake = FakeVoice()
    ears = FakeEars(fake)
    kept = voice.voice_clip(SAMAWENNA, fake, ears.judge())
    assert fake.said == [(SAMAWENNA + ".", 1)]
    assert ears.hearings == [(SAMAWENNA + ".", 1, "alone")]
    assert kept.hearing == voice.Hearing(SAMAWENNA + ".", 0.0, True, True)
    sound = kept.sound
    assert (sound.said, sound.seed, kept.pitch) == (SAMAWENNA + ".", 1, 0.0)
    assert sound.ogg[:4] == b"OggS"
    assert sound.mouth[0] == sound.mouth[-1] == "0" and "3" in sound.mouth
    assert sound.peak <= -1.5 and sound.lufs == pytest.approx(-16.0, abs=0.5)
    assert sound.ms == pytest.approx(720, abs=25)


@needs_ffmpeg
def test_off_centre_the_search_goes_on_and_a_take_that_cannot_win_goes_unheard() -> None:
    fake = FakeVoice()
    stop, comma, bare = voice.spoken(SAMAWENNA)
    offsets = {(stop, 1): 2.0, (comma, 1): -3.0, (bare, 1): 1.5}
    ears = FakeEars(fake, pitch=lambda said, seed: offsets[(said, seed)])
    kept = voice.voice_clip(SAMAWENNA, fake, ears.judge())
    assert fake.said == [(stop, 1), (comma, 1), (bare, 1)]
    # The full stop's take was heard right nearer the centre than the comma's.
    assert ears.hearings == [(stop, 1, "alone"), (bare, 1, "alone")]
    assert (kept.sound.said, kept.pitch) == (bare, 1.5)


@needs_ffmpeg
def test_without_a_take_heard_right_every_text_and_seed_is_tried_then_more_seeds() -> None:
    fake = FakeVoice()
    stop, comma, bare = voice.spoken(KOHOMADA)
    after = {(comma, 1): KOHOMADA[2:], (bare, 2): GA + KOHOMADA[1:], (stop, 3): MIDDLE}
    ears = FakeEars(
        fake,
        alone=lambda *_: "",
        after=lambda said, seed: f"{voice.CARRIER} {after.get((said, seed), '')}",
        pitch=lambda said, seed: {(bare, 2): 3.0, (stop, 3): -0.5}.get((said, seed), 0.0),
    )
    kept = voice.voice_clip(KOHOMADA, fake, ears.judge(), seeds=(1, 2), more_seeds=(3,))
    assert fake.said == [(said, seed) for seed in (1, 2, 3) for said in (stop, comma, bare)]
    assert len(ears.hearings) == 18
    # Two takes were heard with one letter wrong and the ending kept: the nearer the centre wins.
    assert (kept.sound.said, kept.sound.seed, kept.hearing.heard) == (stop, 3, MIDDLE)
    assert kept.pitch == -0.5


@needs_ffmpeg
def test_more_seeds_wait_until_no_take_is_heard_right() -> None:
    fake = FakeVoice()
    ears = FakeEars(fake, pitch=lambda *_: 3.0)
    kept = voice.voice_clip(SAMAWENNA, fake, ears.judge(), seeds=(1,), more_seeds=(2,))
    # Heard right off centre: the rest of the seed's texts, but no more seeds.
    assert fake.said == [(said, 1) for said in voice.spoken(SAMAWENNA)]
    assert kept.hearing.right and kept.sound.said == SAMAWENNA + "."


@needs_ffmpeg
def test_a_question_is_voiced_only_as_written() -> None:
    fake = FakeVoice()
    ears = FakeEars(fake, alone=lambda *_: "", after=lambda *_: "")
    kept = voice.voice_clip(KOHOMADA + "?", fake, ears.judge(), seeds=(1, 2), more_seeds=(3,))
    assert fake.said == [(KOHOMADA + "?", seed) for seed in (1, 2, 3)]
    assert not kept.hearing.right and kept.sound.seed == 1


@needs_ffmpeg
def test_a_voice_s_judge_hears_the_carrier_in_that_voice() -> None:
    fake = FakeVoice()
    judge = voice.judge_for(fake, Voicing(0.3, 0.2, 3.5), lambda _: "", lambda _: 0.0)
    assert fake.said == [(voice.CARRIER + ",", 1)]
    assert judge.centre == 3.5
    assert len(judge.carrier) == pytest.approx(0.72 * RECOGNIZER_RATE, rel=0.05)


def test_dry_run_lists_a_new_course(root: Path, capsys: pytest.CaptureFixture[str]) -> None:
    assert voice.run(root, dry_run=True) == 0
    count = len(needed_clips(load_course(root)))
    out = capsys.readouterr().out
    assert f"{count} clip(s) to voice" in out and "not voiced yet" in out


def test_sign_words_are_voiced_like_phrases(root: Path, capsys: pytest.CaptureFixture[str]) -> None:
    assert voice.run(root, dry_run=True) == 0
    assert "f2/letters-2.galla: not voiced yet" in capsys.readouterr().out.splitlines()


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
    ears = FakeEars(fake)
    loaded: list[tuple[str, Voicing]] = []

    def synth_for(key: str, voicing: Voicing) -> FakeVoice:
        loaded.append((key, voicing))
        return fake

    assert voice.run(root, synth_for=synth_for, hear=ears.hear, pitch=ears.pitch) == 0
    course = load_course(root)
    needs = needed_clips(course)
    assert loaded == [("m2", course.voices["m2"]), ("f2", course.voices["f2"])]
    # The carrier once per voice; each clip heard right at the centre on its first take.
    carrier = (voice.CARRIER + ",", 1)
    assert fake.said.count(carrier) == 2
    assert [said for said in fake.said if said != carrier] == [
        (voice.spoken(need.si)[0], 1) for need in needs
    ]
    lock = load_lock(root)
    for need in needs:
        assert (root / ASSETS / need.file).read_bytes()[:4] == b"OggS"
        assert lock[need.key].sha == need.sha and lock[need.key].cer == 0.0
    assert stale_clips(root, course) == []


@needs_ffmpeg
def test_the_summary_lists_the_clips_not_heard_right(
    root: Path, capsys: pytest.CaptureFixture[str]
) -> None:
    fake = FakeVoice()
    ears = FakeEars(fake, alone=lambda *_: GA, after=lambda *_: f"{voice.CARRIER} {GA}")
    done = voice.run(
        root, ["m2/hello.kohomada"], synth_for=lambda *_: fake, hear=ears.hear, pitch=ears.pitch
    )
    assert done == 0
    lines = capsys.readouterr().out.splitlines()
    assert len(fake.said) == 1 + len(voice.SEEDS) + len(voice.MORE_SEEDS)
    assert lines[0].startswith("[1/1] m2/hello.kohomada (not voiced yet): ")
    line = ", said with '?', seed 1, heard wrong, cer 1.000, ending lost, pitch +0.0 st, "
    assert line in lines[0] and lines[0].endswith(f" dBTP: {GA}  REVIEW")
    review = f"wanted {KOHOMADA}?, heard {GA} (cer 1.000, ending lost, pitch +0.0 st)"
    assert lines[1:] == [
        "voiced 1 clip(s); 1 not heard right",
        f"  review m2/hello.kohomada: {review}",
    ]
