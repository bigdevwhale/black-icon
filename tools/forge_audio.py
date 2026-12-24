"""Physical-Modeling Northern Slavic Folk-Horror Audio & Music Generator («Чёрная Икона»).

Synthesizes 32 kHz 16-bit Stereo WAV assets into `black-icon/audio/`:
- 4 seamless-looping adaptive folk-horror music tracks:
  * music_cover.wav          — «Чёрное Миро» (D Phrygian: Znamensky bass choir, bowed Gudok, Gusli, sunken bell)
  * music_trail.wav          — «Тропа за Выгом» (D Dorian/Minor: Pomor Svirel flute, fingerpicked Gusli, taiga wind)
  * music_battle_lik.wav     — «Скитский Дозор» (120 BPM: ritual Buben & oak Bilo, driving Gudok ostinato, Gusli)
  * music_battle_iznanka.wav — «Зов Шестикрыла» (120 BPM time-synced: heartbeat drum, dissonant choir, tremolo Gudok)
- 1 seamless stereo ambience loop:
  * amb_candle_wind.wav      — warm beeswax fire crackle & muffled northern blizzard draft
- 16 tactile acoustic foley & folk-horror SFX WAVs (zero harsh sine beeps).
"""
from __future__ import annotations

import math
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

ROOT = Path(__file__).resolve().parent.parent
AUDIO_DIR = ROOT / "audio"
SR = 32000


def midi_to_hz(m: float) -> float:
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def note_hz(name: str) -> float:
    names = {
        "C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3,
        "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8,
        "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11,
    }
    pitch = name[:-1]
    octv = int(name[-1])
    midi = 12 * (octv + 1) + names[pitch]
    return midi_to_hz(float(midi))


def butter_filter(sig: np.ndarray, cutoff, btype: str = "low", order: int = 2) -> np.ndarray:
    nyq = 0.5 * SR
    if isinstance(cutoff, (tuple, list)):
        wn = [max(10.0, min(nyq * 0.96, float(c))) / nyq for c in cutoff]
    else:
        wn = max(10.0, min(nyq * 0.96, float(cutoff))) / nyq
    b, a = signal.butter(order, wn, btype=btype)
    return signal.lfilter(b, a, sig).astype(np.float32)


def resonator_bank(sig: np.ndarray, freqs_q_gains: list[tuple[float, float, float]]) -> np.ndarray:
    out = np.zeros_like(sig, dtype=np.float32)
    nyq = 0.5 * SR
    for f0, q, gain in freqs_q_gains:
        if f0 >= nyq * 0.94:
            continue
        b, a = signal.iirpeak(f0 / nyq, q)
        out += signal.lfilter(b, a, sig).astype(np.float32) * gain
    return out


def make_skete_reverb_ir(rt60: float = 2.5, dur: float = 2.8, seed: int = 108) -> tuple[np.ndarray, np.ndarray]:
    """Builds a stereo wooden Old-Believer cathedral / skete impulse response."""
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float32) / SR
    decay = np.exp(-6.91 * t / rt60).astype(np.float32)

    ir_l = rng.standard_normal(n).astype(np.float32) * decay
    ir_r = rng.standard_normal(n).astype(np.float32) * decay

    # Timber wall early reflections (asymmetric L/R for wide natural room depth)
    early_l = [(0.013, 0.55), (0.024, -0.38), (0.039, 0.29), (0.058, 0.22), (0.083, -0.17)]
    early_r = [(0.017, 0.52), (0.029, -0.36), (0.044, 0.28), (0.064, -0.21), (0.091, 0.16)]
    for dt, g in early_l:
        idx = int(dt * SR)
        if idx < n:
            ir_l[idx] += g * 8.0
    for dt, g in early_r:
        idx = int(dt * SR)
        if idx < n:
            ir_r[idx] += g * 8.0

    # Warm high-frequency timber absorption
    ir_l = butter_filter(ir_l, (95.0, 3600.0), "bandpass", order=2)
    ir_r = butter_filter(ir_r, (95.0, 3500.0), "bandpass", order=2)
    norm = max(1e-6, float(np.sqrt(np.sum(ir_l ** 2))))
    return (ir_l / norm).astype(np.float32), (ir_r / norm).astype(np.float32)


def apply_circular_stereo_reverb(
    stereo: np.ndarray, ir_l: np.ndarray, ir_r: np.ndarray, wet: float = 0.36
) -> np.ndarray:
    """Circular FFT convolution so loop tails wrap across bar N -> bar 1 with zero seam click!"""
    n = stereo.shape[0]
    m = min(n, len(ir_l))
    irl = np.zeros(n, dtype=np.float32)
    irr = np.zeros(n, dtype=np.float32)
    irl[:m] = ir_l[:m]
    irr[:m] = ir_r[:m]

    mono_mid = 0.5 * (stereo[:, 0] + stereo[:, 1])
    F_l = np.fft.rfft(0.75 * stereo[:, 0] + 0.25 * mono_mid)
    F_r = np.fft.rfft(0.75 * stereo[:, 1] + 0.25 * mono_mid)
    wet_l = np.fft.irfft(F_l * np.fft.rfft(irl), n=n).astype(np.float32)
    wet_r = np.fft.irfft(F_r * np.fft.rfft(irr), n=n).astype(np.float32)
    out = np.empty_like(stereo)
    out[:, 0] = stereo[:, 0] * (1.0 - wet * 0.35) + wet_l * wet
    out[:, 1] = stereo[:, 1] * (1.0 - wet * 0.35) + wet_r * wet
    return out


def apply_linear_stereo_reverb(
    stereo: np.ndarray, ir_l: np.ndarray, ir_r: np.ndarray, wet: float = 0.25
) -> np.ndarray:
    wet_l = signal.fftconvolve(stereo[:, 0], ir_l, mode="full")[: stereo.shape[0]]
    wet_r = signal.fftconvolve(stereo[:, 1], ir_r, mode="full")[: stereo.shape[0]]
    out = np.empty_like(stereo)
    out[:, 0] = stereo[:, 0] + wet_l.astype(np.float32) * wet
    out[:, 1] = stereo[:, 1] + wet_r.astype(np.float32) * wet
    return out


def mix_into_loop(buf: np.ndarray, start_sec: float, mono: np.ndarray, pan: float = 0.0, gain: float = 1.0) -> None:
    """Mixes a mono note into a circular stereo loop buffer with equal-power panning."""
    n_loop = buf.shape[0]
    idx0 = int(round(start_sec * SR)) % n_loop
    ang = (np.clip(pan, -1.0, 1.0) + 1.0) * (math.pi * 0.25)
    gl = math.cos(ang) * gain
    gr = math.sin(ang) * gain

    m = len(mono)
    pos = idx0
    rem = m
    src = 0
    while rem > 0:
        chunk = min(rem, n_loop - pos)
        seg = mono[src : src + chunk]
        buf[pos : pos + chunk, 0] += seg * gl
        buf[pos : pos + chunk, 1] += seg * gr
        src += chunk
        rem -= chunk
        pos = 0


