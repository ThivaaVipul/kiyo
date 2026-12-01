# Feedback sounds

The tap, right, wrong and lesson-done sounds. They are made in code: every part is rendered from earshot's sound bank,
which synthesizes its sounds (no recorded audio, no third-party recordings). All four sit in C major so they belong
together.

| File | Parts (bank id, note, start) | Length | Loudness | True peak |
| --- | --- | --- | --- | --- |
| `tap.ogg` | `knock/wood` G4 | 0.13 s | -27.0 LUFS | -10.0 dBTP |
| `right.ogg` | `notify/mid_tine` G5 at 0 s, C6 at 0.08 s | 0.43 s | -22.0 LUFS | -11.3 dBTP |
| `wrong.ogg` | `notify/mid_wood` E4 at 0 s, C4 at 0.12 s | 0.40 s | -22.0 LUFS | -13.8 dBTP |
| `done.ogg` | `mallet/up4` F5 (F5 A5 D6 G6) at 0 s; `notify/m0` C5, and G5 3 dB down, both 1.3 s long, at 0.44 s | 1.70 s | -22.0 LUFS loudest 400 ms (-24.7 integrated) | -13.2 dBTP |

How each was made:

1. Each part: `earshot sfx render <id> --pitch <note>` (with `--dur 1.3` for the bells), 48 kHz.
2. The parts summed in mono at their start times; the mix starts 1 ms before its first sound and ends where its tail
   falls 50 dB under its loudest 10 ms, with a 15 ms fade.
3. Levelled with the voice clips' meter (`tools/kiyo_tools/audio.py`): right, wrong and done to -22 LUFS at their
   loudest, about 6 dB under the voice clips' -16 LUFS; the tap 5 dB softer still.
4. Encoded as Opus, mono, 48 kHz, 64 kbps (`encode_opus` in the same file).

Checked with earshot on the encoded files: right and done read as "a success chime" (z +3.4 and +4.2), the tap as
"a wooden block hit" (z +3.9), and wrong is soft and low (brightness 286 Hz, nothing above 1.3 kHz). Every part passed
earshot's render audit, except that its pitch check on `mallet/up4` measures the arpeggio's loudest note (A5) instead
of its first; the notes above were checked with a pitch track.
