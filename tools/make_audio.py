"""P6-08: synthesize the slice's placeholder-quality-but-real audio set, deterministically.

    python3 tools/make_audio.py            # writes assets/audio/sfx/*.wav and assets/audio/music/*.ogg

Everything is made from oscillators, envelopes and filtered noise (numpy only, plus ffmpeg for Ogg),
so it can be regenerated and tweaked from code. Josh can replace any file with a recorded one of the
same name; the game only cares about file names.
"""
import os, subprocess, wave
import numpy as np

SR = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(1234)


# --- building blocks ------------------------------------------------------------------------

def t_axis(sec):
    return np.arange(int(sec * SR)) / SR


def sine(f, sec, phase=0.0):
    t = t_axis(sec)
    return np.sin(2 * np.pi * np.asarray(f) * t + phase) if np.isscalar(f) else np.sin(2 * np.pi * np.cumsum(f) / SR)


def sweep(f0, f1, sec):
    f = np.linspace(f0, f1, int(sec * SR))
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def tri(f, sec):
    t = t_axis(sec)
    return 2 * np.abs(2 * ((t * f) % 1) - 1) - 1


def saw(f, sec, harmonics=8):
    t = t_axis(sec)
    out = np.zeros_like(t)
    for k in range(1, harmonics + 1):
        if f * k > SR / 2:
            break
        out += np.sin(2 * np.pi * f * k * t) / k
    return out * 0.6


def square(f, sec, harmonics=7):
    t = t_axis(sec)
    out = np.zeros_like(t)
    for k in range(1, harmonics * 2, 2):
        if f * k > SR / 2:
            break
        out += np.sin(2 * np.pi * f * k * t) / k
    return out * 0.8


def noise(sec):
    return rng.uniform(-1, 1, int(sec * SR))


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def bandpass(x, lo, hi):
    return lowpass(highpass(x, lo), hi)


def adsr(n, a=0.005, d=0.05, s=0.6, r=0.1, hold=None):
    """Envelope n samples long: attack, decay to sustain, hold, release."""
    a, d, r = int(a * SR), int(d * SR), int(r * SR)
    h = max(0, n - a - d - r) if hold is None else int(hold * SR)
    env = np.concatenate([np.linspace(0, 1, max(a, 1)), np.linspace(1, s, max(d, 1)), np.full(h, s), np.linspace(s, 0, max(r, 1))])
    return np.pad(env, (0, max(0, n - len(env))))[:n]


def decay(n, rate):
    return np.exp(-np.arange(n) / SR * rate)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def at(x, sec, total):
    """Place x at time sec inside a buffer `total` seconds long."""
    out = np.zeros(int(total * SR))
    i = int(sec * SR)
    j = min(len(out), i + len(x))
    out[i:j] += x[:j - i]
    return out


def norm(x, peak=0.9):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


# --- writing --------------------------------------------------------------------------------

