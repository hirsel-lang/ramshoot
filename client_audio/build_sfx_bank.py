#!/usr/bin/env python3
"""Builds the recorded one-shot bank: assets/audio/*.wav and client_audio/sfx_bank.hirsel.

Two steps, run from the repository root:

    # 1. Cut, filter and level the CC0 source recordings (needs ffmpeg) into assets/audio/*.wav.
    uv run --no-project --python 3.12 --with numpy==2.1.3 --with scipy==1.14.1 \
        python3 client_audio/build_sfx_bank.py prepare SOURCES_DIR
    # 2. Layer and embed assets/audio/*.wav into client_audio/sfx_bank.hirsel.
    uv run --no-project --python 3.12 --with numpy==2.1.3 --with scipy==1.14.1 \
        python3 client_audio/build_sfx_bank.py bank

SOURCES_DIR holds the downloads named in assets/audio/CREDITS.md under the relative paths in
`CLIPS` below; each is checked against its pinned sha256. Every clip becomes 48 kHz mono PCM16:
the first transient at or after `start`, `length` seconds long, a 30 Hz high-pass, the air above
6 kHz and the 2-6 kHz presence band cut until each is under the clip's share, and a cosine fade
over the last quarter. The bank step measures each layered clip the way `law_cue_measures` does (dry
centre render at half amplitude per channel, K-weighted 400 ms momentary maximum) and stores the
gain that puts it at its `lufs` target, so retuning a level never touches the recording, then
formats the file with `$HIRSEL fmt` (default: the Ramshoot toolchain's `hirsel`).
"""
from __future__ import annotations

import hashlib
import os
import subprocess
import sys
import wave
import zlib
from base64 import b64encode
from pathlib import Path

import numpy as np
from scipy import signal

SR = 48000
ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "assets" / "audio"
OUT = ROOT / "client_audio" / "sfx_bank.hirsel"
CEILING = 0.8912509381337456  # -1 dBTP, `MASTER_CEILING`

FIREARMS = "firearm/Prepared SFX Library/"
# name, [(source, start s, gain, pitch)], length s, LUFS target, max 2-6 kHz share, max >6 kHz share
CLIPS = [
    ("gun_rifle", [(FIREARMS + "AR-15/D_32P.wav", 0.0, 1.0, 1.0)], 0.45, -25.0, 0.05, 0.05),
    ("gun_smg", [(FIREARMS + "PPSh/P_30P.wav", 0.0, 1.0, 1.0)], 0.30, -26.5, 0.10, 0.05),
    ("gun_lmg", [(FIREARMS + "AK-47/C_28P.wav", 0.0, 1.0, 1.0)], 0.50, -24.5, 0.10, 0.05),
    ("gun_sniper", [(FIREARMS + "Mosin Nagant/M_21P.wav", 0.0, 1.0, 1.0)], 0.75, -23.0, 0.10,
     0.05),
    ("gun_shotgun", [(FIREARMS + "Nova/O_21P.wav", 0.0, 1.0, 1.0)], 0.55, -23.5, 0.10, 0.05),
    ("gun_rocket", [(FIREARMS + "Model 12/K_22P.wav", 0.0, 1.0, 0.6)], 0.85, -21.0, 0.10, 0.05),
    ("gun_dmr", [(FIREARMS + "SKS/U_14P.wav", 0.0, 1.0, 1.0)], 0.55, -24.5, 0.10, 0.05),
    ("gun_sidearm", [(FIREARMS + "Walther PPQ/X_39P.wav", 0.0, 1.0, 1.0)], 0.32, -27.0, 0.10,
     0.05),
    ("blast_frag", [("oga_explosion.wav", 0.0, 1.0, 1.0)], 0.95, -20.5, 0.12, 0.03),
    ("blast_rocket", [("sci-fi-sounds/Audio/lowFrequency_explosion_001.ogg", 0.0, 1.0, 1.0),
                      ("oga_explosion_dull.flac", 0.0, 0.6, 1.0)], 1.00, -19.0, 0.12, 0.03),
    ("blast_heavy", [("oga_Chunky_Explosion.mp3", 0.0, 1.0, 1.0)], 1.60, -18.0, 0.12, 0.03),
    ("glass", [("oga_glass_breaking.wav", 0.0, 1.0, 1.0)], 1.10, -26.5, 0.24, 0.10),
    ("reload_release", [("oga_assaultriflereload1_0.wav", 0.20, 1.0, 1.0)], 0.14, -31.0, 0.24,
     0.08),
    ("reload_out", [("oga_assaultriflereload1_0.wav", 1.00, 1.0, 1.0)], 0.15, -29.0, 0.24, 0.08),
    ("reload_in", [("oga_assaultriflereload1_0.wav", 1.15, 1.0, 1.0)], 0.25, -29.0, 0.24, 0.08),
    ("reload_rack", [("oga_gunreload1.wav", 1.22, 1.0, 1.0)], 0.28, -28.0, 0.24, 0.08),
    ("reload_pump", [("oga_shotguncock_0.wav", 0.0, 1.0, 1.0)], 0.42, -28.0, 0.24, 0.08),
    ("landing", [("impact-sounds/Audio/impactSoft_heavy_000.ogg", 0.0, 1.0, 1.0)], 0.35, -27.5,
     0.12, 0.03),
]

