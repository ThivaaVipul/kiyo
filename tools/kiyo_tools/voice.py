"""Voices every clip the course needs that is missing or stale, and records each in the clip lock.

    python -m kiyo_tools.voice [--root PATH] [--only KEY ...] [--dry-run]

Run it in the voice venv (tools/requirements-voice.txt) after `python -m kiyo_tools.models setup`.
Per clip: synthesize (seeded), trim the silence, even the loudness, encode Opus, measure, work out
the mouth track, and transcribe it back with the recognizer. A clip heard too far from its text
(character error rate over MAX_CER) is voiced again with the next seed; the best take is kept, and
one still over the limit is listed for review. The lock is saved after every clip.
"""

from __future__ import annotations

import argparse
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
from kiyo_tools.content import REPO_ROOT, load_course
from kiyo_tools.models import RECOGNIZER_RATE

MAX_CER = 0.34
SEEDS = (1, 2, 3)

Hear = Callable[[np.ndarray], str]


class Synth(Protocol):
    rate: int

    def __call__(self, si: str, seed: int) -> np.ndarray: ...


@dataclass(frozen=True)
class Take:
    """One voicing of a phrase, measured and heard back."""

    seed: int
    ogg: bytes
    ms: int
    mouth: str
    heard: str
    cer: float
    lufs: float
    peak: float


def letters(text: str) -> str:
    """Only the Sinhala letters: spaces, punctuation and joiners don't count."""
    return "".join(ch for ch in unicodedata.normalize("NFC", text) if "\u0d80" <= ch <= "\u0dff")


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


def make_take(si: str, seed: int, synth: Synth, hear: Hear) -> Take:
    clip = audio.even_loudness(audio.trim_silence(synth(si, seed), synth.rate), synth.rate)
    encoded = audio.encode(clip, synth.rate)
    # The recognizer hears the encoded file, exactly what the app will play.
    heard = hear(audio.decode(encoded.ogg, RECOGNIZER_RATE))
    return Take(
        seed=seed,
        ogg=encoded.ogg,
        ms=encoded.ms,
        mouth=audio.mouth_track(clip, synth.rate),
        heard=heard,
        cer=round(cer(si, heard), 3),
        lufs=round(encoded.lufs, 1),
        peak=round(encoded.peak, 1),
    )


def voice_clip(
    si: str, synth: Synth, hear: Hear, seeds: Sequence[int] = SEEDS, max_cer: float = MAX_CER
) -> Take:
    """The first take heard within max_cer, else the best of one take per seed."""
    best: Take | None = None
    for seed in seeds:
        take = make_take(si, seed, synth, hear)
        if best is None or take.cer < best.cer:
            best = take
        if take.cer <= max_cer:
            break
    if best is None:
        raise ValueError("no seeds to voice with")
    return best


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
    synth_for: Callable[[str], Synth] | None = None,
    hear: Hear | None = None,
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
    if synth_for is None or hear is None:
        from kiyo_tools import models

        synth_for = synth_for or models.load_synthesizer
        hear = hear or models.load_recognizer(root)
    synths: dict[str, Synth] = {}
    review: list[str] = []
    for number, (need, why) in enumerate(todo, 1):
        if need.voice not in synths:
            synths[need.voice] = synth_for(need.voice)
        take = voice_clip(need.si, synths[need.voice], hear)
        path = root / ASSETS / need.file
        path.parent.mkdir(parents=True, exist_ok=True)
        part = path.with_name(path.name + ".part")
        part.write_bytes(take.ogg)
        part.replace(path)
        lock[need.key] = ClipRecord(need.sha, take.ms, take.mouth, take.heard, take.cer, take.lufs)
        save_lock(root, lock)
        flag = "  REVIEW" if take.cer > MAX_CER else ""
        print(
            f"[{number}/{len(todo)}] {need.key} ({why}): {take.ms} ms, cer {take.cer:.3f}, "
            f"{take.lufs:.1f} LUFS, {take.peak:.1f} dBTP, seed {take.seed}{flag}",
            flush=True,
        )
        if flag:
            review.append(f"{need.key}: wanted {need.si}, heard {take.heard}")
    print(f"voiced {len(todo)} clip(s); {len(review)} over the error limit ({MAX_CER})")
    for line in review:
        print(f"  review {line}")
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
