"""The course as data: content/ (lessons, letter sets, signs, cast, voices, sources) loaded into
frozen dataclasses.

The format is in docs/ARCHITECTURE.md (Lessons as data; Letters and signs). Loading checks only
the shape of each file; kiyo_tools.check checks the rest (ids, references, counts, the scripts).
"""

from __future__ import annotations

import re
from collections.abc import Callable, Hashable, Sequence
from dataclasses import dataclass, fields
from functools import cached_property
from pathlib import Path
from typing import Any, NoReturn

import yaml

REPO_ROOT = Path(__file__).resolve().parents[2]
LESSONS = "content/lessons"
LETTERS = "content/letters.yaml"
SIGNS = "content/signs.yaml"
CAST = "content/cast.yaml"
VOICES = "content/voices.yaml"
SOURCES = "content/sources.yaml"

# NN sets the course order; kiyo_tools.check matches the rest of the name to the lesson id.
LESSON_FILE = re.compile(r"(\d\d)-.+\.yaml")


@dataclass(frozen=True)
class Problem:
    """One thing wrong with the content, printed as "path: field: message"."""

    path: str
    field: str
    message: str

    def __str__(self) -> str:
        return f"{self.path}: {self.field}: {self.message}"


class ContentError(Exception):
    """A file that doesn't have the documented shape."""

    def __init__(self, path: str, field: str, message: str) -> None:
        self.problem = Problem(path, field, message)
        super().__init__(str(self.problem))


@dataclass(frozen=True)
class Text:
    ta: str
    en: str


@dataclass(frozen=True)
class Phrase:
    id: str
    si: str
    ta: str
    en: str
    tip: Text | None
    checked: tuple[str, ...]
    lesson: str  # the id of the lesson that teaches it, or of the letter set for a sign word


@dataclass(frozen=True)
class Line:
    speaker: str  # a cast id
    phrase: str  # a phrase id, taught in this lesson or an earlier one


@dataclass(frozen=True)
class Lesson:
    id: str
    unit: str
    order: int  # NN from the file name
    title: Text
    scene: str
    dialogue: tuple[Line, ...]
    phrases: tuple[Phrase, ...]
    path: str  # from the repo root, with forward slashes


@dataclass(frozen=True)
class LetterSet:
    """A set of the Letters course: the letters it teaches, then the sign words they unlock."""

    id: str
    title: Text
    after: str  # the lesson or earlier set it follows on the course path
    letters: tuple[str, ...]  # a vowel, a consonant, or a sign written on the consonant carrying it
    words: tuple[Phrase, ...]  # written Sinhala, as boards say it


@dataclass(frozen=True)
class Sign:
    """A board Read the sign draws; its shape and colours are the app's."""

    id: str
    kind: str
    word: str  # a sign word's id
    extra: str | None  # a second line some boards carry, such as a bus's route number


@dataclass(frozen=True)
class Member:
    id: str
    name: Text
    voice: str
    about: str


@dataclass(frozen=True)
class Voicing:
    """How a voice is run and its takes judged (content/voices.yaml)."""

    noise_scale: float  # how much the sound varies
    duration_noise_scale: float  # how much the rhythm varies
    pitch_centre_st: float  # its usual pitch, in semitones over 100 Hz


# A centre outside 50 to 800 Hz is a slip, such as a value in Hz.
VOICING_RANGES = {
    "noise_scale": (0, 1),
    "duration_noise_scale": (0, 1),
    "pitch_centre_st": (-12, 36),
}


