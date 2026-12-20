"""pcm-keyclick.tcl の録音を判定する。
   check-pcm-keyclick.py <出力ディレクトリ>
すべて通れば 0、どれかが落ちれば 1 を返す。

大きさの期待値はカートリッジの RTL のミキサーの単位から出す（implementation-plan.md §8 の (68)）:
  SSG の 1ch（最大、中央）の矩形波の山から谷  1023 * 181/256 -> 723、ミキサーで 16 倍 -> 11568
  PCM のフルスケール  255 * 64 = 16320
  1 ビット音         2^14 = 16384
"""
import math
import sys
import wave

import numpy as np

OUT = sys.argv[1]

SSG_PP = 723 * 16
PCM_PP = 255 * 64
KEY_PP = 1 << 14
F0 = 1789772.5 / (16 * 112)
TICK = 228 / 3579545  # turboR の PCM の区切り（MSXTurboRPCM と同じ）
TICK_RTL = 1364 / (3579545 * 6)  # v0.9.21 の RTL の区切り。判別力を見るため

failed = 0


def check(name, ok, detail):
    global failed
    print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
    if not ok:
        failed += 1


def read(name):
    with wave.open(f"{OUT}/{name}.wav", 'rb') as w:
        ch, rate, n, width = w.getnchannels(), w.getframerate(), w.getnframes(), w.getsampwidth()
        assert width == 2, f"{name}: {width} bytes per sample"
        a = np.frombuffer(w.readframes(n), dtype='<i2').reshape(-1, ch).astype(np.float64) / 32768.0
    return a, rate


def fundamental(x, rate):
    """基本波の振幅。最初と最後の 20ms を除く。Tcl の 'after time' で打つ矩形波は、呼ばれるたびの遅れが
       積もって周期が F0 より少し長くなるので、F0 の ±1% で振幅が最大になる周波数を探し、そこで
       正弦波と余弦波と直流と傾きを最小二乗に当てる"""
    s0 = int(0.02 * rate)
    seg = x[s0:len(x) - s0]
    t = np.arange(len(seg)) / rate

    def amp(f):
        m = np.column_stack([np.sin(2 * np.pi * f * t), np.cos(2 * np.pi * f * t), np.ones_like(t), t])
        coef, *_ = np.linalg.lstsq(m, seg, rcond=None)
        return math.hypot(coef[0], coef[1])

    lo, hi = F0 * 0.99, F0 * 1.01
    for _ in range(4):
        fs = np.linspace(lo, hi, 41)
        a = [amp(f) for f in fs]
        k = int(np.argmax(a))
        lo, hi = fs[max(k - 1, 0)], fs[min(k + 1, len(fs) - 1)]
    return max(a)


def db(a, b):
    # 鳴らなかった録音も、止まらずに落ちとして数える
    return 20 * math.log10(max(a, 1e-30) / max(b, 1e-30))


# ---- 最終ミックス
levels = {}
for name in ['ssg', 'pcm_sq', 'pcm_mmio', 'pcm_dbl', 'pcm_mute', 'pcm_sel', 'pcm_ssgvol0', 'pcm_master',
             'key_sq', 'key_bsr', 'key_mode', 'key_other', 'key_master']:
    a, rate = read(name)
    assert a.shape[1] == 2, f"{name}: the final mix should be stereo"
    levels[name] = (fundamental(a[:, 0], rate), fundamental(a[:, 1], rate), np.abs(a).max())

ssg = levels['ssg'][0]
check('ssg sounds', ssg > 1e-3, f"fundamental {ssg:.5f}")
for name in ['ssg', 'pcm_sq', 'key_sq']:
    l, r, _ = levels[name]
    check(f'{name} the same on both sides', abs(db(l, r)) < 0.01, f"L-R {db(l, r):+.4f} dB")

want = db(PCM_PP, SSG_PP)
got = db(levels['pcm_sq'][0], ssg)
check('pcm_sq to ssg', abs(got - want) < 0.1, f"{got:+.3f} dB, want {want:+.3f}")
want = db(KEY_PP, SSG_PP)
got = db(levels['key_sq'][0], ssg)
check('key_sq to ssg', abs(got - want) < 0.1, f"{got:+.3f} dB, want {want:+.3f}")

