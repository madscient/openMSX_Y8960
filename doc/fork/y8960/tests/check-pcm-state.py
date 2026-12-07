"""pcm-state.tcl の読み込みの回の録音を判定する。
   check-pcm-state.py <出力ディレクトリ> [v1]
v1 を付けると、PCM と 1 ビット音を持たない版で保存したものを読んだ回として、どちらも黙っていることを見る。
すべて通れば 0、どれかが落ちれば 1 を返す。

チャンネルの録音の値は、PCM が 値 * 64、1 ビット音が 2^14 に、同じ係数を掛けたもの
（implementation-plan.md §8 の (68)）。段差は、帯域制限の前振れと後振れを避けて、前後の
平らな所の中央値の差で測る。DAC は直流を漏らす（時定数は約 12ms）が、その間の減り方は小さい。
"""
import sys
import wave

import numpy as np

OUT = sys.argv[1]
V1 = len(sys.argv) > 2 and sys.argv[2] == 'v1'

failed = 0


def check(name, ok, detail):
    global failed
    print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
    if not ok:
        failed += 1


def read(name):
    with wave.open(f"{OUT}/{name}.wav", 'rb') as w:
        ch, rate, n = w.getnchannels(), w.getframerate(), w.getnframes()
        a = np.frombuffer(w.readframes(n), dtype='<i2').reshape(-1, ch).astype(np.float64)
    return a[:, 0], rate


with open(f"{OUT}/state.txt") as f:
    state = f.read()
check('load', 'load OK' in state, state.strip().replace('\n', ' | '))

pcm, rate = read('pcm')
key, _ = read('keyclick')

if V1:
    check('pcm silent', np.abs(pcm).max() < 3, f"peak {np.abs(pcm).max():.0f} LSB")
    check('keyclick silent', np.abs(key).max() < 3, f"peak {np.abs(key).max():.0f} LSB")
else:
    def step(x, lo, hi):
        """lo..hi の中で 1 標本の差が最も大きい所の段差と、その位置"""
        k = lo + int(np.argmax(np.abs(np.diff(x[lo:hi]))))
        before = np.median(x[max(0, k - 12):max(1, k - 3)])
        after = np.median(x[k + 4:k + 13])
        return float(after - before), k

    early = int(0.002 * rate)
    up, _ = step(pcm, 0, early)
    down, k_down = step(pcm, early, len(pcm) - 13)
    check('pcm rises soon after the load', up > 1000, f"step {up:.0f} LSB")
    check('pcm falls after FFh is written', abs(k_down / rate - 0.01) < 0.001,
          f"at {k_down / rate * 1000:.2f} ms")
    # 上がる段差が無ければ、比は測れない。止まらずに落ちとして数える
    ref = up if up != 0 else float('nan')
    want = -(127 + 128) / 127
    check('pcm falls to -128 from +127', abs(down / ref / want - 1) < 0.05,
          f"step ratio {down / ref:.3f}, want {want:.3f}")
    key_up, _ = step(key, 0, early)
    want = (1 << 14) / (127 * 64)
    check('keyclick on from the load', abs(key_up / ref / want - 1) < 0.05,
          f"step {key_up:.0f} LSB, to the pcm step {key_up / ref:.3f}, want {want:.3f}")

print('RESULT', 'ALL PASS' if failed == 0 else f'FAILED {failed}')
sys.exit(1 if failed else 0)
