#!/usr/bin/env python3
"""Synthesizes the original sound set for BLACK WATER (all sounds in-house, CC0).

Run: python3 tools/gen_audio.py
Writes WAVs to a scratch folder, converts to OGG Vorbis with ffmpeg, and places
them in assets/audio/<category>/<name>.ogg.  Everything is deterministic (seeded).
"""
import os, subprocess, sys, tempfile, wave
from pathlib import Path

import numpy as np

SR = 32000
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "audio"
TMP = Path(tempfile.mkdtemp(prefix="bwaudio-"))
rng = np.random.default_rng(1234)


def noise(n, color=0.0):
    x = rng.standard_normal(n).astype(np.float32)
    if color > 0:  # pink-ish: blend with running average
        k = max(1, int(color))
        kern = np.ones(k, dtype=np.float32) / k
        x = np.convolve(x, kern, mode="same").astype(np.float32) * np.sqrt(k)
    return x


def lowpass(x, cutoff, sr=SR):
    a = np.exp(-2 * np.pi * cutoff / sr)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = a * acc + (1 - a) * x[i]
        y[i] = acc
    return y


def lowpass_fast(x, cutoff, sr=SR):
    """One pole low-pass via cumulative filter (fast, vectorised with blocks)."""
    a = float(np.exp(-2 * np.pi * cutoff / sr))
    y = np.empty_like(x)
    acc = 0.0
    # simple loop is fine for our lengths (<2M samples) in numpy-less nested loops is slow;
    # use scipy-free recursive filter through np.frompyfunc alternative: use lfilter-like trick
    b = 1 - a
    # block-based recurrence: y[n] = a*y[n-1] + b*x[n]
    # approximate by using cumulative sum on scaled blocks of 64 samples
    block = 64
    n = len(x)
    for start in range(0, n, block):
        end = min(start + block, n)
        seg = x[start:end]
        # exact 1-pole within block
        for i in range(len(seg)):
            acc = a * acc + b * seg[i]
            y[start + i] = acc
    return y


def highpass(x, cutoff, sr=SR):
    return x - lowpass(x, cutoff, sr)


def bandpass(x, lo, hi, sr=SR):
    return lowpass(highpass(x, lo, sr), hi, sr)


def env_adsr(n, a, d, s, r, sr=SR):
    a_n, d_n, r_n = int(a * sr), int(d * sr), int(r * sr)
    s_n = max(0, n - a_n - d_n - r_n)
    parts = []
    if a_n:
        parts.append(np.linspace(0, 1, a_n, endpoint=False))
    if d_n:
        parts.append(np.linspace(1, s, d_n, endpoint=False))
    if s_n:
        parts.append(np.full(s_n, s))
    if r_n:
        parts.append(np.linspace(s, 0, r_n))
    e = np.concatenate(parts)[:n]
    if len(e) < n:
        e = np.concatenate([e, np.zeros(n - len(e))])
    return e.astype(np.float32)


def exp_decay(n, tau, sr=SR):
    return np.exp(-np.arange(n, dtype=np.float32) / (tau * sr))


def reverb(x, seconds=1.5, mix=0.35, sr=SR, decay=0.55):
    x = np.asarray(x, dtype=np.float32)
    n = int(seconds * sr)
    ir = rng.standard_normal(n).astype(np.float32) * np.power(decay, np.arange(n) / sr * 8.0)
    ir[: int(0.01 * sr)] *= np.linspace(0, 1, int(0.01 * sr))
    total = len(x) + n - 1
    wet = np.fft.irfft(np.fft.rfft(x, total) * np.fft.rfft(ir, total), total)[: len(x) + n // 2].astype(np.float32)
    wet = wet / (np.max(np.abs(wet)) + 1e-9) * np.max(np.abs(x) + 1e-9)
    out = np.zeros(len(wet), dtype=np.float32)
    out[: len(x)] += x * (1 - mix)
    out[: len(wet)] += wet * mix
    return out.astype(np.float32)


def loopify(x, cross=0.5, sr=SR):
    """Make a clip loop seamlessly by crossfading the tail into the head."""
    c = int(cross * sr)
    if len(x) <= 2 * c:
        return x
    head = x[:c] * np.linspace(0, 1, c)
    tail = x[-c:] * np.linspace(1, 0, c)
    mid = x[c:-c]
    return np.concatenate([head + tail, mid]).astype(np.float32)


def norm(x, peak=0.85):
    m = np.max(np.abs(x)) + 1e-9
    return (x / m * peak).astype(np.float32)


def stereo(l, r):
    n = max(len(l), len(r))
    out = np.zeros((n, 2), dtype=np.float32)
    out[: len(l), 0] = l
    out[: len(r), 1] = r
    return out


def save(name, data, peak=0.85, category=""):
    data = norm(np.asarray(data, dtype=np.float32), peak)
    d = TMP / category
    d.mkdir(parents=True, exist_ok=True)
    wav_path = d / (name + ".wav")
    if data.ndim == 2:
        ch = data.shape[1]
        pcm = (np.clip(data, -1, 1) * 32767).astype(np.int16)
        with wave.open(str(wav_path), "wb") as w:
            w.setnchannels(ch)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
    else:
        pcm = (np.clip(data, -1, 1) * 32767).astype(np.int16)
        with wave.open(str(wav_path), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
    out_dir = OUT / category
    out_dir.mkdir(parents=True, exist_ok=True)
    ogg_path = out_dir / (name + ".ogg")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav_path), "-c:a", "libvorbis", "-q:a", "4", str(ogg_path)],
        check=True,
    )
    print("wrote", ogg_path.relative_to(ROOT), f"({ogg_path.stat().st_size // 1024} KB)")


