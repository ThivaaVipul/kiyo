"""Fixtures over a writable copy of the sample course in data/course (2 lessons, 2 letter sets,
3 signs, 2 voices)."""

import shutil
from collections.abc import Callable
from pathlib import Path

import pytest
import yaml

from kiyo_tools.clips import ASSETS, ClipRecord, needed_clips, save_lock
from kiyo_tools.content import load_course

COURSE = Path(__file__).parent / "data" / "course"

Edit = Callable[[str, Callable[[dict], object]], None]


@pytest.fixture
def root(tmp_path: Path) -> Path:
    """The sample course, not voiced yet."""
    target = tmp_path / "repo"
    shutil.copytree(COURSE, target)
    return target


@pytest.fixture
def voiced(root: Path) -> Path:
    """The sample course with every needed clip in the lock and a stand-in file for each."""
    records = {}
    for number, need in enumerate(needed_clips(load_course(root)), 1):
        clip = root / ASSETS / need.file
        clip.parent.mkdir(parents=True, exist_ok=True)
        clip.write_bytes(b"OggS")
        records[need.key] = ClipRecord(need.sha, 1000 + number, "0123210", need.si, 0.0, -16.0)
    save_lock(root, records)
    return root


@pytest.fixture
def edit(root: Path) -> Edit:
    """edit(path, change): change(data) on a parsed YAML file of the course, then save it."""

    def apply(path: str, change: Callable[[dict], object]) -> None:
        file = root / path
        data = yaml.safe_load(file.read_text(encoding="utf-8"))
        change(data)
        text = yaml.safe_dump(data, allow_unicode=True, sort_keys=False)
        file.write_text(text, encoding="utf-8", newline="\n")

    return apply
