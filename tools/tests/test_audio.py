import itertools
import math
import shutil

import numpy as np
import pytest

from kiyo_tools import audio

RATE = 22050
needs_ffmpeg = pytest.mark.skipif(shutil.which("ffmpeg") is None, reason="needs ffmpeg on PATH")


def tone(
    seconds: float, freq: float = 220.0, amp: float = 0.5, rate: int = RATE, phase: float = 0.0
):
    t = np.arange(round(seconds * rate)) / rate
    return (amp * np.sin(2 * np.pi * freq * t + phase)).astype(np.float32)


def faded(x: np.ndarray, ms: float = 20.0, rate: int = RATE) -> np.ndarray:
    n = round(rate * ms / 1000)
    ramp = np.linspace(0.0, 1.0, n, dtype=np.float32)
    y = x.copy()
    y[:n] *= ramp
    y[-n:] *= ramp[::-1]
    return y


def silence(seconds: float, rate: int = RATE) -> np.ndarray:
    return np.zeros(round(seconds * rate), dtype=np.float32)


def syllables(per_second: float, seconds: float = 2.0) -> np.ndarray:
    """A voice-like buzz whose loudness rises and falls per_second times a second."""
    t = np.arange(round(seconds * RATE)) / RATE
    buzz = 0.4 * np.sin(2 * np.pi * 150 * t) + 0.2 * np.sin(2 * np.pi * 300 * t)
    return (np.sin(np.pi * per_second * t) ** 2 * buzz).astype(np.float32)


def padded(x: np.ndarray) -> np.ndarray:
    return np.concatenate([silence(0.06), x, silence(0.06)])


def opens(track: str) -> int:
    """How often the mouth opens wider and closes again (runs higher than both neighbours)."""
    runs = [digit for digit, _ in itertools.groupby(track)]
    return sum(runs[i - 1] < runs[i] > runs[i + 1] for i in range(1, len(runs) - 1))


def longest(track: str, digit: str) -> int:
    return max((len(list(run)) for d, run in itertools.groupby(track) if d == digit), default=0)


def test_k_weighting_matches_the_standard_at_48k() -> None:
    b, a = audio._k_weighting(48000)
    shelf_b = [1.53512485958697, -2.69169618940638, 1.19839281085285]
    shelf_a = [1.0, -1.69065929318241, 0.73248077421585]
    pass_a = [1.0, -1.99004745483398, 0.99007225036621]
    np.testing.assert_allclose(b, np.convolve(shelf_b, [1.0, -2.0, 1.0]), rtol=1e-6)
    np.testing.assert_allclose(a, np.convolve(shelf_a, pass_a), rtol=1e-6)


@pytest.mark.parametrize("rate", [22050, 48000])
def test_loudness_of_a_sine(rate: int) -> None:
    # A full-scale 997 Hz sine reads -3.01 LUFS in one channel, 0.0 on both; this one is 20 dB down.
    assert audio.loudness(tone(3.0, 997.0, 0.1, rate), rate) == pytest.approx(-20.0, abs=0.05)


def test_loudness_gates_out_silence() -> None:
    x = np.concatenate([silence(2.0), tone(2.0, 997.0, 0.1), silence(2.0)])
    # Ungated, the silence would pull it down by about 5 dB.
    assert -21.0 < audio.loudness(x, RATE) < -20.0


def test_short_clip_counts_as_one_block() -> None:
    assert audio.loudness(tone(0.3, 997.0, 0.1), RATE) == pytest.approx(-20.0, abs=0.2)


def test_silence_has_no_loudness() -> None:
    assert audio.loudness(silence(1.0), RATE) == float("-inf")
    assert audio.true_peak(silence(1.0)) == float("-inf")


def test_true_peak_finds_the_crest_between_samples() -> None:
    # A quarter-rate sine 45 degrees off: every sample sits 3 dB under the crest.
    x = faded(tone(1.0, RATE / 4, 0.5, phase=np.pi / 4))
    crest = 20 * math.log10(0.5)
    assert 20 * math.log10(np.abs(x).max()) == pytest.approx(crest - 3.01, abs=0.05)
    assert audio.true_peak(x) == pytest.approx(crest, abs=0.1)


def test_even_loudness_reaches_the_target() -> None:
    y = audio.even_loudness(faded(tone(2.0, 220.0, 0.05)), RATE)
    assert audio.loudness(y, RATE) == pytest.approx(audio.TARGET_LUFS, abs=0.05)
    assert audio.true_peak(y) <= audio.CEILING_DBTP + 0.01