pcm = levels['pcm_sq'][0]
key = levels['key_sq'][0]
for name, ref, want, tol in [('pcm_mmio', pcm, 0.0, 0.01),
                             ('pcm_dbl', pcm, 0.0, 0.15), ('pcm_ssgvol0', pcm, 0.0, 0.01),
                             ('pcm_master', pcm, db(64, 128), 0.05),
                             ('key_bsr', key, 0.0, 0.01), ('key_mode', key, 0.0, 0.01),
                             ('key_master', key, db(64, 128), 0.05)]:
    got = db(levels[name][0], ref)
    check(f'{name} to {"pcm_sq" if ref is pcm else "key_sq"}', abs(got - want) < tol,
          f"{got:+.3f} dB, want {want:+.3f}")

for name in ['pcm_mute', 'pcm_sel', 'key_other']:
    peak = levels[name][2]
    check(f'{name} silent', peak < 3 / 32768, f"peak {peak * 32768:.1f} LSB")


# ---- PCM のチャンネルの録音: パルスの幅
def pulses(name):
    a, rate = read(name)
    x = a[:, 0]
    marker = None
    times = []
    mutes = []
    with open(f"{OUT}/{name}.txt") as f:
        for line in f:
            kind, t = line.split()
            if kind == 'marker':
                marker = float(t)
            elif kind == 'pulse':
                times.append(float(t))
            elif kind == 'switch':
                mutes.append(float(t))
    # DAC は直流を漏らす（時定数は約 12ms）ので、目印の高さは立ち上がりの直後で取り、
    # パルスの面積は前後の基準線を直線で引いてから取る
    top = int(np.argmax(x > 0.5 * x.max()))
    height = np.median(x[top + 2:top + 8])
    i = int(np.argmax(x > 0.5 * height))
    edge = (i - 1) + (0.5 * height - x[i - 1]) / (x[i] - x[i - 1])
    widths = []
    centres = []
    for t in times:
        c = edge + (t - marker) * rate
        lo, hi = int(c - 0.25e-3 * rate), int(c + 0.45e-3 * rate)
        b0 = x[int(c - 0.5e-3 * rate):lo]
        b1 = x[hi:int(c + 0.7e-3 * rate)]
        nb0 = np.arange(int(c - 0.5e-3 * rate), lo)
        nb1 = np.arange(hi, int(c + 0.7e-3 * rate))
        slope, icpt = np.polyfit(np.concatenate([nb0, nb1]), np.concatenate([b0, b1]), 1)
        seg = x[lo:hi] - (slope * np.arange(lo, hi) + icpt)
        area = seg.sum() / rate
        widths.append(area / height)
        # 重心を、書き込みと同じ時刻の軸で
        n = np.arange(lo, hi)
        centres.append(((n * seg).sum() / seg.sum() - edge) / rate + marker if seg.sum() != 0 else math.nan)
    return np.array(times), np.array(widths), np.array(centres), len(times), np.array(mutes)


times, widths, centres, n, _ = pulses('pulses_single')
check('pulses_single count', n == 200, f"{n} pulses")
err = np.abs(widths / (TICK / 2) - 1)
check('pulses_single half a tick wide', err.max() < 0.05,
      f"width {widths.min() * 1e6:.2f}-{widths.max() * 1e6:.2f} us, want {TICK / 2 * 1e6:.2f}")
# 測り方自身の時刻のずれ（目印の立ち上がりの読み、書き込みの時刻の記録）。シングルバッファの
# パルスは書いた時刻から出るので、その重心のずれを物差しの零点にする
zero = float(np.median(centres - (times + TICK / 4)))
spread = np.abs(centres - (times + TICK / 4) - zero).max()
check('pulses_single sit where they were written', spread < 1e-6,
      f"centre - (write + quarter tick) {zero * 1e6:+.2f} us, spread {spread * 1e6:.2f} us")

