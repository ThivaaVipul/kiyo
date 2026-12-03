"""Lesson checks: python -m kiyo_tools.check [--root PATH] [--no-audio]

Prints one problem per line as "path: field: message" and exits 1 when there is any. The rules
are in docs/ARCHITECTURE.md (Lessons as data, Checks; Letters and signs).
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
    LETTERS,
    REPO_ROOT,
    SIGNS,
    SOURCES,
    VOICES,
    ContentError,
    Course,
    Lesson,
    LetterSet,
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
SIGN_KINDS = ("bus", "street", "shop", "office", "notice")
EXTRA_RULE = "a board's extra line is plain printable ASCII, such as a route number"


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
    return [
        *_cast_problems(course),
        *_lesson_problems(course),
        *_letter_set_problems(course),
        *_sign_problems(course),
    ]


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


def english_problem(text: str, rule: str = "English text is plain printable ASCII") -> str | None:
    if problem := _common_problem(text):
        return problem
    for char in text:
        if not " " <= char <= "~":
            return f"holds {_name(char)}; {rule}"
    return None


def letter_problem(text: str) -> str | None:
    """A letter the Letters course teaches: Sinhala the helper letters convert, nothing else."""
    if problem := sinhala_problem(text):
        return problem
    if any(char in PUNCTUATION for char in text):
        return "holds a space or punctuation; a letter is Sinhala only"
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


def _phrase_problems(
    course: Course, path: str, field: str, phrase: Phrase, kind: str = "phrase"
) -> Iterator[Problem]:
    """A lesson's phrase, or a letter set's sign word (kind "word"): the same rules."""
    prefix, _, slug = phrase.id.partition(".")
    if prefix != phrase.lesson or not SLUG.fullmatch(slug):
        message = f"bad {kind} id; use {phrase.lesson}.<slug>, the slug {SLUG.pattern}"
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


def _letter_set_problems(course: Course) -> Iterator[Problem]:
    lessons = {lesson.id for lesson in course.lessons}
    sets = {letter_set.id for letter_set in course.letter_sets}
    taught = _taught(course)
    earlier: set[str] = set()  # the sets above this one in letters.yaml
    word_ids: set[str] = set()
    for i, letter_set in enumerate(course.letter_sets):
        field = f"sets[{i}]"
        if not ID.fullmatch(letter_set.id):
            yield Problem(LETTERS, f"{field}.id", f"bad set id; use {ID.pattern}")
        elif letter_set.id in lessons:
            message = f"{letter_set.id!r} is a lesson id; ids are unique across lessons and sets"
            yield Problem(LETTERS, f"{field}.id", message)
        elif letter_set.id in earlier:
            yield Problem(LETTERS, f"{field}.id", f"set {letter_set.id!r} is defined twice")
        after = letter_set.after
        if after not in lessons and after not in earlier:
            message = (
                f"{after!r} is not an earlier set"
                if after in sets
                else f"unknown lesson or set {after!r}"
            )
            yield Problem(LETTERS, f"{field}.after", message)
        earlier.add(letter_set.id)
        yield from _text_problems(LETTERS, f"{field}.title", letter_set.title)
        yield from _letters_problems(field, letter_set)
        # None for a set off the path: its `after` is the problem to fix first.
        known = taught.get(letter_set.id)
        for j, word in enumerate(letter_set.words):
            at = f"{field}.words[{j}]"
            if word.id in word_ids:
                yield Problem(LETTERS, f"{at}.id", f"word {word.id!r} is defined twice")
            word_ids.add(word.id)
            yield from _phrase_problems(course, LETTERS, at, word, "word")
            if known is not None and not sinhala_problem(word.si):
                yield from _untaught(f"{at}.si", word.si, known)


def _letters_problems(field: str, letter_set: LetterSet) -> Iterator[Problem]:
    if not letter_set.letters:
        yield Problem(LETTERS, f"{field}.letters", "teaches no letters; a set teaches at least one")
    for j, letter in enumerate(letter_set.letters):
        at = f"{field}.letters[{j}]"
        if problem := letter_problem(letter):
            yield Problem(LETTERS, at, problem)
        elif letter in letter_set.letters[:j]:
            yield Problem(LETTERS, at, "repeats a letter this set already teaches")


def _taught(course: Course) -> dict[str, frozenset[str]]:
    """Each set on the path -> the code points of the letters it and the sets before it teach."""
    taught: set[str] = set()
    by_set: dict[str, frozenset[str]] = {}
    for item in course.path():
        if isinstance(item, LetterSet):
            taught.update(*item.letters)
            by_set.setdefault(item.id, frozenset(taught))
    return by_set


def _untaught(field: str, si: str, known: frozenset[str]) -> Iterator[Problem]:
    """A sign word can only use letters taught by its set or an earlier one on the path."""
    aside = PUNCTUATION + ZWJ
    missing = dict.fromkeys(char for char in si if char not in known and char not in aside)
    if missing:
        names = ", ".join(_name(char) for char in missing)
        message = f"uses {names}, not taught by this set or an earlier one"
        yield Problem(LETTERS, field, message)


def _sign_problems(course: Course) -> Iterator[Problem]:
    words = {word.id for word in course.words()}
    sign_ids: set[str] = set()
    for i, sign in enumerate(course.signs):
        field = f"signs[{i}]"
        if not ID.fullmatch(sign.id):
            yield Problem(SIGNS, f"{field}.id", f"bad sign id; use {ID.pattern}")
        elif sign.id in sign_ids:
            yield Problem(SIGNS, f"{field}.id", f"sign {sign.id!r} is defined twice")
        sign_ids.add(sign.id)
        if sign.kind not in SIGN_KINDS:
            message = f"unknown kind {sign.kind!r}; use one of {', '.join(SIGN_KINDS)}"
            yield Problem(SIGNS, f"{field}.kind", message)
        if sign.word not in words:
            yield Problem(SIGNS, f"{field}.word", f"unknown sign word {sign.word!r}")
        if sign.extra is not None and (problem := english_problem(sign.extra, EXTRA_RULE)):
            yield Problem(SIGNS, f"{field}.extra", problem)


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