SOURCE_SHA256 = {
    FIREARMS + "AR-15/D_32P.wav":
        "acee9d2106b68fe5956225a19d7aedf943d97793817f9bda9d486a2b74b0a812",
    FIREARMS + "PPSh/P_30P.wav":
        "75621034e31c390edc44c963e00d44c995fb62ebcb11bec36ad7a752fafd4346",
    FIREARMS + "AK-47/C_28P.wav":
        "e0934c1d79192d2216db62fdf6ab57bf9d5d585267af367a1cfb21f0972a537d",
    FIREARMS + "Mosin Nagant/M_21P.wav":
        "970ed2322ba61579dc8afaefb4f25e6ae791a3acb1e6e23372ea948cfe2a97b3",
    FIREARMS + "Nova/O_21P.wav":
        "5661d0625e4634f19e6e316c13693b80c8e28cd9f716cf9c75c465153ae40815",
    FIREARMS + "Model 12/K_22P.wav":
        "ea19e9a0be4686054847a58b0a43f6be82fbe65345489f41aa02dbcf166d34d0",
    FIREARMS + "SKS/U_14P.wav":
        "ad33d11af79d73ec8b7a527a8aed948a086a0d764cec5a54d2e86887351d6c96",
    FIREARMS + "Walther PPQ/X_39P.wav":
        "d679a3cd87eae2898d984159f83544392932e6b77526045b672e3aaa9c2dda9f",
    "oga_explosion.wav":
        "df2594dcef5cf8f8f9b131828224fc47c9e3fdaf677bd9211d1b372dfde47177",
    "sci-fi-sounds/Audio/lowFrequency_explosion_001.ogg":
        "cdda50600a4928f2f1b8371224d53c171ac799c1cf2c30b11999508985250b3b",
    "oga_explosion_dull.flac":
        "a463ff6b4cc37321f646ddbe9ff326aef244dea33d3951bc2a833a27cc611bf9",
    "oga_Chunky_Explosion.mp3":
        "4de53bffac187e59d3f5b43096df2f8fcb4160076b65b71a67074947950e025f",
    "oga_glass_breaking.wav":
        "37d29069c885afe3f7ca639293fa679fb6511a6a1e54316f0e403e4493f502b3",
    "oga_assaultriflereload1_0.wav":
        "efb2d724d634eabe6ba8d3065686abca848bb7497d4d43a5e4aed5e5ea23016f",
    "oga_gunreload1.wav":
        "685cac6a184e3cc3ec09a25b6ddb1d6feffd86d469778f339aa423d384035c50",
    "oga_shotguncock_0.wav":
        "33e007321ba83301c861aef573f2c40b70bc62f8f24c0164877e6dd123e24371",
    "impact-sounds/Audio/impactSoft_heavy_000.ogg":
        "49e7ca88743fca974bb8676ea138b751cfd8f9033b5e7af8736c2a215d6edbc1",
}


def decode(path: Path, pitch: float) -> np.ndarray:
    # Pitch by resampling: decode at a rate `pitch` times the target, then read it as 48 kHz.
    rate = str(int(round(SR / pitch)))
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", rate,
                          "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype="<f4").astype(np.float64)


