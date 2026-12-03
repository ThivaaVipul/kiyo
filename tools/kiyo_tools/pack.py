"""Packs the lessons for the app: python -m kiyo_tools.pack [--root PATH] [--check] [--no-audio]

Writes app/assets/content/index.json and lessons/<id>.json there, and with letter sets also
letters/<id>.json and signs.json, as docs/ARCHITECTURE.md (Packing; Letters and signs) describes,
helper letters and clips filled in, and removes the files of lessons and sets that are gone.
--check writes nothing and fails when the packed files are out of date; --no-audio packs before
voicing, with empty clip maps.
"""

from __future__ import annotations

import argparse
import json
import sys
from collections.abc import Mapping
from pathlib import Path
from typing import Any

from kiyo_tools.check import problems
from kiyo_tools.clips import ClipRecord, load_lock, needed_clips
from kiyo_tools.content import (
    REPO_ROOT,
    Course,
    Lesson,
    LetterSet,
    Phrase,
    Problem,
    Text,
    load_course,
)
from kiyo_tools.letters import helpers

OUT = "app/assets/content"
# Packed files that come and go with the content, and why one no longer packed is removed.
GONE = (
    ("lessons/*.json", "no longer a lesson"),
    ("letters/*.json", "no longer a letter set"),
    ("signs.json", "no letter sets, so no signs"),
)

Clips = dict[str, dict[str, dict[str, Any]]]  # phrase id -> voice -> {"file", "ms", "mouth"}


def packed_files(course: Course, lock: Mapping[str, ClipRecord] | None) -> dict[str, str]:
    """Every packed file, path from the repo root -> text. Without a lock, clip maps are empty."""
    clips = _clips(course, lock) if lock is not None else {}
    files = {f"{OUT}/index.json": _dump(_index(course))}
    for lesson in course.lessons:
        files[f"{OUT}/lessons/{lesson.id}.json"] = _dump(_lesson(course, lesson, clips))
    # A course without letter sets packs exactly as before them.
    if course.letter_sets:
        for letter_set in course.letter_sets:
            files[f"{OUT}/letters/{letter_set.id}.json"] = _dump(_letter_set(letter_set, clips))
        files[f"{OUT}/signs.json"] = _dump(_signs(course))
    return files


def changes(root: Path, files: Mapping[str, str]) -> list[tuple[str, str | None, str]]:
    """(path, text to write or None to remove, why) for each packed file that differs on disk."""
    found: list[tuple[str, str | None, str]] = []
    for path, text in files.items():
        file = root / path
        if not file.is_file():
            found.append((path, text, "missing"))
        elif file.read_bytes() != text.encode("utf-8"):
            found.append((path, text, "out of date"))
    for pattern, why in GONE:
        for file in sorted((root / OUT).glob(pattern)):
            path = f"{OUT}/{file.relative_to(root / OUT).as_posix()}"
            if path not in files:
                found.append((path, None, why))
    return found


def _index(course: Course) -> dict[str, Any]:
    lessons = [
        {
            "id": lesson.id,
            "unit": lesson.unit,
            "order": lesson.order,
            "title": _text(lesson.title),
            "phrases": len(lesson.phrases),
        }
        for lesson in course.lessons
    ]
    index: dict[str, Any] = {"version": 1, "lessons": lessons}
    if course.letter_sets:
        index["letters"] = [
            {
                "id": letter_set.id,
                "title": _text(letter_set.title),
                "letters": len(letter_set.letters),
                "words": len(letter_set.words),
            }
            for letter_set in course.letter_sets
        ]
        index["path"] = [
            {"kind": "letters" if isinstance(item, LetterSet) else "lesson", "id": item.id}
            for item in course.path()
        ]
    return index


def _lesson(course: Course, lesson: Lesson, clips: Clips) -> dict[str, Any]:
    # The narrator reads the phrase cards, so the app needs their voice as well.
    speakers = sorted({line.speaker for line in lesson.dialogue} | {course.narrator})
    cast = {
        speaker: {"name": _text(course.cast[speaker].name), "voice": course.cast[speaker].voice}
        for speaker in speakers
    }
    return {
        "id": lesson.id,
        "unit": lesson.unit,
        "order": lesson.order,
        "title": _text(lesson.title),
        "scene": lesson.scene,
        "narrator": course.narrator,
        "cast": cast,
        "dialogue": [{"speaker": line.speaker, "phrase": line.phrase} for line in lesson.dialogue],
        "phrases": [_phrase(phrase, clips.get(phrase.id, {})) for phrase in lesson.phrases],
    }


def _letter_set(letter_set: LetterSet, clips: Clips) -> dict[str, Any]:
    letters = []
    for letter in letter_set.letters:
        lines = helpers(letter)
        letters.append({"si": letter, "ta": lines.tamil, "en": lines.latin})
    return {
        "id": letter_set.id,
        "title": _text(letter_set.title),
        "letters": letters,
        "words": [_phrase(word, clips.get(word.id, {})) for word in letter_set.words],
    }


def _signs(course: Course) -> dict[str, Any]:
    signs = []
    for sign in course.signs:
        packed = {"id": sign.id, "kind": sign.kind, "word": sign.word}
        if sign.extra is not None:
            packed["extra"] = sign.extra
        signs.append(packed)
    return {"version": 1, "signs": signs}


def _phrase(phrase: Phrase, clips: dict[str, dict[str, Any]]) -> dict[str, Any]:
    packed: dict[str, Any] = {"id": phrase.id, "si": phrase.si, "ta": phrase.ta, "en": phrase.en}
    if phrase.tip is not None:
        packed["tip"] = _text(phrase.tip)
    letters = helpers(phrase.si)
    packed["letters"] = {"ta": letters.tamil, "en": letters.latin}
    packed["clips"] = clips
    return packed


def _clips(course: Course, lock: Mapping[str, ClipRecord]) -> Clips:
    """Each phrase's clips by voice. A phrase spoken in a later lesson's dialogue gets that clip
    too, on the lesson that teaches it (the app finds it there through the phrase id)."""
    clips: Clips = {}
    # Sorted by key, so each phrase lists its voices in order.
    for need in sorted(needed_clips(course), key=lambda need: need.key):
        record = lock[need.key]
        clip = {"file": need.file, "ms": record.ms, "mouth": record.mouth}
        clips.setdefault(need.phrase_id, {})[need.voice] = clip
    return clips


def _text(text: Text) -> dict[str, str]:
    return {"ta": text.ta, "en": text.en}


def _dump(data: object) -> str:
    return json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="python -m kiyo_tools.pack", description="Pack the lessons into app/assets/content/."
    )
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="the repository root")
    parser.add_argument(
        "--check", action="store_true", help="write nothing; fail when the packed files are stale"
    )
    parser.add_argument("--no-audio", action="store_true", help="pack without clips")
    args = parser.parse_args(argv)
    root: Path = args.root
    # Only a course that passes the checks is packed, so the app never gets a half-right lesson.
    found = problems(root, audio=not args.no_audio)
    if found:
        for problem in found:
            print(problem)
        return 1
    files = packed_files(load_course(root), None if args.no_audio else load_lock(root))
    pending = changes(root, files)
    for path, text, why in pending:
        file = root / path
        if args.check:
            print(Problem(path, "file", f"{why}; run python -m kiyo_tools.pack"))
        elif text is None:
            file.unlink()
            print(f"removed {path}")
        else:
            file.parent.mkdir(parents=True, exist_ok=True)
            file.write_bytes(text.encode("utf-8"))
            print(f"wrote {path}")
    return 1 if args.check and pending else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
