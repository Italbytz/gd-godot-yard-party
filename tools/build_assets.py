#!/usr/bin/env python3
"""
CLI Asset Pipeline for gd-godot-yard-party:
  1. 3 Seamless Party-Arcade Music Loops via FluidSynth + FFmpeg:
       - music_lobby.ogg (122 BPM, 4 bars)
       - music_minigame.ogg (140 BPM, 8 bars)
       - music_victory.ogg (128 BPM, 4 bars)
  2. 11 Minigame & UI SFX via NumPy DSP + SoX + FFmpeg:
       - sfx_jump, sfx_bump, sfx_hit, sfx_explosion, sfx_eliminate,
         sfx_pickup, sfx_score, sfx_alert, sfx_fail, sfx_action, sfx_round_win
"""

from __future__ import annotations

import shutil
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
MUSIC_DIR = ROOT / "assets" / "audio" / "music"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
MUSIC_DIR.mkdir(parents=True, exist_ok=True)
SFX_DIR.mkdir(parents=True, exist_ok=True)

_PKG_ROOT = ROOT.parents[4] / "packages" / "python" / "pypi-agentic-asset-pipeline"
if _PKG_ROOT.is_dir() and str(_PKG_ROOT) not in sys.path:
    sys.path.insert(0, str(_PKG_ROOT))

from agentic_asset_pipeline import (
    add_midi_note as _add_note,
    find_soundfont,
    render_midi_loop,
    save_dsp_ogg,
)


def _render_midi_loop(out_name: str, bpm: int, bars_count: int, events: list, sf2: str, tpq: int = 480) -> None:
    out_ogg = render_midi_loop(MUSIC_DIR / f"{out_name}.ogg", bpm, bars_count, events, sf2, tpq)
    print("  -> Music:", out_ogg.name)


