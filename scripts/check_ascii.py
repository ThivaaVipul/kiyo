"""Fails when code holds a non-ASCII character. From the repo root: python scripts/check_ascii.py

Sinhala and Tamil belong in data files (ARB, letter tables, lessons); code writes them as escapes.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

CODE = {".dart", ".py", ".kt", ".kts", ".gradle", ".yml", ".yaml", ".xml", ".sh", ".toml", ".ini"}
# Generated translations carry the ARB text as is; lessons, packed lessons and test data are data.
SKIP = ("app/lib/l10n/app_localizations", "content/", "app/assets/content/", "tools/tests/data/")


def tracked_files() -> list[Path]:
    try:
        out = subprocess.run(["git", "ls-files"], check=True, capture_output=True, text=True).stdout
        return [Path(line) for line in out.splitlines()]
    except (OSError, subprocess.CalledProcessError):
        skip_dirs = {".git", ".venv", "build", ".dart_tool", "node_modules"}
        return [p for p in Path().rglob("*") if p.is_file() and not skip_dirs & set(p.parts)]


def main() -> int:
    problems = 0
    for path in tracked_files():
        if path.suffix not in CODE or path.as_posix().startswith(SKIP):
            continue
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            for char in line:
                if ord(char) > 127:
                    print(f"{path}:{number}: U+{ord(char):04X}")
                    problems += 1
                    break
    if problems:
        print(f"{problems} line(s) with non-ASCII characters in code; use escapes or a data file.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
