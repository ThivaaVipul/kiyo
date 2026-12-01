"""Audio helpers for voicing: trim, even loudness, Opus, length and the mouth track.

Pure numpy plus the ffmpeg command on PATH (built with libopus), so they are tested on synthetic
signals without torch. Loudness is ITU-R BS.1770-4 (K-weighting, 400 ms blocks, the -70 LUFS
and -10 LU gates) on the clip as a phone plays it, the mono channel on both sides; true peak is
read from 4x oversampled audio.
"""

from __future__ import annotations

import math
import shutil
import subprocess
from dataclasses import dataclass

import numpy as np

TARGET_LUFS = -16.0
CEILING_DBTP = -1.5
# Opus can lift a peak by a few tenths of a dB, so peaks are held this far under the ceiling.
CODEC_HEADROOM_DB = 0.5
# The peak limiter turns the gain down over about this long around a peak.
LIMIT_MS = 5.0
KEEP_MS = 60.0
OPUS_RATE = 48000
OPUS_KBPS = 32
FPS = 30

# Mouth track: openings (share of the clip's loud level) where the mouth opens a step further.
OPENINGS = (0.1, 0.3, 0.6)
# A level above this counts as voiced: a syllable can peak there and a held sound gets beats.
VOICED = 0.25
# Syllable beats: peaks closer than MIN_BEAT merge; a held sound gets a beat every BEAT seconds
# once a gap passes MAX_BEAT. Between beats the opening dips to PULSE_FLOOR of the level.
MIN_BEAT, BEAT, MAX_BEAT = 0.12, 0.2, 0.3
PULSE_FLOOR = 0.45


@dataclass(frozen=True)
class Encoded:
    ogg: bytes
    ms: int
    lufs: float
    peak: float