def test_even_loudness_reaches_the_target_past_a_peak() -> None:
    # Like the voices: a 1 ms burst standing 17 dB over the loudness.
    x = faded(tone(2.0, 220.0, 0.1))
    x[RATE : RATE + 22] += tone(0.001, 3000.0, 0.6)
    y = audio.even_loudness(x, RATE)
    assert audio.loudness(y, RATE) == pytest.approx(audio.TARGET_LUFS, abs=0.1)
    assert audio.true_peak(y) <= audio.CEILING_DBTP - audio.CODEC_HEADROOM_DB + 0.01


def test_limiter_leaves_audio_under_the_ceiling_alone() -> None:
    x = faded(tone(1.0, 220.0, 0.1))
    np.testing.assert_array_equal(audio.limit_peaks(x, RATE, -1.5), x)


def test_limiter_only_touches_the_moments_around_a_peak() -> None:
    x = faded(tone(1.0, 220.0, 0.1))
    x[RATE // 2] = 0.9
    y = audio.limit_peaks(x, RATE, -6.0)
    assert audio.true_peak(y) <= -6.0 + 0.01
    near = round(RATE * (audio.LIMIT_MS + 1) / 1000)
    changed = np.flatnonzero(y != x)
    assert changed.min() >= RATE // 2 - near and changed.max() <= RATE // 2 + near


def test_trim_keeps_60_ms_of_silence_on_each_side() -> None:
    y = audio.trim_silence(np.concatenate([silence(0.5), faded(tone(1.0)), silence(0.5)]), RATE)
    assert len(y) / RATE == pytest.approx(1.12, abs=0.025)
    assert y[0] == 0.0 and y[-1] == 0.0


def test_trim_keeps_soft_sounds() -> None:
    hiss = faded(tone(0.2, 4000.0, 0.5 * 10 ** (-30 / 20)))
    x = np.concatenate([silence(0.5), hiss, faded(tone(0.5)), silence(0.5)])
    assert len(audio.trim_silence(x, RATE)) / RATE == pytest.approx(0.82, abs=0.025)


def test_trim_refuses_a_silent_clip() -> None:
    with pytest.raises(ValueError, match="silent"):
        audio.trim_silence(silence(1.0), RATE)


@needs_ffmpeg
def test_opus_round_trip_keeps_the_length_and_repeats_exactly() -> None:
    x = faded(tone(1.5, 220.0, 0.3))
    ogg = audio.encode_opus(x, RATE)
    assert ogg[:4] == b"OggS" and b"OpusHead" in ogg[:100]
    assert audio.encode_opus(x, RATE) == ogg
    assert audio.length_ms(audio.decode(ogg, audio.OPUS_RATE), audio.OPUS_RATE) == 1500


@needs_ffmpeg
def test_encode_measures_the_decoded_clip() -> None:
    clip = audio.even_loudness(faded(tone(2.0, 220.0, 0.1)), RATE)
    encoded = audio.encode(clip, RATE)
    assert encoded.peak <= audio.CEILING_DBTP
    assert encoded.lufs == pytest.approx(audio.TARGET_LUFS, abs=0.5)
    assert encoded.ms == 2000


def test_mouth_track_has_a_digit_per_frame_and_starts_and_ends_closed() -> None:
    x = padded(syllables(5.0))
    track = audio.mouth_track(x, RATE)
    assert len(track) == math.ceil(len(x) * audio.FPS / RATE)
    assert set(track) <= set("0123")
    assert track[0] == track[-1] == "0"


@pytest.mark.parametrize("per_second", [3.0, 5.0])
def test_mouth_opens_with_each_syllable(per_second: float) -> None:
    track = audio.mouth_track(padded(syllables(per_second)), RATE)
    assert abs(opens(track) - 2 * per_second) <= 1
    assert "3" in track


def test_a_held_vowel_beats_instead_of_staying_wide_open() -> None:
    track = audio.mouth_track(padded(faded(tone(1.2, 150.0, 0.4), ms=30)), RATE)
    assert longest(track, "3") <= 5
    assert opens(track) >= 4


def test_silence_keeps_the_mouth_closed() -> None:
    assert audio.mouth_track(silence(0.5), RATE) == "0" * 15
