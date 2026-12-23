"""Tạo toàn bộ âm thanh của game bằng tổng hợp sóng, nên không vướng bản quyền.

Chạy: python3 tool/generate_audio.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"


def square(phase):
    return 1.0 if phase % 1 < 0.5 else -1.0


def triangle(phase):
    return 4 * abs(phase % 1 - 0.5) - 1


def tone(freq_from, freq_to, seconds, shape=square, volume=0.5, decay=5.0):
    """Một nốt trượt từ freq_from đến freq_to và tắt dần."""
    out, phase, count = [], 0.0, int(RATE * seconds)
    for i in range(count):
        t = i / count
        phase += (freq_from + (freq_to - freq_from) * t) / RATE
        fade = math.exp(-decay * t) * min(1, i / 60) * min(1, (count - i) / 120)
        out.append(shape(phase) * volume * fade)
    return out


def noise(seconds, volume=0.5, decay=6.0):
    rng, count, last, out = random.Random(1), int(RATE * seconds), 0.0, []
    for i in range(count):
        last += (rng.uniform(-1, 1) - last) * 0.35
        out.append(last * volume * math.exp(-decay * i / count) * min(1, (count - i) / 120))
    return out


def mix(*parts):
    out = [0.0] * max(start + len(p) for start, p in parts)
    for start, part in parts:
        for i, value in enumerate(part):
            out[start + i] += value
    return out


def melody(freqs, step, length, **kwargs):
    return mix(*[(int(RATE * step * i), tone(f, f, length, **kwargs)) for i, f in enumerate(freqs)])


def music():
    """Vòng lặp 8 ô nhịp; nốt cắt gọn trong từng bước nên nối vòng không vấp."""
    step = 60 / 132 / 2
    n = lambda semitone: 220 * 2 ** (semitone / 12)
    bass_line = [0, 0, -4, -4, -7, -7, -5, -5]
    arps = [[0, 3, 7, 12], [0, 3, 7, 12], [-4, 0, 3, 8], [-4, 0, 3, 8],
            [-7, -4, 0, 5], [-7, -4, 0, 5], [-5, -1, 2, 7], [-5, -1, 2, 11]]
    pattern = [0, 2, 1, 3, 2, 1, 3, 2]
    parts = []
    for bar in range(8):
        for beat in range(8):
            at = round(RATE * step * (bar * 8 + beat))
            parts.append((at, tone(n(arps[bar][pattern[beat]] + 12), n(arps[bar][pattern[beat]] + 12),
                                   step * 0.9, triangle, 0.28, 3)))
            if beat % 2 == 0:
                parts.append((at, tone(n(bass_line[bar] - 12), n(bass_line[bar] - 12), step * 1.7, triangle, 0.42, 2.5)))
            if beat % 4 == 0:
                parts.append((at, tone(130, 45, 0.12, triangle, 0.5, 4)))
            if beat % 4 == 2:
                parts.append((at, noise(0.07, 0.3)))
    out = mix(*parts)
    return (out + [0.0] * RATE)[: round(RATE * step * 64)]


def save(name, samples):
    peak = max(1.0, max(abs(s) for s in samples))
    with wave.open(str(OUT / name), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s / peak * 32000)) for s in samples))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    save("shoot.wav", tone(880, 440, 0.09, volume=0.4))
    save("kill.wav", mix((0, tone(320, 90, 0.16, volume=0.4)), (0, noise(0.14, 0.5))))
    save("pickup.wav", melody([988, 1319], 0.045, 0.08, volume=0.35))
    save("level_up.wav", melody([523, 659, 784, 1047], 0.08, 0.22, volume=0.35))
    save("hurt.wav", mix((0, tone(220, 70, 0.22, volume=0.5)), (0, noise(0.2, 0.6))))
    save("defeat.wav", melody([440, 370, 311, 220], 0.16, 0.34, volume=0.4))
    save("victory.wav", melody([523, 523, 659, 784, 1047], 0.12, 0.35, volume=0.35))
    save("music.wav", music())