def write_wav(name, x, peak=0.9):
    os.makedirs(os.path.join(ROOT, "sfx"), exist_ok=True)
    x = norm(x, peak)
    fade = min(len(x), int(0.004 * SR))
    x[-fade:] *= np.linspace(1, 0, fade)
    path = os.path.join(ROOT, "sfx", name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    return path


def write_ogg(name, x, peak=0.8):
    os.makedirs(os.path.join(ROOT, "music"), exist_ok=True)
    tmp = os.path.join("/tmp", name + ".wav")
    x = norm(x, peak)
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    out = os.path.join(ROOT, "music", name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", out], check=True)
    os.remove(tmp)


# --- SFX ------------------------------------------------------------------------------------

def sfx():
    s = {}
    # Board: tack push (thunk), string twang, rubber stamp, sticky note, paper rustle.
    s["thunk"] = mix(sine(150, 0.2) * decay(int(0.2 * SR), 28), lowpass(noise(0.05), 2500) * decay(int(0.05 * SR), 70) * 0.7)
    tw = t_axis(0.7)
    pitch = 196 * (1 + 0.04 * np.exp(-tw * 20))
    s["twang"] = (saw(196, 0.7, 10) * 0.0 + np.sin(2 * np.pi * np.cumsum(pitch) / SR) + 0.4 * np.sin(4 * np.pi * np.cumsum(pitch) / SR)) * decay(int(0.7 * SR), 6) * (1 + 0.3 * np.sin(2 * np.pi * 7 * tw))
    s["stamp"] = mix(sine(80, 0.25) * decay(int(0.25 * SR), 18), lowpass(noise(0.12), 1800) * decay(int(0.12 * SR), 30) * 0.9,
                     at(lowpass(noise(0.03), 4000) * 0.3, 0.0, 0.25))
    s["note"] = bandpass(noise(0.18), 1500, 6000) * adsr(int(0.18 * SR), 0.01, 0.05, 0.4, 0.1) * 0.6
    s["paper"] = bandpass(noise(0.35), 800, 5000) * adsr(int(0.35 * SR), 0.02, 0.1, 0.5, 0.15) * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * t_axis(0.35)))
    # Printer: motor whirr with stepping clicks, ending with paper out.
    n = 1.6
    whirr = saw(110, n, 6) * 0.25 + bandpass(noise(n), 300, 2000) * 0.3
    clicks = np.zeros(int(n * SR))
    for k in np.arange(0.1, 1.3, 0.11):
        clicks += at(lowpass(noise(0.015), 5000) * 0.5, k, n)
    s["printer"] = mix(whirr * adsr(int(n * SR), 0.05, 0.1, 0.8, 0.25), clicks, at(s["paper"] * 0.7, 1.2, n))
    s["jam"] = mix(saw(70, 0.9, 12) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 9 * t_axis(0.9)))), bandpass(noise(0.9), 200, 3000) * 0.6) * adsr(int(0.9 * SR), 0.01, 0.1, 0.8, 0.2)
    # Phone: two bursts of a classic double bell.
    ring = np.zeros(int(2.0 * SR))
    for start in (0.0, 0.5):
        b = (sine(1280, 0.4) + sine(1620, 0.4) * 0.6) * np.sign(np.sin(2 * np.pi * 20 * t_axis(0.4))) * 0.4
        ring += at(b * adsr(len(b), 0.005, 0.02, 0.9, 0.03), start, 2.0)
    s["ring"] = ring
    # Fire alarm: whooping square, loopable 1 s.
    s["alarm"] = square(1, 1.0) * 0 + np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(500, 1100, SR)) / SR)) * 0.5
    s["ding"] = mix(sine(1046, 0.9) * decay(int(0.9 * SR), 5), sine(2093, 0.9) * decay(int(0.9 * SR), 9) * 0.3)
    brew = bandpass(noise(5.0), 1200, 7000) * 0.4 + lowpass(noise(5.0), 300) * 0.5
    bubbles = np.zeros(int(5.0 * SR))
    for k in rng.uniform(0.3, 4.6, 40):
        bubbles += at(sweep(300, 900, 0.05) * decay(int(0.05 * SR), 40) * 0.3, k, 5.0)
    s["brew"] = (brew + bubbles) * adsr(int(5.0 * SR), 0.4, 0.2, 0.8, 0.6)
    s["intercom"] = mix(at(sine(784, 0.35) * decay(int(0.35 * SR), 6), 0.0, 0.8), at(sine(659, 0.45) * decay(int(0.45 * SR), 5), 0.28, 0.8),
                        bandpass(noise(0.8), 500, 3000) * 0.05)
    s["rattle"] = mix(bandpass(noise(0.9), 150, 1500) * np.abs(np.sin(2 * np.pi * 11 * t_axis(0.9))) * 0.8, sine(85, 0.9) * 0.3) * adsr(int(0.9 * SR), 0.01, 0.1, 0.8, 0.3)
    s["whoosh"] = bandpass(noise(0.8), 200, 2500) * np.sin(np.pi * t_axis(0.8) / 0.8) ** 2 + sweep(400, 120, 0.8) * 0.15 * np.sin(np.pi * t_axis(0.8) / 0.8)
    # UI and the lobby loop.
    s["click"] = mix(sine(1800, 0.04) * decay(int(0.04 * SR), 120), lowpass(noise(0.02), 6000) * 0.2)
    s["vote_yes"] = mix(at(sine(660, 0.15) * decay(int(0.15 * SR), 18), 0, 0.3), at(sine(880, 0.2) * decay(int(0.2 * SR), 14), 0.09, 0.3))
    s["vote_no"] = mix(at(square(220, 0.18, 4) * decay(int(0.18 * SR), 12), 0, 0.4), at(square(185, 0.22, 4) * decay(int(0.22 * SR), 10), 0.12, 0.4)) * 0.6
    # Reveal: an orchestra-hit-ish stinger per mugshot, and a group fanfare.
    def hit(root, sec=0.9):
        notes = [root, root + 7, root + 12, root + 16]
        return sum(saw(midi(m), sec, 10) for m in notes) * decay(int(sec * SR), 4) * 0.5 + lowpass(noise(sec), 3000) * decay(int(sec * SR), 25) * 0.6
    s["stinger"] = mix(hit(48), at(sine(55, 0.6) * decay(int(0.6 * SR), 6), 0, 0.9))
    fan = np.zeros(int(2.4 * SR))
    for i, (m, st, du) in enumerate([(60, 0.0, 0.18), (64, 0.18, 0.18), (67, 0.36, 0.18), (72, 0.54, 1.6)]):
        tone = (saw(midi(m), du + 0.2, 8) * 0.6 + square(midi(m), du + 0.2, 5) * 0.4) * adsr(int((du + 0.2) * SR), 0.01, 0.05, 0.8, 0.2, hold=du - 0.06)
        fan += at(tone, st, 2.4)
    fan += at(hit(48, 1.6) * 0.8, 0.54, 2.4)
    s["fanfare"] = fan
    # Results: solved = brass "ta-daa", failed = sad trombone.
    s["solved"] = fan
    sad = np.zeros(int(3.0 * SR))
    for i, (m, st, du) in enumerate([(58, 0.0, 0.42), (57, 0.45, 0.42), (56, 0.9, 0.42), (55, 1.35, 1.4)]):
        f = midi(m) * (1 + (0.02 * np.sin(2 * np.pi * 5 * t_axis(du)) if i == 3 else 0))
        tone = saw(midi(m), du, 8) * 0.7 + sine(midi(m), du) * 0.3
        if i == 3:
            tone = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.5 + np.sin(4 * np.pi * np.cumsum(f) / SR) * 0.3 + np.sin(6 * np.pi * np.cumsum(f) / SR) * 0.2
        sad += at(lowpass(tone, 1400) * adsr(len(tone), 0.03, 0.05, 0.85, 0.15), st, 3.0)
    s["failed"] = sad
    # P9-05 side-room doors: a short hinge creak and latch, and a solid close.
    creak = (sweep(420, 300, 0.45) * 0.3 + bandpass(noise(0.45), 900, 2600) * 0.25) * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 31 * t_axis(0.45))))
    s["door_open"] = mix(at(lowpass(noise(0.03), 5000) * decay(int(0.03 * SR), 90) * 0.7, 0.0, 0.6),
                         at(creak * adsr(len(creak), 0.05, 0.1, 0.7, 0.15), 0.06, 0.6))
    s["door_close"] = mix(sine(90, 0.3) * decay(int(0.3 * SR), 16), lowpass(noise(0.12), 1500) * decay(int(0.12 * SR), 35) * 0.8,
                          at(lowpass(noise(0.025), 6000) * decay(int(0.025 * SR), 100) * 0.5, 0.05, 0.3))
    # Footstep on carpet (soft) for later use, and a tack pin for the board.
    s["step"] = lowpass(noise(0.08), 700) * decay(int(0.08 * SR), 45)
    # P18-16 the Supervisor's blinds: a run of small slat clicks. Its own noise source, so the sounds and
    # music made after it stay exactly the same.
    clicks = np.random.default_rng(18)
    ticks = []
    for i in range(14):
        n = int(0.03 * SR)
        x = bandpass(clicks.uniform(-1, 1, n), 1800, 6500) * decay(n, 130) * (0.5 + 0.5 * clicks.random())
        ticks.append(at(x, 0.022 * i + 0.006 * clicks.random(), 0.45))
    s["blinds"] = mix(*ticks)
    s.update(office_life())
    s.update(critters())
    return s