def onset(x: np.ndarray, start: int) -> int:
    seg = np.abs(x[start:])
    hit = int(np.flatnonzero(seg > 0.1 * seg.max())[0])
    return start + max(hit - int(0.0015 * SR), 0)


def bands(x: np.ndarray) -> tuple[float, float]:
    spectrum = np.abs(np.fft.rfft(x)) ** 2
    hz = np.fft.rfftfreq(len(x), 1 / SR)
    total = spectrum[hz >= 20].sum() + 1e-30
    return (spectrum[(hz >= 2000) & (hz < 6000)].sum() / total,
            spectrum[hz >= 6000].sum() / total)


def peaking(x: np.ndarray, hz: float, db: float, q: float) -> np.ndarray:
    a = 10 ** (db / 40)
    w = 2 * np.pi * hz / SR
    alpha = np.sin(w) / (2 * q)
    b = [1 + alpha * a, -2 * np.cos(w), 1 - alpha * a]
    den = [1 + alpha / a, -2 * np.cos(w), 1 - alpha / a]
    return signal.lfilter(b, den, x)


def shape(x: np.ndarray, presence_max: float, air_max: float) -> np.ndarray:
    x = signal.sosfilt(signal.butter(2, 30, "highpass", fs=SR, output="sos"), x)
    cutoff = 16000.0
    rolled = x
    while bands(rolled)[1] > air_max and cutoff > 2500:
        cutoff *= 0.9
        rolled = signal.sosfilt(signal.butter(4, cutoff, "lowpass", fs=SR, output="sos"), x)
    x = rolled
    depth = 0.0
    shaped = x
    while bands(shaped)[0] > presence_max and depth > -24:
        depth -= 1.0
        shaped = peaking(x, 3500.0, depth, 0.7)
    return shaped


def prepare(sources: Path) -> None:
    AUDIO.mkdir(parents=True, exist_ok=True)
    for name, parts, length, _lufs, presence_max, air_max in CLIPS:
        frames = int(round(length * SR))
        mix = np.zeros(frames)
        for source, start, gain, pitch in parts:
            path = sources / source
            digest = hashlib.sha256(path.read_bytes()).hexdigest()
            pinned = SOURCE_SHA256.get(source)
            if pinned != digest:
                sys.exit(f"{source}: sha256 {digest} is not the pinned {pinned}")
            x = decode(path, pitch)
            at = onset(x, int(start * SR))
            cut = x[at:at + frames]
            mix[:len(cut)] += gain * cut
        mix = shape(mix, presence_max, air_max)
        fade = int(frames * 0.25)
        mix[frames - fade:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, fade))
        mix *= 10 ** (-0.3 / 20) / np.abs(mix).max()
        pcm = np.round(mix * 32767).astype("<i2")
        with wave.open(str(AUDIO / f"{name}.wav"), "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(SR)
            out.writeframes(pcm.tobytes())
        presence, air = bands(mix)
        print(f"{name:15s} {length:5.2f}s 2-6k {presence * 100:4.1f}% >6k {air * 100:4.1f}%")


def read_wav(path: Path) -> np.ndarray:
    with wave.open(str(path), "rb") as src:
        assert src.getnchannels() == 1 and src.getsampwidth() == 2 and src.getframerate() == SR, \
            f"{path.name} must be 48 kHz mono PCM16"
        return np.frombuffer(src.readframes(src.getnframes()), dtype="<i2")


def k_weight(x: np.ndarray) -> np.ndarray:
    shelf = signal.lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285],
                           [1.0, -1.69065929318241, 0.73248077421585], x)
    return signal.lfilter([1.0, -2.0, 1.0], [1.0, -1.99004745483398, 0.99007225036621], shelf)


def momentary_max(x: np.ndarray) -> float:
    # Centre-panned dry render: each channel carries half the sample (`add_panned`, pan 0).
    padded = np.concatenate([0.5 * x, np.zeros(24000)])
    energy = 2 * k_weight(padded) ** 2
    acc = np.concatenate([[0.0], np.cumsum(energy)])
    window = 19200
    loudest = (acc[window:] - acc[:-window]).max()
    return -0.691 + 10 * np.log10(max(loudest / window, 1e-30))


