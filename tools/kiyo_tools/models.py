"""The voice and recognizer models: set up once in ~/.kiyo/models (never the repo), then loaded.

`python -m kiyo_tools.models setup` takes each voice in content/voices.yaml at its pinned revision,
checks the checkpoint's sha256, scans it for unsafe pickle content, loads it weights-only and keeps
only the generator weights (<voice>.safetensors next to <voice>.config.json), deleting the 1 GB
checkpoint; then it fetches the recognizer. Run it in the voice venv (tools/requirements-voice.txt).
Heavy imports (torch, TTS, transformers, librosa) stay inside functions, so this module imports
without them.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import sys
import time
import urllib.request
from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import numpy as np
import yaml

from kiyo_tools.content import REPO_ROOT, Voicing
from kiyo_tools.romanize import romanize

HUB = "https://huggingface.co"
FRONT_END = "dialog-roman"
RECOGNIZER_RATE = 16000
# The pitch tracker's search range, wide enough for both voices.
PITCH_HZ = (70.0, 450.0)
# A download never leaves less than this free on the disk.
DISK_FLOOR = int(1.5 * 1024**3)


@dataclass(frozen=True)
class Voice:
    key: str
    repo: str
    revision: str
    checkpoint: str
    checkpoint_sha256: str
    config: str
    licence: str
    front_end: str


@dataclass(frozen=True)
class RecognizerSource:
    repo: str
    revision: str
    licence: str
    weights_sha256: str
    files: tuple[str, ...]

    @property
    def folder_name(self) -> str:
        return self.repo.rsplit("/", 1)[-1]


def models_dir() -> Path:
    return Path(os.environ.get("KIYO_MODELS") or Path.home() / ".kiyo" / "models")


def load_voices(root: Path = REPO_ROOT) -> dict[str, Voice]:
    voices = _read(root)["voices"]
    fields = [name for name in Voice.__dataclass_fields__ if name != "key"]
    return {key: Voice(key, *(str(spec[name]) for name in fields)) for key, spec in voices.items()}


def load_recognizer_source(root: Path = REPO_ROOT) -> RecognizerSource:
    spec = _read(root)["recognizer"]
    return RecognizerSource(
        spec["repo"],
        spec["revision"],
        spec["licence"],
        spec["weights_sha256"],
        tuple(spec["files"]),
    )


def _read(root: Path) -> dict[str, Any]:
    return yaml.safe_load((root / "content" / "voices.yaml").read_text(encoding="utf-8"))


# --- Setup -------------------------------------------------------------------------------------


def setup(root: Path = REPO_ROOT, folder: Path | None = None) -> None:
    folder = folder or models_dir()
    folder.mkdir(parents=True, exist_ok=True)
    for voice in load_voices(root).values():
        setup_voice(voice, folder)
    setup_recognizer(load_recognizer_source(root), folder)


def setup_voice(voice: Voice, folder: Path) -> None:
    weights, config = folder / f"{voice.key}.safetensors", folder / f"{voice.key}.config.json"
    if config.exists() and _weights_source(weights) == voice.checkpoint_sha256:
        print(f"{voice.key}: ready ({_mb(weights)} MB)")
        return
    if voice.front_end != FRONT_END:
        raise SystemExit(f"{voice.key}: unknown front end {voice.front_end!r}")
    listing = _listing(voice.repo, voice.revision)
    entry = listing[voice.checkpoint]
    if entry["lfs"]["sha256"] != voice.checkpoint_sha256:
        raise SystemExit(
            f"{voice.key}: the hub's sha256 for {voice.checkpoint} isn't the pinned one"
        )
    config_bytes = _fetch_small(voice.repo, voice.revision, voice.config, listing)
    checkpoint = folder / voice.checkpoint
    try:
        sha = _download(
            _url(voice.repo, voice.revision, voice.checkpoint), checkpoint, entry["size"]
        )
        if sha != voice.checkpoint_sha256:
            raise SystemExit(f"{voice.key}: {voice.checkpoint} has the wrong sha256 ({sha})")
        state = _generator_weights(checkpoint)
    finally:
        checkpoint.unlink(missing_ok=True)
    config.write_bytes(config_bytes)
    _check_strict(state, config)
    _save_weights(state, weights, voice)
    print(f"{voice.key}: ready ({_mb(weights)} MB, {len(state)} generator tensors)")


def setup_recognizer(source: RecognizerSource, folder: Path) -> None:
    target = folder / source.folder_name
    target.mkdir(parents=True, exist_ok=True)
    listing = _listing(source.repo, source.revision)
    for name in source.files:
        entry, path = listing[name], target / name
        if path.exists() and path.stat().st_size == entry["size"]:
            continue
        if "lfs" in entry:
            want = entry["lfs"]["sha256"]
            if name == "model.safetensors" and want != source.weights_sha256:
                raise SystemExit(
                    "recognizer: the hub's sha256 for its weights isn't the pinned one"
                )
            sha = _download(_url(source.repo, source.revision, name), path, entry["size"])
            if sha != want:
                path.unlink()
                raise SystemExit(f"recognizer: {name} has the wrong sha256 ({sha})")
        else:
            path.write_bytes(_fetch_small(source.repo, source.revision, name, listing))
    size = sum(p.stat().st_size for p in target.iterdir()) // 2**20
    print(f"recognizer: ready ({size} MB in {target})")


def _generator_weights(checkpoint: Path) -> dict[str, Any]:
    """The generator's tensors from a training checkpoint, opened only in torch's safe mode."""
    import torch

    unsafe = torch.serialization.get_unsafe_globals_in_checkpoint(str(checkpoint))
    if unsafe:
        raise SystemExit(f"{checkpoint.name} holds unsafe pickle content: {unsafe}")
    data = torch.load(checkpoint, map_location="cpu", weights_only=True)
    state = data.get("model", data)
    return {k: v.contiguous() for k, v in state.items() if not k.startswith("disc")}


def _check_strict(state: dict[str, Any], config: Path) -> None:
    model, _ = _vits(config)
    model.load_state_dict(state, strict=True)


def _save_weights(state: dict[str, Any], weights: Path, voice: Voice) -> None:
    from safetensors.torch import save_file

    meta = {"repo": voice.repo, "revision": voice.revision, "checkpoint": voice.checkpoint}
    meta["checkpoint_sha256"] = voice.checkpoint_sha256
    part = weights.with_name(weights.name + ".part")
    save_file(state, str(part), metadata=meta)
    part.replace(weights)


def _weights_source(weights: Path) -> str | None:
    """The checkpoint sha256 the weights were made from, or None when they aren't there."""
    if not weights.exists():
        return None
    from safetensors import safe_open

    with safe_open(str(weights), "pt") as f:
        return (f.metadata() or {}).get("checkpoint_sha256")