# ---------------------------------------------------------------- ambience

def wind(duration=42.0):
    n = int(duration * SR)
    t = np.arange(n) / SR

    def chan(seed):
        local = np.random.default_rng(seed)
        x = local.standard_normal(n).astype(np.float32)
        # moving low-pass by blending a low and a slightly higher band
        lo = lowpass_fast(x, 180)
        mid = lowpass_fast(x, 520)
        hi = bandpass(x, 900, 1900)
        g1 = 0.55 + 0.45 * np.sin(2 * np.pi * 0.031 * t + 0.0 * seed)
        g2 = 0.35 + 0.35 * np.sin(2 * np.pi * 0.017 * t + 1.3 * seed)
        g3 = 0.10 + 0.10 * np.sin(2 * np.pi * 0.047 * t + 2.1 * seed)
        y = lo * g1 * 1.0 + mid * g2 * 0.45 + hi * g3 * 0.20
        # slow gust swells
        gust = 0.7 + 0.3 * np.sin(2 * np.pi * 0.011 * t + 0.7 * seed) * np.sin(2 * np.pi * 0.025 * t + 0.3 * seed)
        return (y * gust).astype(np.float32)

    l, r = chan(11), chan(12)
    st = stereo(loopify(l, 2.0), loopify(r, 2.0))
    save("wind_desert", st, 0.75, "ambience")


def crickets(duration=40.0):
    n = int(duration * SR)
    t = np.arange(n) / SR
    base = wind(duration)[0] if False else None
    local = np.random.default_rng(77)
    # low night air
    air = lowpass_fast(local.standard_normal(n).astype(np.float32), 120) * 0.35
    # cricket clusters: 4.2 kHz pulsed
    cr = np.zeros(n, dtype=np.float32)
    for freq, period, phase in [(4300, 9.0, 0.0), (4700, 11.0, 1.7), (3900, 13.0, 0.6)]:
        gate = (np.sin(2 * np.pi * t / period + phase) > 0.25).astype(np.float32)
        pulse = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * freq * t))
        pulse = lowpass_fast(pulse, 1600) * 1.6
        cr += pulse * gate * 0.06
    return loopify((air + cr).astype(np.float32), 1.5)


def room_tone(duration=20.0):
    n = int(duration * SR)
    x = lowpass_fast(noise(n), 90)
    x += lowpass_fast(noise(n), 300) * 0.15
    return loopify(x, 1.0)


def bathhouse(duration=32.0):
    n = int(duration * SR)
    t = np.arange(n) / SR
    hum = 0.10 * np.sin(2 * np.pi * 55 * t) + 0.05 * np.sin(2 * np.pi * 110 * t + 0.4)
    wash = lowpass_fast(noise(n), 260) * 0.5
    wash *= 0.7 + 0.3 * np.sin(2 * np.pi * 0.07 * t)
    x = hum + wash
    # distant drips
    for i in range(14):
        at = int(local_rng(100 + i).uniform(0.5, duration - 1.0) * SR)
        d = drip(local_rng(200 + i), 0.7)
        x[at : at + len(d)] += d[: max(0, min(len(d), n - at))] * 0.35
    x = reverb(x, 2.2, 0.55)
    return loopify(x, 1.0)


