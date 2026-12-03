"""The voice clips a course needs, and the clip lock that records how each one was voiced.

Formats are in docs/ARCHITECTURE.md (Voices and clips). kiyo_tools.voice makes the clips and
writes the lock; kiyo_tools.check and kiyo_tools.pack only read it.
"""

from __future__ import annotations

import hashlib
import json
import re
import unicodedata
from collections.abc import Mapping
from dataclasses import asdict, dataclass
from pathlib import Path

from kiyo_tools.content import VOICES, ContentError, Course, LetterSet, Voicing

LOCK = "content/audio.lock.json"
ASSETS = "app/assets"  # clip files are relative to this
SHA = re.compile(r"[0-9a-f]{16}")
MOUTH = re.compile(r"[0-3]+")
# How kiyo_tools.voice makes a clip from its text and settings. Bump it when the choice among
# takes heard right changes, so every clip is voiced again; a change that only reaches clips not
# heard right needs those voiced again with --only.
VOICING = 3


def clip_sha(si: str, voicing: Voicing) -> str:
    """First 16 hex digits of the sha256 of the NFC text, the voice's settings and VOICING, as
    JSON: a clip is stale once any of them changes."""
    made = {"text": unicodedata.normalize("NFC", si), "voice": asdict(voicing), "voicing": VOICING}
    data = json.dumps(made, ensure_ascii=False, separators=(",", ":"), sort_keys=True)
    return hashlib.sha256(data.encode("utf-8")).hexdigest()[:16]


@dataclass(frozen=True)
class ClipNeed:
    """One clip the course plays: a phrase or sign word in one voice, run with that voice's
    settings."""

    voice: str
    phrase_id: str
    si: str
    voicing: Voicing

    @property
    def key(self) -> str:
        return f"{self.voice}/{self.phrase_id}"

    @property
    def sha(self) -> str:
        return clip_sha(self.si, self.voicing)

    @property
    def file(self) -> str:
        """Relative to app/assets."""
        return f"audio/{self.voice}/{self.phrase_id}.ogg"


@dataclass
class ClipRecord:
    """How one clip was voiced and checked, as the lock keeps it."""

    sha: str  # clip_sha of the text and settings it was voiced from
    ms: int
    mouth: str  # one digit, 0 to 3, per frame at 30 frames a second
    heard: str  # what the recognizer heard
    cer: float  # character error rate of heard against the text
    lufs: float


def needed_clips(course: Course) -> list[ClipNeed]:
    """Each dialogue line in its speaker's voice, and each taught phrase and sign word in the
    narrator's.

    Once per voice and phrase, in the order of the course path: a lesson's dialogue lines, then
    its phrases; a letter set's words. A sign word is voiced like a phrase, under its own id. The
    course must pass kiyo_tools.check first (an unknown speaker or phrase is a KeyError here).
    """
    narrator = course.cast[course.narrator].voice
    needs: dict[str, ClipNeed] = {}
    for item in course.path():
        if isinstance(item, LetterSet):
            said = [(narrator, word) for word in item.words]
        else:
            lines = [
                (course.cast[line.speaker].voice, course.phrase(line.phrase))
                for line in item.dialogue
            ]
            said = lines + [(narrator, phrase) for phrase in item.phrases]
        for voice, phrase in said:
            need = ClipNeed(voice, phrase.id, phrase.si, _voicing(course, voice))
            needs.setdefault(need.key, need)
    return list(needs.values())


def _voicing(course: Course, voice: str) -> Voicing:
    if voice not in course.voices:
        # Only while voices.yaml is missing: kiyo_tools.check holds the cast to it otherwise.
        raise ContentError(VOICES, f"voices.{voice}", "missing; clips are voiced with its settings")
    return course.voices[voice]


def load_lock(root: Path) -> dict[str, ClipRecord]:
    """The lock's records by clip key; empty when there is no lock yet."""
    path = root / LOCK
    if not path.is_file():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise ContentError(LOCK, "file", f"not valid JSON: {error}") from None
    if not (
        isinstance(data, dict) and data.get("version") == 1 and type(data.get("clips")) is dict
    ):
        raise ContentError(LOCK, "file", 'must be {"version": 1, "clips": {...}}')
    return {key: _record(key, value) for key, value in data["clips"].items()}


def save_lock(root: Path, records: Mapping[str, ClipRecord]) -> None:
    """Writes the lock with sorted keys, so voicing one clip changes only its own lines."""
    clips = {
        key: {
            "sha": record.sha,
            # Plain numbers, so a numpy value from the voicing step writes the same.
            "ms": int(record.ms),
            "mouth": record.mouth,
            "heard": record.heard,
            "cer": float(record.cer),
            "lufs": float(record.lufs),
        }
        for key, record in records.items()
    }
    text = json.dumps(
        {"version": 1, "clips": clips},
        ensure_ascii=False,
        indent=1,
        sort_keys=True,
        allow_nan=False,
    )
    path = root / LOCK
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes((text + "\n").encode("utf-8"))


def stale_reason(root: Path, lock: Mapping[str, ClipRecord], need: ClipNeed) -> str | None:
    """Why a needed clip must be voiced, or None when its lock entry and file are current."""
    record = lock.get(need.key)
    if record is None:
        return "not voiced yet"
    if record.sha != need.sha:
        return "voiced from different text or settings"
    if not (root / ASSETS / need.file).is_file():
        return f"clip file {ASSETS}/{need.file} is missing"
    return None


def stale_clips(root: Path, course: Course) -> list[ClipNeed]:
    """The needed clips that are missing from the lock, voiced from other text or settings, or
    missing."""
    lock = load_lock(root)
    return [need for need in needed_clips(course) if stale_reason(root, lock, need)]


def _record(key: str, value: object) -> ClipRecord:
    """One lock entry; the app reads ms and mouth as they are, so each field is checked."""
    names = ("sha", "ms", "mouth", "heard", "cer", "lufs")
    if not isinstance(value, dict) or set(value) != set(names):
        raise ContentError(LOCK, key, f"must hold exactly {', '.join(names)}")
    sha, ms, mouth, heard, cer, lufs = (value[name] for name in names)
    valid = {
        "sha": isinstance(sha, str) and SHA.fullmatch(sha) is not None,
        "ms": type(ms) is int and ms > 0,
        "mouth": isinstance(mouth, str) and MOUTH.fullmatch(mouth) is not None,
        "heard": isinstance(heard, str),
        "cer": _is_number(cer),
        "lufs": _is_number(lufs),
    }
    for name, ok in valid.items():
        if not ok:
            raise ContentError(LOCK, f"{key}.{name}", f"bad value {value[name]!r}")
    return ClipRecord(sha, ms, mouth, heard, float(cer), float(lufs))


def _is_number(value: object) -> bool:
    return isinstance(value, int | float) and not isinstance(value, bool)