def _listing(repo: str, revision: str) -> dict[str, dict[str, Any]]:
    data = json.loads(_get(f"{HUB}/api/models/{repo}/revision/{revision}?blobs=true"))
    return {entry["rfilename"]: entry for entry in data["siblings"]}


def _fetch_small(repo: str, revision: str, name: str, listing: dict[str, dict[str, Any]]) -> bytes:
    """A small file, checked against the git blob id the hub lists for it."""
    data = _get(_url(repo, revision, name))
    if git_blob_sha1(data) != listing[name]["blobId"]:
        raise SystemExit(f"{repo}: {name} doesn't match the hub's blob id")
    return data


def git_blob_sha1(data: bytes) -> str:
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


def _url(repo: str, revision: str, name: str) -> str:
    return f"{HUB}/{repo}/resolve/{revision}/{name}"


def _get(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": "kiyo-tools"})
    with urllib.request.urlopen(request, timeout=60) as response:
        return response.read()


def _download(url: str, dest: Path, size: int) -> str:
    """Streams url into dest and returns its sha256."""
    check_disk(dest.parent, size)
    part = dest.with_name(dest.name + ".part")
    digest, start = hashlib.sha256(), time.monotonic()
    print(f"downloading {dest.name} ({size // 2**20} MB)", flush=True)
    request = urllib.request.Request(url, headers={"User-Agent": "kiyo-tools"})
    try:
        with urllib.request.urlopen(request, timeout=60) as response, part.open("wb") as out:
            while chunk := response.read(1 << 20):
                digest.update(chunk)
                out.write(chunk)
        part.replace(dest)
    finally:
        part.unlink(missing_ok=True)
    print(f"  done in {time.monotonic() - start:.0f} s", flush=True)
    return digest.hexdigest()


def check_disk(folder: Path, size: int, floor: int = DISK_FLOOR) -> None:
    free = shutil.disk_usage(folder).free
    if free - size < floor:
        raise SystemExit(
            f"not enough disk: {size / 2**30:.2f} GB to fetch, {free / 2**30:.2f} GB free, "
            f"and {floor / 2**30:.1f} GB must stay free"
        )


def _mb(path: Path) -> int:
    return path.stat().st_size // 2**20


# --- Loading -----------------------------------------------------------------------------------


@dataclass(frozen=True)
class Synthesizer:
    """One voice: Sinhala text and a seed in, float32 samples at `rate` out."""

    key: str
    rate: int
    model: Any
    vocab: frozenset[str]

    def __call__(self, si: str, seed: int) -> np.ndarray:
        import torch

        roman = romanize(si)
        unknown = sorted(set(roman) - self.vocab)
        if unknown:
            raise ValueError(f"the {self.key} voice can't say {unknown} in {si!r}")
        torch.manual_seed(seed)
        with torch.inference_mode():
            wav = self.model.synthesize(roman)["wav"]
        return np.asarray(wav, dtype=np.float32).reshape(-1)


def load_synthesizer(key: str, voicing: Voicing, folder: Path | None = None) -> Synthesizer:
    """The voice, run with its settings from content/voices.yaml."""
    from safetensors.torch import load_file

    folder = folder or models_dir()
    config_path = folder / f"{key}.config.json"
    if not config_path.exists():
        raise SystemExit(f"no {key} voice in {folder}: run python -m kiyo_tools.models setup")
    model, config = _vits(config_path)
    model.load_state_dict(load_file(str(folder / f"{key}.safetensors")), strict=True)
    model.eval()
    scales = {
        "inference_noise_scale": voicing.noise_scale,
        "inference_noise_scale_dp": voicing.duration_noise_scale,
    }
    for name, scale in scales.items():
        # Setting an attribute a newer TTS renamed would drop the setting without a word.
        if not hasattr(model, name):
            raise SystemExit(f"this TTS version's VITS has no {name}")
        setattr(model, name, scale)
    chars = json.loads(config_path.read_text(encoding="utf-8"))["characters"]
    vocab = frozenset(chars["characters"] + chars["punctuations"])
    return Synthesizer(key, int(config.audio.sample_rate), model, vocab)


def load_recognizer(
    root: Path = REPO_ROOT, folder: Path | None = None
) -> Callable[[np.ndarray], str]:
    """A function that turns 16 kHz mono samples into the Sinhala text it hears."""
    import torch
    from transformers import WhisperForConditionalGeneration, WhisperProcessor

    path = (folder or models_dir()) / load_recognizer_source(root).folder_name
    if not (path / "model.safetensors").exists():
        raise SystemExit(f"no recognizer in {path}: run python -m kiyo_tools.models setup")
    processor = WhisperProcessor.from_pretrained(str(path))
    model = WhisperForConditionalGeneration.from_pretrained(str(path)).eval()

    def hear(samples: np.ndarray) -> str:
        inputs = processor(samples, sampling_rate=RECOGNIZER_RATE, return_tensors="pt")
        with torch.inference_mode():
            ids = model.generate(
                inputs.input_features, language="si", task="transcribe", max_new_tokens=96
            )
        return processor.batch_decode(ids, skip_special_tokens=True)[0].strip()

    return hear


def median_pitch(samples: np.ndarray) -> float:
    """The median pitch of 16 kHz mono samples over their voiced frames (pyin), in semitones over
    100 Hz; nan when fewer than 5 frames are voiced."""
    import librosa

    low, high = PITCH_HZ
    f0, voiced, _ = librosa.pyin(
        samples, fmin=low, fmax=high, sr=RECOGNIZER_RATE, frame_length=1024
    )
    f0 = f0[voiced & ~np.isnan(f0)]
    if len(f0) < 5:
        return float("nan")
    return float(np.median(12 * np.log2(f0 / 100.0)))


def _vits(config_path: Path) -> tuple[Any, Any]:
    """A generator-only VITS model (no discriminator) built from a voice's config."""
    from TTS.tts.configs.vits_config import VitsConfig
    from TTS.tts.models.vits import Vits

    config = VitsConfig()
    config.load_json(str(config_path))
    config.model_args.init_discriminator = False
    return Vits(config), config


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="python -m kiyo_tools.models", description=__doc__)
    parser.add_argument("command", choices=["setup"])
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="the repo root")
    args = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    setup(args.root)
    return 0


if __name__ == "__main__":
    sys.exit(main())
