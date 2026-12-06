"""Builds the loop-ready music files from the Suno originals.

Reads assets/audio/music/source/<name>.mp3 (never modified), trims leading
silence, cuts the file at the loop end E, and blends the last X seconds before
E with the X seconds before the loop start S (raised-cosine crossfade), so
the end of the file flows into S. Writes assets/audio/music/<name>.ogg
(Vorbis) and prints the loop_offset (S minus the trimmed lead, in seconds)
that the .import file must carry.

The loop points were found by tools-side analysis (log-band and chroma
self-similarity over 3 to 16 s windows, then sample-level waveform alignment
and a nudge to the quietest 10 ms): see LOOPS below.

Usage: python3 -I tools/audio/music_loops.py
Needs ffmpeg with libvorbis and numpy.
"""
import json
import os
import subprocess
import sys

import numpy as np

SR = 48000
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "assets", "audio", "music", "source")
DST = os.path.join(ROOT, "assets", "audio", "music")
LEAD_THRESHOLD_DB = -50.0
BITRATE = "128k"

# name: loop start S and loop end E in samples of the decoded original at
# 48 kHz, and the seam crossfade in seconds.
LOOPS = {
    "title": {"S": 2234656, "E": 6605731, "xfade_s": 0.75},
    "tavern_lute": {"S": 2702448, "E": 7107999, "xfade_s": 0.5},
    "cellar": {"S": 2561440, "E": 6660621, "xfade_s": 0.75},
    # Elites has no literal repeat, so S and E pair the best onset-envelope
    # (beat phase) and timbre match, with a longer seam crossfade. Fights
    # rarely outlast the first pass (about 182 s).
    "elites": {"S": 5740032, "E": 8721312, "xfade_s": 1.5},
}


def decode(path: str) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-vn", "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).copy()


def build(name: str, spec: dict) -> dict:
    x = decode(os.path.join(SRC, name + ".mp3"))
    s, e = spec["S"], spec["E"]
    n = int(spec["xfade_s"] * SR)
    thr = 10 ** (LEAD_THRESHOLD_DB / 20)
    lead = int(np.argmax(np.abs(x).max(1) > thr))
    lead = min(lead, s - n)
    out = x[lead:e].copy()
    t = np.linspace(0.0, 1.0, n, endpoint=False, dtype=np.float32)
    fade_in = (0.5 - 0.5 * np.cos(np.pi * t))[:, None]
    tail = x[e - n:e] * (1.0 - fade_in) + x[s - n:s] * fade_in
    out[len(out) - n:] = tail
    # 4 ms fade in at the very start in case the trim lands mid-waveform.
    k = int(0.004 * SR)
    out[:k] *= np.linspace(0.0, 1.0, k, dtype=np.float32)[:, None]
    peak = float(np.abs(out).max())
    if peak > 0.98:
        out *= 0.98 / peak
    dst = os.path.join(DST, name + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-b:a", BITRATE, "-map_metadata", "-1", dst],
                   input=out.astype(np.float32).tobytes(), check=True)
    return {"name": name, "lead_trim_s": round(lead / SR, 4), "loop_offset_s": round((s - lead) / SR, 4),
            "length_s": round(len(out) / SR, 4), "loop_len_s": round((e - s) / SR, 4),
            "bytes": os.path.getsize(dst)}


if __name__ == "__main__":
    names = sys.argv[1:] or list(LOOPS)
    print(json.dumps([build(n, LOOPS[n]) for n in names], indent=1))