def generate_music() -> None:
    sf2 = find_soundfont()
    if not (shutil.which("fluidsynth") and shutil.which("ffmpeg") and sf2):
        print("Skipping music: fluidsynth/ffmpeg/soundfont missing")
        return

    tpq = 480
    bar_len = tpq * 4
    s16 = tpq // 4

    # 1. Lobby Theme: "Yard Party Warmup" (122 BPM, 4 bars, F Major / Lydian vibe)
    ev_l = [
        (0, b"\xFF\x51\x03" + struct.pack(">I", int(60_000_000 / 122))[1:]),
        (0, bytes([0xC0, 12])), (0, bytes([0xC1, 33])), (0, bytes([0xC2, 61])),  # Marimba, Finger Bass, Brass
        (0, bytes([0xB0, 91, 80])), (0, bytes([0xB2, 91, 70])), (0, bytes([0xB9, 91, 45])),
    ]
    l_bars = [(41, [53, 57, 60]), (43, [55, 59, 62]), (45, [57, 60, 64]), (48, [60, 64, 67])]
    l_mel = [(0, 0, 2), (2, 2, 2), (4, 1, 2), (6, 2, 2), (8, 0, 2), (10, 1, 2), (12, 2, 4)]
    for lp in range(2):
        off = lp * 4 * bar_len
        for bi, (root, chd) in enumerate(l_bars):
            t0 = off + bi * bar_len
            for s in [0, 3, 6, 8, 11, 14]:
                _add_note(ev_l, 1, root + (12 if s in (6, 14) else 0), 102, t0 + s * s16, s16 * 2 - 10)
            for s in [0, 6, 12]:
                for p in chd:
                    _add_note(ev_l, 2, p, 78, t0 + s * s16, s16 * 2)
            for s, idx, d in l_mel:
                _add_note(ev_l, 0, chd[idx] + 12, 104, t0 + s * s16, d * s16 - 15)
            for s in range(16):
                st = t0 + s * s16
                if s in (0, 6, 8):
                    _add_note(ev_l, 9, 36, 112, st, s16 * 2)
                if s in (4, 12):
                    _add_note(ev_l, 9, 38, 100, st, s16 * 2)
                _add_note(ev_l, 9, 46 if s % 4 == 2 else 42, 72, st, s16 // 2)
    _render_midi_loop("music_lobby", 122, 4, ev_l, sf2, tpq)

    # 2. Minigame Theme: "Arcade Frenzy" (140 BPM, 8 bars, C Major / Mixolydian)
    ev_m = [
        (0, b"\xFF\x51\x03" + struct.pack(">I", int(60_000_000 / 140))[1:]),
        (0, bytes([0xC0, 80])), (0, bytes([0xC1, 38])), (0, bytes([0xC2, 62])),  # Square Lead, Synth Bass, Synth Brass
        (0, bytes([0xB0, 91, 75])), (0, bytes([0xB2, 91, 70])), (0, bytes([0xB9, 91, 50])),
    ]
    m_bars = [
        (36, [48, 52, 55]), (43, [55, 59, 62]), (45, [57, 60, 64]), (41, [53, 57, 60]),
        (36, [48, 52, 55]), (38, [50, 53, 57]), (43, [55, 59, 62]), (43, [55, 59, 62]),
    ]
    m_lead = [(0, 0, 2), (2, 1, 2), (4, 2, 2), (6, 1, 2), (8, 2, 2), (10, 0, 2), (12, 1, 2), (14, 2, 2)]
    for lp in range(2):
        off = lp * 8 * bar_len
        for bi, (root, chd) in enumerate(m_bars):
            t0 = off + bi * bar_len
            if bi in (0, 4):
                _add_note(ev_m, 9, 49, 108, t0, bar_len)
            for s in range(16):
                st = t0 + s * s16
                if s % 2 == 0:
                    _add_note(ev_m, 1, root + (12 if s % 4 == 2 else 0), 112 if s % 4 == 0 else 84, st, s16 - 10)
                if s in (0, 8):
                    _add_note(ev_m, 9, 36, 120, st, s16 * 2)
                if s in (4, 12):
                    _add_note(ev_m, 9, 38, 112, st, s16 * 2)
                _add_note(ev_m, 9, 42, 76, st, s16 // 2)
            for s in [0, 4, 8, 12]:
                for p in chd:
                    _add_note(ev_m, 2, p + 12, 82, t0 + s * s16, s16 * 2)
            for s, idx, d in m_lead:
                _add_note(ev_m, 0, chd[idx] + 24, 108, t0 + s * s16, d * s16 - 12)
    _render_midi_loop("music_minigame", 140, 8, ev_m, sf2, tpq)

    # 3. Victory Theme: "Podium Celebration" (128 BPM, 4 bars, G Major)
    ev_v = [
        (0, b"\xFF\x51\x03" + struct.pack(">I", int(60_000_000 / 128))[1:]),
        (0, bytes([0xC0, 56])), (0, bytes([0xC1, 33])), (0, bytes([0xC2, 9])),  # Trumpet, Bass, Glockenspiel
        (0, bytes([0xB0, 91, 90])), (0, bytes([0xB2, 91, 85])), (0, bytes([0xB9, 91, 55])),
    ]
    v_bars = [(43, [55, 59, 62]), (40, [52, 55, 59]), (36, [48, 52, 55]), (38, [50, 54, 57])]
    v_mel = [(0, 0, 3), (3, 1, 1), (4, 2, 4), (8, 1, 2), (10, 2, 2), (12, 2, 4)]
    for lp in range(2):
        off = lp * 4 * bar_len
        for bi, (root, chd) in enumerate(v_bars):
            t0 = off + bi * bar_len
            for s in [0, 4, 8, 12]:
                _add_note(ev_v, 1, root, 106, t0 + s * s16, s16 * 3)
            for s, idx, d in v_mel:
                _add_note(ev_v, 0, chd[idx] + 12, 104, t0 + s * s16, d * s16 - 12)
                _add_note(ev_v, 2, chd[idx] + 24, 92, t0 + s * s16, d * s16 - 12)
            for s in range(16):
                st = t0 + s * s16
                if s in (0, 8):
                    _add_note(ev_v, 9, 36, 110, st, s16 * 2)
                if s in (4, 12):
                    _add_note(ev_v, 9, 38, 102, st, s16 * 2)
                if s % 2 == 0:
                    _add_note(ev_v, 9, 42, 74, st, s16)
    _render_midi_loop("music_victory", 128, 4, ev_v, sf2, tpq)


def generate_sfx() -> None:
    if not shutil.which("ffmpeg"):
        print("Skipping SFX: ffmpeg missing")
        return

    sr = 44100
    rng = np.random.default_rng(42)

    def _save(name: str, samples: np.ndarray, sox_fx: list[str] | None = None) -> None:
        out = save_dsp_ogg(SFX_DIR / f"{name}.ogg", samples, sox_fx=sox_fx, sr=sr)
        print("  -> SFX:", out.name)

    # 1. Jump (snappy rising boing)
    t = np.linspace(0, 0.16, int(sr * 0.16), endpoint=False)
    freq = 240.0 + 480.0 * (t / 0.16) ** 0.7
    env = np.exp(-t * 14.0)
    _save("sfx_jump", np.sin(2 * np.pi * np.cumsum(freq) / sr) * env * 0.85, ["reverb", "18", "40", "70"])

    # 2. Bump (bouncy rubber impact)
    t = np.linspace(0, 0.14, int(sr * 0.14), endpoint=False)
    freq = 220.0 * np.exp(-t * 12.0) + 90.0
    env = np.exp(-t * 22.0)
    _save("sfx_bump", np.tanh(np.sin(2 * np.pi * np.cumsum(freq) / sr) * 1.8) * env * 0.9, ["reverb", "15", "30", "60"])

    # 3. Hit (punchy thud + transient)
    t = np.linspace(0, 0.18, int(sr * 0.18), endpoint=False)
    body = np.sin(2 * np.pi * np.cumsum(190.0 * np.exp(-t * 18.0) + 55.0) / sr) * np.exp(-t * 18.0)
    snap = rng.uniform(-1, 1, len(t)) * np.exp(-t * 60.0) * 0.5
    _save("sfx_hit", np.tanh((body + snap) * 1.6) * 0.85, ["compand", "0.01,0.1", "-60,-60,-20,-10,0,-2", "0", "-60", "0.01"])

    # 4. Explosion (deep sub-boom + filtered noise crackle)
    t = np.linspace(0, 0.55, int(sr * 0.55), endpoint=False)
    boom = np.sin(2 * np.pi * np.cumsum(110.0 * np.exp(-t * 6.5) + 32.0) / sr) * np.exp(-t * 6.0)
    noise = rng.uniform(-1, 1, len(t)) * np.exp(-t * 8.0)
    _save("sfx_explosion", np.tanh((boom * 0.8 + noise * 0.6) * 2.0) * 0.85, ["lowpass", "2400", "reverb", "40", "60", "90"])

    # 5. Eliminate (descending arcade KO)
    t = np.linspace(0, 0.36, int(sr * 0.36), endpoint=False)
    freq = 540.0 * np.exp(-t * 4.5) + 95.0
    env = np.exp(-t * 6.5)
    sig = (np.sin(2 * np.pi * np.cumsum(freq) / sr) + 0.35 * np.sin(4 * np.pi * np.cumsum(freq) / sr)) * env * 0.7
    _save("sfx_eliminate", sig, ["reverb", "30", "50", "80"])

    # 6. Pickup (bright two-step ascending chime)
    t = np.linspace(0, 0.22, int(sr * 0.22), endpoint=False)
    f = np.where(t < 0.08, 660.0, 990.0)
    env = np.where(t < 0.08, np.exp(-t * 20.0), np.exp(-(t - 0.08) * 14.0))
    sig = (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(4 * np.pi * f * t)) * env * 0.75
    _save("sfx_pickup", sig, ["reverb", "25", "45", "75"])

    # 7. Score (rewarding major triad arpeggio)
    t = np.linspace(0, 0.32, int(sr * 0.32), endpoint=False)
    f = np.where(t < 0.08, 523.25, np.where(t < 0.16, 659.25, 783.99))
    t_seg = np.where(t < 0.08, t, np.where(t < 0.16, t - 0.08, t - 0.16))
    env = np.exp(-t_seg * 13.0)
    sig = (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(4 * np.pi * f * t)) * env * 0.75
    _save("sfx_score", sig, ["reverb", "30", "50", "85"])

    # 8. Alert (attention bell / gong)
    t = np.linspace(0, 0.28, int(sr * 0.28), endpoint=False)
    sig = (np.sin(2 * np.pi * 880.0 * t) + 0.5 * np.sin(2 * np.pi * 1320.0 * t)) * np.exp(-t * 10.0) * 0.7
    _save("sfx_alert", sig, ["reverb", "35", "55", "85"])

    # 9. Fail (short low buzzer)
    t = np.linspace(0, 0.22, int(sr * 0.22), endpoint=False)
    sq = np.sign(np.sin(2 * np.pi * 155.0 * t)) * 0.5 + np.sin(2 * np.pi * 150.0 * t) * 0.4
    _save("sfx_fail", sq * np.exp(-t * 9.0) * 0.65, ["lowpass", "1100", "reverb", "20", "40", "70"])

    # 10. Action (light whoosh / pulse / paddle)
    t = np.linspace(0, 0.13, int(sr * 0.13), endpoint=False)
    freq = 360.0 + 260.0 * (t / 0.13)
    noise = rng.uniform(-1, 1, len(t)) * 0.25
    sig = (np.sin(2 * np.pi * np.cumsum(freq) / sr) * 0.7 + noise) * np.exp(-t * 20.0) * 0.75
    _save("sfx_action", sig, ["highpass", "220", "reverb", "15", "30", "60"])

    # 11. Round Win (bright fanfare chord)
    t = np.linspace(0, 0.55, int(sr * 0.55), endpoint=False)
    chord = (
        np.sin(2 * np.pi * 523.25 * t)
        + np.sin(2 * np.pi * 659.25 * t)
        + np.sin(2 * np.pi * 783.99 * t)
        + 0.6 * np.sin(2 * np.pi * 1046.5 * t)
    ) / 3.6
    env = np.minimum(t / 0.02, 1.0) * np.exp(-t * 4.5)
    _save("sfx_round_win", chord * env * 0.85, ["reverb", "40", "60", "90"])


if __name__ == "__main__":
    print("Building Yard Party audio assets...")
    generate_music()
    generate_sfx()
    print("Done.")