@dataclass(frozen=True)
class Course:
    lessons: tuple[Lesson, ...]
    cast: dict[str, Member]
    narrator: str  # the cast id who reads the phrase cards
    voices: dict[str, Voicing]  # voice id -> how it is run, from voices.yaml
    sources: dict[str, Any]  # source key -> its entry in sources.yaml
    letter_sets: tuple[LetterSet, ...]  # in letters.yaml order; none without the file
    signs: tuple[Sign, ...]

    def phrases(self) -> list[Phrase]:
        """Every taught phrase, in course order."""
        return [phrase for lesson in self.lessons for phrase in lesson.phrases]

    def words(self) -> list[Phrase]:
        """Every sign word, set by set in letters.yaml order."""
        return [word for letter_set in self.letter_sets for word in letter_set.words]

    def phrase(self, phrase_id: str) -> Phrase:
        """The phrase or sign word with this id; KeyError when no lesson or set teaches it."""
        return self._by_id[phrase_id]

    def path(self) -> list[Lesson | LetterSet]:
        """The course path: the lessons in order, each letter set right after the lesson or set
        its `after` names, sets after the same item in file order. A set that follows nothing on
        the path is left off; kiyo_tools.check refuses its `after`."""
        following: dict[str, list[LetterSet]] = {}
        for letter_set in self.letter_sets:
            following.setdefault(letter_set.after, []).append(letter_set)
        path: list[Lesson | LetterSet] = []

        def place(item: Lesson | LetterSet) -> None:
            path.append(item)
            # Popped, so a repeated id can't place the same sets twice.
            for letter_set in following.pop(item.id, []):
                place(letter_set)

        for lesson in self.lessons:
            place(lesson)
        return path

    @cached_property
    def _by_id(self) -> dict[str, Phrase]:
        by_id: dict[str, Phrase] = {}
        for phrase in self.phrases() + self.words():
            by_id.setdefault(phrase.id, phrase)
        return by_id


def load_course(root: Path) -> Course:
    """Reads content/ under root; raises ContentError on the first file out of shape."""
    reader = _Reader(CAST)
    top = reader.fields(reader.load(root), "", ("narrator", "cast"))
    narrator = reader.text(top["narrator"], "narrator")
    members = [
        _member(reader, key, value) for key, value in reader.mapping(top["cast"], "cast").items()
    ]
    return Course(
        lessons=tuple(_lessons(root)),
        cast={member.id: member for member in members},
        narrator=narrator,
        voices=_voices(root),
        sources=_entries(_Reader(SOURCES), root, "sources")[0],
        letter_sets=tuple(_listed(root, LETTERS, "sets", _letter_set)),
        signs=tuple(_listed(root, SIGNS, "signs", _sign)),
    )


class _Loader(yaml.SafeLoader):
    """safe_load, except that a repeated key is an error instead of replacing the first one."""

    def construct_mapping(self, node: yaml.Node, deep: bool = False) -> dict[Any, Any]:
        if isinstance(node, yaml.MappingNode):
            self.flatten_mapping(node)
            seen = set()
            for key_node, _ in node.value:
                key = self.construct_object(key_node, deep=deep)
                if isinstance(key, Hashable):
                    if key in seen:
                        message = f"repeated key {key!r}"
                        raise yaml.constructor.ConstructorError(
                            None, None, message, key_node.start_mark
                        )
                    seen.add(key)
        return super().construct_mapping(node, deep=deep)


