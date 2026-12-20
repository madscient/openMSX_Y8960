"""pcm-mute.tcl の録音を判定する。
   check-pcm-mute.py <出力ディレクトリ>
すべて通れば 0、どれかが落ちれば 1 を返す。"""
import math
import sys
import wave

import numpy as np

OUT = sys.argv[1]
failed = 0


def check(name, ok, detail):
    global failed
    print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
    if not ok:
        failed += 1


def level(name):
    """最終ミックスの山（LSB）と、後ろ 2/3 の、直流を除いた実効値"""
    with wave.open(f"{OUT}/{name}.wav", 'rb') as w:
        assert w.getsampwidth() == 2
        a = np.frombuffer(w.readframes(w.getnframes()), dtype='<i2').astype(np.float64)
    assert len(a) > 1000, f"{name}: only {len(a)} samples"
    return float(np.abs(a).max()), float(a[len(a) // 3:].std())


def sounds(name, ref=None):
    _, rms = level(name)
    if ref is None:
        check(f'{name} sounds', rms > 100, f"rms {rms:.0f} LSB")
    else:
        db = 20 * math.log10(max(rms, 1e-9) / max(ref, 1e-9))
        check(f'{name} as loud as before', abs(db) < 0.2, f"{db:+.3f} dB")
    return rms


def silent(name):
    peak, _ = level(name)
    check(f'{name} silent', peak < 3, f"peak {peak:.0f} LSB")


silent('power')
ssg = None
for s in ['ssg', 'scc', 'opll', 'opl2', 'opm', 'key', 'pcm']:
    before = sounds(f'{s}-before')
    if s == 'ssg':
        ssg = before
    silent(f'{s}-muted')
    sounds(f'{s}-on', before)

silent('reset')
sounds('reset-on', ssg)
for s in ['plain', 'muted']:
    for kind in ['save', 'load']:
        with open(f"{OUT}/{kind}-{s}.txt") as f:
            text = f.read().strip()
        check(f'{kind} {s}', text == f'{kind} OK', text)
sounds('state-plain', ssg)
silent('state-muted')
sounds('state-on', ssg)

print('RESULT', 'ALL PASS' if failed == 0 else f'FAILED {failed}')
sys.exit(1 if failed else 0)
