"""keyclick-short.tcl の録音を判定する。
   check-keyclick-short.py <出力ディレクトリ>
すべて通れば 0、どれかが落ちれば 1 を返す。

期待する幅は、書いた時刻と、カートリッジの v0.9.21 のテストベンチ（ppi_1bit_sound/test001）が見ている
「立ち上がりから少なくとも 512 クロック（42.95454MHz）」だけから出す。延びている間にまた立てば、その
立ち上がりから数え直し、音は途切れない。

幅は、組ごとの録音の面積を目印のパルスの高さで割って測る。標本の間隔（約 22.7us）より短いパルスも、
帯域を制限した録音では面積が残る。
"""
import sys
import wave

import numpy as np

OUT = sys.argv[1]
MIN = 512 / (3579545 * 12)

failed = 0


def check(name, ok, detail):
    global failed
    print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
    if not ok:
        failed += 1


with wave.open(f"{OUT}/keyclick-short.wav", 'rb') as w:
    ch, rate, n = w.getnchannels(), w.getframerate(), w.getnframes()
    assert w.getsampwidth() == 2
    x = np.frombuffer(w.readframes(n), dtype='<i2').reshape(-1, ch).astype(np.float64)[:, 0]

marker = None
groups = []
with open(f"{OUT}/keyclick-short.txt") as f:
    for line in f:
        kind, rest = line.split(None, 1)
        if kind == 'marker':
            marker = float(rest)
        elif kind == 'group':
            groups.append((rest.strip(), []))
        elif kind in ('on', 'off'):
            groups[-1][1].append((kind, float(rest)))

# DAC は直流を漏らす（時定数は約 12ms）。目印の平らな所に直線を引き、立ち上がりの時点の高さを取る
top = int(np.argmax(x > 0.5 * x.max()))
i = top
edge = (i - 1) + (0.5 * x[top + 2:top + 8].mean() - x[i - 1]) / (x[i] - x[i - 1])
flat = np.arange(top + 4, top + 34)
height = np.polyval(np.polyfit(flat - edge, x[flat], 1), 0.0)
check('marker', height > 1000, f"height {height:.0f} LSB, at sample {edge:.1f}")


def expected(events):
    """音が立っている時間の合計と、続いた区間の数。延ばさないときの合計も返す"""
    spans = []
    raw = 0.0
    for (k0, t0), (k1, t1) in zip(events[0::2], events[1::2]):
        assert (k0, k1) == ('on', 'off')
        raw += t1 - t0
        end = max(t1, t0 + MIN)
        if spans and t0 < spans[-1][1]:
            spans[-1][1] = max(spans[-1][1], end)
        else:
            spans.append([t0, end])
    return sum(b - a for a, b in spans), len(spans), raw


def measured(events):
    """組の録音の面積を幅にしたもの。前後の基準線（直流の漏れの尾）を直線で引く"""
    a = edge + (events[0][1] - marker) * rate
    b = edge + (events[-1][1] - marker) * rate
    lo, hi = int(a - 0.2e-3 * rate), int(b + 0.25e-3 * rate)
    n0 = np.arange(int(a - 0.6e-3 * rate), lo)
    n1 = np.arange(hi, int(b + 0.65e-3 * rate))
    slope, icpt = np.polyfit(np.concatenate([n0, n1]), np.concatenate([x[n0], x[n1]]), 1)
    n = np.arange(lo, hi)
    return (x[n] - (slope * n + icpt)).sum() / rate / height


by_name = {}
for name, events in groups:
    by_name.setdefault(name, []).append((measured(events), *expected(events)))

check('groups', len(groups) == 120 and len(by_name) == 12, f"{len(groups)} groups of {len(by_name)} kinds")
for name, rows in by_name.items():
    got = np.array([r[0] for r in rows]) * 1e6
    want = np.array([r[1] for r in rows]) * 1e6
    raw = np.array([r[3] for r in rows]) * 1e6
    err = np.abs(got - want).max()
    check(f'[{name}] us', err < 0.3,
          f"width {got.min():.2f}-{got.max():.2f}, want {want.min():.2f}-{want.max():.2f} in {rows[0][2]} part(s), "
          f"unstretched {raw.min():.2f}-{raw.max():.2f}, largest error {err:.2f}")

print('RESULT', 'ALL PASS' if failed == 0 else f'FAILED {failed}')
sys.exit(1 if failed else 0)