times, widths, centres, n, _ = pulses('pulses_double')
check('pulses_double count', n == 200, f"{n} pulses")
kept = widths > 0.5 * TICK


def us_range(a):
    return f"{a.min() * 1e6:+.2f} to {a.max() * 1e6:+.2f} us" if len(a) else "none"


# 区切りは約 63.5us ごと、パルスの間は約 1.01ms なので、残るのは半分ほどのはず
ok_bimodal = (0 < kept.sum() < n and np.all(np.abs(widths[kept] / TICK - 1) < 0.05)
              and np.all(np.abs(widths[~kept]) < 0.05 * TICK))
check('pulses_double 0 or 1 tick wide', ok_bimodal,
      f"{kept.sum()} kept, widths of kept {us_range(widths[kept])}, of the others {us_range(widths[~kept])}")


def fit(period):
    """区切りの位相を 0.1us 刻みで探し、パルスが残るかどうかの外れの数の最小と、そのときの位相を返す。
       区切りが書き込みから 1us 以内のパルスは数えない"""
    best = (len(times) + 1, None)
    for phase in np.arange(0, period, 0.1e-6):
        # t より後の最初の区切り
        k = np.floor((times - phase) / period) + 1
        tick = phase + k * period
        predicted = tick <= times + TICK / 2
        near = (np.abs(tick - times) < 1e-6) | (np.abs(tick - times - TICK / 2) < 1e-6)
        miss = int(np.sum((predicted != kept) & ~near))
        if miss < best[0]:
            best = (miss, phase)
    return best


miss, phase = fit(TICK)
check('pulses_double kept where a tick falls between the writes (228 clocks of 3.579545MHz)', miss == 0,
      f"{miss} misses at phase {phase * 1e6:.1f} us")
# 残ったパルスは書き込みの時刻ではなく、区切りから区切りまで出る
tick = phase + (np.floor((times - phase) / TICK) + 1) * TICK
off = centres[kept] - (tick[kept] + TICK / 2) - zero
check('pulses_double kept pulses sit from tick to tick', len(off) > 0 and np.abs(off).max() < 1e-6,
      f"centre - (tick + half a tick), less the zero of pulses_single, {us_range(off)}")
miss_rtl, _ = fit(TICK_RTL)
check('the pattern tells the period apart (1364 clocks of 21.47727MHz must not fit)', miss_rtl > 0,
      f"{miss_rtl} misses")

# SEL=1 への切り替えの前に区切りが来たときだけ、区切りから切り替えまでのパルスが出る。区切りの位相は
# pulses_double で求めたもの（同じ起動の中なので、区切りはリセットから同じに回っている）
m_times, m_widths, _, m_n, m_mutes = pulses('pulses_sel')
check('pulses_sel count', m_n == 200 and len(m_mutes) == m_n, f"{m_n} pulses, {len(m_mutes)} switches")
check('pulses_sel no negative pulse', m_widths.min() > -0.05 * TICK,
      f"narrowest {m_widths.min() * 1e6:+.2f} us")
if len(m_mutes) == m_n and phase is not None:
    m_tick = phase + (np.floor((m_times - phase) / TICK) + 1) * TICK
    want_w = np.where(m_tick <= m_mutes, m_mutes - m_tick, 0.0)
    near = (np.abs(m_tick - m_times) < 1e-6) | (np.abs(m_tick - m_mutes) < 1e-6)
    err = np.abs(m_widths - want_w)[~near]
    check('pulses_sel from the tick to the switch, or none', err.max() < 0.05 * TICK,
          f"largest error {err.max() * 1e6:.2f} us over {len(err)} pulses ({near.sum()} too near a tick to tell)")
    wide = int((want_w > 0.1 * TICK).sum())
    check('pulses_sel has pulses and gaps to tell apart', 0 < wide < m_n,
          f"{wide} of {m_n} should be wider than a tenth of a tick")

print('RESULT', 'ALL PASS' if failed == 0 else f'FAILED {failed}')
sys.exit(1 if failed else 0)