def trim_silence(
    samples: np.ndarray, rate: int, keep_ms: float = KEEP_MS, floor_db: float = 45.0
) -> np.ndarray:
    """The clip without the silence at its ends, keeping keep_ms of it on each side.

    Silence is any 10 ms more than floor_db below the loudest 10 ms of the clip.
    """
    hop = max(1, rate // 100)
    count = len(samples) // hop
    if count == 0:
        raise ValueError("clip too short to trim")
    frames = samples[: count * hop].astype(np.float64).reshape(count, hop)
    rms = np.sqrt(np.mean(frames**2, axis=1))
    if rms.max() < 1e-5:
        raise ValueError("clip is silent")
    sound = np.flatnonzero(rms >= rms.max() * 10 ** (-floor_db / 20))
    keep = round(rate * keep_ms / 1000)
    start = max(0, int(sound[0]) * hop - keep)
    end = min(len(samples), (int(sound[-1]) + 1) * hop + keep)
    out = samples[start:end].astype(np.float32)
    # A 5 ms fade, so a cut never clicks; it falls in the kept silence.
    fade = min(len(out) // 2, max(1, rate // 200))
    ramp = np.sin(np.linspace(0.0, np.pi / 2, fade)) ** 2
    out[:fade] *= ramp
    out[len(out) - fade :] *= ramp[::-1]
    return out


def loudness(samples: np.ndarray, rate: int) -> float:
    """Integrated loudness in LUFS (-inf for silence). A clip under 400 ms counts as one block."""
    # Played on both channels, mono reads 3 dB over a single channel (as earshot measures it),
    # so -16 here is the usual -16 LUFS for phones; for one channel that is AES's mono -19.
    power = 2 * _k_filter(samples, rate) ** 2
    block, step = round(0.4 * rate), round(0.1 * rate)
    if len(power) <= block:
        blocks = np.array([power.mean()]) if len(power) else np.zeros(0)
    else:
        total = np.concatenate([[0.0], np.cumsum(power)])
        starts = np.arange(0, len(power) - block + 1, step)
        blocks = (total[starts + block] - total[starts]) / block
    blocks = blocks[blocks > 10 ** ((-70 + 0.691) / 10)]
    if not blocks.size:
        return float("-inf")
    blocks = blocks[blocks > blocks.mean() / 10]
    return float(-0.691 + 10 * np.log10(blocks.mean()))


def true_peak(samples: np.ndarray, oversample: int = 4) -> float:
    """Peak in dBTP, from the band-limited (FFT) 4x upsampled signal; -inf for silence."""
    if not len(samples):
        return float("-inf")
    peak = float(np.abs(_upsample(samples, oversample)).max())
    return 20 * math.log10(peak) if peak > 0 else float("-inf")


def even_loudness(
    samples: np.ndarray, rate: int, target: float = TARGET_LUFS, ceiling: float = CEILING_DBTP
) -> np.ndarray:
    """The clip at the target loudness, its peaks held under the ceiling with room for the codec."""
    # Gain to the target, then a 5 ms limiter: the voices' peaks are a few pitch pulses at a
    # syllable's start (about 1 ms within 3 dB of the top), so turning down only those keeps every
    # clip at the target, where one static gain left peaky clips up to 3 dB quieter.
    out = samples.astype(np.float64)
    # The limiter takes a little loudness away with the peaks; a second pass gives it back.
    for _ in range(2):
        out = out * 10 ** ((target - loudness(out, rate)) / 20)
        out = limit_peaks(out, rate, ceiling - CODEC_HEADROOM_DB)
    return out.astype(np.float32)


def limit_peaks(samples: np.ndarray, rate: int, ceiling: float) -> np.ndarray:
    """The clip with its true peaks at or under the ceiling, turned down only around them."""
    up = np.abs(_upsample(samples, 4))[: 4 * len(samples)].reshape(-1, 4).max(axis=1)
    need = np.minimum(1.0, 10 ** (ceiling / 20) / np.maximum(up, 1e-12))
    if need.min() >= 1.0:
        return samples.copy()
    half = max(1, round(rate * LIMIT_MS / 2000))
    # Hold each sample's lowest need over the window, then smooth the cut over the same window:
    # every average around a peak only mixes cuts at least as deep as that peak needs, and away
    # from peaks the cut stays exactly zero.
    window = np.lib.stride_tricks.sliding_window_view
    cut = 1.0 - window(np.pad(need, half, mode="edge"), 2 * half + 1).min(axis=1)
    kernel = np.hanning(2 * half + 3)[1:-1]
    cut = np.convolve(np.pad(cut, half, mode="edge"), kernel / kernel.sum(), mode="valid")
    return samples * (1.0 - cut)


def encode_opus(samples: np.ndarray, rate: int, kbps: int = OPUS_KBPS) -> bytes:
    """Mono Opus at 48 kHz in an Ogg file. Bit-exact, so the same audio gives the same bytes."""
    args = ["-f", "f32le", "-ar", str(rate), "-ac", "1", "-i", "pipe:0", "-map_metadata", "-1"]
    args += ["-c:a", "libopus", "-b:a", f"{kbps}k", "-ar", str(OPUS_RATE), "-ac", "1"]
    args += ["-fflags", "+bitexact", "-flags:a", "+bitexact", "-f", "ogg", "pipe:1"]
    return _ffmpeg(args, samples.astype("<f4").tobytes())


def decode(data: bytes, rate: int) -> np.ndarray:
    """Any audio file's bytes as mono float32 samples at the given rate."""
    args = ["-i", "pipe:0", "-ac", "1", "-ar", str(rate), "-f", "f32le", "pipe:1"]
    return np.frombuffer(_ffmpeg(args, data), dtype="<f4").copy()


def encode(samples: np.ndarray, rate: int, ceiling: float = CEILING_DBTP) -> Encoded:
    """The clip as Opus, measured as it decodes, turned down if the codec pushes a peak over."""
    for _ in range(3):
        ogg = encode_opus(samples, rate)
        decoded = decode(ogg, OPUS_RATE)
        peak = true_peak(decoded)
        if peak <= ceiling:
            break
        samples = samples * 10 ** ((ceiling - peak - 0.1) / 20)
    return Encoded(ogg, length_ms(decoded, OPUS_RATE), loudness(decoded, OPUS_RATE), peak)


def length_ms(samples: np.ndarray, rate: int) -> int:
    return round(len(samples) * 1000 / rate)


def mouth_track(samples: np.ndarray, rate: int, fps: int = FPS) -> str:
    """One digit per video frame: 0 closed, 1 small, 2 open, 3 wide; starts and ends closed.

    The opening follows the clip's loudness times a syllable pulse that peaks on each syllable
    and dips between them, so the mouth opens and closes with the syllables (3 to 6 a second)
    and a long vowel beats instead of holding the mouth wide open.
    """
    frames = max(1, math.ceil(len(samples) * fps / rate))
    envelope, step = _envelope(samples, rate)
    loud = float(np.percentile(envelope, 95)) if envelope.size else 0.0
    if loud < 1e-5:
        return "0" * frames
    level = np.clip(envelope / loud, 0.0, 1.0)
    times = (np.arange(frames) + 0.5) / fps
    opening = np.interp(times, np.arange(len(level)) * step, level)
    opening *= _pulse(times, _beats(level, step))
    digits = np.digitize(opening, OPENINGS)
    digits[0] = digits[-1] = 0
    return "".join(str(d) for d in digits)


def _upsample(samples: np.ndarray, factor: int) -> np.ndarray:
    """Band-limited (FFT) upsampling; the padding keeps the wrap-around off the clip's start."""
    size = len(samples) + 64
    return np.fft.irfft(np.fft.rfft(samples, size), size * factor) * factor


def _envelope(samples: np.ndarray, rate: int) -> tuple[np.ndarray, float]:
    """RMS over 50 ms windows every 10 ms (centred), smooth enough to show syllables."""
    hop, half = max(1, rate // 100), max(1, rate // 40)
    power = np.concatenate([[0.0], np.cumsum(samples.astype(np.float64) ** 2)])
    centres = np.arange(0, len(samples), hop)
    lo, hi = np.clip(centres - half, 0, len(samples)), np.clip(centres + half, 0, len(samples))
    rms = np.sqrt((power[hi] - power[lo]) / np.maximum(hi - lo, 1))
    return rms, hop / rate


def _beats(level: np.ndarray, step: float) -> np.ndarray:
    """Beat times: the syllable peaks of each voiced stretch, plus a beat every BEAT seconds
    wherever a sound is held longer than MAX_BEAT without one."""
    beats: list[float] = []
    for start, end in _runs(level > VOICED):
        peaks = [i * step for i in _peaks(level, start, end, step)]
        head, tail = peaks[0] - start * step, end * step - peaks[-1]
        if head > MAX_BEAT:
            beats += [peaks[0] - BEAT * k for k in range(int((head - BEAT / 2) // BEAT), 0, -1)]
        for a, b in zip(peaks, peaks[1:], strict=False):
            beats.append(a)
            if b - a > MAX_BEAT:
                n = round((b - a) / BEAT)
                beats += [a + (b - a) * k / n for k in range(1, n)]
        beats.append(peaks[-1])
        if tail > MAX_BEAT:
            beats += [peaks[-1] + BEAT * k for k in range(1, int((tail - BEAT / 2) // BEAT) + 1)]
    return np.array(beats)


def _runs(mask: np.ndarray) -> list[tuple[int, int]]:
    """(first, last) index of each run of True."""
    edges = np.flatnonzero(np.diff(np.concatenate([[0], mask.astype(np.int8), [0]])))
    return [(int(s), int(e) - 1) for s, e in zip(edges[::2], edges[1::2], strict=True)]


def _peaks(level: np.ndarray, start: int, end: int, step: float) -> list[int]:
    """Syllable peaks in level[start..end]: local maxima, merging two that are closer than
    MIN_BEAT or have no real dip (under about 2 dB) between them."""
    peaks: list[int] = []
    for i in range(start, end + 1):
        left = level[i - 1] if i > start else -1.0
        right = level[i + 1] if i < end else -1.0
        if not (level[i] >= left and level[i] > right):
            continue
        if peaks:
            last = peaks[-1]
            close = (i - last) * step < MIN_BEAT
            shallow = level[last : i + 1].min() > 0.8 * min(level[i], level[last])
            if close or shallow:
                if level[i] > level[last]:
                    peaks[-1] = i
                continue
        peaks.append(i)
    return peaks or [start + int(np.argmax(level[start : end + 1]))]


def _pulse(times: np.ndarray, beats: np.ndarray) -> np.ndarray:
    """1 on each beat, easing down to PULSE_FLOOR halfway between beats and away from them."""
    if not beats.size:
        return np.ones_like(times)
    after = np.searchsorted(beats, times)
    prev = beats[np.maximum(after - 1, 0)]
    nxt = beats[np.minimum(after, len(beats) - 1)]
    between = nxt > prev
    span = np.where(between, nxt - prev, 1.0)
    shape = np.where(
        between,
        0.5 * (1 + np.cos(2 * np.pi * (times - prev) / span)),
        0.5 * (1 + np.cos(np.pi * np.minimum(np.abs(times - prev) / (BEAT / 2), 1.0))),
    )
    return PULSE_FLOOR + (1 - PULSE_FLOOR) * shape


def _k_filter(samples: np.ndarray, rate: int) -> np.ndarray:
    """The signal through BS.1770's K-weighting, filtered in the frequency domain."""
    b, a = _k_weighting(rate)
    # Half a second of padding holds the filter's whole tail, so the FFT result is the IIR's.
    size = 1 << (len(samples) + rate // 2 - 1).bit_length()
    z = np.exp(-2j * np.pi * np.arange(size // 2 + 1) / size)
    response = np.polyval(b[::-1], z) / np.polyval(a[::-1], z)
    spectrum = np.fft.rfft(samples.astype(np.float64), size) * response
    return np.fft.irfft(spectrum, size)[: len(samples)]


def _k_weighting(rate: int) -> tuple[np.ndarray, np.ndarray]:
    """K-weighting (high shelf, then high-pass) at any rate, as one filter (b, a)."""
    # The analog design behind BS.1770's 48 kHz coefficients, so every rate matches them.
    f0, gain_db, q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    k = math.tan(math.pi * f0 / rate)
    vh = 10 ** (gain_db / 20)
    vb = vh**0.4996667741545416
    a0 = 1 + k / q + k * k
    shelf_b = np.array([vh + vb * k / q + k * k, 2 * (k * k - vh), vh - vb * k / q + k * k]) / a0
    shelf_a = np.array([1.0, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0])
    f0, q = 38.13547087602444, 0.5003270373238773
    k = math.tan(math.pi * f0 / rate)
    a0 = 1 + k / q + k * k
    pass_b = np.array([1.0, -2.0, 1.0])
    pass_a = np.array([1.0, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0])
    return np.convolve(shelf_b, pass_b), np.convolve(shelf_a, pass_a)


def _ffmpeg(args: list[str], data: bytes) -> bytes:
    exe = shutil.which("ffmpeg")
    if exe is None:
        raise RuntimeError("ffmpeg (with libopus) must be on PATH")
    cmd = [exe, "-hide_banner", "-loglevel", "error", "-nostdin", *args]
    done = subprocess.run(cmd, input=data, capture_output=True, check=False)
    if done.returncode:
        raise RuntimeError(f"ffmpeg failed: {done.stderr.decode(errors='replace').strip()}")
    return done.stdout
