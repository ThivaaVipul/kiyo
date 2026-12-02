"""Voices every clip the course needs that is missing or stale, and records each in the clip lock.

    python -m kiyo_tools.voice [--root PATH] [--only KEY ...] [--dry-run]

Run it in the voice venv (tools/requirements-voice.txt) after `python -m kiyo_tools.models setup`.
Each clip is searched for over takes: a statement with each of ENDINGS, a question as written, and
each seed in SEEDS, then in MORE_SEEDS when none was heard right. A take is synthesized with the
voice's settings, trimmed, evened in loudness and encoded as Opus, then judged on what the app
plays: its pitch against the voice's centre, and what the recognizer hears of it alone and, unless
that was right, after a carrier said in the same voice. Alone a take is heard right when it gives
exactly the phrase's letters; after the carrier, when it ends with them. The take kept is heard
right, then with its ending heard, then with the lowest character error rate (capped at 1), then
the nearest the centre; the search stops at a take heard right within STEADY_ST of the centre. A
clip not heard right is listed for review. The lock is saved after every clip.
"""

from __future__ import annotations

import argparse
import itertools
import math
import sys
import unicodedata
from collections.abc import Callable, Sequence
from dataclasses import dataclass
from pathlib import Path
from typing import Protocol

import numpy as np

from kiyo_tools import audio
from kiyo_tools.check import problems
from kiyo_tools.clips import (
    ASSETS,
    ClipNeed,
    ClipRecord,
    load_lock,
    needed_clips,
    save_lock,
    stale_reason,
)
from kiyo_tools.content import REPO_ROOT, Voicing, load_course
from kiyo_tools.models import RECOGNIZER_RATE

SEEDS = tuple(range(1, 9))
# Only for a clip none of SEEDS gave a take heard right, so the others keep their takes.
MORE_SEEDS = tuple(range(9, 17))
# A statement's endings, in the order tried. Without a stop the voices often clip the last
# syllable, but a full stop can lift a short word's pitch, where a comma or nothing stays calmer.
ENDINGS = (".", ",", "")
# "mama kiyanne" (what I say is), said before a take for its second hearing: the recognizer hears
# a short word far better after a few words than alone.
CARRIER = "\u0db8\u0db8 \u0d9a\u0dd2\u0dba\u0db1\u0dca\u0db1\u0dda"
GAP_S = 0.12  # the silence after the carrier and after the take
# A take heard right within this many semitones of the voice's centre ends the search.
STEADY_ST = 1.5

Hear = Callable[[np.ndarray], str]  # 16 kHz mono samples -> the Sinhala heard
Pitch = Callable[[np.ndarray], float]  # 16 kHz mono samples -> median pitch, semitones over 100 Hz


class Synth(Protocol):
    rate: int

    def __call__(self, si: str, seed: int) -> np.ndarray: ...


@dataclass(frozen=True, eq=False)
class Sound:
    """A text voiced with one seed: the clip as the app plays it."""

    said: str
    seed: int
    ogg: bytes
    ms: int
    mouth: str
    lufs: float
    peak: float
    samples: np.ndarray  # the encoded clip decoded at RECOGNIZER_RATE


@dataclass(frozen=True)
class Hearing:
    """What the recognizer heard of a take, against the phrase."""

    heard: str
    cer: float
    right: bool  # exactly the phrase's Sinhala letters
    ending: bool  # ends with the phrase's last two letters


@dataclass(frozen=True, eq=False)
class Take:
    sound: Sound
    pitch: float  # semitones over the voice's centre; nan when too little of it is voiced
    hearing: Hearing


@dataclass(frozen=True, eq=False)
class Judge:
    """Judges one voice's takes: the recognizer, the carrier in that voice, the pitch tracker and
    the voice's centre."""

    hear: Hear
    pitch: Pitch
    carrier: np.ndarray  # at RECOGNIZER_RATE
    centre: float  # semitones over 100 Hz

    def listen(self, si: str, samples: np.ndarray) -> Hearing:
        """The better hearing of a take: alone, or after the carrier."""
        alone = compare(si, self.hear(samples))
        if alone.right:
            return alone
        gap = np.zeros(round(GAP_S * RECOGNIZER_RATE), dtype=np.float32)
        heard = after_carrier(self.hear(np.concatenate([self.carrier, gap, samples, gap])))
        # On a tie the take alone is kept.
        return min(alone, compare(si, phrase_at_end(heard, si)), key=_hearing_rank)