def karplus_gusli(freq: float, dur: float, vel: float = 0.85, bright: float = 0.55, seed: int = 1) -> np.ndarray:
    """Extended Karplus-Strong plucked Slavic Gusli string with spruce soundboard body."""
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    delay = max(4, int(round(SR / max(35.0, freq))))

    # Pluck excitation: warm flesh-plucked burst + pick-position comb filter
    exc = rng.uniform(-1.0, 1.0, delay).astype(np.float32)
    cutoff = 1200.0 + 2800.0 * bright * vel
    exc = butter_filter(exc, cutoff, "low", order=2)
    pick_off = max(1, int(delay * 0.21))
    exc_comb = exc.copy()
    exc_comb[pick_off:] -= 0.55 * exc[:-pick_off]

    out = np.zeros(n, dtype=np.float32)
    buf = exc_comb.copy()
    # Decay factor tuned so lower strings ring warm & long while highs decay gently
    rho = min(0.9975, 0.986 + 0.010 * min(1.0, 260.0 / max(60.0, freq)))
    damp = 0.32 + 0.28 * (1.0 - bright)
    prev = 0.0
    p = 0
    for i in range(n):
        cur = buf[p]
        out[i] = cur
        nxt = buf[(p + 1) % delay]
        lp = (1.0 - damp) * cur + damp * nxt
        # Subtle all-pass dispersion / stiffness warmth
        prev = 0.12 * prev + 0.88 * lp
        buf[p] = rho * prev
        p = (p + 1) % delay

    # Spruce soundboard body resonance + direct string blend
    body = resonator_bank(
        out,
        [(195.0, 3.2, 0.35), (430.0, 4.0, 0.28), (890.0, 4.5, 0.18), (1750.0, 5.0, 0.10)],
    )
    sig = (out * 0.68 + body * 0.45) * vel
    # Smooth tail fade-out
    fade_n = min(n, int(0.08 * SR))
    if fade_n > 4:
        sig[-fade_n:] *= np.linspace(1.0, 0.0, fade_n, dtype=np.float32)
    return sig.astype(np.float32)