class _Reader:
    """Reads one file, naming the file and the field in every error."""

    def __init__(self, path: str) -> None:
        self.path = path

    def fail(self, field: str, message: str) -> NoReturn:
        raise ContentError(self.path, field or "file", message)

    def load(self, root: Path, optional: bool = False) -> Any:
        file = root / self.path
        if not file.is_file():
            if optional:
                return None
            self.fail("file", "missing")
        try:
            return yaml.load(file.read_text(encoding="utf-8"), Loader=_Loader)
        except UnicodeDecodeError:
            self.fail("file", "not UTF-8")
        except yaml.MarkedYAMLError as error:
            mark = error.problem_mark or error.context_mark
            problem = error.problem or error.context
            self.fail(f"line {mark.line + 1}" if mark else "file", f"bad YAML: {problem}")
        except yaml.YAMLError as error:
            self.fail("file", "bad YAML: " + " ".join(str(error).split()))

    def mapping(self, value: object, field: str) -> dict[Any, Any]:
        if not isinstance(value, dict):
            self.fail(field, f"must be a mapping, not {_kind(value)}")
        return value

    def fields(
        self, value: object, field: str, required: Sequence[str], optional: Sequence[str] = ()
    ) -> dict[str, Any]:
        """A mapping with these keys and no others (a typo would hide a field otherwise)."""
        data = self.mapping(value, field)
        for key in data:
            if key not in required and key not in optional:
                self.fail(_join(field, key), "unknown field")
        for key in required:
            if key not in data:
                self.fail(_join(field, key), "missing")
        return data

    def items(self, value: object, field: str) -> list[Any]:
        if not isinstance(value, list):
            self.fail(field, f"must be a list, not {_kind(value)}")
        return value

    def text(self, value: object, field: str) -> str:
        if isinstance(value, str):
            return value
        if isinstance(value, bool | int | float):
            # YAML reads unquoted yes, no, on, off and numbers as values, not text.
            self.fail(field, f"must be text; YAML read it as {_kind(value)}, so put it in quotes")
        self.fail(field, f"must be text, not {_kind(value)}")

    def pair(self, value: object, field: str) -> Text:
        data = self.fields(value, field, ("ta", "en"))
        return Text(self.text(data["ta"], f"{field}.ta"), self.text(data["en"], f"{field}.en"))


def _join(field: str, key: object) -> str:
    return f"{field}.{key}" if field else str(key)


def _kind(value: object) -> str:
    """What YAML made of a value, for messages."""
    if value is None:
        return "empty"
    kinds = (
        (bool, "true or false"),
        (int | float, "a number"),
        (str, "text"),
        (list, "a list"),
        (dict, "a mapping"),
    )
    for kind, name in kinds:
        if isinstance(value, kind):
            return name
    return type(value).__name__


def _entries(reader: _Reader, root: Path, key: str) -> tuple[dict[Any, Any], str]:
    """The id -> entry mapping of voices.yaml or sources.yaml, and the field it sits under.

    The entries sit under a top-level `key` when the file has one, else at the top level. A
    missing file is empty, so lessons can be checked before the voices are set up.
    """
    data = reader.load(root, optional=True)
    if data is None:
        return {}, ""
    data = reader.mapping(data, "")
    inner = data.get(key)
    return (dict(inner), key) if isinstance(inner, dict) else (dict(data), "")


def _voices(root: Path) -> dict[str, Voicing]:
    reader = _Reader(VOICES)
    entries, field = _entries(reader, root, "voices")
    return {key: _voicing(reader, value, _join(field, key)) for key, value in entries.items()}


def _voicing(reader: _Reader, value: object, field: str) -> Voicing:
    """A voice's settings; its other fields (where to fetch it) are kiyo_tools.models' business."""
    data = reader.mapping(value, field)
    settings = []
    for setting in fields(Voicing):
        at = f"{field}.{setting.name}"
        if setting.name not in data:
            reader.fail(at, "missing")
        number, (low, high) = data[setting.name], VOICING_RANGES[setting.name]
        is_number = isinstance(number, int | float) and not isinstance(number, bool)
        if not (is_number and low <= number <= high):
            reader.fail(at, f"must be a number from {low} to {high}, not {number!r}")
        settings.append(float(number))
    return Voicing(*settings)


def _lessons(root: Path) -> list[Lesson]:
    folder = root / LESSONS
    if not folder.is_dir():
        raise ContentError(LESSONS, "file", "missing")
    named = []
    for file in folder.iterdir():
        if file.name.startswith(".") or not file.is_file():
            continue
        path = f"{LESSONS}/{file.name}"
        match = LESSON_FILE.fullmatch(file.name)
        if not match:
            raise ContentError(path, "file", "name must be NN-<lesson id>.yaml")
        named.append((int(match[1]), path))
    return [_lesson(_Reader(path), root, order) for order, path in sorted(named)]


