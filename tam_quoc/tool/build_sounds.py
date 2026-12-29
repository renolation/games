"""Tổng hợp tiếng hiệu ứng cho game, không lấy mẫu từ đâu cả.

Chạy: python3 tool/build_sounds.py
"""
import math, random, struct, wave

RATE = 44100
random.seed(3)

def pluck(freq, dur, vol=0.6):
    """Dây gảy Karplus-Strong, gợi tiếng đàn tranh."""
    n = int(RATE / freq); buf = [random.uniform(-1, 1) for _ in range(n)]; out = []
    for i in range(int(RATE * dur)):
        v = buf[i % n]; buf[i % n] = 0.497 * (v + buf[(i + 1) % n]); out.append(v * vol)
    return out

def drum(freq, dur, vol=0.9):
    return [vol * math.sin(2 * math.pi * freq * (1 + 0.8 * math.exp(-t * 30)) * t) * math.exp(-t * 9) + 0.15 * vol * random.uniform(-1, 1) * math.exp(-t * 60)
            for t in (i / RATE for i in range(int(RATE * dur)))]

def mix(parts):
    out = [0.0] * max(int(RATE * at) + len(s) for at, s in parts)
    for at, s in parts:
        k = int(RATE * at)
        for i, v in enumerate(s): out[k + i] += v
    top = max(1.0, max(map(abs, out))); fade = int(RATE * 0.03)
    return [v / top * min(1, (len(out) - i) / fade) for i, v in enumerate(out)]

