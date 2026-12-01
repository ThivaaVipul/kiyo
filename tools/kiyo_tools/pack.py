"""Packs the lessons for the app: python -m kiyo_tools.pack [--root PATH] [--check] [--no-audio]

Writes app/assets/content/index.json and app/assets/content/lessons/<id>.json as
docs/ARCHITECTURE.md (Packing) describes, helper letters and clips filled in, and removes the
files of lessons that are gone. --check writes nothing and fails when the packed files are out
of date; --no-audio packs before voicing, with empty clip maps.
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
from kiyo_tools.content import REPO_ROOT, Course, Lesson, Phrase, Problem, Text, load_course
from kiyo_tools.letters import helpers

OUT = "app/assets/content"

Clips = dict[str, dict[str, dict[str, Any]]]  # phrase id -> voice -> {"file", "ms", "mouth"}


def packed_files(course: Course, lock: Mapping[str, ClipRecord] | None) -> dict[str, str]:
    """Every packed file, path from the repo root -> text. Without a lock, clip maps are empty."""
    clips = _clips(course, lock) if lock is not None else {}
    files = {f"{OUT}/index.json": _dump(_index(course))}
    for lesson in course.lessons:
        files[f"{OUT}/lessons/{lesson.id}.json"] = _dump(_lesson(course, lesson, clips))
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
    folder = root / OUT / "lessons"
    if folder.is_dir():
        for file in sorted(folder.glob("*.json")):
            path = f"{OUT}/lessons/{file.name}"
            if path not in files:
                found.append((path, None, "no longer a lesson"))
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
    return {"version": 1, "lessons": lessons}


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