def office_life():
    """P19: the placeholder voice (one mumble per word, pitched per character) and the new interruptions.
    Its own noise source, like the blinds, so everything made before and after it stays the same."""
    r = np.random.default_rng(19)
    hiss = lambda sec: r.uniform(-1, 1, int(sec * SR))
    s = {}
    t = t_axis(0.17)
    voice = saw(150, 0.17, 24) * (1 + 0.2 * np.sin(2 * np.pi * 7 * t))
    s["mumble"] = (bandpass(voice, 280, 900) + bandpass(voice, 1000, 1500) * 0.35) * adsr(len(t), 0.02, 0.04, 0.7, 0.06)
    s["glitch"] = mix(*[at(square(f, 0.07, 6) * 0.5, 0.075 * i, 0.9) for i, f in enumerate((880, 440, 1320, 220, 660, 110))],
                      at(square(98, 0.4, 5) * decay(int(0.4 * SR), 5) * 0.8, 0.46, 0.9))
    s["power_down"] = mix(sweep(420, 28, 1.3) * decay(int(1.3 * SR), 2.2), lowpass(hiss(1.3), 900) * decay(int(1.3 * SR), 9) * 0.6,
                          at(sine(70, 0.25) * decay(int(0.25 * SR), 18), 0.0, 1.3))
    s["power_up"] = mix(sweep(60, 520, 0.8) * np.linspace(0, 1, int(0.8 * SR)) ** 2 * decay(int(0.8 * SR), 1.0) * 0.5,
                        at(lowpass(hiss(0.04), 6000) * 0.8, 0.02, 0.8), at(lowpass(hiss(0.04), 6000) * 0.6, 0.3, 0.8))
    s["splat"] = mix(lowpass(hiss(0.5), 1400) * decay(int(0.5 * SR), 11), sweep(320, 90, 0.5) * decay(int(0.5 * SR), 14) * 0.5,
                     at(sweep(700, 1300, 0.05) * decay(int(0.05 * SR), 40) * 0.3, 0.2, 0.5))
    s["slip"] = mix(sweep(500, 1500, 0.35) * adsr(int(0.35 * SR), 0.02, 0.05, 0.8, 0.1) * 0.5, at(sine(95, 0.3) * decay(int(0.3 * SR), 14), 0.4, 0.75),
                    at(lowpass(hiss(0.15), 1200) * decay(int(0.15 * SR), 30), 0.4, 0.75))
    s["mop"] = bandpass(hiss(0.4), 500, 2600) * np.abs(np.sin(2 * np.pi * 2.6 * t_axis(0.4))) * 0.7
    s["bell"] = mix(sine(2350, 1.1) * decay(int(1.1 * SR), 5), sine(4120, 1.1) * decay(int(1.1 * SR), 8) * 0.35)
    return s