def local_rng(seed):
    return np.random.default_rng(seed)


def drip(rg, amp=1.0):
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    f = 1050 * np.exp(-t * 6.0) + 620
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) * np.exp(-t * 22.0) * amp
    x += rg.standard_normal(n).astype(np.float32) * np.exp(-t * 60.0) * 0.1 * amp
    return x.astype(np.float32)


def cave(duration=30.0):
    n = int(duration * SR)
    t = np.arange(n) / SR
    rumble = lowpass_fast(noise(n), 70) * 1.2
    rumble += lowpass_fast(noise(n), 210) * 0.35 * (0.7 + 0.3 * np.sin(2 * np.pi * 0.05 * t))
    echo = np.zeros(n, dtype=np.float32)
    for i in range(10):
        at = int(local_rng(300 + i).uniform(0.5, duration - 1.5) * SR)
        d = drip(local_rng(400 + i), 0.6)
        echo[at : at + len(d)] += d[: max(0, min(len(d), n - at))] * 0.45
    e = reverb(echo, 2.8, 0.75)
    x = np.zeros(max(n, len(e)), dtype=np.float32)
    x[:n] += rumble
    x[: len(e)] += e
    return loopify(x[:n], 1.0)


def black_water(duration=32.0):
    n = int(duration * SR)
    t = np.arange(n) / SR
    sub = 0.55 * np.sin(2 * np.pi * 41 * t) + 0.30 * np.sin(2 * np.pi * 41.6 * t + 0.3)
    sub += 0.22 * np.sin(2 * np.pi * 61.7 * t) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.03 * t))
    breath = lowpass_fast(noise(n), 160) * 0.7 * (0.55 + 0.45 * np.sin(2 * np.pi * 0.021 * t + 0.5))
    high = bandpass(noise(n), 1800, 4200) * 0.03 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.013 * t))
    x = sub + breath + high
    return loopify(x.astype(np.float32), 2.0)


# ---------------------------------------------------------------- footsteps

def step(kind, seed, dur=0.26):
    rg = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = rg.standard_normal(n).astype(np.float32)
    if kind == "earth":
        y = lowpass(x, 700) * np.exp(-t * 34) + lowpass(x, 180) * np.exp(-t * 20) * 1.6
        y += 0.15 * rg.standard_normal(n).astype(np.float32) * np.exp(-t * 90)
    elif kind == "stone":
        y = bandpass(x, 320, 1600) * np.exp(-t * 46) + 0.5 * lowpass(x, 200) * np.exp(-t * 30)
        y += 0.15 * np.sin(2 * np.pi * 1900 * t) * np.exp(-t * 70)
    else:  # wood
        y = bandpass(x, 90, 680) * np.exp(-t * 26) + 0.3 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 40)
        y += 0.2 * bandpass(x, 800, 2200) * np.exp(-t * 60)
    y[: int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
    return y.astype(np.float32)


# ---------------------------------------------------------------- doors & objects

def creak(dur=1.1, seed=5):
    rg = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    # pulsed friction: narrow band noise, amplitude and pitch wobble
    x = rg.standard_normal(n).astype(np.float32)
    y = np.zeros(n, dtype=np.float32)
    acc = 0.0
    for i in range(n):
        f0 = 220 + 260 * t[i] / dur + 40 * np.sin(2 * np.pi * 9.0 * t[i])
        a = np.exp(-2 * np.pi * (f0 * 1.25) / SR)
        acc = a * acc + (1 - a) * x[i]
        y[i] = acc
    y2 = np.zeros(n, dtype=np.float32)
    # crude resonant boost of a narrow band by ring modulation of the filtered noise
    y2 = y * (0.5 + 0.5 * np.sin(2 * np.pi * 60 * t + 0.5)) + y * 0.6 * np.sin(2 * np.pi * (95 + 30 * t) * t)
    gate = 0.55 + 0.45 * np.sin(2 * np.pi * (5.5 + 3 * t) * t)
    e = np.clip(np.minimum(t / 0.12, 1.0), 0, 1) * np.clip((dur - t) / 0.25, 0, 1)
    y = y2 * gate * e
    return reverb(y, 0.9, 0.25).astype(np.float32)


def thud(seed=8):
    rg = np.random.default_rng(seed)
    n = int(0.8 * SR)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * (62 + 20 * np.exp(-t * 30)) * t) * np.exp(-t * 12) * 1.4
    click = lowpass(rg.standard_normal(n).astype(np.float32), 1800) * np.exp(-t * 85) * 0.9
    latch = np.zeros(n, dtype=np.float32)
    at = int(0.06 * SR)
    latch[at : at + int(0.03 * SR)] += np.sin(2 * np.pi * 2200 * t[: int(0.03 * SR)]) * np.exp(-t[: int(0.03 * SR)] * 130) * 0.7
    return reverb((body + click + latch).astype(np.float32), 0.8, 0.22)