def save(name, parts):
    data = mix(parts)
    with wave.open(f'assets/audio/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(v * 30000)) for v in data))

D, E, G, A, B, D2, G2 = 293.7, 329.6, 392.0, 440.0, 493.9, 587.3, 784.0
save('tap', [(0, drum(420, 0.09, 0.5))])
save('reward', [(0, pluck(G, 0.6)), (0.08, pluck(B, 0.6)), (0.16, pluck(D2, 0.8))])
save('level_up', [(0, pluck(D, 0.5)), (0.07, pluck(G, 0.5)), (0.14, pluck(A, 0.5)), (0.21, pluck(G2, 0.9))])
save('victory', [(0, drum(90, 0.5)), (0.18, drum(90, 0.5)), (0.36, drum(120, 0.7)), (0.36, pluck(G, 1.2)), (0.5, pluck(D2, 1.2)), (0.64, pluck(G2, 1.4))])
save('defeat', [(0, drum(70, 0.8)), (0.1, pluck(A, 1.0)), (0.4, pluck(E, 1.0)), (0.7, pluck(D, 1.4)), (0.7, drum(55, 1.0))])

def sweep(start, end, dur, vol=0.5):
    """Tiếng rít tăng dần khi tụ lực."""
    out = []; phase = 0.0; low = 0.0
    for i in range(int(RATE * dur)):
        u = i / (RATE * dur); phase += 2 * math.pi * (start + (end - start) * u * u) / RATE
        low += (random.uniform(-1, 1) - low) * 0.2
        out.append(vol * math.sin(math.pi * u) * (0.6 * math.sin(phase) + 0.8 * low))
    return out

save('hit', [(0, drum(150, 0.22, 0.9)), (0, [0.5 * random.uniform(-1, 1) * math.exp(-i / RATE * 45) for i in range(int(RATE * 0.12))])])
save('cast', [(0, sweep(180, 720, 0.5)), (0.36, drum(100, 0.5)), (0.36, pluck(D2, 0.7, 0.4))])

# ===== Nhạc nền: hai vòng lặp. Tần số lấy mẫu một nửa cho nhẹ app.
MUSIC_RATE = 22050

def string(freq, dur, vol):
    """Dây gảy êm hơn [pluck], để nghe lâu không chói."""
    n = max(2, int(MUSIC_RATE / freq)); pitch = freq * (n + 0.5) / MUSIC_RATE; buf = [random.uniform(-1, 1) for _ in range(n)]
    for _ in range(3): buf = [0.5 * (buf[i] + buf[i - 1]) for i in range(n)]
    out = []
    for i in range(int(MUSIC_RATE * dur * pitch) + 2):
        v = buf[i % n]; buf[i % n] = 0.498 * (v + buf[(i + 1) % n]); out.append(v * vol)
    # Vòng dây chỉ dài số nguyên mẫu; đọc lại nhanh chậm một chút cho đúng cao độ.
    size = int(MUSIC_RATE * dur); fade = int(MUSIC_RATE * 0.02); tuned = []
    for i in range(size):
        at = i * pitch; k = int(at); tuned.append((out[k] + (out[k + 1] - out[k]) * (at - k)) * min(1, (size - i) / fade))
    return tuned

def flute(freq, dur, vol):
    out = []; phase = 0.0
    for i in range(int(MUSIC_RATE * dur)):
        t = i / MUSIC_RATE; phase += 2 * math.pi * freq * (1 + 0.004 * math.sin(2 * math.pi * 5 * t) * min(1, t * 2)) / MUSIC_RATE
        env = min(1, t / 0.12) * min(1, (dur - t) / 0.25)
        out.append(vol * env * (math.sin(phase) + 0.25 * math.sin(2 * phase) + 0.03 * random.uniform(-1, 1)))
    return out

def beat(freq, dur, vol):
    return [vol * math.sin(2 * math.pi * freq * (1 + 0.8 * math.exp(-t * 30)) * t) * math.exp(-t * 9)
            for t in (i / MUSIC_RATE for i in range(int(MUSIC_RATE * dur)))]

def loop(name, seconds, parts):
    """Phần ngân quá cuối vòng được cộng về đầu, nên lặp lại không nghe thấy mối nối."""
    size = int(MUSIC_RATE * seconds); out = [0.0] * size
    for at, s in parts:
        k = int(MUSIC_RATE * at)
        for i, v in enumerate(s): out[(k + i) % size] += v
    top = max(map(abs, out))
    with wave.open(f'assets/audio/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(MUSIC_RATE)
        w.writeframes(b''.join(struct.pack('<h', int(v / top * 26000)) for v in out))

def note(steps): return 293.66 * 2 ** (steps / 12)

def tune(text, unit):
    """`bậc:số nhịp` cách nhau bằng dấu cách; `-` là nghỉ. Trả về (lúc, cao độ, dài)."""
    at = 0.0
    for token in text.split():
        step, beats = token.split(':'); length = float(beats) * unit
        if step != '-': yield at, note(int(step)), length
        at += length

# Trong thành: chậm, ngũ cung trưởng (D E F# A B), sáo trên nền đàn gảy.
U = 60 / 76
town = [(at, flute(f, d * 0.95, 0.16)) for at, f, d in tune(
    '7:1.5 9:0.5 12:2 9:1 7:1 4:2 2:1 4:1 7:2 4:0.5 2:0.5 0:3 '
    '-:1 7:1.5 9:0.5 12:2 14:1 12:1 9:2 7:1 9:1 7:1 4:1 2:2 0:3 -:1', U)]
for bar, root in enumerate([-24, -20, -27, -17, -24, -15, -27, -24]):
    for i, up in enumerate([0, 12, 19, 24, 19, 12, 24, 19]):
        town.append(((bar * 4 + i * 0.5) * U, string(note(root + up), 1.8, 0.5 if i == 0 else 0.3)))
loop('music_town', 32 * U, town)

# Ra trận: nhanh, ngũ cung thứ (D F G A C), trống dồn và đàn gảy liên hồi.
U = 60 / 132
fight = []
for bar, root in enumerate([-12, -12, -9, -7, -12, -14, -7, -12] * 2):
    for i in range(8):
        fight.append(((bar * 4 + i * 0.5) * U, string(note(root + [0, 12, 7, 12, 0, 12, 10, 7][i]), 0.5, 0.42)))
    for at in [0, 1.5, 2, 3] + ([3.25, 3.5, 3.75] if bar % 4 == 3 else []):
        fight.append(((bar * 4 + at) * U, beat(72 if at in (0, 2) else 110, 0.4, 0.75 if at in (0, 2) else 0.45)))
for at, f, d in tune(
        '12:1 15:0.5 17:0.5 19:2 17:0.5 15:0.5 12:1 10:2 12:3 -:1 7:1 10:1 12:2 '
        '15:1 17:0.5 15:0.5 12:2 10:1 7:1 10:2 12:3 -:1 '
        '19:1 22:0.5 24:0.5 22:2 19:0.5 17:0.5 19:1 15:2 17:3 -:1 12:1 15:1 17:2 '
        '19:1 17:0.5 15:0.5 17:2 12:1 10:1 7:2 12:4', U):
    fight.append((at, string(f, min(1.2, d + 0.3), 0.5)))
    fight.append((at, flute(f, d * 0.9, 0.09)))
loop('music_battle', 64 * U, fight)