def critters():
    """P19-09: the office cat and mouse. Own noise source, so every older sound stays the same."""
    r = np.random.default_rng(1909)
    s = {}
    n = int(0.55 * SR)
    pitch = np.interp(np.linspace(0, 1, n), [0, 0.25, 0.6, 1], [520, 830, 760, 430])
    wave_ = sum(np.sin(2 * np.pi * np.cumsum(pitch * k) / SR) / k ** 1.2 for k in range(1, 9))
    # The mouth opens and shuts: bright in the middle, dull at both ends.
    open_ = np.interp(np.linspace(0, 1, n), [0, 0.35, 0.7, 1], [0.05, 1, 0.7, 0.05])
    s["meow"] = (lowpass(wave_, 900) * (1 - open_) + bandpass(wave_, 700, 3200) * open_ * 1.3) * adsr(n, 0.05, 0.1, 0.8, 0.18)
    chirp = lambda f0, f1, sec: sweep(f0, f1, sec) * adsr(int(sec * SR), 0.008, 0.02, 0.7, 0.03)
    s["squeak"] = mix(at(chirp(2500, 3700, 0.09), 0, 0.5), at(chirp(2700, 4000, 0.08), 0.13, 0.5), at(chirp(3300, 2300, 0.14), 0.26, 0.5)) * 0.7
    t = t_axis(1.6)
    rattle = lowpass(r.uniform(-1, 1, len(t)), 420) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 25 * t))) + 0.25 * np.sin(2 * np.pi * 50 * t)
    s["purr"] = lowpass(rattle, 500) * (0.55 + 0.45 * np.sin(2 * np.pi * 1.25 * t - 1.2)) * adsr(len(t), 0.1, 0.1, 1.0, 0.25)
    return s


