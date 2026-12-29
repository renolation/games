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
