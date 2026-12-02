import sys
from pathlib import Path
from types import SimpleNamespace

import pytest

from kiyo_tools import models


def test_both_voices_are_pinned() -> None:
    voices = models.load_voices()
    assert set(voices) == {"f2", "m2"}
    for voice in voices.values():
        assert len(voice.checkpoint_sha256) == 64
        int(voice.checkpoint_sha256, 16)
        assert len(voice.revision) == 40
        assert voice.front_end == models.FRONT_END
        assert voice.licence == "MPL-2.0"
        assert voice.checkpoint.endswith(".pth") and voice.config.endswith(".json")


def test_recognizer_is_pinned() -> None:
    source = models.load_recognizer_source()
    assert {"model.safetensors", "preprocessor_config.json", "vocab.json"} <= set(source.files)
    assert len(source.weights_sha256) == 64 and len(source.revision) == 40
    assert source.folder_name == "whisper-small-sinhala-run12-best"


def test_git_blob_sha1_matches_git() -> None:
    # git hash-object of a file holding "hello\n"
    assert models.git_blob_sha1(b"hello\n") == "ce013625030ba8dba906f756967f9e9ca394464a"


def test_models_live_outside_the_repo(monkeypatch: pytest.MonkeyPatch, tmp_path: Path) -> None:
    monkeypatch.delenv("KIYO_MODELS", raising=False)
    assert models.models_dir() == Path.home() / ".kiyo" / "models"
    monkeypatch.setenv("KIYO_MODELS", str(tmp_path))
    assert models.models_dir() == tmp_path


def test_a_download_never_fills_the_disk(monkeypatch: pytest.MonkeyPatch, tmp_path: Path) -> None:
    monkeypatch.setattr(models.shutil, "disk_usage", lambda _: SimpleNamespace(free=2 * 2**30))
    models.check_disk(tmp_path, 400 * 2**20)
    with pytest.raises(SystemExit, match="not enough disk"):
        models.check_disk(tmp_path, 600 * 2**20)


def test_module_loads_without_the_heavy_stack() -> None:
    assert not {"torch", "TTS", "transformers", "librosa"} & set(sys.modules)