# --- music (seamless loops) -----------------------------------------------------------------

def intros():
    """P31-07: the two sounds a comic intro can swap the stinger for. Nothing random in here, so the rest stays as it was."""
    s = {}
    horn = np.zeros(int(1.3 * SR))
    for st, du in ((0.0, 0.13), (0.19, 0.13), (0.38, 0.75)):
        t = t_axis(du)
        bend = 1 - 0.06 * np.exp(-t * 30) - 0.05 * np.clip((t - du + 0.12) / 0.12, 0, 1)
        blast = sum(np.tanh(2.5 * np.sin(2 * np.pi * np.cumsum(f * bend) / SR)) for f in (466, 554, 702))
        horn += at(lowpass(blast, 4500) * adsr(len(t), 0.008, 0.03, 0.9, 0.05), st, 1.3)
    s["airhorn"] = horn
    kz = np.zeros(int(1.5 * SR))
    for m, st, du in ((67, 0.0, 0.14), (67, 0.17, 0.14), (67, 0.34, 0.14), (72, 0.52, 0.85)):  # ta ta ta daaa, through a comb
        t = t_axis(du)
        f = midi(m) * (1 + 0.03 * np.exp(-t * 18) * -1 + 0.014 * np.sin(2 * np.pi * 6.5 * t) * np.clip(t * 4, 0, 1))
        ph = np.cumsum(f) / SR
        buzz = np.sign(np.sin(2 * np.pi * ph)) * 0.4 + (2 * (ph % 1) - 1) * 0.6
        kz += at(bandpass(buzz, 500, 3800) * (1 + 0.25 * np.sin(2 * np.pi * 95 * t)) * adsr(len(t), 0.015, 0.04, 0.85, 0.05), st, 1.5)
    s["kazoo"] = kz
    return s