def spoken(si: str) -> tuple[str, ...]:
    """The texts a phrase is voiced from: a statement with each of ENDINGS, and a phrase that has
    its own end mark, such as a question's, as written."""
    return (si,) if si.endswith((".", "?", "!")) else tuple(si + end for end in ENDINGS)


def is_letter(ch: str) -> bool:
    return "\u0d80" <= ch <= "\u0dff"


def letters(text: str) -> str:
    """Only the Sinhala letters: spaces, punctuation and joiners don't count."""
    return "".join(ch for ch in unicodedata.normalize("NFC", text) if is_letter(ch))


def after_carrier(heard: str) -> str:
    """What was heard after the carrier, when the transcription starts with its letters."""
    text, carrier = unicodedata.normalize("NFC", heard), letters(CARRIER)
    if not letters(text).startswith(carrier):
        return heard
    ends = [i + 1 for i, ch in enumerate(text) if is_letter(ch)]
    return text[ends[len(carrier) - 1] :].lstrip(" ,.")


def phrase_at_end(heard: str, si: str) -> str:
    """What was heard from where the phrase's letters start, when it ends with all of them: after
    the carrier, letters stray from its last word can come before the phrase."""
    text, phrase = unicodedata.normalize("NFC", heard), letters(si)
    if not phrase or not letters(text).endswith(phrase):
        return heard
    starts = [i for i, ch in enumerate(text) if is_letter(ch)]
    return text[starts[-len(phrase)] :]


def ending_heard(si: str, heard: str) -> bool:
    """Whether what was heard ends with the phrase's last two Sinhala letters."""
    return letters(heard).endswith(letters(si)[-2:])


def cer(want: str, heard: str) -> float:
    """Character error rate of what was heard against the phrase, on Sinhala letters."""
    a, b = letters(want), letters(heard)
    previous = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        current = [i]
        for j, y in enumerate(b, 1):
            current.append(min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + (x != y)))
        previous = current
    return previous[-1] / max(1, len(a))


def compare(si: str, heard: str) -> Hearing:
    right = letters(heard) == letters(si)
    return Hearing(heard, round(cer(si, heard), 3), right, ending_heard(si, heard))


def _hearing_rank(hearing: Hearing) -> tuple[bool, bool, float]:
    return (not hearing.right, not hearing.ending, hearing.cer)


def off_centre(pitch: float) -> float:
    """How far a take's pitch is from the voice's centre; one not measured counts as farthest."""
    return math.inf if math.isnan(pitch) else abs(pitch)


def rank(take: Take) -> tuple[bool, bool, float, float]:
    """Best first: heard right, then its ending heard, then the lowest error, then the pitch
    nearest the voice's centre. On a tie the earlier take is kept."""
    hearing = take.hearing
    # Past 1 every letter was wrong, so a longer mishearing is no worse and pitch decides.
    error = min(hearing.cer, 1.0)
    return (not hearing.right, not hearing.ending, error, off_centre(take.pitch))


def render(said: str, seed: int, synth: Synth) -> Sound:
    clip = audio.even_loudness(audio.trim_silence(synth(said, seed), synth.rate), synth.rate)
    encoded = audio.encode(clip, synth.rate)
    return Sound(
        said=said,
        seed=seed,
        ogg=encoded.ogg,
        ms=encoded.ms,
        mouth=audio.mouth_track(clip, synth.rate),
        lufs=round(encoded.lufs, 1),
        peak=round(encoded.peak, 1),
        samples=audio.decode(encoded.ogg, RECOGNIZER_RATE),
    )


def judge_for(synth: Synth, voicing: Voicing, hear: Hear, pitch: Pitch) -> Judge:
    """The judge of one voice's takes, with the carrier said once in that voice."""
    carrier = render(CARRIER + ",", 1, synth).samples
    return Judge(hear, pitch, carrier, voicing.pitch_centre_st)


def voice_clip(
    si: str,
    synth: Synth,
    judge: Judge,
    seeds: Sequence[int] = SEEDS,
    more_seeds: Sequence[int] = MORE_SEEDS,
) -> Take:
    """The best take over each seed and text, then over more_seeds while none is heard right; the
    search ends at a take heard right within STEADY_ST of the voice's centre."""
    best: Take | None = None
    for batch in (seeds, more_seeds):
        if best is not None and best.hearing.right:
            break
        for seed, said in itertools.product(batch, spoken(si)):
            sound = render(said, seed, synth)
            pitch = judge.pitch(sound.samples) - judge.centre
            # Only a take heard right at a nearer pitch beats one heard right: no need to hear it.
            if best and best.hearing.right and off_centre(pitch) >= off_centre(best.pitch):
                continue
            take = Take(sound, pitch, judge.listen(si, sound.samples))
            if best is None or rank(take) < rank(best):
                best = take
            if take.hearing.right and take.hearing.ending and off_centre(pitch) <= STEADY_ST:
                return take
    if best is None:
        raise ValueError("no seeds to voice with")
    return best


