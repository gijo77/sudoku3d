#!/usr/bin/env python3
"""Generates all sound effects and the music loop procedurally (pure stdlib).
The output is original work released under CC0 - no third-party audio is used.
Run:  python3 scripts_tools/generate_audio.py   (writes assets/audio/*.wav)
"""
import math, random, struct, wave, os

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
random.seed(7)

def save(name, samples, peak=0.85):
    m = max(1e-9, max(abs(s) for s in samples))
    data = b"".join(struct.pack("<h", int(max(-1, min(1, s / m * peak)) * 32767)) for s in samples)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data)

def note(freq, dur, vol=1.0, attack=0.005, decay=6.0, wave_fn=None, delay=0.0, total=None):
    n = int(SR * (total if total else dur + delay))
    out = [0.0] * n
    start = int(SR * delay)
    for i in range(int(SR * dur)):
        t = i / SR
        env = min(1.0, t / attack) * math.exp(-decay * t)
        ph = 2 * math.pi * freq * t
        s = wave_fn(ph) if wave_fn else (math.sin(ph) + 0.3 * math.sin(2 * ph) + 0.1 * math.sin(3 * ph))
        if start + i < n:
            out[start + i] += s * env * vol
    return out

def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, v in enumerate(t):
            out[i] += v
    return out

def midi(m): return 440.0 * 2 ** ((m - 69) / 12)

def bowl(freq, dur, vol=1.0, delay=0.0):
    """Singing bowl: inharmonic partials with slow beating and a long decay."""
    start = int(SR * delay)
    out = [0.0] * (start + int(SR * dur))
    parts = ((1.0, 1.0, 0.45), (2.76, 0.45, 0.9), (5.40, 0.22, 1.6), (8.93, 0.10, 2.6))
    for i in range(int(SR * dur)):
        t = i / SR
        a = min(1.0, t / 0.004)
        s = 0.0
        for ratio, amp, dec in parts:
            f = freq * ratio
            s += amp * math.exp(-dec * t) * (math.sin(2 * math.pi * f * t) + 0.6 * math.sin(2 * math.pi * (f + 0.9) * t))
        out[start + i] += s * a * vol
    return out

# --- sound effects ---------------------------------------------------------
save("click", note(1400, 0.04, decay=60, attack=0.001))
save("select", note(700, 0.07, decay=35))
save("place", bowl(midi(81), 0.5, vol=0.6))
square = lambda ph: 1.0 if math.sin(ph) >= 0 else -1.0
save("wrong", mix(note(150, 0.28, decay=7, wave_fn=square, vol=0.6), note(158, 0.28, decay=7, wave_fn=square, vol=0.6)))
noise = [random.uniform(-1, 1) * math.exp(-28 * i / SR) * min(1, i / (0.01 * SR)) for i in range(int(SR * 0.14))]
save("erase", noise, peak=0.5)
save("hint", mix(*[note(midi(m), 0.35, decay=8, delay=0.09 * k) for k, m in enumerate([76, 83, 88])]))
save("complete", mix(*[bowl(midi(m), 1.0, vol=0.5, delay=0.09 * k) for k, m in enumerate([74, 78, 81, 86])]))
save("win", mix(*[bowl(midi(m), 2.4, vol=0.45, delay=0.16 * k) for k, m in enumerate([62, 66, 69, 74, 78, 81, 86])],
                bowl(midi(50), 3.2, vol=0.6, delay=1.12)))   # seven bowls, root to crown, then a low D
save("lose", mix(*[note(midi(m), 0.5, decay=5, delay=0.2 * k) for k, m in enumerate([67, 63, 60, 55])]))

# --- music loop: calm meditation bed (1.6.0) ---------------------------------
# A soft D drone that breathes, singing-bowl strikes and sparse chimes from the
# D major pentatonic. 32 s, seamless: every tail wraps to the start.
LOOP = 32.0
total = int(SR * LOOP)
buf = [0.0] * total
def add_wrapped(track, start):
    for i, v in enumerate(track):
        buf[(start + i) % total] += v          # tail wraps to the start -> seamless loop
for m, vol in ((38, 0.10), (45, 0.07), (50, 0.05)):   # D2, A2, D3
    f = round(midi(m) * LOOP) / LOOP                  # whole cycles per loop: no click at the seam
    for i in range(total):
        t = i / SR
        breathe = 0.75 + 0.25 * math.sin(2 * math.pi * t / LOOP * 2)   # two breaths per loop
        buf[i] += (math.sin(2 * math.pi * f * t) + 0.15 * math.sin(4 * math.pi * f * t)) * vol * breathe
for at, m in ((0.0, 62), (8.0, 69), (16.0, 66), (24.0, 69)):      # D4, A4, F#4, A4
    add_wrapped(bowl(midi(m), 9.0, vol=0.30), int(SR * at))
rng = random.Random(108)
pent = [74, 76, 78, 81, 83, 86]                                    # D5 E5 F#5 A5 B5 D6
for k in range(10):
    at = 1.5 + k * 3.1 + rng.uniform(-0.6, 0.6)
    add_wrapped(note(midi(rng.choice(pent)), 3.5, vol=0.07, decay=1.2, attack=0.02,
                     wave_fn=lambda ph: math.sin(ph) + 0.2 * math.sin(3 * ph)), int(SR * at))
save("music", buf, peak=0.6)
print("wrote audio to", os.path.abspath(OUT))
