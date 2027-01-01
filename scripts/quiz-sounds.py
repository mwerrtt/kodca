#!/usr/bin/env python3
"""Test ekranının seslerini üretir: Kodca/Sounds. Hazır kayıt kullanılmaz, sesler burada hesaplanır."""
import math
import struct
import wave
from pathlib import Path

RATE = 44_100
OUT = Path(__file__).resolve().parent.parent / "Kodca" / "Sounds"


def note(freq, start, decay):
    """Marimbaya benzeyen tek vuruş: (başlangıç, sönme süresi, dalga)."""
    def wave_at(t):
        attack = min(1, t / 0.003)
        body = math.sin(2 * math.pi * freq * t) * math.exp(-t / decay)
        second = 0.22 * math.sin(4 * math.pi * freq * t) * math.exp(-t / (decay * 0.6))
        strike = 0.18 * math.sin(8 * math.pi * freq * t) * math.exp(-t / 0.018)
        return attack * (body + second + strike)
    return start, decay, wave_at


def save(name, notes, peak):
    length = max(start + decay * 6 for start, decay, _ in notes)
    count = int(length * RATE)
    samples = [sum(f(i / RATE - s) for s, _, f in notes if i / RATE >= s) for i in range(count)]
    fade = int(0.01 * RATE)
    for i in range(fade):
        samples[-1 - i] *= i / fade
    scale = peak * 32_767 / max(map(abs, samples))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(b"".join(struct.pack("<h", round(x * scale)) for x in samples))


OUT.mkdir(exist_ok=True)
save("quiz-tap", [note(880, 0, 0.014)], 0.35)
save("quiz-right", [note(784, 0, 0.07), note(1175, 0.09, 0.10)], 0.6)
save("quiz-wrong", [note(466, 0, 0.06), note(370, 0.11, 0.08)], 0.5)
save("quiz-finish", [note(f, i * 0.1, 0.09 if i < 3 else 0.2) for i, f in enumerate([523, 659, 784, 1047])], 0.6)
