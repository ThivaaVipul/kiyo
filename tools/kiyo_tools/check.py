"""Lesson checks: python -m kiyo_tools.check [--root PATH] [--no-audio]

Prints one problem per line as "path: field: message" and exits 1 when there is any. The rules
are in docs/ARCHITECTURE.md (Lessons as data, Checks).
"""

from __future__ import annotations

import argparse
import re
import sys
import unicodedata
from collections.abc import Iterator
from pathlib import Path, PurePosixPath

from kiyo_tools.clips import LOCK, load_lock, needed_clips, stale_reason
from kiyo_tools.content import (
    CAST,
    REPO_ROOT,
    SOURCES,
    VOICES,
    ContentError,
    Course,
    Lesson,
    Phrase,
    Problem,
    Text,
    load_course,
)
from kiyo_tools.letters import helpers, is_sinhala

ID = re.compile(r"[a-z][a-z0-9-]*")  # lesson, cast, unit and scene ids
SLUG = re.compile(r"[a-z0-9][a-z0-9-]*")  # a phrase id is <lesson id>.<slug>
VOICE = re.compile(r"[a-z0-9][a-z0-9-]*")  # voice ids name clip folders
PHRASES = range(6, 11)
LINES = range(4, 9)
SOURCES_NEEDED = 2
PUNCTUATION = " .,?!"
ZWJ = chr(0x200D)
TAMIL = range(0x0B80, 0x0C00)


def problems(root: Path, audio: bool = True) -> list[Problem]:
    """Everything the checks refuse in the course under root, stale clips included with audio."""
    try:
        course = load_course(root)
        found = course_problems(course)
        # Clips only mean something for a course that is otherwise right.
        if audio and not found:
            found = clip_problems(root, course)
    except ContentError as error:
        return [error.problem]
    return found


def course_problems(course: Course) -> list[Problem]:
    """What is wrong with a loaded course, its clips aside."""
    return [*_cast_problems(course), *_lesson_problems(course)]


def clip_problems(root: Path, course: Course) -> list[Problem]:
    """Each needed clip that is missing from the lock, voiced from other text or settings, or
    missing."""
    lock = load_lock(root)
    return [
        Problem(LOCK, need.key, reason)
        for need in needed_clips(course)
        if (reason := stale_reason(root, lock, need))
    ]


def sinhala_problem(text: str) -> str | None:
    """Spoken Sinhala: the Sinhala block, a joiner only inside a word, space and . , ? !"""
    if problem := _common_problem(text):
        return problem
    for i, char in enumerate(text):
        if char.isascii() and char.isalpha():
            return "holds Latin letters"
        if char == ZWJ:
            if not (0 < i < len(text) - 1 and is_sinhala(text[i - 1]) and is_sinhala(text[i + 1])):
                return "holds a joiner outside a word"
        elif not (is_sinhala(char) or char in PUNCTUATION):
            return f"holds {_name(char)}; Sinhala text allows its own letters, space and . , ? !"
    try:
        helpers(text)
    except ValueError as error:
        return f"the helper letters can't convert it: {error}"
    return None


def tamil_problem(text: str) -> str | None:
    if problem := _common_problem(text):
        return problem
    for char in text:
        if ord(char) not in TAMIL and char not in PUNCTUATION:
            return f"holds {_name(char)}; Tamil text allows its own letters, space and . , ? !"
    return None


def english_problem(text: str) -> str | None:
    if problem := _common_problem(text):
        return problem
    for char in text:
        if not " " <= char <= "~":
            return f"holds {_name(char)}; English text is plain printable ASCII"
    return None


def _common_problem(text: str) -> str | None:
    """What every text must be: not empty, single plain spaces, NFC."""
    if not text.strip():
        return "is empty"
    if " ".join(text.split()) != text:
        return "has stray whitespace"
    if unicodedata.normalize("NFC", text) != text:
        return "is not NFC"
    return None


def _name(char: str) -> str:
    return f"U+{ord(char):04X} {unicodedata.name(char, 'unnamed')}"


def _text_problems(path: str, field: str, text: Text) -> Iterator[Problem]:
    if problem := tamil_problem(text.ta):
        yield Problem(path, f"{field}.ta", problem)
    if problem := english_problem(text.en):
        yield Problem(path, f"{field}.en", problem)