def dry_click(freq=2100, dur=0.06, seed=0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * freq * t) * np.exp(-t * 90) + noise(n) * np.exp(-t * 160) * 0.4
    return x.astype(np.float32)


def key_turn():
    a = dry_click(1800, 0.05)
    b = dry_click(1200, 0.09)
    c = dry_click(900, 0.12)
    out = np.zeros(int(0.7 * SR), dtype=np.float32)
    out[0 : len(a)] += a
    out[int(0.18 * SR) : int(0.18 * SR) + len(b)] += b * 0.9
    out[int(0.3 * SR) : int(0.3 * SR) + len(c)] += c * 0.8
    return reverb(out, 0.5, 0.2)


# ---------------------------------------------------------------- water

def water_loop(dur=16.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = noise(n)
    flow = bandpass(x, 700, 2600) * (0.55 + 0.45 * np.sin(2 * np.pi * 0.21 * t + 0.4) * np.sin(2 * np.pi * 0.07 * t))
    flow += lowpass(x, 300) * 0.5
    bubbles = np.zeros(n, dtype=np.float32)
    for i in range(140):
        at = int(rng.uniform(0.0, dur - 0.2) * SR)
        f = rng.uniform(140, 460)
        f2 = f * rng.uniform(1.6, 2.3)
        m = int(rng.uniform(0.02, 0.07) * SR)
        tt = np.arange(m) / SR
        b = np.sin(2 * np.pi * (f + (f2 - f) * tt / tt[-1]) * tt) * np.sin(np.pi * tt / tt[-1]) ** 2
        bubbles[at : at + m] += b * rng.uniform(0.25, 0.7)
    out = flow + bubbles * 0.6
    return loopify(out.astype(np.float32), 0.8)


def splash(dur=1.1, seed=4):
    rg = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = rg.standard_normal(n).astype(np.float32)
    y = bandpass(x, 500, 5000) * np.exp(-t * 5.5) * (0.5 + 0.5 * np.sin(2 * np.pi * 22 * t))
    y += lowpass(x, 200) * np.exp(-t * 9) * 1.2
    bubbles = np.zeros(n, dtype=np.float32)
    for i in range(40):
        at = int(rg.uniform(0, dur - 0.15) * SR)
        f = rg.uniform(250, 900)
        m = int(rg.uniform(0.015, 0.04) * SR)
        tt = np.arange(m) / SR
        bubbles[at : at + m] += np.sin(2 * np.pi * f * tt) * np.exp(-tt * 70) * rg.uniform(0.2, 0.6)
    return (y + bubbles).astype(np.float32)


def valve():
    dur = 1.9
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = noise(n)
    y = bandpass(x, 1200, 3200)
    wobble = 0.4 + 0.6 * np.abs(np.sin(2 * np.pi * (2.0 + 1.2 * t) * t))
    squeal = np.sin(2 * np.pi * (940 + 180 * np.sin(2 * np.pi * 1.1 * t)) * t) * 0.35
    y = (y + squeal) * wobble
    e = np.clip(t / 0.15, 0, 1) * np.clip((dur - t) / 0.3, 0, 1)
    return reverb((y * e).astype(np.float32), 1.0, 0.3)


def stone_slide():
    dur = 1.6
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = noise(n)
    y = lowpass(x, 420) * 1.3 + bandpass(x, 380, 900) * 0.5
    e = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 0.8
    return reverb((y * e).astype(np.float32), 1.2, 0.3)


# ---------------------------------------------------------------- supernatural

def cry(dur=2.6, base=420.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    pitch = base * (1.0 + 0.18 * np.sin(np.pi * t / dur) + 0.035 * np.sin(2 * np.pi * 5.5 * t))
    ph = 2 * np.pi * np.cumsum(pitch) / SR
    v = np.sin(ph) * 0.7 + np.sin(2 * ph) * 0.18 + np.sin(3 * ph) * 0.08
    v += bandpass(noise(n), 700, 2600) * 0.12
    e = np.clip(t / 0.25, 0, 1) * np.clip((dur - t) / 0.6, 0, 1)
    e *= 0.75 + 0.25 * np.sin(2 * np.pi * 4.0 * t)
    return reverb((v * e).astype(np.float32), 3.2, 0.7, decay=0.6)


def whisper(dur=2.4, seed=9):
    rg = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = rg.standard_normal(n).astype(np.float32)
    y = bandpass(x, 1400, 3800)
    # syllable gate
    gate = np.zeros(n, dtype=np.float32)
    pos = 0
    while pos < n:
        ln = int(rg.uniform(0.05, 0.16) * SR)
        gap = int(rg.uniform(0.03, 0.12) * SR)
        gate[pos : min(n, pos + ln)] = 1.0
        pos += ln + gap
    gate = lowpass_fast(gate, 25)
    e = np.clip(t / 0.2, 0, 1) * np.clip((dur - t) / 0.4, 0, 1)
    return reverb((y * gate * e).astype(np.float32), 1.8, 0.45)


def wail(dur=3.2):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = 520 + 70 * np.sin(2 * np.pi * 1.1 * t) - 60 * t
    ph = 2 * np.pi * np.cumsum(f) / SR
    v = np.sin(ph) * (np.sin(np.pi * t / dur) ** 2)
    v += np.sin(2 * ph) * 0.2 * (np.sin(np.pi * t / dur) ** 2)
    return reverb(v.astype(np.float32), 2.6, 0.55)


def breath(dur=1.8, seed=13):
    rg = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = rg.standard_normal(n).astype(np.float32)
    y = bandpass(x, 500, 1500)
    e = np.sin(np.pi * t / dur) ** 1.4
    return (y * e).astype(np.float32)


def heartbeat(dur=6.0):
    n = int(dur * SR)
    out = np.zeros(n, dtype=np.float32)
    period = 1.0
    k = 0
    while k * period + 0.6 < dur:
        for off, amp in [(0.0, 1.0), (0.22, 0.7)]:
            at = int((k * period + off) * SR)
            m = int(0.3 * SR)
            tt = np.arange(m) / SR
            f = 46 + 18 * np.exp(-tt * 30)
            th = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * 14) * amp
            out[at : at + m] += th
        k += 1
    return loopify(out, 0.2)


def stinger():
    dur = 1.4
    n = int(dur * SR)
    t = np.arange(n) / SR
    cl = np.zeros(n, dtype=np.float32)
    for f in [220, 233, 311, 466, 622, 830]:
        cl += np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * (0.5 + 0.5 * np.sin(2 * np.pi * 7.3 * t))
    cl = cl * np.exp(-t * 4.2)
    ns = bandpass(noise(n), 400, 5000) * np.exp(-t * 7.0) * 1.4
    return reverb((cl * 0.3 + ns).astype(np.float32), 1.2, 0.35)


def jumpscare_demon(dur=3.1):
    """A proper demonic jumpscare: sub-bass impact, a distorted falling roar with
    throat roughness, an FM screech and a short reverse swell into the hit."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # 1) sub-bass impact
    f_sub = 26.0 + 82.0 * np.exp(-t * 8.0)
    sub = np.sin(2 * np.pi * np.cumsum(f_sub) / SR) * np.exp(-t * 2.6) * 1.5
    # 2) distorted demonic roar: falling pitch with rough amplitude modulation
    f0 = 196.0 * np.exp(-t * 0.6) + 54.0
    f0 = f0 * (1.0 + 0.05 * np.sin(2 * np.pi * 6.3 * t) + 0.025 * np.sin(2 * np.pi * 17.0 * t))
    ph = 2 * np.pi * np.cumsum(f0) / SR
    saw = np.zeros(n, dtype=np.float32)
    for k in range(1, 26):
        saw += np.sin(k * ph + 0.31 * k) / k
    growl = np.tanh(saw * 2.8) * 0.5
    rough = 0.5 + 0.5 * np.sin(2 * np.pi * (31.0 + 10.0 * np.sin(2 * np.pi * 1.7 * t)) * t)
    growl = (growl * rough).astype(np.float32)
    # throat formants
    voice = bandpass(growl, 150, 900) * 1.7 + bandpass(growl, 900, 2400) * 1.0 + bandpass(growl, 2400, 4200) * 0.45
    # 3) high FM screech + tearing noise
    f_sc = 1420.0 * np.exp(-t * 0.95) + 300.0
    fm = np.sin(2 * np.pi * np.cumsum(f_sc) / SR + 3.6 * np.sin(2 * np.pi * 207.0 * t))
    screech = fm * np.exp(-t * 2.0) * 0.45
    screech += bandpass(noise(n), 2400, 7200) * np.exp(-t * 4.6) * 0.85
    # 4) breathy burst at the onset
    burst = bandpass(noise(n), 280, 3800) * np.exp(-t * 15.0) * 1.7
    body = growl * 0.9 + voice * 0.95 + screech * 0.8 + sub + burst
    env = np.clip(t / 0.012, 0, 1) * (0.5 + 0.5 * np.exp(-t * 1.25))
    body = (body * env).astype(np.float32)
    # 5) short reverse swell that leads into the hit
    pre_n = int(0.3 * SR)
    pre = bandpass(noise(pre_n), 180, 2000) * (np.linspace(0, 1, pre_n) ** 2.6) * 1.1
    out = np.concatenate([pre.astype(np.float32), body])
    out = reverb(out, 2.8, 0.42, decay=0.6)
    return (np.tanh(out * 1.6) * 0.96).astype(np.float32)


# ---------------------------------------------------------------- objects & UI

def paper(dur=0.55, seed=21):
    rg = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = bandpass(rg.standard_normal(n).astype(np.float32), 1300, 6000)
    cr = np.abs(rg.standard_normal(n).astype(np.float32)) ** 2
    cr = lowpass_fast(cr, 40)
    e = np.clip(t / 0.05, 0, 1) * np.clip((dur - t) / 0.2, 0, 1)
    return (x * cr * e).astype(np.float32)


def book_open():
    dur = 0.9
    n = int(dur * SR)
    out = np.zeros(n, dtype=np.float32)
    a = paper(0.35, 31)
    out[: len(a)] += a * 0.9
    at = int(0.38 * SR)
    b = lowpass(noise(int(0.25 * SR)), 500) * np.exp(-np.arange(int(0.25 * SR)) / SR * 12)
    out[at : at + len(b)] += b * 1.2
    return reverb(out, 0.4, 0.15)


def pickup():
    out = np.zeros(int(0.35 * SR), dtype=np.float32)
    c = dry_click(1500, 0.05)
    out[: len(c)] += c
    p = paper(0.2, 41)
    out[int(0.06 * SR) : int(0.06 * SR) + len(p)] += p * 0.8
    return out


def jar_move():
    dur = 0.7
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = noise(n)
    y = bandpass(x, 320, 1000) * (0.3 + 0.7 * np.abs(np.sin(2 * np.pi * 6 * t)))
    y += np.sin(2 * np.pi * 180 * t) * 0.2 * np.exp(-t * 10)
    e = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 0.6
    return reverb((y * e).astype(np.float32), 0.5, 0.25)


def ui_blip(freq=820, dur=0.07, soft=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    return (np.sin(2 * np.pi * freq * t) * np.exp(-t * 55) * soft).astype(np.float32)


# ---------------------------------------------------------------- music

def pad_chord(freqs, dur, amp=1.0, detune=0.004, seed=0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    rg = np.random.default_rng(seed)
    y = np.zeros(n, dtype=np.float32)
    for f in freqs:
        for k, a in [(1, 1.0), (2, 0.35), (3, 0.16), (4, 0.08), (5, 0.04)]:
            for d in (-detune, 0.0, detune):
                ph = rg.uniform(0, 2 * np.pi)
                y += a * np.sin(2 * np.pi * f * k * (1 + d) * t + ph) / 3.0
    e = np.clip(t / (dur * 0.35), 0, 1) * np.clip((dur - t) / (dur * 0.45), 0, 1)
    e = e ** 1.6
    return (y * e * amp).astype(np.float32)


def bell(freq, dur=5.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = (
        np.sin(2 * np.pi * freq * t) * np.exp(-t * 1.1)
        + 0.45 * np.sin(2 * np.pi * freq * 2.02 * t) * np.exp(-t * 1.9)
        + 0.25 * np.sin(2 * np.pi * freq * 2.74 * t) * np.exp(-t * 2.8)
        + 0.12 * np.sin(2 * np.pi * freq * 4.1 * t) * np.exp(-t * 4.0)
    )
    y[: int(0.006 * SR)] *= np.linspace(0, 1, int(0.006 * SR))
    return y.astype(np.float32)


def menu_theme():
    # A slow, dark modal ambient piece: D pedal, minor moves, sparse bell-like notes.
    total = 72.0
    n = int(total * SR)
    out = np.zeros(n, dtype=np.float32)
    chords = [
        ([73.42, 146.83, 220.0, 261.63, 349.23], 12.0),  # Dm
        ([58.27, 116.54, 174.61, 233.08, 293.66], 12.0),  # Bb
        ([65.41, 130.81, 196.0, 261.63, 329.63], 12.0),  # C
        ([55.0, 110.0, 164.81, 220.0, 277.18], 12.0),  # Am-ish (A C#-less)
        ([73.42, 146.83, 233.08, 293.66, 349.23], 12.0),  # Dm(add)
        ([87.31, 174.61, 220.0, 261.63, 392.0], 12.0),  # F
    ]
    pos = 0.0
    for i, (ch, dur) in enumerate(chords):
        c = pad_chord(ch, dur + 4.0, 0.5, seed=i)
        at = int(pos * SR)
        end = min(n, at + len(c))
        out[at:end] += c[: end - at] * 0.55
        pos += 12.0
    # bell motif
    motif = [(2.0, 587.33), (7.5, 440.0), (14.0, 523.25), (20.5, 698.46), (27.0, 587.33),
             (34.0, 392.0), (40.0, 523.25), (47.0, 440.0), (53.5, 587.33), (60.0, 349.23), (65.0, 440.0)]
    for at, f in motif:
        b = bell(f, 6.0)
        idx = int(at * SR)
        end = min(n, idx + len(b))
        out[idx:end] += b[: end - idx] * 0.16
    out = reverb(out, 4.0, 0.35, decay=0.62)
    return loopify(out[:n], 3.0)


def ending_theme():
    total = 44.0
    n = int(total * SR)
    out = np.zeros(n, dtype=np.float32)
    chords = [
        ([73.42, 146.83, 220.0, 261.63, 329.63], 11.0),
        ([65.41, 130.81, 196.0, 261.63, 329.63], 11.0),
        ([58.27, 116.54, 174.61, 233.08, 293.66], 11.0),
        ([73.42, 146.83, 220.0, 293.66, 349.23], 11.0),
    ]
    pos = 0.0
    for i, (ch, dur) in enumerate(chords):
        c = pad_chord(ch, dur + 3.0, 0.55, seed=50 + i)
        at = int(pos * SR)
        end = min(n, at + len(c))
        out[at:end] += c[: end - at] * 0.6
        pos += 11.0
    for at, f in [(3.0, 587.33), (9.5, 440.0), (17.0, 523.25), (25.0, 392.0), (33.0, 587.33), (39.0, 349.23)]:
        b = bell(f, 6.5)
        idx = int(at * SR)
        end = min(n, idx + len(b))
        out[idx:end] += b[: end - idx] * 0.2
    out = reverb(out, 4.0, 0.4, decay=0.6)
    return loopify(out[:n], 3.0)




def bell(dur=7.0, f0=174.0, seed=3):
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n, dtype=np.float32)
    for ratio, amp, dec in [(1.0, 1.0, 0.55), (2.0, 0.45, 0.8), (2.76, 0.33, 1.1), (4.1, 0.22, 1.8), (5.4, 0.15, 2.4), (8.93, 0.08, 3.6)]:
        y += amp * np.sin(2 * np.pi * f0 * ratio * t + seed) * np.exp(-t * dec)
    y[: int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
    return reverb(y.astype(np.float32), 4.5, 0.5)


def gust(dur=5.5, seed=41):
    rg = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = rg.standard_normal(n).astype(np.float32)
    w = lowpass_fast(x, 260) * 1.4 + lowpass_fast(x, 700) * 0.5 * np.sin(np.pi * t / dur)
    e = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 2.2
    return loopify((w * e).astype(np.float32), 0.3)


def knock(seed=19):
    out = np.zeros(int(1.8 * SR), dtype=np.float32)
    rg = np.random.default_rng(seed)
    for k, at in enumerate([0.0, 0.28, 0.52]):
        n = int(0.22 * SR)
        t = np.arange(n) / SR
        f = 95 + 30 * np.exp(-t * 40)
        th = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 26)
        th += rg.standard_normal(n).astype(np.float32) * np.exp(-t * 90) * 0.25
        i = int(at * SR)
        out[i : i + n] += th * (1.0 - k * 0.15)
    return reverb(out, 1.6, 0.4)


def creak_wood(dur=1.4, seed=23):
    rg = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = rg.standard_normal(n).astype(np.float32)
    y = np.zeros(n, dtype=np.float32)
    acc = 0.0
    for i in range(n):
        f0 = 95 + 60 * t[i] / dur + 14 * np.sin(2 * np.pi * 3.0 * t[i])
        a = np.exp(-2 * np.pi * f0 / SR)
        acc = a * acc + (1 - a) * x[i]
        y[i] = acc
    e = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.2
    return reverb((y * e * (0.6 + 0.4 * np.sin(2 * np.pi * 4.0 * t))).astype(np.float32), 1.0, 0.3)


def whisper_crowd(dur=3.0):
    out = np.zeros(int((dur + 1.5) * SR), dtype=np.float32)
    for k in range(3):
        w = whisper(dur * 0.7, seed=70 + k)
        at = int(k * 0.5 * SR)
        out[at : at + len(w)] += w[: len(out) - at] * (0.5 - k * 0.1)
    return out


def main():
    only = sys.argv[1] if len(sys.argv) > 1 else "all"
    if only in ("all", "music"):
        save("menu_theme", menu_theme(), 0.85, "music")
        save("ending_theme", ending_theme(), 0.85, "music")
    if only == "music":
        print("done")
        return
    if only in ("extra", "demon"):
        save("jumpscare_demon", jumpscare_demon(), 0.97, "supernatural")
        if only == "demon":
            print("done")
            return
    if only == "extra":
        save("bell", bell(), 0.8, "supernatural")
        save("gust", gust(), 0.7, "supernatural")
        save("knock", knock(), 0.8, "supernatural")
        save("creak_wood", creak_wood(), 0.6, "supernatural")
        save("whisper_crowd", whisper_crowd(), 0.6, "supernatural")
        print("done")
        return
    wind()
    save("village_night", crickets(40.0), 0.7, "ambience")
    save("room_tone", room_tone(), 0.5, "ambience")
    save("bathhouse", bathhouse(), 0.6, "ambience")
    save("qanat_underground", cave(), 0.6, "ambience")
    save("black_water", black_water(), 0.7, "ambience")

    for i in range(4):
        save(f"step_earth_{i+1}", step("earth", 1000 + i), 0.7, "footsteps")
        save(f"step_stone_{i+1}", step("stone", 1100 + i), 0.7, "footsteps")
        save(f"step_wood_{i+1}", step("wood", 1200 + i), 0.7, "footsteps")

    save("door_open", creak(1.1), 0.8, "doors")
    save("door_close", thud(), 0.85, "doors")
    save("door_locked", np.concatenate([dry_click(900, 0.06), dry_click(700, 0.06) * 0.8, dry_click(1100, 0.05) * 0.6]), 0.8, "doors")
    save("key_turn", key_turn(), 0.8, "doors")

    save("water_channel_loop", water_loop(16.0), 0.7, "water")
    save("water_drip", drip(rng, 1.0), 0.8, "water")
    save("water_splash", splash(), 0.8, "water")
    save("valve_turn", valve(), 0.8, "water")
    save("stone_slide", stone_slide(), 0.8, "water")

    save("cry_child_distant", cry(), 0.8, "supernatural")
    save("whisper", whisper(), 0.65, "supernatural")
    save("wail", wail(), 0.8, "supernatural")
    save("breath", breath(), 0.6, "supernatural")
    save("heartbeat_loop", heartbeat(), 0.8, "supernatural")
    save("jumpscare_stinger", stinger(), 0.85, "supernatural")
    save("jumpscare_demon", jumpscare_demon(), 0.97, "supernatural")

    save("paper", paper(), 0.7, "objects")
    save("book_open", book_open(), 0.75, "objects")
    save("pickup", pickup(), 0.75, "objects")
    save("tape_click", np.concatenate([dry_click(2100, 0.06), np.zeros(int(0.08 * SR), dtype=np.float32), dry_click(1500, 0.08) * 0.8]), 0.75, "objects")
    save("jar_move", jar_move(), 0.8, "objects")

    save("ui_hover", ui_blip(980, 0.05, 0.5), 0.5, "ui")
    save("ui_click", ui_blip(640, 0.09, 1.0), 0.6, "ui")
    save("ui_open", np.concatenate([ui_blip(520, 0.09), ui_blip(780, 0.12) * 0.7]), 0.55, "ui")

    print("done")


if __name__ == "__main__":
    main()