def social():
    """P28: what emotes and the high five sound like, and a sticker landing. Own noise source, like the others."""
    r = np.random.default_rng(28)
    hiss = lambda sec: r.uniform(-1, 1, int(sec * SR))
    n = lambda sec: int(sec * SR)
    s = {}
    s["clap"] = mix(bandpass(hiss(0.16), 700, 3200) * decay(n(0.16), 45), at(bandpass(hiss(0.12), 900, 2600) * decay(n(0.12), 60) * 0.5, 0.012, 0.16))
    s["facepalm"] = mix(bandpass(hiss(0.2), 400, 2200) * decay(n(0.2), 40), sine(130, 0.2) * decay(n(0.2), 35) * 0.6)
    s["pew"] = sweep(1500, 260, 0.22) * decay(n(0.22), 13) + 0.25 * lowpass(hiss(0.22), 5000) * decay(n(0.22), 60)
    s["tada"] = mix(*[at((saw(midi(m), d, 8) * 0.5 + tri(midi(m), d)) * adsr(n(d), 0.01, 0.06, 0.7, 0.12), t0, 0.95)
                      for t0, d, notes in ((0.0, 0.13, (60, 64, 67)), (0.18, 0.75, (65, 69, 72, 77))) for m in notes])
    breath = np.linspace(0, 1, n(0.45)) ** 1.6 * np.minimum(1, np.linspace(1, 0, n(0.45)) * 9)
    s["gasp"] = (bandpass(hiss(0.45), 900, 3000) + 0.6 * bandpass(saw(330, 0.45, 12), 700, 1700)) * breath
    s["huh"] = mix(at(bandpass(saw(170, 0.16, 16), 300, 1100) * adsr(n(0.16), 0.03, 0.04, 0.7, 0.05), 0, 0.5),
                   at(bandpass(saw(215, 0.24, 16), 350, 1300) * adsr(n(0.24), 0.03, 0.04, 0.8, 0.12), 0.2, 0.5))
    s["heel"] = mix(sine(95, 0.14) * decay(n(0.14), 40), at(lowpass(hiss(0.05), 3500) * decay(n(0.05), 90), 0, 0.14))
    groove = []
    for i, m in enumerate((72, 76, 79, 76, 81, 79, 76, 72, 74, 77, 81, 77, 84, 84, 84, 84)):  # 3.2 s, one note a half beat
        groove.append(at(square(midi(m), 0.16, 5) * adsr(n(0.16), 0.005, 0.05, 0.4, 0.06) * 0.35, i * 0.2, 3.3))
        if i % 2 == 0:
            groove.append(at(sweep(150, 50, 0.12) * decay(n(0.12), 22), i * 0.2, 3.3))
        else:
            groove.append(at(highpass(hiss(0.05), 5000) * decay(n(0.05), 70) * 0.4, i * 0.2, 3.3))
    s["groove"] = mix(*groove)
    s["highfive"] = mix(bandpass(hiss(0.3), 600, 5200) * decay(n(0.3), 38), sweep(320, 120, 0.3) * decay(n(0.3), 30) * 0.7,
                        at(sine(1568, 0.25) * decay(n(0.25), 14) * 0.22, 0.03, 0.3))
    slump = np.interp(np.linspace(0, 1, n(1.5)), [0, 0.18, 0.2, 0.42, 0.44, 1], [midi(62), midi(62), midi(60), midi(60), midi(57), midi(54)])
    ph = np.cumsum(slump * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * t_axis(1.5)))) / SR
    s["lonely"] = lowpass((2 * (ph % 1) - 1) + 0.4 * np.sin(2 * np.pi * ph), 1400) * adsr(n(1.5), 0.03, 0.1, 0.8, 0.45)
    s["sticker"] = mix(bandpass(hiss(0.14), 1200, 6000) * decay(n(0.14), 34) * 0.7, sine(190, 0.14) * decay(n(0.14), 45))
    return s


def loop_render(total, events):
    """events: list of (start_sec, signal). Tails past `total` wrap to the start, so the loop is seamless."""
    longest = max(st + len(x) / SR for st, x in events)
    buf = np.zeros(int(max(total, longest) * SR) + 1)
    for st, x in events:
        i = int(st * SR)
        buf[i:i + len(x)] += x
    n = int(total * SR)
    out = buf[:n].copy()
    tail = buf[n:]
    out[:len(tail)] += tail[:n]
    return out


def epiano(m, dur):
    f = midi(m)
    sec = dur + 0.6
    t = t_axis(sec)
    mod = np.sin(2 * np.pi * f * 2 * t) * 1.2 * decay(len(t), 3)
    x = np.sin(2 * np.pi * f * t + mod) * decay(len(t), 2.2)
    return x * adsr(len(t), 0.005, 0.2, 0.7, 0.5, hold=dur)