def _cast_problems(course: Course) -> Iterator[Problem]:
    if course.narrator not in course.cast:
        yield Problem(CAST, "narrator", f"unknown cast member {course.narrator!r}")
    for member in course.cast.values():
        field = f"cast.{member.id}"
        if not ID.fullmatch(member.id):
            yield Problem(CAST, field, f"bad id; use {ID.pattern}")
        yield from _text_problems(CAST, f"{field}.name", member.name)
        if not VOICE.fullmatch(member.voice):
            yield Problem(CAST, f"{field}.voice", f"bad voice id; use {VOICE.pattern}")
        # Until voices.yaml has entries there is nothing to hold the voices against.
        elif course.voices and member.voice not in course.voices:
            yield Problem(CAST, f"{field}.voice", f"{member.voice!r} is not in {VOICES}")


def _lesson_problems(course: Course) -> Iterator[Problem]:
    first_taught: dict[str, int] = {}  # phrase id -> index of the first lesson that teaches it
    for index, lesson in enumerate(course.lessons):
        for phrase in lesson.phrases:
            first_taught.setdefault(phrase.id, index)
    lesson_ids: set[str] = set()
    numbers: set[int] = set()
    phrase_ids: set[str] = set()
    for index, lesson in enumerate(course.lessons):
        path = lesson.path
        yield from _lesson_fields(lesson)
        if lesson.id in lesson_ids:
            yield Problem(path, "id", f"lesson {lesson.id!r} is defined twice")
        if lesson.order in numbers:
            yield Problem(path, "file", f"lesson number {lesson.order:02d} is used twice")
        lesson_ids.add(lesson.id)
        numbers.add(lesson.order)
        for i, line in enumerate(lesson.dialogue):
            field = f"dialogue[{i}]"
            if line.speaker not in course.cast:
                yield Problem(path, f"{field}.speaker", f"unknown speaker {line.speaker!r}")
            taught = first_taught.get(line.phrase)
            if taught is None:
                yield Problem(path, f"{field}.phrase", f"unknown phrase {line.phrase!r}")
            elif taught > index:
                later = course.lessons[taught].id
                yield Problem(
                    path, f"{field}.phrase", f"{line.phrase!r} is taught later, in {later!r}"
                )
        for i, phrase in enumerate(lesson.phrases):
            field = f"phrases[{i}]"
            if phrase.id in phrase_ids:
                yield Problem(path, f"{field}.id", f"phrase {phrase.id!r} is defined twice")
            phrase_ids.add(phrase.id)
            yield from _phrase_problems(course, path, field, phrase)


def _lesson_fields(lesson: Lesson) -> Iterator[Problem]:
    path = lesson.path
    if not ID.fullmatch(lesson.id):
        yield Problem(path, "id", f"bad lesson id; use {ID.pattern}")
    elif PurePosixPath(path).name != f"{lesson.order:02d}-{lesson.id}.yaml":
        yield Problem(path, "id", "doesn't match the file name NN-<lesson id>.yaml")
    for field in ("unit", "scene"):
        if not ID.fullmatch(getattr(lesson, field)):
            yield Problem(path, field, f"bad id; use {ID.pattern}")
    yield from _text_problems(path, "title", lesson.title)
    if len(lesson.phrases) not in PHRASES:
        yield Problem(path, "phrases", f"teaches {len(lesson.phrases)}; a lesson teaches 6 to 10")
    if len(lesson.dialogue) not in LINES:
        yield Problem(path, "dialogue", f"has {len(lesson.dialogue)} lines; a dialogue has 4 to 8")


def _phrase_problems(course: Course, path: str, field: str, phrase: Phrase) -> Iterator[Problem]:
    prefix, _, slug = phrase.id.partition(".")
    if prefix != phrase.lesson or not SLUG.fullmatch(slug):
        message = f"bad phrase id; use {phrase.lesson}.<slug>, the slug {SLUG.pattern}"
        yield Problem(path, f"{field}.id", message)
    for name, rule in (("si", sinhala_problem), ("ta", tamil_problem), ("en", english_problem)):
        if problem := rule(getattr(phrase, name)):
            yield Problem(path, f"{field}.{name}", problem)
    if phrase.tip is not None:
        yield from _text_problems(path, f"{field}.tip", phrase.tip)
    unknown = [key for key in phrase.checked if key not in course.sources]
    if unknown:
        yield Problem(path, f"{field}.checked", f"not in {SOURCES}: {', '.join(unknown)}")
    if len(set(phrase.checked)) < SOURCES_NEEDED:
        yield Problem(path, f"{field}.checked", "needs at least two different sources")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="python -m kiyo_tools.check", description="Check the lessons in content/."
    )
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="the repository root")
    parser.add_argument("--no-audio", action="store_true", help="skip the clip lock check")
    args = parser.parse_args(argv)
    found = problems(args.root, audio=not args.no_audio)
    for problem in found:
        print(problem)
    return 1 if found else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