def _lesson(reader: _Reader, root: Path, order: int) -> Lesson:
    keys = ("id", "unit", "title", "scene", "dialogue", "phrases")
    top = reader.fields(reader.load(root), "", keys)
    lesson_id = reader.text(top["id"], "id")
    lines = reader.items(top["dialogue"], "dialogue")
    phrases = reader.items(top["phrases"], "phrases")
    return Lesson(
        id=lesson_id,
        unit=reader.text(top["unit"], "unit"),
        order=order,
        title=reader.pair(top["title"], "title"),
        scene=reader.text(top["scene"], "scene"),
        dialogue=tuple(_line(reader, line, f"dialogue[{i}]") for i, line in enumerate(lines)),
        phrases=tuple(
            _phrase(reader, phrase, f"phrases[{i}]", lesson_id) for i, phrase in enumerate(phrases)
        ),
        path=reader.path,
    )


def _line(reader: _Reader, value: object, field: str) -> Line:
    data = reader.fields(value, field, ("speaker", "phrase"))
    return Line(
        speaker=reader.text(data["speaker"], f"{field}.speaker"),
        phrase=reader.text(data["phrase"], f"{field}.phrase"),
    )


def _phrase(reader: _Reader, value: object, field: str, lesson: str) -> Phrase:
    data = reader.fields(value, field, ("id", "si", "ta", "en", "checked"), optional=("tip",))
    checked = reader.items(data["checked"], f"{field}.checked")
    return Phrase(
        id=reader.text(data["id"], f"{field}.id"),
        si=reader.text(data["si"], f"{field}.si"),
        ta=reader.text(data["ta"], f"{field}.ta"),
        en=reader.text(data["en"], f"{field}.en"),
        tip=reader.pair(data["tip"], f"{field}.tip") if "tip" in data else None,
        checked=tuple(reader.text(key, f"{field}.checked[{i}]") for i, key in enumerate(checked)),
        lesson=lesson,
    )


def _listed[T](
    root: Path, path: str, key: str, build: Callable[[_Reader, object, str], T]
) -> list[T]:
    """The entries listed under `key` in an optional file; none while the file is missing."""
    reader = _Reader(path)
    data = reader.load(root, optional=True)
    if data is None:
        return []
    entries = reader.items(reader.fields(data, "", (key,))[key], key)
    return [build(reader, value, f"{key}[{i}]") for i, value in enumerate(entries)]


def _letter_set(reader: _Reader, value: object, field: str) -> LetterSet:
    data = reader.fields(value, field, ("id", "title", "after", "letters", "words"))
    set_id = reader.text(data["id"], f"{field}.id")
    letters = reader.items(data["letters"], f"{field}.letters")
    words = reader.items(data["words"], f"{field}.words")
    return LetterSet(
        id=set_id,
        title=reader.pair(data["title"], f"{field}.title"),
        after=reader.text(data["after"], f"{field}.after"),
        letters=tuple(
            reader.text(letter, f"{field}.letters[{i}]") for i, letter in enumerate(letters)
        ),
        words=tuple(
            _phrase(reader, word, f"{field}.words[{i}]", set_id) for i, word in enumerate(words)
        ),
    )


def _sign(reader: _Reader, value: object, field: str) -> Sign:
    data = reader.fields(value, field, ("id", "kind", "word"), optional=("extra",))
    return Sign(
        id=reader.text(data["id"], f"{field}.id"),
        kind=reader.text(data["kind"], f"{field}.kind"),
        word=reader.text(data["word"], f"{field}.word"),
        extra=reader.text(data["extra"], f"{field}.extra") if "extra" in data else None,
    )


def _member(reader: _Reader, key: object, value: object) -> Member:
    member_id = reader.text(key, "cast")
    field = f"cast.{member_id}"
    data = reader.fields(value, field, ("name", "voice", "about"))
    return Member(
        id=member_id,
        name=reader.pair(data["name"], f"{field}.name"),
        voice=reader.text(data["voice"], f"{field}.voice"),
        about=reader.text(data["about"], f"{field}.about"),
    )