def true_peak(x: np.ndarray) -> float:
    return float(np.abs(signal.resample_poly(x, 4, 1)).max())


# Source recording, playback rate, chest resonance, decay and dry LUFS.
# Derived voices reuse the licensed cuts rather than shipping duplicate WAVs.
REPORTS = {
    "gun_rifle": ("gun_rifle", 1., 113, .095, -24),
    "gun_smg": ("gun_smg", 1., 146, .060, -26),
    "gun_lmg": ("gun_lmg", 1., 93, .123, -23.5),
    "gun_sniper": ("gun_sniper", 1., 84, .152, -22),
    "gun_shotgun": ("gun_shotgun", 1., 101, .112, -23),
    "gun_rocket": ("gun_rocket", 1., 82, .185, -21),
    "gun_dmr": ("gun_dmr", 1., 107, .125, -24),
    "gun_sidearm": ("gun_sidearm", 1., 158, .058, -26.5),
    "gun_carbine": ("gun_rifle", 1.16, 136, .068, -25),
    "gun_tank": ("gun_rocket", .79, 80, .230, -20.5),
    "gun_coax": ("gun_lmg", 1.11, 120, .077, -24),
    "gun_auto": ("gun_dmr", .84, 89, .146, -22.5),
}


def design(name: str, x: np.ndarray) -> np.ndarray:
    """Print the layers into the bank once. Keep the original cuts as immutable inputs."""
    rng = np.random.default_rng(int.from_bytes(name.encode(), "little"))
    t = np.arange(len(x)) / SR

    def env(start, decay, attack=.001):
        age = np.maximum(0, t - start)
        return (1 - np.exp(-age / attack)) * np.exp(-age / decay)

    def noise(lo, hi):
        sos = signal.butter(2, (lo, hi), btype="bandpass", fs=SR, output="sos")
        n = signal.sosfilt(sos, rng.normal(size=len(t)))
        return n / np.std(n)

    def tone(hz, drop=0):
        # Integrate an exponentially falling frequency, with no phase reset at the sustain.
        return np.sin(2 * np.pi * (hz * t + drop * .028 * (1 - np.exp(-t / .028))))

    # Work in the same reference loudness for all source recordings.
    x = x * 10 ** ((-24 - momentary_max(x)) / 20)
    if name in REPORTS:
        _, _, body, decay, _ = REPORTS[name]
        heavy = name in ("gun_rocket", "gun_tank", "gun_auto")
        x += .23 * tone(body, body * .65) * env(.001, decay * .48)
        x += .046 * noise(130, 650) * env(.025, decay, .008)
        x += (.19 if heavy else .072) * tone(body * .53, 26) * env(.012, decay, .009)
        # Bolt and return, then two quiet, inharmonic brass bounces.
        if name != "gun_rocket":
            x += noise(1100, 4800) * (.085 * env(0, .003) + .032 * env(.032, .006))
            if not heavy:
                at = min(.34, t[-1] * .64)
                x += (.018 * tone(2170) + .010 * tone(3447) + .008 * noise(900, 4100)) * (
                    env(at, .019) + .47 * env(at + .052, .012))
        else:
            x += .069 * noise(240, 1500) * env(.022, .16, .025)
    elif name.startswith("blast_"):
        body = {"blast_frag": 57, "blast_rocket": 49, "blast_heavy": 42}[name]
        x += .27 * tone(body, 59) * env(.002, .139, .005)
        x += .083 * noise(165, 1150) * env(.008, .076, .003)
        # Irregular showers of fragments, each with a softer secondary bounce.
        grit = noise(700, 4200)
        for at in rng.uniform(.099, t[-1] * .88, 34):
            x += (.021 * grit + .041 * tone(rng.uniform(185, 870))) * (
                env(at, .008) + .39 * env(at + rng.uniform(.015, .062), .006))
    elif name == "landing":
        x += .035 * noise(460, 2700) * env(.047, .064, .021)
        x += .036 * tone(830) * env(.077, .012)
    else:
        raise ValueError(name)
    x *= .5 - .5 * np.cos(np.pi * np.minimum(1, (t[-1] - t) / .037))
    return np.rint(x * (31000 / np.max(np.abs(x)))).astype("<i2")