def describe(take: Take) -> str:
    sound, hearing = take.sound, take.hearing
    end = repr(sound.said[-1]) if sound.said[-1] in ".,?!" else "nothing"
    return (
        f"{sound.ms} ms, said with {end}, seed {sound.seed}, "
        f"heard {'right' if hearing.right else 'wrong'}, cer {hearing.cer:.3f}, "
        f"ending {'heard' if hearing.ending else 'lost'}, pitch {take.pitch:+.1f} st, "
        f"{sound.lufs:.1f} LUFS, {sound.peak:.1f} dBTP: {hearing.heard}"
    )


def select(
    needed: Sequence[ClipNeed], reason: Callable[[ClipNeed], str | None], only: Sequence[str]
) -> list[tuple[ClipNeed, str]]:
    """The clips to voice and why: the stale ones, or exactly the --only ones, even if current."""
    if not only:
        return [(need, why) for need in needed if (why := reason(need))]
    by_key = {need.key: need for need in needed}
    unknown = [key for key in only if key not in by_key]
    if unknown:
        raise SystemExit(f"not a clip the course needs: {', '.join(unknown)}")
    return [(by_key[key], reason(by_key[key]) or "asked for") for key in dict.fromkeys(only)]


def run(
    root: Path,
    only: Sequence[str] = (),
    dry_run: bool = False,
    synth_for: Callable[[str, Voicing], Synth] | None = None,
    hear: Hear | None = None,
    pitch: Pitch | None = None,
) -> int:
    found = problems(root, audio=False)
    if found:
        print("\n".join(str(problem) for problem in found))
        print("fix the lessons first (python -m kiyo_tools.check --no-audio)")
        return 1
    lock = load_lock(root)
    todo = select(needed_clips(load_course(root)), lambda n: stale_reason(root, lock, n), only)
    if dry_run or not todo:
        for need, why in todo:
            print(f"{need.key}: {why}")
        print(f"{len(todo)} clip(s) to voice")
        return 0
    if synth_for is None or hear is None or pitch is None:
        from kiyo_tools import models

        synth_for = synth_for or models.load_synthesizer
        hear = hear or models.load_recognizer(root)
        pitch = pitch or models.median_pitch
    voices: dict[str, tuple[Synth, Judge]] = {}
    review: list[tuple[ClipNeed, Take]] = []
    for number, (need, why) in enumerate(todo, 1):
        if need.voice not in voices:
            synth = synth_for(need.voice, need.voicing)
            voices[need.voice] = (synth, judge_for(synth, need.voicing, hear, pitch))
        take = voice_clip(need.si, *voices[need.voice])
        sound, hearing = take.sound, take.hearing
        path = root / ASSETS / need.file
        path.parent.mkdir(parents=True, exist_ok=True)
        part = path.with_name(path.name + ".part")
        part.write_bytes(sound.ogg)
        part.replace(path)
        record = ClipRecord(need.sha, sound.ms, sound.mouth, hearing.heard, hearing.cer, sound.lufs)
        lock[need.key] = record
        save_lock(root, lock)
        flag = "" if hearing.right else "  REVIEW"
        print(f"[{number}/{len(todo)}] {need.key} ({why}): {describe(take)}{flag}", flush=True)
        if not hearing.right:
            review.append((need, take))
    print(f"voiced {len(todo)} clip(s); {len(review)} not heard right")
    for need, take in review:
        hearing = take.hearing
        print(
            f"  review {need.key}: wanted {need.si}, heard {hearing.heard} (cer {hearing.cer:.3f}, "
            f"ending {'heard' if hearing.ending else 'lost'}, pitch {take.pitch:+.1f} st)"
        )
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="python -m kiyo_tools.voice", description=__doc__)
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="the repo root")
    parser.add_argument("--only", nargs="+", default=[], metavar="KEY", help="e.g. m2/hello.thanks")
    parser.add_argument("--dry-run", action="store_true", help="list what would be voiced")
    args = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    return run(args.root, args.only, args.dry_run)


if __name__ == "__main__":
    sys.exit(main())
