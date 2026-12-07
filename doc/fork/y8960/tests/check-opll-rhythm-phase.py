"""opll-rhythm-phase.tcl の録音を判定する。
   check-opll-rhythm-phase.py <出力ディレクトリ>
すべて通れば 0、どれかが落ちれば 1 を返す。

両方を 100Hz から 3kHz の帯域に絞る。最終ミックスにだけミキサーの直流の除去が掛かっていて、HH の
低い帯域が両者で違うため（絞らないと HH の |r| は 0.77 前後にとどまる）。チャンネルの録音（OPLL の
出力の速さ）は、その速さのまま絞ってから最終ミックスの速さに直線補間で写す。ずれを ±10ms で探して、
相関の絶対値が最大の所の符号を読む。
"""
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


def read(path):
    with wave.open(path, 'rb') as w:
        ch, rate, n = w.getnchannels(), w.getframerate(), w.getnframes()
        a = np.frombuffer(w.readframes(n), dtype='<i2').reshape(-1, ch).astype(np.float64)
    return a, rate


def bandpass(x, rate, high=3000.0, low=100.0):
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / rate)
    spec[(f > high) | (f < low)] = 0
    return np.fft.irfft(spec, len(x))


def phase(name):
    mix, rate = read(f"{OUT}/{name}.wav")
    chan, crate = read(f"{OUT}/{name}_ch.wav")
    left = bandpass(mix[:, 0] - mix[:, 0].mean(), rate)
    src = bandpass(chan[:, 0] - chan[:, 0].mean(), crate)
    t_src = np.arange(len(src)) / crate
    best = (0.0, 0)
    for lag in range(-int(0.01 * rate), int(0.01 * rate) + 1):
        t = (np.arange(len(left)) + lag) / rate
        ok = (t >= 0) & (t <= t_src[-1])
        if ok.sum() < len(left) // 2:
            continue
        y = np.interp(t, t_src, src) * ok
        a, b = left[ok], y[ok]
        r = float(np.dot(a, b) / np.sqrt(np.dot(a, a) * np.dot(b, b)))
        if abs(r) > abs(best[0]):
            best = (r, lag)
    return best


for name, want in [('mel', +1), ('bd', -1), ('hh', -1)]:
    r, lag = phase(name)
    check(f"{name} {'the same as' if want > 0 else 'opposite to'} its channel",
          r * want > 0.9, f"r {r:+.3f} at lag {lag} samples")

print('RESULT', 'ALL PASS' if failed == 0 else f'FAILED {failed}')
sys.exit(1 if failed else 0)