def bowed_gudok(
    freq: float,
    dur: float,
    vel: float = 0.8,
    vib_depth: float = 0.006,
    tremolo: bool = False,
    slide_from: float | None = None,
    seed: int = 7,
) -> np.ndarray:
    """Physical-modeled bowed Pomor Gudok / Tagelharpa (dark horsehair cello timbre)."""
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float32) / SR

    # Pitch curve with optional portamento & delayed human vibrato
    f_curve = np.full(n, freq, dtype=np.float32)
    if slide_from is not None:
        glide = np.exp(-t / max(0.04, min(0.18, dur * 0.22)))
        f_curve = freq + (slide_from - freq) * glide

    vib_onset = np.clip((t - 0.18) / 0.28, 0.0, 1.0)
    vib = vib_onset * vib_depth * np.sin(2.0 * np.pi * (4.9 + 0.3 * np.sin(1.4 * t)) * t)
    inst_f = f_curve * (1.0 + vib)
    phase = np.cumsum(inst_f / SR) * (2.0 * np.pi)

    # Stick-slip bowed waveform (rounded Helmholtz saw via soft-saturated harmonics + sub-body)
    saw = (
        np.sin(phase)
        + 0.52 * np.sin(2.0 * phase + 0.2)
        + 0.33 * np.sin(3.0 * phase + 0.5)
        + 0.21 * np.sin(4.0 * phase)
        + 0.14 * np.sin(5.0 * phase)
        + 0.09 * np.sin(6.0 * phase)
        + 0.06 * np.sin(7.0 * phase)
    ).astype(np.float32)
    raw = np.tanh(saw * 0.95).astype(np.float32)

    # Rosin bow hair friction noise
    rosin = butter_filter(rng.standard_normal(n).astype(np.float32), (700.0, 2600.0), "bandpass", order=2)
    bow_env = np.ones(n, dtype=np.float32)
    atk = min(int(0.14 * SR), max(8, n // 4))
    rel = min(int(0.20 * SR), max(8, n // 3))
    bow_env[:atk] = np.sin(np.linspace(0.0, math.pi * 0.5, atk, dtype=np.float32))
    bow_env[-rel:] *= np.cos(np.linspace(0.0, math.pi * 0.5, rel, dtype=np.float32))

    if tremolo:
        bow_env *= (0.62 + 0.38 * np.sin(2.0 * np.pi * 7.8 * t)) ** 1.2

    excited = (raw * 0.88 + rosin * 0.075) * bow_env

    # Aged carved pine/birch Gudok body formants + warm steep roll-off
    body = resonator_bank(
        excited,
        [(138.0, 2.8, 0.55), (276.0, 3.6, 0.48), (535.0, 4.2, 0.36), (1080.0, 4.8, 0.22)],
    )
    warm = butter_filter(excited * 0.45 + body * 0.72, 2250.0, "low", order=3)
    return (warm * vel * 0.55).astype(np.float32)


def znamensky_choir_chord(
    freqs: list[float], dur: float, vowel: str = "o", vel: float = 0.65, seed: int = 21
) -> np.ndarray:
    """Old-Believer Male Choir singing vowel formants ('o', 'u', 'a') with human chorus drift."""
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float32) / SR

    formants = {
        "o": [(430.0, 6.0, 1.0), (790.0, 7.5, 0.65), (2420.0, 9.0, 0.16)],
        "u": [(315.0, 6.2, 1.0), (630.0, 7.5, 0.55), (2350.0, 9.0, 0.12)],
        "a": [(610.0, 5.8, 1.0), (1060.0, 7.0, 0.72), (2500.0, 9.0, 0.20)],
    }[vowel]

    mix = np.zeros(n, dtype=np.float32)
    # 3 slightly detuned singers per note
    for f_base in freqs:
        for v_idx in range(3):
            cents = rng.uniform(-8.5, 8.5)
            lfo_rate = rng.uniform(0.35, 0.85)
            lfo_ph = rng.uniform(0.0, 2.0 * math.pi)
            vib_rate = rng.uniform(4.4, 5.3)
            f_inst = (
                f_base
                * (2.0 ** (cents / 1200.0))
                * (1.0 + 0.0028 * np.sin(2.0 * np.pi * lfo_rate * t + lfo_ph) + 0.0032 * np.sin(2.0 * np.pi * vib_rate * t))
            )
            ph = np.cumsum(f_inst / SR)
            # Rich glottal pulse train (bandlimited saw/pulse hybrid)
            glot = np.zeros(n, dtype=np.float32)
            max_h = min(22, int((SR * 0.42) / max(40.0, f_base)))
            for h in range(1, max_h + 1):
                amp = 1.0 / (h ** 1.18)
                glot += amp * np.sin(2.0 * np.pi * h * ph).astype(np.float32)
            mix += glot / (3.0 * max(1, len(freqs)))

    # Subtle human breath air
    breath = butter_filter(rng.standard_normal(n).astype(np.float32), (600.0, 2800.0), "bandpass", order=2) * 0.04
    voiced = resonator_bank(mix + breath, formants)
    voiced = butter_filter(voiced, 2900.0, "low", order=2)

    env = np.ones(n, dtype=np.float32)
    atk = min(int(0.65 * SR), n // 3)
    rel = min(int(0.75 * SR), n // 3)
    env[:atk] = np.maximum(0.0, np.sin(np.linspace(0.0, math.pi * 0.5, atk, dtype=np.float32))) ** 1.3
    env[-rel:] *= np.maximum(0.0, np.cos(np.linspace(0.0, math.pi * 0.5, rel, dtype=np.float32))) ** 1.3
    return (voiced * env * vel * 0.36).astype(np.float32)


def pomor_svirel_flute(freq: float, dur: float, vel: float = 0.72, seed: int = 33) -> np.ndarray:
    """Breathy northern wooden overtone flute (Svirel / Kalyuka)."""
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float32) / SR
    vib = np.clip((t - 0.14) / 0.25, 0.0, 1.0) * 0.0055 * np.sin(2.0 * np.pi * 5.1 * t)
    ph = np.cumsum((freq * (1.0 + vib)) / SR) * (2.0 * np.pi)

    tone = (
        0.82 * np.sin(ph)
        + 0.24 * np.sin(2.0 * ph + 0.3)
        + 0.14 * np.sin(3.0 * ph)
        + 0.05 * np.sin(4.0 * ph)
    ).astype(np.float32)

    # Breathy edge-tone chiff
    air = rng.standard_normal(n).astype(np.float32)
    chiff_env = np.exp(-t * 16.0) * 0.18 + 0.055
    air_bp = resonator_bank(air, [(freq * 1.0, 6.0, 0.35), (freq * 2.0, 8.0, 0.25)]) * chiff_env

    env = np.ones(n, dtype=np.float32)
    atk = min(int(0.09 * SR), max(6, n // 4))
    rel = min(int(0.16 * SR), max(6, n // 3))
    env[:atk] = np.sin(np.linspace(0.0, math.pi * 0.5, atk, dtype=np.float32))
    env[-rel:] *= np.cos(np.linspace(0.0, math.pi * 0.5, rel, dtype=np.float32))
    sig = butter_filter((tone + air_bp) * env, 3200.0, "low", order=2)
    return (sig * vel * 0.38).astype(np.float32)


def sunken_russian_bell(f0: float, dur: float, vel: float = 0.75, dark: bool = False) -> np.ndarray:
    """Modal cast-bronze Russian Znamensky bell with hum, minor-third tierce doublet & oak clapper."""
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float32) / SR
    partials = [
        (0.500, 0.48, 0.85),   # Hum octave below
        (1.000, 1.00, 1.25),   # Prime
        (1.189, 0.68, 1.55),   # Minor-third tierce A
        (1.193, 0.52, 1.60),   # Tierce B (creates authentic slow bronze warble!)
        (1.502, 0.42, 2.10),   # Quint
        (2.000, 0.50, 2.65),   # Nominal
        (2.514, 0.24, 3.60),
        (2.986, 0.19, 4.40),
        (3.760, 0.11, 5.80),
    ]
    out = np.zeros(n, dtype=np.float32)
    for ratio, amp, dec in partials:
        hz = f0 * ratio
        if hz >= SR * 0.44:
            continue
        a = amp * (0.6 if (dark and ratio > 2.0) else 1.0)
        out += a * np.sin(2.0 * np.pi * hz * t).astype(np.float32) * np.exp(-dec * t)

    # Heavy wooden/iron clapper thump
    clapper = np.sin(2.0 * np.pi * (f0 * 0.75) * t) * np.exp(-26.0 * t) * 0.35
    atk = np.minimum(1.0, t * 220.0)
    sig = (out * 0.26 + clapper * 0.25) * atk * vel
    if dark:
        sig = butter_filter(sig, 1850.0, "low", order=2)
    fade = min(n, int(0.12 * SR))
    sig[-fade:] *= np.linspace(1.0, 0.0, fade, dtype=np.float32)
    return sig.astype(np.float32)


def frame_drum_buben(f0: float = 62.0, dur: float = 0.55, vel: float = 0.85, rim_hit: bool = False, seed: int = 5) -> np.ndarray:
    """Ritual leather shamanic/skete frame drum (Bessel circular membrane modes)."""
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float32) / SR
    if rim_hit:
        # Aged oak Bilo / drum rim knock
        modes = [(310.0, 1.0, 26.0), (492.0, 0.65, 34.0), (785.0, 0.4, 48.0)]
        out = sum(a * np.sin(2.0 * np.pi * f * t) * np.exp(-d * t) for f, a, d in modes).astype(np.float32)
        click = butter_filter(rng.standard_normal(n).astype(np.float32), (600.0, 2800.0), "bandpass") * np.exp(-85.0 * t)
        return ((out * 0.38 + click * 0.28) * vel).astype(np.float32)

    # Pitch drop on taut leather membrane impact
    p_drop = 1.0 + 0.65 * np.exp(-t * 36.0)
    modes = [(1.00, 1.0, 6.2), (1.593, 0.44, 9.5), (2.136, 0.24, 13.5), (2.296, 0.16, 16.0)]
    out = np.zeros(n, dtype=np.float32)
    for ratio, amp, dec in modes:
        ph = np.cumsum((f0 * ratio * p_drop) / SR) * (2.0 * np.pi)
        out += amp * np.sin(ph).astype(np.float32) * np.exp(-dec * t)
    leather = butter_filter(rng.standard_normal(n).astype(np.float32), (120.0, 950.0), "bandpass") * np.exp(-42.0 * t) * 0.32
    sig = butter_filter(out * 0.52 + leather, 900.0, "low", order=2) * np.minimum(1.0, t * 280.0)
    return (sig * vel).astype(np.float32)


def soft_master(stereo: np.ndarray, target_peak: float = 0.86) -> np.ndarray:
    """Gentle tape saturation & peak normalization with zero DC offset."""
    stereo = stereo - np.mean(stereo, axis=0, keepdims=True)
    sat = np.tanh(stereo * 1.15).astype(np.float32)
    pk = max(1e-5, float(np.max(np.abs(sat))))
    return (sat * (target_peak / pk)).astype(np.float32)


def save_wav(path: Path, sig: np.ndarray) -> None:
    if sig.ndim == 1:
        sig = np.column_stack([sig, sig])
    pcm = np.clip(sig * 32760.0, -32767.0, 32767.0).astype(np.int16)
    wavfile.write(str(path), SR, pcm)


# ==================== 4 ADAPTIVE FOLK-HORROR MUSIC TRACKS ====================
def compose_music_cover(ir_l: np.ndarray, ir_r: np.ndarray) -> None:
    """Track 1: «Чёрное Миро» — D Phrygian (Cover, Prologue & Class Intros, 38.4s seamless loop)."""
    bar = 2.4  # 100 BPM, 4/4 -> 2.4s per bar, 16 bars = 38.4s
    dur = 16 * bar
    buf = np.zeros((int(SR * dur), 2), dtype=np.float32)

    # 1. Deep Znamensky Male Choir Drone & Parallel Fifths (4-bar phrases)
    chords = [
        (0 * bar, 4.3 * bar, ["D2", "A2", "D3"], "o"),
        (4 * bar, 4.3 * bar, ["Eb2", "Bb2", "Eb3"], "u"),
        (8 * bar, 4.3 * bar, ["C2", "G2", "D3"], "o"),
        (12 * bar, 4.3 * bar, ["Bb1", "F2", "D3"], "a"),
    ]
    for idx, (t0, d, notes, vw) in enumerate(chords):
        c_sig = znamensky_choir_chord([note_hz(x) for x in notes], d, vowel=vw, vel=0.72, seed=10 + idx)
        mix_into_loop(buf, t0, c_sig, pan=-0.12 if idx % 2 == 0 else 0.12, gain=0.82)

    # 2. Sunken Cast-Bronze Bell Tolls echoing across freezing water
    bells = [(0.0, "D3", 0.55), (4 * bar, "A2", 0.42), (8 * bar, "F3", 0.48), (12 * bar, "D3", 0.52)]
    for t0, nt, v in bells:
        mix_into_loop(buf, t0, sunken_russian_bell(note_hz(nt), 5.6, vel=v, dark=True), pan=0.25, gain=0.68)

    # 3. Weeping Solo Bowed Gudok Melody in D Phrygian (D, Eb, F, G, A, Bb, C)
    melody = [
        # Phrase I (bars 1-4)
        (0.5 * bar, 1.4 * bar, "A3", None),
        (1.9 * bar, 0.5 * bar, "Bb3", "A3"),
        (2.4 * bar, 1.1 * bar, "A3", "Bb3"),
        (3.5 * bar, 0.6 * bar, "G3", None),
        # Phrase II (bars 5-8)
        (4.2 * bar, 1.3 * bar, "F3", "G3"),
        (5.5 * bar, 0.7 * bar, "Eb3", "F3"),
        (6.2 * bar, 1.7 * bar, "D3", "Eb3"),
        # Phrase III (bars 9-12)
        (8.4 * bar, 1.0 * bar, "F3", None),
        (9.4 * bar, 0.8 * bar, "G3", "F3"),
        (10.2 * bar, 1.1 * bar, "C4", "G3"),
        (11.3 * bar, 0.8 * bar, "Bb3", "C4"),
        # Phrase IV (bars 13-16)
        (12.2 * bar, 1.1 * bar, "A3", "Bb3"),
        (13.3 * bar, 0.9 * bar, "F3", None),
        (14.2 * bar, 0.7 * bar, "Eb3", "F3"),
        (14.9 * bar, 1.3 * bar, "D3", "Eb3"),
    ]
    for i, (t0, d, nt, sl) in enumerate(melody):
        sf = note_hz(sl) if sl else None
        g_sig = bowed_gudok(note_hz(nt), d, vel=0.82, vib_depth=0.007, slide_from=sf, seed=100 + i)
        mix_into_loop(buf, t0, g_sig, pan=-0.18, gain=0.92)

    # 4. Sparse Crystalline Plucked Gusli Arpeggios
    arp_bars = [
        ["D3", "A3", "D4", "F4", "Eb4", "A3"],
        ["Eb3", "Bb3", "Eb4", "G4", "F4", "Bb3"],
        ["C3", "G3", "C4", "Eb4", "D4", "G3"],
        ["Bb2", "F3", "Bb3", "D4", "A3", "F3"],
    ]
    for b_idx in range(16):
        pat = arp_bars[(b_idx // 4) % 4]
        for step, nt in enumerate(pat):
            if (b_idx + step) % 2 == 1 and step > 3:
                continue
            t0 = b_idx * bar + step * (bar / 6.0)
            vel = 0.68 if step == 0 else 0.48
            pl = karplus_gusli(note_hz(nt), 2.2, vel=vel, bright=0.48, seed=300 + b_idx * 7 + step)
            mix_into_loop(buf, t0, pl, pan=0.28 - 0.08 * (step % 4), gain=0.58)

    # 5. Slow Distant Heartbeat Frame Drum on downbeats
    for b_idx in range(0, 16, 2):
        mix_into_loop(buf, b_idx * bar, frame_drum_buben(56.0, 0.7, vel=0.58, seed=b_idx), pan=0.0, gain=0.55)

    out = apply_circular_stereo_reverb(buf, ir_l, ir_r, wet=0.44)
    save_wav(AUDIO_DIR / "music_cover.wav", soft_master(out, 0.80))


def compose_music_trail(ir_l: np.ndarray, ir_r: np.ndarray) -> None:
    """Track 2: «Тропа за Выгом» — D Dorian/Minor (Birch-Bark Trail, Stitchery, Workshops, 36.0s)."""
    bar = 2.25  # 16 bars = 36.0s in 6/8 Pomor walking meter
    dur = 16 * bar
    n_tot = int(SR * dur)
    buf = np.zeros((n_tot, 2), dtype=np.float32)

    # Subtle cold taiga wind & low D2 bowed drone
    rng = np.random.default_rng(77)
    t = np.arange(n_tot, dtype=np.float32) / SR
    wind_mod = 0.55 + 0.45 * np.sin(2.0 * np.pi * t / (dur / 3.0))
    for ch in range(2):
        wn = butter_filter(rng.standard_normal(n_tot).astype(np.float32), (180.0, 720.0), "bandpass", order=2)
        buf[:, ch] += wn * wind_mod * 0.032

    for q in range(4):
        dr = bowed_gudok(note_hz("D2" if q != 2 else "C2"), 4.2 * bar, vel=0.55, vib_depth=0.003, seed=50 + q)
        mix_into_loop(buf, q * 4 * bar, dr, pan=0.0, gain=0.65)

    # Fingerpicked 6/8 Gusli Walking Motif
    prog = [
        ["D3", "A3", "D4", "F4", "A3", "D4"],
        ["D3", "A3", "E4", "F4", "D4", "A3"],
        ["C3", "G3", "C4", "E4", "G3", "C4"],
        ["Bb2", "F3", "Bb3", "D4", "A3", "F3"],
    ]
    for b_idx in range(16):
        notes = prog[(b_idx // 2) % 4]
        for st, nt in enumerate(notes):
            t0 = b_idx * bar + st * (bar / 6.0) + rng.uniform(-0.008, 0.008)
            vel = 0.75 if st in (0, 3) else 0.52
            g = karplus_gusli(note_hz(nt), 1.9, vel=vel, bright=0.52, seed=400 + b_idx * 6 + st)
            mix_into_loop(buf, max(0.0, t0), g, pan=-0.24 + 0.1 * st, gain=0.68)

    # Lonely Pomor Wooden Flute (Svirel) Lament
    flute_notes = [
        (1.0 * bar, 1.2 * bar, "A4"),
        (2.2 * bar, 0.6 * bar, "C5"),
        (2.8 * bar, 1.3 * bar, "B4"),
        (4.5 * bar, 1.4 * bar, "A4"),
        (5.9 * bar, 0.9 * bar, "G4"),
        (6.8 * bar, 1.3 * bar, "F4"),
        (9.0 * bar, 1.1 * bar, "E4"),
        (10.1 * bar, 0.9 * bar, "G4"),
        (11.0 * bar, 1.2 * bar, "F4"),
        (13.0 * bar, 1.1 * bar, "E4"),
        (14.1 * bar, 1.6 * bar, "D4"),
    ]
    for idx, (t0, d, nt) in enumerate(flute_notes):
        fl = pomor_svirel_flute(note_hz(nt), d, vel=0.72, seed=500 + idx)
        mix_into_loop(buf, t0, fl, pan=0.16, gain=0.78)

    # Sparse aged oak Bilo tap every 2 bars
    for b_idx in range(1, 16, 4):
        mix_into_loop(buf, b_idx * bar + 0.5 * bar, frame_drum_buben(rim_hit=True, vel=0.45, seed=b_idx), pan=-0.3, gain=0.42)

    out = apply_circular_stereo_reverb(buf, ir_l, ir_r, wet=0.42)
    save_wav(AUDIO_DIR / "music_trail.wav", soft_master(out, 0.78))


def compose_music_battle_lik(ir_l: np.ndarray, ir_r: np.ndarray) -> None:
    """Track 3: «Скитский Дозор» — 120 BPM (16 bars = 32.0s, time-locked with Iznanka track!)."""
    bar = 2.0  # 120 BPM, 4/4 -> 0.5s per beat, 2.0s per bar, 16 bars = 32.0s
    dur = 16 * bar
    buf = np.zeros((int(SR * dur), 2), dtype=np.float32)

    # 1. Ritual Leather Buben & Oak Bilo Tactical Pulse
    for b_idx in range(16):
        t_bar = b_idx * bar
        mix_into_loop(buf, t_bar + 0.0, frame_drum_buben(60.0, 0.45, vel=0.88, seed=b_idx * 3), pan=0.0, gain=0.76)
        mix_into_loop(buf, t_bar + 0.75, frame_drum_buben(68.0, 0.35, vel=0.58, seed=b_idx * 3 + 1), pan=-0.12, gain=0.58)
        mix_into_loop(buf, t_bar + 1.0, frame_drum_buben(58.0, 0.42, vel=0.74, seed=b_idx * 3 + 2), pan=0.06, gain=0.68)
        mix_into_loop(buf, t_bar + 1.5, frame_drum_buben(rim_hit=True, vel=0.62, seed=b_idx * 5), pan=0.26, gain=0.52)
        if b_idx % 2 == 1:
            mix_into_loop(buf, t_bar + 1.75, frame_drum_buben(72.0, 0.28, vel=0.52, seed=b_idx * 7), pan=-0.2, gain=0.50)

    # 2. Driving Low Bowed Gudok Ostinato
    bass_roots = ["D2", "D2", "F2", "G2", "D2", "D2", "Bb1", "A1"] * 2
    for b_idx, root in enumerate(bass_roots):
        t_bar = b_idx * bar
        g1 = bowed_gudok(note_hz(root), 0.72, vel=0.84, vib_depth=0.003, seed=600 + b_idx)
        g2 = bowed_gudok(note_hz(root), 0.48, vel=0.70, vib_depth=0.003, seed=650 + b_idx)
        g3 = bowed_gudok(note_hz(root) * 1.5, 0.72, vel=0.74, vib_depth=0.004, seed=700 + b_idx)
        mix_into_loop(buf, t_bar + 0.0, g1, pan=-0.15, gain=0.82)
        mix_into_loop(buf, t_bar + 0.75, g2, pan=-0.10, gain=0.74)
        mix_into_loop(buf, t_bar + 1.25, g3, pan=0.15, gain=0.76)

    # 3. Urgent Plucked Gusli Combat Theme
    combat_arp = [
        (0.0, "D4"), (0.25, "A3"), (0.5, "F4"), (1.0, "E4"), (1.25, "D4"), (1.5, "A3"),
        (2.0, "D4"), (2.5, "G4"), (3.0, "F4"), (3.5, "E4"),
        (4.0, "F4"), (4.25, "C4"), (4.5, "A4"), (5.0, "G4"), (5.5, "F4"),
        (6.0, "G4"), (6.5, "Bb4"), (7.0, "A4"), (7.5, "E4"),
    ]
    for half in (0.0, 16.0):
        for off, nt in combat_arp:
            pl = karplus_gusli(note_hz(nt), 1.3, vel=0.82, bright=0.66, seed=800 + int((half + off) * 4))
            mix_into_loop(buf, half + off, pl, pan=0.22 if int(off * 2) % 2 == 0 else -0.22, gain=0.72)

    # 4. Solemn Baritone Choir Swells on second half (bars 9-16)
    swells = [
        (8 * bar, 4 * bar, ["D2", "A2", "F3"], "o"),
        (12 * bar, 4 * bar, ["Bb1", "F2", "E3"], "a"),
    ]
    for idx, (t0, d, notes, vw) in enumerate(swells):
        ch = znamensky_choir_chord([note_hz(n) for n in notes], d, vowel=vw, vel=0.65, seed=900 + idx)
        mix_into_loop(buf, t0, ch, pan=0.0, gain=0.72)

    out = apply_circular_stereo_reverb(buf, ir_l, ir_r, wet=0.32)
    save_wav(AUDIO_DIR / "music_battle_lik.wav", soft_master(out, 0.84))


def compose_music_battle_iznanka(ir_l: np.ndarray, ir_r: np.ndarray) -> None:
    """Track 4: «Зов Шестикрыла» — 120 BPM (32.0s time-synced Iznanka / Boss horror track!)."""
    bar = 2.0  # Exact 32.0s loop matching music_battle_lik.wav beat-for-beat!
    dur = 16 * bar
    buf = np.zeros((int(SR * dur), 2), dtype=np.float32)

    # 1. Pounding Heartbeat Sub-Drum & Iron Chain / Anvil Clank
    for b_idx in range(16):
        t_bar = b_idx * bar
        # Double heartbeat lub-dub
        mix_into_loop(buf, t_bar + 0.0, frame_drum_buben(50.0, 0.52, vel=0.96, seed=1000 + b_idx), pan=0.0, gain=0.88)
        mix_into_loop(buf, t_bar + 0.26, frame_drum_buben(56.0, 0.42, vel=0.78, seed=1050 + b_idx), pan=0.0, gain=0.74)
        mix_into_loop(buf, t_bar + 1.0, frame_drum_buben(52.0, 0.50, vel=0.90, seed=1100 + b_idx), pan=0.0, gain=0.82)
        mix_into_loop(buf, t_bar + 1.5, frame_drum_buben(rim_hit=True, vel=0.82, seed=1150 + b_idx), pan=-0.28, gain=0.62)
        if b_idx % 4 == 0:
            mix_into_loop(buf, t_bar, sunken_russian_bell(note_hz("Eb3" if b_idx == 4 else "D3"), 3.8, vel=0.62, dark=True), pan=0.3, gain=0.65)

    # 2. Menacing Phrygian / Locrian Tremolo Bowed Gudok (D2, Eb2, Ab2, A2)
    iz_roots = ["D2", "Eb2", "D2", "Ab2", "D2", "Eb2", "Bb1", "A1"] * 2
    for b_idx, root in enumerate(iz_roots):
        g_low = bowed_gudok(note_hz(root), 1.95, vel=0.88, vib_depth=0.011, tremolo=True, seed=1200 + b_idx)
        mix_into_loop(buf, b_idx * bar, g_low, pan=-0.20 if b_idx % 2 == 0 else 0.20, gain=0.84)

    # 3. Wailing High Bowed Gudok Horror Motif with Glissandi
    wails = [
        (0.5 * bar, 1.5 * bar, "Eb4", "D4"),
        (2.0 * bar, 1.8 * bar, "D4", "F4"),
        (4.5 * bar, 1.5 * bar, "Ab4", "G4"),
        (6.0 * bar, 1.8 * bar, "G4", "Eb4"),
        (8.5 * bar, 1.5 * bar, "Bb4", "A4"),
        (10.0 * bar, 1.8 * bar, "A4", "Eb4"),
        (12.5 * bar, 1.5 * bar, "F4", "Eb4"),
        (14.0 * bar, 1.9 * bar, "D4", "Eb4"),
    ]
    for idx, (t0, d, nt, sl) in enumerate(wails):
        w = bowed_gudok(note_hz(nt), d, vel=0.82, vib_depth=0.013, tremolo=(idx % 2 == 1), slide_from=note_hz(sl), seed=1300 + idx)
        mix_into_loop(buf, t0, w, pan=0.22 * (1 if idx % 2 == 0 else -1), gain=0.78)

    # 4. Dark Dissonant Znamensky Choir Clusters (Phrygian seconds & fifths)
    clusters = [
        (0 * bar, 4.2 * bar, ["D2", "Eb2", "A2", "F3"], "u"),
        (4 * bar, 4.2 * bar, ["Eb2", "Bb2", "E3", "Ab3"], "o"),
        (8 * bar, 4.2 * bar, ["D2", "A2", "Eb3", "Bb3"], "a"),
        (12 * bar, 4.2 * bar, ["C#2", "A2", "E3", "Bb3"], "o"),
    ]
    for idx, (t0, d, notes, vw) in enumerate(clusters):
        ch = znamensky_choir_chord([note_hz(x) for x in notes], d, vowel=vw, vel=0.78, seed=1400 + idx)
        mix_into_loop(buf, t0, ch, pan=0.0, gain=0.86)

    out = apply_circular_stereo_reverb(buf, ir_l, ir_r, wet=0.38)
    save_wav(AUDIO_DIR / "music_battle_iznanka.wav", soft_master(out, 0.86))


def compose_ambience_candle_wind() -> None:
    """Seamless 14.0s stereo beeswax fire crackle & muffled northern wind draft."""
    dur = 14.0
    n = int(SR * dur)
    rng = np.random.default_rng(2026)
    t = np.arange(n, dtype=np.float32) / SR
    buf = np.zeros((n, 2), dtype=np.float32)

    # Warm low flame air rumble + gentle blizzard wind swell outside timber walls
    swell = 0.6 + 0.4 * np.sin(2.0 * np.pi * t / (dur / 2.0))
    for ch in range(2):
        fire_bed = butter_filter(rng.standard_normal(n).astype(np.float32), (65.0, 320.0), "bandpass", order=2) * 0.045
        wind = butter_filter(rng.standard_normal(n).astype(np.float32), (220.0, 860.0), "bandpass", order=2) * 0.025 * swell
        buf[:, ch] = fire_bed + wind

    # Organic beeswax wick micro-crackles
    for _ in range(95):
        pos = rng.integers(0, n - int(0.03 * SR))
        ln = int(rng.uniform(0.004, 0.018) * SR)
        pop_t = np.arange(ln, dtype=np.float32) / SR
        pop = rng.standard_normal(ln).astype(np.float32) * np.exp(-pop_t * rng.uniform(220.0, 520.0))
        pop = butter_filter(pop, (900.0, 5200.0), "bandpass", order=2) * rng.uniform(0.05, 0.19)
        pan_l = rng.uniform(0.4, 0.9)
        buf[pos : pos + ln, 0] += pop * pan_l
        buf[pos : pos + ln, 1] += pop * (1.2 - pan_l)

    save_wav(AUDIO_DIR / "amb_candle_wind.wav", soft_master(buf, 0.46))


# ==================== 16 TACTILE FOLEY & FOLK-HORROR SFX ====================
def forge_sfx(ir_l: np.ndarray, ir_r: np.ndarray) -> None:
    rng = np.random.default_rng(909)

    def stereo_wrap(mono: np.ndarray, width: float = 0.004, wet: float = 0.16) -> np.ndarray:
        off = max(1, int(width * SR))
        st = np.zeros((len(mono) + off, 2), dtype=np.float32)
        st[: len(mono), 0] = mono
        st[off : off + len(mono), 1] = mono * 0.96
        if wet > 0.01:
            st = apply_linear_stereo_reverb(st, ir_l, ir_r, wet=wet)
        return soft_master(st, 0.84)

    # 1. sfx_button.wav — Soft carved oak & brass latch click (pleasant, non-fatiguing)
    n = int(0.085 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    wood_tap = (
        np.sin(2.0 * np.pi * 285.0 * t) * np.exp(-75.0 * t)
        + 0.55 * np.sin(2.0 * np.pi * 620.0 * t) * np.exp(-120.0 * t)
        + butter_filter(rng.standard_normal(n).astype(np.float32), (400.0, 2200.0), "bandpass") * np.exp(-140.0 * t) * 0.35
    ).astype(np.float32)
    save_wav(AUDIO_DIR / "sfx_button.wav", soft_master(np.column_stack([wood_tap, wood_tap * 0.94]), 0.52))

    # 2. sfx_page.wav — Birch-bark / heavy vellum folio page turn
    n = int(0.24 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    env = np.maximum(0.0, np.sin(np.pi * np.clip(t / 0.22, 0.0, 1.0))) ** 1.4
    bark = butter_filter(rng.standard_normal(n).astype(np.float32), (550.0, 3800.0), "bandpass", order=2) * env
    thump = np.sin(2.0 * np.pi * 140.0 * t) * np.exp(-26.0 * t) * 0.22
    save_wav(AUDIO_DIR / "sfx_page.wav", stereo_wrap(bark * 0.65 + thump, 0.003, wet=0.08))

    # 3. sfx_card_pick.wav — Lifting a linen-backed wooden icon board
    n = int(0.14 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    brush = butter_filter(rng.standard_normal(n).astype(np.float32), (700.0, 3400.0), "bandpass") * np.exp(-34.0 * t) * np.minimum(1.0, t * 140.0)
    knock = np.sin(2.0 * np.pi * 210.0 * t) * np.exp(-48.0 * t) * 0.35
    save_wav(AUDIO_DIR / "sfx_card_pick.wav", stereo_wrap(brush * 0.55 + knock, 0.002, wet=0.06))

    # 4. sfx_card_play.wav — Placing larch icon board onto oak skete table
    n = int(0.26 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    whoosh = butter_filter(rng.standard_normal(n).astype(np.float32), (300.0, 1900.0), "bandpass") * np.exp(-35.0 * np.abs(t - 0.045))
    slap_t = np.maximum(0.0, t - 0.05)
    msk = (t >= 0.05).astype(np.float32)
    board = (
        np.sin(2.0 * np.pi * 142.0 * slap_t) * np.exp(-28.0 * slap_t)
        + 0.5 * np.sin(2.0 * np.pi * 315.0 * slap_t) * np.exp(-46.0 * slap_t)
    ) * msk
    save_wav(AUDIO_DIR / "sfx_card_play.wav", stereo_wrap(whoosh * 0.38 + board * 0.72, 0.003, wet=0.12))

    # 5. sfx_hit.wav — Visceral timber-and-iron combat strike
    n = int(0.42 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    sub = frame_drum_buben(54.0, 0.42, vel=0.95, seed=12)
    crunch = butter_filter(rng.standard_normal(n).astype(np.float32), (350.0, 2900.0), "bandpass") * np.exp(-26.0 * t)
    iron = (np.sin(2.0 * np.pi * 418.0 * t) + 0.6 * np.sin(2.0 * np.pi * 685.0 * t)) * np.exp(-22.0 * t) * 0.25
    save_wav(AUDIO_DIR / "sfx_hit.wav", stereo_wrap(sub * 0.85 + crunch * 0.52 + iron, 0.004, wet=0.18))

    # 6. sfx_ward.wav — Resonant brass oklad & plucked Gusli protective fifth
    d1 = karplus_gusli(note_hz("D4"), 0.72, vel=0.82, bright=0.52, seed=41)
    d2 = karplus_gusli(note_hz("A4"), 0.66, vel=0.76, bright=0.56, seed=42)
    w_buf = np.zeros(int(0.75 * SR), dtype=np.float32)
    w_buf[: len(d1)] += d1 * 0.7
    off = int(0.045 * SR)
    w_buf[off : off + len(d2)] += d2 * 0.65
    t = np.arange(len(w_buf), dtype=np.float32) / SR
    brass = np.sin(2.0 * np.pi * note_hz("D5") * t) * np.exp(-8.5 * t) * 0.14
    save_wav(AUDIO_DIR / "sfx_ward.wav", stereo_wrap(w_buf + brass, 0.006, wet=0.28))

    # 7. sfx_stitch.wav — Taut linen thread pulled twice through pierced wood + bone needle snap
    n = int(0.62 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    pull1 = butter_filter(rng.standard_normal(n).astype(np.float32), (1100.0, 4600.0), "bandpass") * np.exp(-45.0 * np.abs(t - 0.09))
    pull2 = butter_filter(rng.standard_normal(n).astype(np.float32), (1300.0, 4900.0), "bandpass") * np.exp(-40.0 * np.abs(t - 0.27))
    snap_t = np.maximum(0.0, t - 0.36)
    snap_m = (t >= 0.36).astype(np.float32)
    knot_pluck = np.zeros(n, dtype=np.float32)
    kp = karplus_gusli(note_hz("A3"), 0.26, vel=0.85, bright=0.35, seed=77)
    knot_pluck[int(0.36 * SR) : int(0.36 * SR) + len(kp)] = kp[: n - int(0.36 * SR)]
    throb = np.sin(2.0 * np.pi * 62.0 * snap_t) * np.exp(-12.0 * snap_t) * snap_m * 0.48
    save_wav(AUDIO_DIR / "sfx_stitch.wav", stereo_wrap(pull1 * 0.65 + pull2 * 0.72 + knot_pluck * 0.55 + throb, 0.004, wet=0.18))

    # 8. sfx_wax_seal.wav — Heavy molten beeswax stamp press («Конец хода»)
    n = int(0.36 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    thud = frame_drum_buben(58.0, 0.36, vel=0.82, seed=88)
    squish = butter_filter(rng.standard_normal(n).astype(np.float32), (250.0, 1400.0), "bandpass") * np.exp(-24.0 * t) * 0.35
    brass_ring = np.sin(2.0 * np.pi * 528.0 * t) * np.exp(-20.0 * t) * 0.16
    save_wav(AUDIO_DIR / "sfx_wax_seal.wav", stereo_wrap(thud * 0.78 + squish + brass_ring, 0.003, wet=0.14))

    # 9. sfx_bell.wav — Deep sunken cast-bronze bell toll
    bell = sunken_russian_bell(note_hz("D3"), 2.2, vel=0.92, dark=False)
    save_wav(AUDIO_DIR / "sfx_bell.wav", stereo_wrap(bell, 0.008, wet=0.36))

    # 10. sfx_flip.wav — Eerie Iznanka mirror whisper & bowed downward glissando
    g_gliss = bowed_gudok(note_hz("Eb3"), 0.72, vel=0.85, vib_depth=0.012, slide_from=note_hz("A3"), seed=66)
    n = len(g_gliss)
    t = np.arange(n, dtype=np.float32) / SR
    whisp = resonator_bank(
        rng.standard_normal(n).astype(np.float32),
        [(520.0, 5.0, 0.35), (1180.0, 6.0, 0.28), (2450.0, 8.0, 0.18)],
    ) * (np.maximum(0.0, np.sin(np.pi * np.clip(t / 0.70, 0.0, 1.0))) ** 1.5)
    save_wav(AUDIO_DIR / "sfx_flip.wav", stereo_wrap(g_gliss * 0.75 + whisp * 0.36, 0.009, wet=0.34))

    # 11. sfx_candle_up.wav — Beeswax flame flare whoosh + warm crackle + harmonic
    n = int(0.52 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    flare = butter_filter(rng.standard_normal(n).astype(np.float32), (240.0, 2200.0), "bandpass") * np.exp(-9.5 * t) * np.minimum(1.0, t * 38.0)
    harm = karplus_gusli(note_hz("F4"), 0.52, vel=0.62, bright=0.45, seed=55)
    save_wav(AUDIO_DIR / "sfx_candle_up.wav", stereo_wrap(flare * 0.58 + harm * 0.48, 0.005, wet=0.22))

    # 12. sfx_candle_down.wav — Snuffed wick hiss + dark puff of wind
    n = int(0.48 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    hiss = butter_filter(rng.standard_normal(n).astype(np.float32), (1400.0, 5500.0), "bandpass") * np.exp(-11.0 * t) * np.minimum(1.0, t * 90.0)
    puff = butter_filter(rng.standard_normal(n).astype(np.float32), (90.0, 420.0), "bandpass") * np.exp(-8.0 * t)
    low_pl = bowed_gudok(note_hz("D2"), 0.48, vel=0.65, seed=59)
    save_wav(AUDIO_DIR / "sfx_candle_down.wav", stereo_wrap(hiss * 0.42 + puff * 0.55 + low_pl * 0.55, 0.005, wet=0.20))

    # 13. sfx_coins.wav — Old silver wire-coins («чешуйки») clinking on oak
    n = int(0.46 * SR)
    coins = np.zeros(n, dtype=np.float32)
    for idx, (dt, f_base) in enumerate([(0.0, 2840.0), (0.055, 3320.0), (0.115, 2610.0), (0.19, 3580.0)]):
        i0 = int(dt * SR)
        ln = n - i0
        ct = np.arange(ln, dtype=np.float32) / SR
        ring = (
            np.sin(2.0 * np.pi * f_base * ct)
            + 0.65 * np.sin(2.0 * np.pi * (f_base * 1.47) * ct)
            + 0.35 * np.sin(2.0 * np.pi * (f_base * 2.11) * ct)
        ) * np.exp(-26.0 * ct) * (0.85 ** idx)
        coins[i0:] += ring.astype(np.float32) * 0.28
    save_wav(AUDIO_DIR / "sfx_coins.wav", stereo_wrap(coins, 0.004, wet=0.16))

    # 14. sfx_relic.wav — Bronze censer & Znamensky sacred resonance
    ch = znamensky_choir_chord([note_hz("D3"), note_hz("A3")], 0.78, vowel="o", vel=0.72, seed=91)
    bl = sunken_russian_bell(note_hz("A3"), 0.78, vel=0.58, dark=False)
    save_wav(AUDIO_DIR / "sfx_relic.wav", stereo_wrap(ch * 0.8 + bl * 0.55, 0.007, wet=0.30))

    # 15. sfx_victory.wav — Radiant dawn cadence over the White Sea
    dur = 2.6
    vbuf = np.zeros((int(dur * SR), 2), dtype=np.float32)
    v_ch = znamensky_choir_chord([note_hz("D2"), note_hz("A2"), note_hz("D3"), note_hz("F#3")], 2.5, vowel="a", vel=0.82, seed=301)
    mix_into_loop(vbuf, 0.0, v_ch, pan=0.0, gain=0.85)
    for idx, nt in enumerate(["D3", "A3", "D4", "F#4", "A4"]):
        pl = karplus_gusli(note_hz(nt), 2.1 - idx * 0.12, vel=0.82, bright=0.62, seed=310 + idx)
        mix_into_loop(vbuf, idx * 0.09, pl, pan=-0.25 + idx * 0.12, gain=0.68)
    mix_into_loop(vbuf, 0.05, sunken_russian_bell(note_hz("D4"), 2.4, vel=0.65), pan=0.15, gain=0.58)
    save_wav(AUDIO_DIR / "sfx_victory.wav", soft_master(apply_linear_stereo_reverb(vbuf, ir_l, ir_r, wet=0.36), 0.85))

    # 16. sfx_defeat.wav — Snuffed candle, freezing blizzard & funeral knell
    dur = 2.6
    dbuf = np.zeros((int(dur * SR), 2), dtype=np.float32)
    d_gd = bowed_gudok(note_hz("D2"), 2.4, vel=0.85, vib_depth=0.008, slide_from=note_hz("Eb2"), seed=401)
    mix_into_loop(dbuf, 0.0, d_gd, pan=-0.1, gain=0.88)
    mix_into_loop(dbuf, 0.0, sunken_russian_bell(note_hz("A2"), 2.5, vel=0.78, dark=True), pan=0.15, gain=0.75)
    dt = np.arange(int(dur * SR), dtype=np.float32) / SR
    gust = butter_filter(rng.standard_normal(len(dt)).astype(np.float32), (180.0, 1400.0), "bandpass") * np.exp(-1.6 * dt) * 0.25
    mix_into_loop(dbuf, 0.0, gust, pan=0.0, gain=0.8)
    save_wav(AUDIO_DIR / "sfx_defeat.wav", soft_master(apply_linear_stereo_reverb(dbuf, ir_l, ir_r, wet=0.40), 0.84))


def main() -> None:
    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    print("Building stereo Old-Believer wooden skete convolution IR...")
    ir_l, ir_r = make_skete_reverb_ir(rt60=2.45, dur=2.6)
    print("Composing Track 1/4: music_cover.wav («Чёрное Миро»)...")
    compose_music_cover(ir_l, ir_r)
    print("Composing Track 2/4: music_trail.wav («Тропа за Выгом»)...")
    compose_music_trail(ir_l, ir_r)
    print("Composing Track 3/4: music_battle_lik.wav («Скитский Дозор»)...")
    compose_music_battle_lik(ir_l, ir_r)
    print("Composing Track 4/4: music_battle_iznanka.wav («Зов Шестикрыла»)...")
    compose_music_battle_iznanka(ir_l, ir_r)
    print("Composing stereo fire & northern wind ambience: amb_candle_wind.wav...")
    compose_ambience_candle_wind()
    print("Forging 16 acoustic foley & folk-horror SFX WAVs...")
    forge_sfx(ir_l, ir_r)
    total_mb = sum(p.stat().st_size for p in AUDIO_DIR.glob("*.wav")) / (1024 * 1024)
    print(f"Done! Forged {len(list(AUDIO_DIR.glob('*.wav')))} WAV files ({total_mb:.2f} MB) in {AUDIO_DIR}")


if __name__ == "__main__":
    main()