def lobby_loop():
    """'Office muzak': 92 bpm bossa-ish ii-V-I-VI in C, walking bass, brushed hats, vibes melody. 8 bars."""
    bpm = 92
    beat = 60 / bpm
    bars = 8
    total = bars * 4 * beat
    ev = []
    chords = [[62, 65, 69, 72], [55, 59, 62, 65], [60, 64, 67, 71], [57, 61, 64, 67]] * 2  # Dm7 G7 Cmaj7 A7
    roots = [38, 43, 36, 45] * 2
    for b in range(bars):
        t0 = b * 4 * beat
        for hit_t in (0.0, 1.5, 2.5):  # bossa comping
            for m in chords[b]:
                ev.append((t0 + hit_t * beat, epiano(m, beat * 0.8) * 0.16))
        walk = [roots[b], roots[b] + 4, roots[b] + 7, roots[b] + 5]
        for k, m in enumerate(walk):
            x = tri(midi(m), beat * 0.95) * adsr(int(beat * 0.95 * SR), 0.01, 0.1, 0.7, 0.1) * 0.5
            ev.append((t0 + k * beat, lowpass(x, 600)))
        for k in range(8):
            h = highpass(noise(0.08), 5000) * decay(int(0.08 * SR), 40) * (0.22 if k % 2 else 0.12)
            ev.append((t0 + k * beat / 2, h))
        ev.append((t0, lowpass(sine(50, 0.3) * decay(int(0.3 * SR), 12), 300) * 0.6))  # soft kick
        ev.append((t0 + 2 * beat, lowpass(sine(50, 0.3) * decay(int(0.3 * SR), 12), 300) * 0.4))
    melody = [(0, 74, 1), (1.5, 72, 0.5), (2, 69, 2), (4, 71, 1), (5, 74, 1), (6, 77, 2), (8, 76, 1.5), (9.5, 74, 0.5),
              (10, 72, 2), (12, 73, 1), (13, 76, 1), (14, 79, 2), (16, 77, 1), (17, 76, 1), (18, 74, 2), (20, 72, 1),
              (21, 71, 1), (22, 67, 2), (24, 69, 1), (25, 71, 1), (26, 72, 2), (28, 73, 2), (30, 76, 2)]
    for st, m, du in melody:
        f = midi(m)
        sec = du * beat + 0.8
        t = t_axis(sec)
        vib = (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 4 * t) * decay(len(t), 8)) * decay(len(t), 2.5) * (1 + 0.15 * np.sin(2 * np.pi * 5.5 * t))
        ev.append((st * beat, vib * 0.17))
    return loop_render(total, ev)


def tension_loop():
    """Investigation: 100 bpm in D minor, ticking clock, pulsing bass, sneaky pizzicato, slow pad. 8 bars."""
    bpm = 100
    beat = 60 / bpm
    bars = 8
    total = bars * 4 * beat
    ev = []
    pads = [[50, 53, 57], [46, 50, 53], [43, 46, 50], [45, 49, 52]] * 2  # Dm Bb Gm A
    roots = [38, 34, 31, 33] * 2
    for b in range(bars):
        t0 = b * 4 * beat
        sec = 4 * beat + 0.5
        pad = sum(lowpass(saw(midi(m), sec, 6) + saw(midi(m) * 1.004, sec, 6), 900) for m in pads[b])
        ev.append((t0, pad * adsr(len(pad), 0.4, 0.3, 0.8, 0.5) * 0.06))
        for k in range(8):
            m = roots[b] + (12 if k % 4 == 3 else 0)
            x = lowpass(saw(midi(m), beat * 0.45, 6), 500) * adsr(int(beat * 0.45 * SR), 0.005, 0.05, 0.6, 0.08) * 0.45
            ev.append((t0 + k * beat / 2, x))
        for k in range(4):  # tick-tock
            tick = bandpass(noise(0.03), 2500, 7000) * decay(int(0.03 * SR), 90) * (0.35 if k % 2 == 0 else 0.22)
            ev.append((t0 + k * beat, tick))
    sneak = [(0, 62), (0.75, 65), (1.5, 69), (2, 68), (3, 67), (8, 62), (8.75, 65), (9.5, 70), (10, 69), (11, 65),
             (16, 67), (16.75, 70), (17.5, 74), (18, 73), (19, 70), (24, 69), (24.5, 68), (25, 67), (25.5, 66), (26, 65), (27, 61)]
    for st, m in sneak:
        f = midi(m)
        sec = 0.35
        pluck = (np.sin(2 * np.pi * f * t_axis(sec)) + 0.4 * np.sin(4 * np.pi * f * t_axis(sec))) * decay(int(sec * SR), 14)
        ev.append((st * beat, pluck * 0.22))
    return loop_render(total, ev)


if __name__ == "__main__":
    for name, x in {**sfx(), **intros(), **social()}.items():
        write_wav(name, x)
    write_ogg("lobby_loop", lobby_loop())
    write_ogg("investigation_loop", tension_loop())
    print("audio written to", os.path.normpath(ROOT))