def bank() -> None:
    lines = ["// Generated by build_sfx_bank.py. Do not edit.",
             "//   Recordings and licences: assets/audio/CREDITS.md (all CC0)."]
    pcm = []
    table = []
    offset = 0
    targets = {name: lufs for name, _, _, lufs, _, _ in CLIPS}
    targets.update({name: row[-1] for name, row in REPORTS.items()})
    for name, lufs in targets.items():
        source, rate = REPORTS[name][:2] if name in REPORTS else (name, 1.)
        path = AUDIO / f"{source}.wav"
        samples = read_wav(path)
        x = samples.astype(np.float64) / 32768.0
        if rate != 1.:
            x = signal.resample_poly(x, 100, round(rate * 100))
        if name in REPORTS or name.startswith("blast_") or name == "landing":
            samples = design(name, x)
            x = samples.astype(np.float64) / 32768.0
        gain = 10 ** ((lufs - momentary_max(x)) / 20)
        peak = 0.5 * gain * true_peak(x)
        if peak > CEILING:
            sys.exit(f"{name}: the {lufs} LUFS gain puts the dry render at {peak:.3f} true peak")
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        lines.append(f"//   {name}: {len(samples)} frames from {source}.wav sha256:{digest}")
        table.append((name, offset, len(samples), gain))
        pcm.append(samples)
        offset += len(samples)
    raw = np.concatenate(pcm).astype("<i2").tobytes()
    packed = zlib.compress(raw, 9)
    lines.append(f"//   bank pcm16: raw={len(raw)} zlib={len(packed)} "
                 f"sha256:{hashlib.sha256(raw).hexdigest()}")
    lines.append("")
    lines.append("// One recorded clip: where its 48 kHz mono samples start in the bank, how many there")
    lines.append("// are, and the gain that puts its dry centre render at its category loudness.")
    lines.append("pub type SfxClip: cross {")
    lines.append("    offset: u64,")
    lines.append("    frames: u64,")
    lines.append("    gain: f64,")
    lines.append("}")
    lines.append("")
    for name, start, frames, gain in table:
        lines.append(f"pub const CLIP_{name.upper()}: SfxClip = SfxClip(offset: {start}u64, "
                     f"frames: {frames}u64,")
        lines.append(f"    gain: {gain:.6f})")
        lines.append("")
    lines.append(f"pub const SFX_BANK_FRAMES: u64 = {offset}u64")
    lines.append("")
    lines.append("/// Decodes every clip into one buffer of f32 samples, read with `read_f32_le`.")
    lines.append("pub fn sfx_bank() -> Bytes {")
    lines.append(f'    let text = "{b64encode(packed).decode()}"')
    lines.append("    let mut compressed: Bytes = list.new()")
    lines.append("    assert(std.base64.decode(mut compressed, string.as_bytes(text)))")
    lines.append("    let mut pcm: Bytes = list.new()")
    lines.append(f"    if let Error(_) = std.flate.decode(mut pcm, Zlib, compressed, {len(raw)}u64) {{")
    lines.append('        fail("the embedded sfx bank must inflate")')
    lines.append("    }")
    lines.append("    let mut bank = alloc_zero_bytes(SFX_BANK_FRAMES * 4u64)")
    lines.append("    for i in 0u64 .. SFX_BANK_FRAMES {")
    lines.append("        let sample: i16 = list.word_le(pcm, i * 2u64)")
    lines.append("        let value: f32 = float.from_int(sample)")
    lines.append("        write_f32_le(mut bank, i, value / 32768.0f32)")
    lines.append("    }")
    lines.append("    bank")
    lines.append("}")
    OUT.write_text("\n".join(lines) + "\n")
    hirsel = os.environ.get("HIRSEL", "/workspace/code/ramshoot-toolchain/CURRENT/hirsel")
    subprocess.run([hirsel, "fmt", str(OUT)], check=True)
    print(f"{OUT.relative_to(ROOT)}: {len(table)} clips, {offset} frames, zlib {len(packed)} bytes")


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "prepare":
        prepare(Path(sys.argv[2]))
    elif len(sys.argv) == 2 and sys.argv[1] == "bank":
        bank()
    else:
        sys.exit(__doc__)
