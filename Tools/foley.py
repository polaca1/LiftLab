"""Synthesize a seamless fibre texture and a damped bracket impact."""
from pathlib import Path
import wave
import numpy as np

rate = 32_000
rng = np.random.default_rng(411)
media = Path(__file__).resolve().parents[1] / "LiftLab" / "Media"


def save(name, signal, peak):
    signal *= peak / max(abs(signal))
    with wave.open(str(media / f"{name}.wav"), "wb") as file:
        file.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        file.writeframes(np.rint(signal * 32767).astype("<i2").tobytes())


n = rate * 2
f = np.fft.rfftfreq(n, 1 / rate)
t = np.arange(n) / rate
spectrum = np.fft.rfft(rng.normal(size=n))
band = (1 - np.exp(-(f / 215) ** 2)) * np.exp(-(f / 1830) ** 1.3)
rasp = np.fft.irfft(spectrum * band, n)
band_low = (1 - np.exp(-(f / 60) ** 2)) * np.exp(-(f / 240) ** 2)
body = np.fft.irfft(spectrum * band_low, n)
texture = (0.77 + 0.14 * np.sin(2 * np.pi * 8.5 * t) + 0.09 * np.cos(2 * np.pi * 13 * t))
save("RopeFibre", rasp * texture + body * 0.85, 0.66)

t = np.arange(int(rate * 0.31)) / rate
impact = (
    0.72 * np.sin(2 * np.pi * 101 * t) * np.exp(-t * 29)
    + 0.32 * np.sin(2 * np.pi * 289 * t) * np.exp(-t * 51)
    + 0.12 * np.sin(2 * np.pi * 731 * t) * np.exp(-t * 71)
    + rng.normal(size=t.size) * np.exp(-t * 156) * 0.085
)
impact *= np.minimum(t / 0.006, 1) * np.minimum((0.31 - t) / 0.03, 1)
save("RopeSeat", impact, 0.68)
