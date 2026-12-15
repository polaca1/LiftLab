"""Render LiftLab's original, three-minute instrumental score (no samples)."""
from pathlib import Path
import math
import subprocess
import tempfile
import wave

import numpy as np

RATE = 32_000
DURATION = 180
CUTS = (0, 15, 33, 59, 78, 106, 129, 159, DURATION)
# Slow pads open up into suspended harmonies as the second strand appears.
CHORDS = (
    (38, 45, 50, 57), (38, 45, 53, 60), (38, 45, 50, 57),
    (34, 41, 50, 57), (41, 48, 57, 60), (43, 50, 57, 62),
    (38, 45, 53, 62), (38, 45, 52, 57),
)
music = np.zeros((RATE * DURATION, 2), dtype=np.float32)


def note(start, length, midi, level, pan=0, bell=False):
    index = round(start * RATE)
    count = min(round(length * RATE), len(music) - index)
    time = np.arange(count, dtype=np.float32) / RATE
    pitch = 440 * 2 ** ((midi - 69) / 12)
    phase = 2 * math.pi * pitch * time
    if bell:
        signal = (np.sin(phase) + 0.26 * np.sin(2.01 * phase) + 0.07 * np.sin(3.98 * phase))
        envelope = np.minimum(time / 0.028, 1) * np.exp(-2.8 * time / length)
        envelope *= np.minimum((length - time) / 0.42, 1)
    else:
        signal = np.sin(phase + 0.31 * np.sin(time * 1.4 + midi)) + 0.28 * np.sin(2.004 * phase)
        envelope = np.minimum(time / 2.4, 1) * np.minimum((length - time) / 3.2, 1)
        envelope *= 0.8 + 0.2 * np.sin(time * 0.62 + midi)
    mono = signal * envelope * level
    music[index:index + count, 0] += mono * math.sqrt((1 - pan) / 2)
    music[index:index + count, 1] += mono * math.sqrt((1 + pan) / 2)


for i, chord in enumerate(CHORDS):
    start, end = CUTS[i:i + 2]
    for voice, pitch in enumerate(chord):
        note(start, end - start + 2.0, pitch, 0.044 if voice == 0 else 0.026, (voice - 1.5) * 0.28)
    for count, beat in enumerate(np.arange(start + 2, end - 1, 3.6 if i > 1 else 4.8)):
        pitch = chord[(count + i) % len(chord)] + 12
        pan = -0.42 if count % 2 == 0 else 0.42
        note(beat, 3.4, pitch, 0.056, pan, bell=True)
        note(beat + 0.36, 2.8, pitch, 0.013, -pan, bell=True)
    if i:
        note(start, 5.2, chord[0] + 12, 0.045, bell=True)

# Accents match the lower wheel appearing, the synchronized lift and the final reveal.
for beat, base in ((82, 53), (105, 57), (132, 50), (155, 62), (159, 57)):
    for i, interval in enumerate((0, 7, 12)):
        note(beat + i * 0.21, 4.5, base + interval, 0.04, (i - 1) * 0.42, bell=True)

music[:RATE] *= np.linspace(0, 1, RATE, dtype=np.float32)[:, None]
music[-4 * RATE:] *= np.linspace(1, 0, 4 * RATE, dtype=np.float32)[:, None]
music *= 0.66 / np.max(np.abs(music))

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as folder:
    wav = Path(folder) / "LiftLabScore.wav"
    with wave.open(str(wav), "wb") as file:
        file.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
        file.writeframes(np.rint(music * 32767).astype("<i2").tobytes())
    subprocess.run([
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(wav),
        "-c:a", "aac", "-b:a", "112k", str(root / "LiftLab/Media/LiftLabScore.m4a"),
    ], check=True)
