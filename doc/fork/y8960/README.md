# Y8960 エミュレーション実装 — 文書の役割

Y8960 カートリッジのエミュレーションを openMSX に追加する作業のための文書。
実装は upstream に入っている。このフォークのコードは upstream と同じだが、上流への PR に出す直しを先に持つことがある
（`doc/fork/upstream-touched.txt`）。ここに残すのは調査、試験、計画である。

実装状況の一覧と外部リポジトリとの関係は `doc/fork/README.md`、
作業時の規則はルートの `CLAUDE.md` にある。

## 文書一覧

| 文書 | 役割 |
|---|---|
| `README.md` (本書) | 文書の役割の記録・索引 |
| `hardware-notes.md` | Y8960 ハードウェア仕様の調査結果。一次情報の出典と確度つき |
| `implementation-plan.md` | 実装計画・決定事項・実行経緯 |
| `rhythm-in-emulators.md` | ほかの OPL / OPLL 系エミュレータでのリズム音の大きさ。情報リソース |
| `scc-comparison.md` | Konami SCC・Yamanooto・Y8960 の SCC の実装の比較（マッパー、窓、モード、音量と定位）。情報リソース。比べた時点のコミットの記述 |
| `tests/opll-enabler.tcl` | OPLL I/O Enabler (7FF6h) の回帰テスト |
| `tests/opll-regs-mirror.tcl` | OPLL のレジスタの写しが BANK レジスタ (40h-48h) で壊れないことの回帰テスト |
| `tests/opll-panpot.tcl` | OPLL のチャンネルごとの定位 (50h-58h)、リズム音の定位と大きさの回帰テスト。WAV を書き出す |
| `tests/check-opll-panpot.py` | 上記 WAV の判定 |
| `tests/opl2-waveform.tcl` | OPL2 波形選択 (E0h-F5h) の回帰テスト。WAV を書き出す |
| `tests/check-opl2-waveform.py` | 上記 WAV の判定 |
| `tests/opl2-panpot.tcl` | OPL2 のチャンネルごとの定位 (F6h-FEh)、リズム音の定位と比率、ADPCM の定位 (FFh) の回帰テスト。WAV を書き出す |
| `tests/check-opl2-panpot.py` | 上記 WAV の判定 |
| `tests/ssgs-panpot.tcl` | SSGS のチャンネルごとの定位と音量、SSG 2 系統の分離の回帰テスト |
| `tests/check-ssgs-panpot.py` | 上記 WAV の判定 |
| `tests/ssgs-write-only.tcl` | SSGS がリードに反応せず、A0h と A1h にしか書き込めないことの回帰テスト |
| `tests/enabler2.tcl` | I/O Enabler2 (7FFFh) の b7 と、SSGS / OPL2 のトンネルの回帰テスト |
| `tests/enabler2-read.tcl` | I/O Enabler2 (7FFFh) が読めることの回帰テスト。CPU の読みキャッシュも見る |
| `tests/ssgs-gpio.tcl` | SSGS の GPIO のレジスタが両系統とも記憶域であることの回帰テスト |
| `tests/timer-irq.tcl` | MSX-TIMER が CPU へ割り込みを上げることの回帰テスト |
| `tests/timer-resolution.tcl` | MSX-TIMER の分解能が 42.95454MHz の分周どおりであることの回帰テスト |
| `tests/adpcm-play.tcl` | ADPCM-B の発音の回帰テスト。WAV を書き出す |
| `tests/check-adpcm-play.py` | 上記 WAV の判定。ピークと基本周波数を見る |
| `tests/adpcm-rommode.tcl` | ADPCM の ROM ビット (08h の b0) が SRAM を外すことの回帰テスト。CPU に読ませる |
| `tests/mixer-volume.tcl` | ミキサーの音量レジスタ (7FF7h-7FFAh) とマスター音量 (7FFEh) の回帰テスト。WAV を書き出す |
| `tests/check-mixer-volume.py` | 上記 WAV の判定 |
| `tests/mapper-windows.tcl` | SCC 音源レジスタの窓と MMIO 窓の出現条件の回帰テスト |
| `tests/scc-panpot.tcl` | SCC のチャンネルごとの定位 (9900h-9904h) と、その周りの番地が SCC のミラーのままであることの回帰テスト。WAV を書き出す |
| `tests/check-scc-panpot.py` | 上記 WAV と、テストが書き出すレジスタの検査の結果の判定 |
| `tests/mapper-cpu-read.tcl` | CPU の読みがデバッガの読みと一致することの回帰テスト |
| `tests/mapper-mirror.tcl` | `-romtype Y8960Cartridge` で挿したときの 0000-3FFF と C000-FFFF の読み（RAM と ROM のミラー、SCC の無いこと、CPU の読みキャッシュ）の回帰テスト。`-ext` は付けない |
| `tests/mapper-romblocks.tcl` | romblocks デバッガブルが答えるバンクの番号（ROM は 0〜15、RAM は 16〜31、SCC は 15）の回帰テスト。`-romtype Y8960Cartridge` で挿し、`-ext` は付けない |
| `tests/opm.tcl` | OPM の直接 I/O (7Eh/7Fh)、トンネル (7FFBh/7FFCh)、I/O Enabler2 の b2、ステータスと割り込み、ミキサーの OPM の音量 (7FFDh) の回帰テスト。WAV を書き出す |
| `tests/check-opm.py` | 上記 WAV と、テストが書き出すレジスタの検査の結果の判定 |
| `tests/opl2-read.tcl` | OPL2 のデータポート (C1h) が 0Fh 以外を FFh で読むことと、ADPCM の PCM_BSY の回帰テスト |
| `tests/timer-regs.tcl` | MSX-TIMER のレジスタ 3 と B3h の選択の回帰テスト |
| `tests/sysctrl.tcl` | System Controller (40h-42h) の識別の回帰テスト |
| `tests/pcm-keyclick.tcl` | turboR PCM（A4h/A5h）と 1 ビット音（AAh/ABh）の回帰テスト。SSG の 1ch との大きさの比、ダブルバッファの区切り、区切りを待つ間の SEL の切り替え、ミュート、SEL、メモリマップド I/O、マスター音量、ABh のビット操作とモード設定。WAV と書き込みの時刻を書き出す |
| `tests/check-pcm-keyclick.py` | 上記の判定 |
| `tests/pcm-state.tcl` | turboR PCM と 1 ビット音の状態がセーブステートを越えて残ることの回帰テスト。`T_MODE=save` と `T_MODE=load` の 2 回で走らせる |
| `tests/check-pcm-state.py` | 上記の読み込みの回の判定。`v1` を付けると、PCM と 1 ビット音を持たない版で保存したものを読んだ回として見る |
| `tests/pcm-mmio.tcl` | turboR PCM のメモリマップド I/O（7FE0h / 7FE1h）の回帰テスト。読み出し値、出現条件、7FE0h の数の周期と書いて 0 に戻ること、ダブルバッファの値が移る時刻、比較器の相手とその保持、CPU の読みキャッシュ |
| `tests/pcm-mute.tcl` | A5h の b1 が Y8960 の音を全部ミュートし、起動時とリセットの後もミュートされていることの回帰テスト。`T_MODE=run` と `T_MODE=load` の 2 回で走らせる。WAV を書き出す |
| `tests/check-pcm-mute.py` | 上記の判定 |
| `tests/opl2-ports.tcl` | I/O Enabler2 (7FFFh) の b4 による OPL2 のポートの選択（C0h/C1h と C2h/C3h）の回帰テスト。どの値からどの値へ移っても閉じ忘れが無いこと、リセット、CPU の読み書き |
| `tests/mmio-state.tcl` | 上の 2 つの状態と 7FE0h の数、比較器が持つ値がセーブステートを越えて残ることの回帰テスト。`T_MODE=save` と `T_MODE=load` の 2 回で走らせる |
| `tests/keyclick-short.tcl` | 1 ビット音の短いパルスが 512 クロック（約 11.9us）まで延びることの回帰テスト。WAV と書き込みの時刻を書き出す |
| `tests/check-keyclick-short.py` | 上記の判定。パルスの面積から幅を測る |
| `tests/opll-rhythm-phase.tcl` | OPLL の楽音とリズム音を逆相で混ぜることの回帰テスト。チャンネルの録音と最終ミックスを同時に録る |
| `tests/check-opll-rhythm-phase.py` | 上記の判定。相関の符号を見る |
| `level/tones.txt` | 音源どうしの音量比を測る音列。実機と openMSX で同じものを流す |
| `level/tones.tcl` | 上記を openMSX で流して WAV に録る |
| `level/tones-mga.ps1` | 上記を実機のカートリッジで MGA から流し、オーディオインターフェースで録る。FMEngineTest の `dev/hwtest/mkhw.py` が、録音の道具の素性を書くためにこのパスを指している。動かすときは FMEngineTest に知らせる |
| `level/tone-levels.py` | 2 つの録音を区間ごとに比べ、`<volume>` の案を出す。区間どうしの差も出す |
| `level/rhythm.txt` | OPL2 のリズム音（BD・SD・TOM）と、同じ音色の楽音の大きさを比べる音列 |
| `level/opll-rhythm.txt` | OPLL のリズム音と ch1 の楽音の大きさを比べる音列 |
| `level/adpcm-tones.py` | ADPCM の正弦波と矩形波を、SSG2・OPL2・OPM の 1ch と比べる音列を書き出す |
| `level/pan9.txt` | OPL2 の F6h-FEh がどの ch に掛かるかを見る音列 |
| `level/pan9-levels.py` | 上記の録音から、区間ごとに左に寄った ch が仕様どおりかを判定する |
| `level/ssg-polarity.txt` | SSG の極性（SCC・OPLL・OPL2 との向きの関係）と、ミキサーの音量・定位を書き換えた瞬間の段差を測る音列。実機と openMSX で同じものを流す |
| `level/ssg-polarity.py` | 上記の録音どうしを比べ、極性の判定と段差の表を出す |
| `level/rhythm-ws/mkws.py` | FMEngineTest の試験パッチを、リズム音の 6 スロットの波形を変えながら 5 つのリズム音を鳴らすものに書き換える |
| `level/rhythm-ws/mkhh.py` | 同じく、HH だけを波形を変えながら 20 打鳴らすものに書き換える |
| `level/rhythm-ws/mkwse.py` | 同じく、HH だけを 01h を切り替えながら 16 打鳴らすものに書き換える |
| `level/rhythm-ws/mkcon.py` | 同じく、HH の打ごとに C7h（HH・SD のチャンネルの CON）を切り替え、間に TT を挟むものに書き換える |
| `level/rhythm-ws/mkfb.py` | 同じく、FB を 0 と 7 で切り替えて、旋律の ch0（対照）・TT・HH を鳴らすものに書き換える |
| `level/rhythm-ws/anaws.py`・`anahh.py`・`anawse.py`・`anacon.py`・`anafb.py` | 上記 5 つの録音を測り、録る前に決めた基準で判定する |
| `level/rhythm-ws/synthws.py`・`synthhh.py`・`synthwse.py`・`synthcon.py`・`synthfb.py` | 上記の判定器の判別力を見るための合成の録音を作る |
| `level/rhythm-ws/take.ps1` | FMEngineTest の試験を 1 回流し、その前後を録る |
| `level/rhythm-ws/listen.py` | 録音の抜き出しを 1 本の WAV につなぐ（人が聞き比べるため） |
| `level/rhythm-ws/mkcyws.py` | FMEngineTest の試験パッチを、CY の位相の定数（080h か 100h か）を見分ける打（波形 0・3・2 の CY と、波形 3 の SD）に書き換える。`--tones` で同じ打を openMSX の音列に |
| `level/rhythm-ws/anacyws.py` | 上記の録音を測り、録る前に決めた基準で判定する |
| `level/rhythm-ws/synthcyws.py` | 上記の判定器の判別力を見るための合成の録音を作る |
| `level/rhythm-ws/mkbd.py` | FMEngineTest の試験パッチを、リズム時の BD を C6h の CON 0・1 で鳴らし、旋律の ch0 を対照に置く打に書き換える。`--tones` で同じ打を openMSX の音列に |
| `level/rhythm-ws/anabd.py` | 上記の録音を測り、録る前に決めた基準で判定する |
| `level/rhythm-ws/synthbd.py` | 上記の判定器の判別力を見るための合成の録音を作る |
| `level/rhythm-ws/mkleak.py` | FMEngineTest の試験パッチを、電源投入の直後にリズムを有効にし、HH・SD・TT・CY を 1 スロットずつ黙らせる並びに書き換える |
| `level/rhythm-ws/analeak.py` | 上記の録音を測り、雑音がどのスロットから出るかを、録る前に決めた基準で判定する |
| `level/rhythm-ws/mkslots.py` | 同じく、ch0〜8 に鍵を押さずに F-Num を入れる並びに書き換える |
| `level/rhythm-ws/anaslots.py` | 上記の録音を測り、鍵を押さずに鳴る位置にあるスロットを、録る前に決めた基準で判定する |
| `level/rhythm-ws/synthleak.py`・`synthslots.py` | 上記の 2 つの判定器の判別力を見るための合成の録音を作る |
| `level/rhythm-ws/rstnoise.txt` | `tones-mga.ps1` に流す音列。I/O を開けてから BDh = 20h を書く（`-SlotReset` の有無で比べる） |
| `level/rhythm-ws/anarst.py` | 上記の録音を測り、BDh = 20h で鳴ったかを録る前に決めた基準で判定する。`--synth` で判別力を見るための合成の録音を作る |
| `level/probe-y8960-pcmbsy.ps1` | 実機のカートリッジで、R#07 への書き込みと一回再生の終わりのあとの PCM_BSY を MGA から読む。音は使わない |
| `tests/y8960-pr/` | upstream に出す Y8960 本体（#2288 の作り直し）を、コミットごとに確かめる道具。使い方は「Y8960 の PR を確かめる」 |
| `tests/y8950-pr/` | upstream に出す `Y8950` の拡張（`Type::Y8960`、リズム音、波形選択、PCM_BSY）を、段ごとに組んで確かめる道具。使い方は「`Y8950` の PR を確かめる」 |

`implementation-plan.md` が作業計画と経緯を記録する文書である。
セッションをまたぐ引き継ぎ情報・見送った判断・訂正はすべてここに書く。

## テストの回し方

**この節のコマンドは、フォーク独自の実装（`doc/fork/README.md` の「Y8960 の実装」）の名前で書いてある。**
今の `main`（upstream の実装）では、「Y8960 の PR を確かめる」の `tests/y8960-pr/runall.sh` で回す。
デバッガブルやプローブの名前が違う 5 本は名前を置き換えた写しで回し、定位の 4 本（`*-panpot.tcl`）は
外して `tests/y8960-pr/` の試験で代える。

すべて手で回す。ビルド手順は `doc/fork/build/README.md`。
`openmsx.exe` はコンソールに何も出さないので、結果はファイルに出る。

```sh
EXE=./derived/x64-VC-Release/install/openmsx.exe
export OPENMSX_SYSTEM_DATA="$(pwd)/share"
export OPENMSX_USER_DATA="$(pwd)/derived/openmsx-user"
T=doc/fork/y8960/tests
OUT=/tmp/y8960   # 任意の出力先
mkdir -p "$OUT"

# 1. OPLL の I/O Enabler (7FF6h)。$OUT/opll.txt を目で見る
Y8960_TEST_OUT="$OUT/opll.txt" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/opll-enabler.tcl"

# 1a. OPLL のレジスタの写し。判定は最終行の RESULT を見る
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/opll-regs-mirror.tcl"
tail -1 "$OUT/opll-regs-mirror.txt"

# 1b. OPLL の定位。判定は終了コードで分かる
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/opll-panpot.tcl"
py $T/check-opll-panpot.py "$OUT"

# 2. OPL2 の波形選択。判定は終了コードで分かる
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/opl2-waveform.tcl"
py $T/check-opl2-waveform.py "$OUT"

# 2a. OPL2 と ADPCM の定位、リズム音の比率。判定は終了コードで分かる
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/opl2-panpot.tcl"
py $T/check-opl2-panpot.py "$OUT"

# 3. SSGS の定位と音量、SSG 2 系統の分離
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/ssgs-panpot.tcl"
py $T/check-ssgs-panpot.py "$OUT"

# 4. SSGS がリードに反応しないこと。$OUT/wo.txt を目で見る
Y8960_TEST_OUT="$OUT/wo.txt" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/ssgs-write-only.tcl"

# 5. MSX-TIMER。分解能の方は最終行の RESULT を見る。割り込みは目で見る
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/timer-resolution.tcl"
tail -1 "$OUT/timer-resolution.txt"

Y8960_TEST_OUT="$OUT/irq.txt" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/timer-irq.tcl"

# 6. ADPCM-B の発音。判定は終了コードで分かる
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/adpcm-play.tcl"
py $T/check-adpcm-play.py "$OUT"

# 6a. ADPCM の ROM ビット。判定は最終行の RESULT を見る
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/adpcm-rommode.tcl"
tail -1 "$OUT/adpcm-rommode.txt"

# 7. ミキサー。判定は終了コードで分かる
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/mixer-volume.tcl"
py $T/check-mixer-volume.py "$OUT"

# 8. バンクメモリ。判定は出力ファイルの最終行の RESULT を見る
#    （openmsx は Tcl の exit の値を終了コードにしない）
for t in mapper-windows mapper-cpu-read; do
    Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960         -script "$(pwd)/$T/$t.tcl"
    tail -1 "$OUT/$t.txt"
done

# 9. I/O Enabler2 の b7 とトンネル。$OUT/en2.txt を目で見る
Y8960_TEST_OUT="$OUT/en2.txt" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/enabler2.tcl"

# 9a. I/O Enabler2 の読み出し。判定は最終行の RESULT を見る
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/enabler2-read.tcl"
tail -1 "$OUT/enabler2-read.txt"

# 10. SSGS の GPIO のレジスタ。$OUT/gpio.txt を目で見る
Y8960_TEST_OUT="$OUT/gpio.txt" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/ssgs-gpio.tcl"

# 11. SCC の定位。判定は終了コードで分かる
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/scc-panpot.tcl"
py $T/check-scc-panpot.py "$OUT"

# 12. OPM。判定は終了コードで分かる
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960     -script "$(pwd)/$T/opm.tcl"
py $T/check-opm.py "$OUT"

# 13. OPL2 のデータポートと PCM_BSY、MSX-TIMER のレジスタ、System Controller。
#     判定は最終行の RESULT を見る
for t in opl2-read timer-regs sysctrl; do
    Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960         -script "$(pwd)/$T/$t.tcl"
    tail -1 "$OUT/$t.txt"
done
```

既存機種を壊していないことの確認も併せて行う。終了コード 0 が期待値。

```sh
for e in audio audio2 Panasonic_FS-CA1 2nd_PSG; do
    $EXE -testconfig -machine C-BIOS_MSX2+ -ext "$e"; echo "$e: $?"
done
```

**どのテストも、判別力があることを確かめてある。** 期待値どおりに通ることは、
期待値を外した構成で落ちることを示すまで証拠にならない。テストを足すときも同じ
確認をすること。既に踏んである確かめ方は次のとおり。

- 判定スクリプトのある 2 本は、入力を差し替える（`ws2.wav` を `ws0.wav` で
  置き換えると NG になる）
- `enabler2.tcl` は、閉じている間に値が変わらないことを見る手順に判別力がある
  （テスト冒頭の注記）。`ssgs-gpio.tcl` は、GPIO の書き込みを捨てていた頃の
  コードで 0xFF が返ることを確かめてある
- `enabler2-read.tcl` は、読み出しを入れる前のビルドで落ちることと、CPU の読みの項目が
  `getReadCacheLine()` の分岐を外したビルドで落ちることを確かめてある
- `mapper-cpu-read.tcl` は、キャッシュ無効化の順序を元に戻してビルドし直して
  回した。4 件中 2 件（CPU 側の読み）が落ちる
- `scc-panpot.tcl` は、番地の解き方を 4 つの窓に広げた版で、ミラー・読み出し・他の窓の
  項目が落ちる。RAM モードで定位を捨てる版（今の RTL の形）と、窓が閉じていても定位に書く版を
  合わせると 3 件が落ちる。値 0 を中央に戻すと zero の WAV が落ちる（`opll-panpot.tcl` の
  zero も同じ）
- `opm.tcl` は、XML の結線を外した版（ROM の `<opm>`、ミキサーのチャンネル）、OPM をミキサーの別の
  チャンネルに繋いだ版、Enabler2 のビットを取り違えたビルド、7Eh の読み出しに応じて閉じたポートへの
  書き込みを通すビルドで、それぞれ狙った項目が落ちる。left_only は、RL ビットで右にも出す試験の写しで
  落ちる（壊したビルドでは確かめていない）。上流の `YM2151` が RL ビットを最終ミックスの左右に渡している
  ことの番人。チャンネルの録音は左右に分ける前の信号なので、left_only は最終ミックスで録る
- `mapper-windows.tcl` は、マッパーを変更前のコードに戻してビルドし直して
  回した。13 件中 6 件が落ちる。残る 7 件のうち 2 件は変更前でも通る
  （バンク0 の SCC 窓は変更前には存在せず、範囲外アクセスは Release ビルドに
  assert が無いので黙って通る）。この 2 件は将来の回帰を捕まえるための番人で、
  この変更の証拠にはならない。後から足した #32 以上のバンク値の 8 件は、修正前の
  コードで 6 件が落ち、終了時にセグメンテーション違反で落ちる。残る 2 件
  （30h で MMIO が消える、BFh が SCC になる）は修正前でも通る番人。
  互換モードの RAM バンクの 4 件は、互換モードで ROM を見せていたコードで 3 件が落ちる。
  「MMIO が出る」は修正前でも通る番人
- `mapper-cpu-read.tcl` の互換モードの 2 件は、互換モードで ROM を見せていたコードで落ちる
- `adpcm-rommode.tcl`、`opl2-read.tcl`、`timer-regs.tcl`、`sysctrl.tcl` は、変更前のビルドと変更前の
  `HRA_Y8960.xml` の組み合わせで、それぞれ 2 件、6 件、5 件、3 件が落ちる。残りは変更前でも通る番人。
  `timer-regs.tcl` の「リセット直後の選択はコア 0」は、変更前は初期化されていない値を読むので、
  たまたま通ることがある。`ssgs-write-only.tcl` の 5 番は、変更前のビルドでは A1h の値が reg10 に入る
- `opl2-panpot.tcl` と `opll-panpot.tcl` の bd_left の大きさは、リズム音を 1 : 1 で出すビルドで落ちる
  （BD が期待値の半分になる）
- `timer-resolution.tcl` は、クロックが 85.9MHz のままのビルドで 13 件中 11 件が落ちる。残る 2 件
  （期待値の後でフラグが 1）は速すぎても通る番人

## 音源どうしの音量比を実機に合わせる

`share/extensions/HRA_Y8960.xml` の `<volume>` 5 本（SSGS、OPLL、OPL2、OPM、SCC）を、実機で測った比に合わせるための
道具が `level/` にある。ハードウェアの版が上がって音量が変わったら測り直す。回帰テストではない。

`level/tones.txt` の音列は、5 音源の 1ch ずつを約 1kHz・最大の音量で、定位を中央と左端にして鳴らす。
同じ音列を openMSX と実機で流し、区間ごとの基本波の振幅を比べる。

```sh
# openMSX の側。$OUT/tones-openmsx.wav ができる
Y8960_TEST_OUT="$OUT" $EXE -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script "$(pwd)/doc/fork/y8960/level/tones.tcl"

# 実機の側（Windows の PowerShell）。カートリッジを MGA に挿し、音声出力をオーディオインターフェースにつなぐ。
# 録音デバイスの番号を -ListDevices で見てから流す。$OUT/tones-mga.wav ができる
powershell -ExecutionPolicy Bypass -File doc/fork/y8960/level/tones-mga.ps1 -ListDevices
powershell -ExecutionPolicy Bypass -File doc/fork/y8960/level/tones-mga.ps1 -Port COMn -Device <番号> -OutDir <OUT>

# 比べる。区間ごとの値、定位の掛け方の比較、<volume> の案が出る
py doc/fork/y8960/level/tone-levels.py "$OUT/tones-openmsx.wav" "$OUT/tones-mga.wav"
```

- `tones-mga.ps1` は、送る前に音列の全体を検査し、音源のレジスタへの書き込みしか通さない。System Controller には
  触れないので Flash は変わらない。ポートは MGA の USB の ID を確かめてから開く。実機に送るので、走らせる前に
  ユーザーに一声かける
- `tones.tcl` は書き込みごとに 1ms 進める。同じ時刻に続けて書くと、NukeYKT の OPLL が番地の書き込みを捨てて鳴らない。
  `tone-levels.py` は区間の数が mark の数と合わないと止まるので、鳴らない音源があれば気づく
- `tone-levels.py` の案の 3 列は全体の大きさの揃え方の違いで、比は同じ。今の値は「最大を 30000」で揃えた。
  実機は本体の音とはミックスされないので、本体内蔵の音源と大きさを合わせる必要は無い

ほかの音列も、`tones.tcl` には環境変数 `Y8960_TONES`、`tones-mga.ps1` には `-Sequence` で渡して同じように流す。
録音の名前は音列によらず `tones-openmsx.wav` / `tones-mga.wav` なので、音列ごとに出力先を分ける。
解析は Python 3 と numpy が要る。

```sh
# OPL2 のリズム音。リズム音と同じ音色の楽音との差が、openMSX と実機で並ぶ
py doc/fork/y8960/level/tone-levels.py --seq doc/fork/y8960/level/rhythm.txt \
    --rel bd=ch7-melody --rel sd=ch8-melody --rel tom=ch9-melody --ref opl2-ch1 \
    "$OUT/rhythm/tones-openmsx.wav" "$OUT/rhythm/tones-mga.wav"

# ADPCM。音列は 2 万行を超えるので、測るたびに書き出す
py doc/fork/y8960/level/adpcm-tones.py "$OUT/adpcm.txt"
py doc/fork/y8960/level/tone-levels.py --seq "$OUT/adpcm.txt" --ref opl2-center \
    "$OUT/adpcm/tones-openmsx.wav" "$OUT/adpcm/tones-mga.wav"

# OPL2 の定位。録音ごとに判定し、仕様と違う区間があれば終了コード 1
py doc/fork/y8960/level/pan9-levels.py "$OUT/pan9/tones-openmsx.wav" "$OUT/pan9/tones-mga.wav"
```

- `rhythm.txt` の SD は正弦波ではないので、基本波を比べる。ハードウェア（JTOPL）は ch8 の変調器の位相の bit8 から、
  エミュレーションは ch8 のキャリアの位相から作る。キャリアの MUL を変調器の 2 倍にして、両方を同じ周波数に出している。
  HH と TC は正弦波の成分が無く、両者で作り方も違うので、参考に鳴らすだけ
- `adpcm-tones.py` は、復号器の式（Y8950 の ADPCM。ハードウェアは jt10_adpcmb）で 1 サンプルずつ符号を選ぶ。
  ADPCM のメモリへの書き込みは 1 バイトにつき 1 回なので、MGA では転送に時間がかかる
- `opll-rhythm.txt` は、内蔵の音色が減衰するので区間の中で 250ms ごとに打ち直す。HH・SD・TC・TOM は基本波が
  定まらないので、RMS の差を見る

### 実チップのカートリッジと比べる

`tones-mga.ps1 -Target` で、MGA に挿したカートリッジの種類を選ぶ。書き込みを許す番地と、起動の待ち方が変わる。

| `-Target` | カートリッジ | 許す書き込み | 流せる音列 |
|---|---|---|---|
| `Y8960`（既定） | Y8960 | 音源のレジスタのメモリと、OPL2・OPM の I/O | すべて |
| `FMPAC` | FM-PAC（YM2413） | 7FF4h・7FF5h（I/O の有効化なしで効く） | `opll-rhythm.txt` |
| `MSXAUDIO` | MSX-AUDIO（Y8950） | I/O の C0h・C1h と、メモリの 7FFFh（FS-CA1 は b0 で C0h・C1h を開く） | `rhythm.txt`、`adpcm-tones.py --target MSXAUDIO` |

音列の「`only <対象> <命令>`」の行は、その対象のときだけ流す（`rhythm.txt` の I/O Enabler2 の書き込み）。
`tones.tcl` は環境変数 `Y8960_TARGET` で同じ対象を受け取る。openMSX の上流の実装と比べるときは、
拡張を `fmpac` や `audio` にして `Y8960_TARGET` を `FMPAC` / `MSXAUDIO` にする。`fmpac` の拡張は
`fmpac.rom` をユーザーデータの `systemroms/` に置く必要がある。

2 つの録音の表示名は `tone-levels.py --names A,B` で替える（既定は `openMSX,実機`）。実チップと Y8960 の実機や、
上流と Y8960 のエミュレーションを比べるときに使う。左右はパワーで平均するので、モノラルの実チップを片側だけに
録っても値が出る。

```sh
# OPLL: FM-PAC の実チップ
powershell -ExecutionPolicy Bypass -File doc/fork/y8960/level/tones-mga.ps1 -Target FMPAC \
    -Sequence doc/fork/y8960/level/opll-rhythm.txt -Port COMn -Device <番号> -OutDir "$OUT/opll-fmpac"
py doc/fork/y8960/level/tone-levels.py --seq doc/fork/y8960/level/opll-rhythm.txt --ref opll-ch1 \
    --names Y8960,YM2413 "$OUT/opll-y8960/tones-mga.wav" "$OUT/opll-fmpac/tones-mga.wav"

# Y8950: MSX-AUDIO の実チップ。08h の既定 00h は 256Kbit の DRAM（256KB に増設した FS-CA1 など）。
# 64Kbit の DRAM のカートリッジでは --r08 で 08h を替える
py doc/fork/y8960/level/adpcm-tones.py --target MSXAUDIO "$OUT/adpcm-y8950.txt"
```
- 音列の環境変数 `Y8960_TONES` と `-Sequence` で別の音列を流せる。測りたいものに合わせて音列を足すときは、
  `tones-mga.ps1` が通す番地とポートの範囲に収める

### リズム音に波形選択が掛かるかを実物で測る

OPL2 の波形選択（E0h-F5h、01h の b5）がリズム音に掛かるかを、実物の YM3812 と Y8960 で測る道具が `level/rhythm-ws/` にある。
回帰テストではない。結果と経緯は `implementation-plan.md` の §8 の 2026-11-14 (8)・(9)。

実機に流すのは FMEngineTest の `dev/hwtest` の仕組み（`mkhw.py` と FMEngineTest。チップへ書くプラグインは隣の FitomHwIF から取る）。
`mkhw.py` で作業用のディレクトリを作り、そのパッチをここの道具で書き換えてから流す。

```sh
# 作業用のディレクトリを作る（FMEngineTest の dev/hwtest で）。YM3812 は SPFM Light の台、Y8960 は MGA
py mkhw.py <RUN> --port COMn --interface SPFM_LIGHT --module RE1-YM3812_3526 --lead-ms 3000
py mkhw.py <RUN> --port COMn --cartridge Y8960 --chip OPL2EX --lead-ms 3000
# パッチを書き換える（Y8960 は opl2ex.json）。mkhh.py・mkwse.py も同じ形
py doc/fork/y8960/level/rhythm-ws/mkws.py <RUN>/patches/opl2.json
```

```powershell
# 1 回録る。SPFM Light の台は最後の状態を保つので -ResetSuite を付ける（MGA は毎回電源を切るので要らない）。
# 録音の道具はいつも tones-mga.wav に書くので、回ごとに -OutDir を分ける。-Device の番号は tones-mga.ps1 -ListDevices で見る
powershell -ExecutionPolicy Bypass -File doc/fork/y8960/level/rhythm-ws/take.ps1 -RunDir <RUN> `
    -Suite suite_hw_SPFM_LIGHT_OPL2.json -ResetSuite suite_reset_SPFM_LIGHT_OPL2.json `
    -OutDir <OUT>/take1 -Recorder (Resolve-Path doc/fork/y8960/level/tones-mga.ps1).Path -Device <番号>
```

```sh
# 3 回録って、まとめて判定する
py doc/fork/y8960/level/rhythm-ws/anaws.py <OUT>/take1/tones-mga.wav <OUT>/take2/tones-mga.wav <OUT>/take3/tones-mga.wav
```

- 録音の長さは `take.ps1 -Seconds` で決める（既定 38 秒）。試験が流れる時間は、`mkws.py` で約 29 秒（MGA は約 31 秒）、
  `mkhh.py` で約 25 秒、`mkwse.py` で約 22 秒
- 判定器を変えたら、`synth*.py` の合成の録音で、効くものと効かないものの両方の判定を見直す。位置合わせを崩しやすいのは、
  録音の頭のクリック、MGA の電源投入の音と床の上昇、ときどき 1.4 秒ほどに延びる歩、静かな打の連続。合成の録音はこれらを含む
- リズム音は持続を持たず、鍵を押している間も RR で減る。`anaws.py`・`anahh.py` の帯域の値は 400ms の窓全体に 1 枚のハン窓を
  掛けて測るので、重みが窓の中央に寄り、減衰の速い音では立ち上がりの部分がほとんど効かない（RMS は窓を掛けずに測る）。
  `anacon.py` は 10ms の枠ごとに測って平均する

### Y8960 の HH が C7h の CON に縛られるかを実物で測る

v0.9.14 までの Y8960 の RTL は、リズム時の HH を、HH・SD のチャンネルの C7h の CON（b0）が 1 のときだけ出力に出していた。実物の OPL2 は
CON によらず出す。Y8960 が取り込んだ JTOPL（2026-01-22 版）の `jtopl_reg.v` の `disable_con` の行が原因で、jotego/jtopl では
`f96ff3ef`（2026-07-17）で直っている。Y8960 は v0.9.15 でこれを取り込み、v0.9.16 の実物はこの試験で `CON does not matter` になった。
結果と経緯は `implementation-plan.md` の §8 の 2026-11-14 (13)・(14) と 2026-11-16 (3)。

作業用のディレクトリの作り方と `take.ps1` の使い方は上の節と同じ（Y8960 は MGA、`opl2ex.json`）。

```sh
py doc/fork/y8960/level/rhythm-ws/mkcon.py <RUN>/patches/opl2ex.json
# 3 回録ってから
py doc/fork/y8960/level/rhythm-ws/anacon.py <OUT>/take1/tones-mga.wav <OUT>/take2/tones-mga.wav <OUT>/take3/tones-mga.wav
```

- v0.9.14 までは `verdict: CON silences HH`（C7h=00h の HH が床のまま）。v0.9.16 は `verdict: CON does not matter`
- 打 0 は、BDh の最初の書き込みでリズムの有効化と HH の鍵を同時に立てる打。v0.9.12 の実物では、CON = 0 でも C7h=01h の打より
  9〜10dB 小さく鳴る。`--rhy-first` を付けると、打 0 の前にリズムだけを有効にする区間を置き、打 0 は鳴らない
- 試験が流れる時間は約 24 秒。BD の挙動は見ない

### リズム時の TT・HH に FB が掛かるかを実物で測る

実物の YM3812 はリズム時の TT（TOM）と HH にチャンネルの FB を掛けない。v0.9.14 までの Y8960 の RTL（JTOPL）は掛けていた。jotego/jtopl に
issue を出した（https://github.com/jotego/jtopl/issues/17 ）。Y8960 は v0.9.16 で直し、この試験で TT・HH とも `does not apply` になった。
結果と経緯は `implementation-plan.md` の §8 の 2026-11-14 (17)・(18) と 2026-11-16 (3)。

作業用のディレクトリの作り方と `take.ps1` の使い方は上の節と同じ。

```sh
py doc/fork/y8960/level/rhythm-ws/mkfb.py <RUN>/patches/opl2ex.json --settle     # YM3812 は opl2.json
# 3 回録ってから
py doc/fork/y8960/level/rhythm-ws/anafb.py <OUT>/take1/tones-mga.wav <OUT>/take2/tones-mga.wav <OUT>/take3/tones-mga.wav
```

- 回が有効なのは、対照（旋律の ch0）が「掛かる」ときだけ。v0.9.12 の Y8960 は、初期化の直後の打に小さな広い帯域の音が乗り、正弦波の
  対照のばらつきを大きくするので、`--settle`（初期化だけの無音の区間を先に置く）を付ける
- v0.9.14 までの Y8960 は `TT: ... -> applies`。実物の YM3812 と v0.9.16 の Y8960 は TT・HH とも `does not apply`
- HH は打ごとの揺らぎが大きく、FB が掛かる Y8960 でも `undecided` になる。HH の差は RMS でも見る（直る前の Y8960 では FB7 の打が約 2dB 大きい）
- 試験が流れる時間は約 25 秒（`--settle` で約 26 秒）

### FB の深さと、FB の和の溢れを実物で測る

実物の YM3812 は、変調器の 2 つ前までの出力の和を溢れなく取り、`9 - FB` だけシフトして位相に足す。v0.9.14 までの Y8960 の RTL（JTOPL）は
シフトは同じだが、和を 13 ビットで取るので、変調器の出力が -6dB より大きいと和が折り返し、FB 1〜5 の倍音の形が変わる。
jotego/jtopl の現行版は、和は 13 ビットのままでシフトを `10 - FB` にしていて、FB が実物の半分になる。jotego/jtopl に issue を出した
（https://github.com/jotego/jtopl/issues/18 ）。Y8960 は v0.9.15 で和を 14 ビットにし、この試験で `real` だけが `fits` になった。
結果と経緯は `implementation-plan.md` の §8 の 2026-11-14 (20) と 2026-11-16 (3)。

旋律の ch0 の変調器だけを 440Hz で、FB 0〜7 を TL 0 と TL 12 で鳴らし、H2〜H8 を、和の幅（14 / 13 ビット）とシフト
（`9 - FB` / `10 - FB`）の 4 つの組み合わせのモデル（`fbmodel.py`）と比べる。経路の周波数特性は MULT 1〜8 の正弦波で測って引く。
作業用のディレクトリの作り方と `take.ps1` の使い方は上の節と同じ（SPFM Light の台は `-ResetSuite` を付ける）。

```sh
py doc/fork/y8960/level/rhythm-ws/mkfbd.py <RUN>/patches/opl2ex.json     # YM3812 は opl2.json
# 3 回録ってから（take.ps1 は -Seconds 44）
py doc/fork/y8960/level/rhythm-ws/anafbd.py <OUT>/take1/tones-mga.wav <OUT>/take2/tones-mga.wav <OUT>/take3/tones-mga.wav
```

- 実物の YM3812 と v0.9.16 の Y8960 は `real`（和 14 ビット、`9 - FB`）だけが `fits`。v0.9.14 までの Y8960 は `y8960`（和 13 ビット、
  `9 - FB`）だけが `fits`。jotego/jtopl の現行版を写した RTL なら `pr16`（和 13 ビット、`10 - FB`）になるはず（鳴らしたことはない）
- 判定は FB 1〜6 の 12 打で、FB 7 は表示だけ。H1 に対して -60dB より下の倍音は比べない。理由は `anafbd.py` の冒頭
- 判定器を変えたら `synthfbd.py` の合成の録音（仮説ごとに 1 本）で、作った仮説だけが `fits` になることを見直す。
  `py synthfbd.py <出力先> [乱数の種] [クロックのずれ ppm]`
- 試験が流れる時間は約 31 秒（無音の区間と 24 打）

### 減衰とリリースの速さを実物で測る

実物の YM3812 の減衰とリリースは Nuked-OPL3 の規則どおりに進む。v0.9.14 までの Y8960 の RTL（JTOPL）は、減衰の歩が 2 倍の頻度で来て、
リリースの速さに +2 が足され、KSR の足し分が実物の半分になっていた。jotego/jtopl に issue を出し（https://github.com/jotego/jtopl/issues/19 ）、
jotego/jtopl は PR #20 で直した。Y8960 は v0.9.15 で別の形（EG のカウンタを半速にする）で直し、この試験で `real` だけが `fits` になった。
結果と経緯は `implementation-plan.md` の §8 の 2026-11-14 (22) と 2026-11-16 (1)・(3)。

旋律の ch0 の変調器だけで、減衰（DR）とリリース（RR）を 13 打鳴らし、包絡の傾き（dB/s）を 3 つのモデル（`egmodel.py`。Nuked-OPL3 の
規則、Y8960 の写しの JTOPL、jotego/jtopl の現行）と比べる。作業用のディレクトリの作り方と `take.ps1` の使い方は上の節と同じ。

```sh
py doc/fork/y8960/level/rhythm-ws/mkeg.py <RUN>/patches/opl2ex.json     # YM3812 は opl2.json
# 3 回録ってから（take.ps1 は -Seconds 32）
py doc/fork/y8960/level/rhythm-ws/anaeg.py <OUT>/take1/tones-mga.wav <OUT>/take2/tones-mga.wav <OUT>/take3/tones-mga.wav
```

- 実物の YM3812 と v0.9.16 の Y8960 は `real` だけが `fits`。v0.9.14 までの Y8960 は `y8960` だけが `fits`。`pr16` は jotego/jtopl の
  PR #16 の後、PR #20 の前の版のモデル（鳴らしたことはない）
- 打の並びと、どの打がどのずれを見るかは `mkeg.py` の冒頭。A の打（ブロック 1）は KSR の足し分が両者とも 0 で、歩の頻度とリリースの +2 だけを見る。
  B の打（ブロック 4）は KSR を見る
- 速さ 48 の打（A-D12）は表示だけで判定に使わない。JTOPL の予測では 40dB の落ちが約 4ms で終わり、包絡では測れない
- 判定器を変えたら `syntheg.py` の合成の録音（仮説ごとに 1 本）で、作った仮説だけが `fits` になることを見直す。
  `py syntheg.py <出力先> [乱数の種] [クロックのずれ ppm]`
- 試験が流れる時間は約 18 秒（MGA は約 20 秒）

### リズム音の SD・CY・HH の作り方を実物で見分ける

リズム音の SD・CY・HH の作り方は、今の openMSX の `Y8950` と YM3812（Nuked-OPL3、openMSX の `YMF262`）で違う。HH・SD・TC のスロットの
MULT を打ごとに替え、作り方によって線スペクトルの位置が分かれる 12 打を鳴らし、`rhymodel.py` の模型 3 つ（`nuked`、`ymf262`、`y8950`）の
どれに近いかを判定する。実物の Y8950 と YM3812 は、SD・HH が `YM3812 form`、CY が `undecided`（理由は下）で、線の並びは `nuked` に近い。
結果と経緯は `implementation-plan.md` の §8 の 2026-11-14 (25)・(26)。

作業用のディレクトリの作り方と `take.ps1` の使い方は上の節と同じ。SPFM Light の台の Y8950 は `mkhw.py` に `--module RE1-Y8950 --test Y8950` を
渡す。台に 2 枚挿すときは、`--light-slot` でスロットを選び、録る前にもう一方のスロットの `suite_reset_*.json` も流してチップを黙らせる。

```sh
py doc/fork/y8960/level/rhythm-ws/mkform.py <RUN>/patches/y8950.json     # YM3812 は opl2.json
# 3 回録ってから（take.ps1 は -Seconds 26）
py doc/fork/y8960/level/rhythm-ws/anaform.py <OUT>/take1/tones-mga.wav <OUT>/take2/tones-mga.wav <OUT>/take3/tones-mga.wav
# 実物どうし、または実物とエミュレータを、線の突き出しの並びで比べる（判定には使わない見方）
py doc/fork/y8960/level/rhythm-ws/cmpreal.py --a <Y8950 の録音> ... --b <YM3812 の録音> ...
```

```sh
# openMSX の側。同じ打を MSX-AUDIO の拡張で鳴らす（$EXE と環境変数は「テストの回し方」と同じ）
py doc/fork/y8960/level/rhythm-ws/mkform.py --tones "$OUT/form.txt"
Y8960_TEST_OUT="$OUT" Y8960_TONES="$OUT/form.txt" Y8960_TARGET=MSXAUDIO $EXE -machine C-BIOS_MSX2+ -ext audio \
    -script "$(pwd)/doc/fork/y8960/level/tones.tcl"
py doc/fork/y8960/level/rhythm-ws/anaform.py "$OUT/tones-openmsx.wav"
```

- 今の openMSX の `Y8950` は 3 音とも `current Y8950 form`。リズム音を Nuked-OPL3 の形に直せば、SD・HH が `YM3812 form` になり、`cmpreal.py` で
  実物と相関が 0.9 を超えるはず（直した版を鳴らしたことはない）
- CY は、実物の YM3812 でも `undecided` になる。模型 `nuked` で「無い」とみなす境目（5dB）の近くの線が、録音には在るため。線ごとの値は
  `cydetail.py <録音> CY-a CY-b` で見る
- 線の位置は TL によらない。TL 0 では SPFM Light の録音がクリップしたので、`mkform.py` は TL 16 にしてある。打の前の床の中身（電源のうなりか
  どうか）は `floorpeek.py` で見る
- 判定器を変えたら、`synthform.py` の合成の録音（模型ごとに 1 本）で、作った模型の側だけが勝つことを見直す。
  `py synthform.py <出力先> [乱数の種] [クロックのずれ ppm]`
- 試験が流れる時間は約 17 秒

### CY の位相の定数を実物で見分ける

リズム音の CY の位相は、`rmXor` で 2 つの値を取る。Nuked-OPL3 は 080h / 280h、MAME と ymfm は 100h / 300h。波形 3 では、
080h / 280h はどちらも同じ正の値（一定の直流）、100h / 300h はどちらも無音になる。録音の経路は交流で結ばれているので、直流は鍵の
入りと切りの一瞬の音として現れる。実物の YM3812 では CY の波形 3 が無音で、100h / 300h の側だった。結果と経緯は
`implementation-plan.md` の §8 の 2026-11-15 (2)。

作業用のディレクトリの作り方と `take.ps1` の使い方は「リズム音に波形選択が掛かるかを実物で測る」と同じ。YM3812 は SPFM Light の台で
`--module RE1-YM3812_3526`。台に 2 枚挿しているときは、録る前にもう一方のスロットの `suite_reset_*.json` も流してチップを黙らせる。

```sh
py doc/fork/y8960/level/rhythm-ws/mkcyws.py <RUN>/patches/opl2.json
# 3 回録ってから（take.ps1 は -Seconds 54）
py doc/fork/y8960/level/rhythm-ws/anacyws.py <OUT>/take1/tones-mga.wav <OUT>/take2/tones-mga.wav <OUT>/take3/tones-mga.wav
# openMSX の Type::Y8960 で同じ打を鳴らす（tests/y8950-pr の harness.sh の差し込みを入れた exe で）
py doc/fork/y8960/level/rhythm-ws/mkcyws.py --tones "$OUT/cyws.txt"
Y8960_TEST_OUT="$OUT" Y8960_TONES="$OUT/cyws.txt" $EXE -machine C-BIOS_MSX2+ -ext audio-y8960test \
    -script "$(pwd)/doc/fork/y8960/level/tones.tcl"
```

- 1 巡は CY 波形 0（目印）、CY 波形 3（対象）、SD 波形 3（どちらの定数でも無音の対照）、CY 波形 2（どちらの定数でも直流になる、
  一瞬の音の大きさの基準）。5 巡と最後の目印。試験が流れる時間は約 45 秒
- 一瞬の音は 2ms ほどで消える（SPFM Light と録音の機器の組）。5ms の枠の RMS では薄まって決まらなかったので、判定器は 1ms ごとの
  最大の絶対値で測る。TL 10h では一瞬の音が床から十分に出なかったので、`mkcyws.py` は TL 0 にしてある
- 判定器を変えたら、`synthcyws.py` の合成の録音（時定数 1・30・300ms、鍵の操作だけで出る小さな音）で見直す。
  `py synthcyws.py <出力先> [乱数の種]`

### リズム時の BD が C6h の CON で FM を止めるかを実物で測る

実物の YM3812・Y8950 と v0.9.16 の Y8960 は、リズム時の BD を、C6h の CON（b0）が 0 なら変調器の FM を掛けたキャリアで、1 なら
キャリアだけで鳴らす（変調器は出力に混ざらない）。openMSX の `Y8950` とフォークの `Y8960OPL2` は、直す前は CON によらず FM を
掛けていた。結果と経緯は `implementation-plan.md` の §8 の 2026-11-16 (2)・(3)。

旋律の ch0（対照）と BD を同じ音色で、CON 0 と 1 を交互に 16 打鳴らす。キャリアは MULT 2、変調器は MULT 3 なので、FM が掛かると
f と 5f に線が立ち、変調器が出力に混ざると 3f に線が立つ。作業用のディレクトリの作り方と `take.ps1` の使い方は「リズム音に波形選択が
掛かるかを実物で測る」と同じ。SPFM Light の台の Y8950 は `mkhw.py` に `--module RE1-Y8950 --test Y8950` を渡す。台に 2 枚挿している
ときは、録る前にもう一方のスロットの `suite_reset_*.json` も流してチップを黙らせる。

```sh
py doc/fork/y8960/level/rhythm-ws/mkbd.py <RUN>/patches/opl2.json     # Y8950 は y8950.json、Y8960 は opl2ex.json
# 3 回録ってから（take.ps1 は -Seconds 32。MGA は 34）
py doc/fork/y8960/level/rhythm-ws/anabd.py <OUT>/take1/tones-mga.wav <OUT>/take2/tones-mga.wav <OUT>/take3/tones-mga.wav
# openMSX の側（$EXE と環境変数は「テストの回し方」と同じ）。MSX-AUDIO は Y8960_TARGET=MSXAUDIO と -ext audio、
# フォークの Y8960 は Y8960_TARGET を付けずに -ext HRA_Y8960
py doc/fork/y8960/level/rhythm-ws/mkbd.py --tones "$OUT/bd.txt"
Y8960_TEST_OUT="$OUT" Y8960_TONES="$OUT/bd.txt" Y8960_TARGET=MSXAUDIO $EXE -machine C-BIOS_MSX2+ -ext audio \
    -script "$(pwd)/doc/fork/y8960/level/tones.tcl"
py doc/fork/y8960/level/rhythm-ws/anabd.py "$OUT/tones-openmsx.wav"
```

- 実物の YM3812・Y8950 と v0.9.16 の Y8960 は `BD CON0: FM`、`BD CON1: carrier only`。直す前の openMSX は `BD CON1: FM`
- 回が有効なのは、対照の 8 打が期待どおり（CON 0 は `FM`、CON 1 は `carrier + modulator`）のときだけ
- 初期化で、使わないリズムの 4 スロット（HH・SD・TT・CY）を TL 63・RR 15 にする。v0.9.16 の Y8960 は、電源投入の直後に
  これを書かずにリズムを有効にすると、-11dBFS ほどの雑音が鳴り続けた
- 判定器を変えたら、`synthbd.py` の合成の録音（BD CON1 の作り方ごとに 1 本と、対照を壊したもの）で見直す。
  `py synthbd.py <出力先> [乱数の種] [クロックのずれ ppm] [FM の深さ rad]`
- 試験が流れる時間は約 21 秒（MGA は約 22 秒）

### 電源投入の直後に、鍵を押していないスロットが鳴る位置にあるかを実物で測る

v0.9.16 の Y8960 は、電源投入の直後、鍵を押したことのないスロットの EG が、減衰 0・RR 0 のリリースの状態に残っている。18 スロット中
17 が最大の音量の位置にあり（ch8 の変調器だけが静か。リズムの合図の後に測ったので、電源投入の直後からかは分けていない）、リズムを
有効にすると HH・SD が雑音として鳴り、F-Num を入れると鍵を押さなくても鳴る。実物の YM3812・Y8950 は、IC のリセットの後、どの
スロットも鳴る位置にない。結果と経緯は `implementation-plan.md` の §8 の 2026-11-16 (5)〜(9)。

これはリセットが届いていない状態で、Y8960 が立ち上がった後（4000h に ROM ヘッダが見えた後）に MGA の SRST を掛けると、リズムを
有効にしても鳴らない（§8 の 2026-11-22 (60)）。FitomHwIF は SPON の直後に SRST を送り、そのとき Y8960 はまだ立ち上がっていない
（ヘッダが見えるのは SPON の約 450ms 後）。`take.ps1` で録ると、リセットの届いていない状態を測ることになる。

道具は 3 組。初めの 2 組の作業用のディレクトリの作り方と `take.ps1` の使い方は「リズム音に波形選択が掛かるかを実物で測る」と同じ
（Y8960 は MGA が毎回電源から入れ直す。SPFM Light の台は `-ResetSuite` でリセットしてから録る）。3 組目は `tones-mga.ps1` で直接流す。

- `mkleak.py`・`analeak.py`: リズムを有効にして鳴る雑音が、HH・SD・TT・CY のどのスロットから出るか。1 スロットずつ TL 63 か RR 15 で
  黙らせ、消えた電力の取り分で判定する
- `mkslots.py`・`anaslots.py`: ch0〜8 を 1 つずつ、鍵を押さずに F-Num 244h（440Hz）を入れ、変調器（440Hz）とキャリア（880Hz）の線で
  判定する。最後に ch0 を鍵で鳴らす合図から、窓を逆算する
- `rstnoise.txt`・`anarst.py`: I/O を開けてから BDh = 20h を書き、0.5〜1.5 秒後の RMS が直前の静かな窓より 30dB 以上大きければ
  `sounds`、6dB 以内なら `quiet`。`tones-mga.ps1` に `-SlotReset` を付けると、立ち上がった後に SRST を掛けてから流す。付けた回と
  付けない回を交互に録って比べる

```sh
py doc/fork/y8960/level/rhythm-ws/mkleak.py <RUN>/patches/opl2ex.json tl     # rr で RR 15 の版
# 2 回以上録ってから（take.ps1 は -Seconds 30）
py doc/fork/y8960/level/rhythm-ws/analeak.py <OUT>/take1/tones-mga.wav <OUT>/take2/tones-mga.wav
py doc/fork/y8960/level/rhythm-ws/mkslots.py <RUN>/patches/opl2ex.json       # YM3812 は opl2.json、Y8950 は y8950.json
# 3 回録ってから（take.ps1 は -Seconds 44）
py doc/fork/y8960/level/rhythm-ws/anaslots.py <OUT>/take1/tones-mga.wav <OUT>/take2/tones-mga.wav <OUT>/take3/tones-mga.wav
# 3 組目。COMn は MGA、-Device は録音の入力（-ListDevices で見る）。付けない回と付けた回を交互に録る
powershell -ExecutionPolicy Bypass -File doc/fork/y8960/level/tones-mga.ps1 -Port COMn -Device <...> \
    -OutDir <OUT>/A1 -Sequence doc/fork/y8960/level/rhythm-ws/rstnoise.txt
powershell -ExecutionPolicy Bypass -File doc/fork/y8960/level/tones-mga.ps1 -Port COMn -Device <...> \
    -OutDir <OUT>/B1 -Sequence doc/fork/y8960/level/rhythm-ws/rstnoise.txt -SlotReset
py doc/fork/y8960/level/rhythm-ws/anarst.py <OUT>/A1 <OUT>/B1
```

- v0.9.16 の Y8960: `analeak.py` は HH・SD が `sounded`、TT・CY が `silent`。RR 15 の版でも床まで下がる。TT と CY は F-Num 0 では
  直流になって聞こえないので、`silent` は EG が静かという意味ではない。`anaslots.py` では 17 スロットが `audible`
- 実物の YM3812・Y8950: `anaslots.py` は 18 スロットとも `quiet`（YM3812 の ch6 の変調器が 1 回だけ `undecided` になった。合図より
  61dB 以上小さい）。実チップはリズムを有効にしても雑音が出ないので、`mkleak.py` は使えない
- Y8960（Config は v0.9.16 のはず）: `anarst.py` は、`-SlotReset` を付けない回が 3 回とも `sounds`（+56dB）、付けた回が 3 回とも `quiet`
- `mkleak.py` は Y8960 の今の不具合に頼っている（雑音の始まりを時刻の基準にする）。Y8960 が直ると、`analeak.py` は雑音が見つからず止まる。
  `anaslots.py` は終わりの合図で窓を置くので、直った後もそのまま使える
- Y8960 の 17 スロットを数えた録音（2026-11-16 (8)）は、終わりの合図を足す前の版で、窓を BDh=20h の雑音から置いた
- 判定器を変えたら、合成の録音で見直す。`py synthleak.py <出力先> [乱数の種]`（HH と SD、SD だけ、4 つとも）、
  `py synthslots.py <出力先> [乱数の種]`（実チップの形、Y8960 の形、2 スロットだけ）
- 試験が流れる時間は `mkleak.py` が約 17 秒、`mkslots.py` が約 31 秒（どちらも lead の 3 秒を含む）

## `Y8950` の PR を確かめる

upstream に出す `Y8950` の拡張は、upstream/master から切った worktree で、段（コミット）ごとに組んで確かめる。段ごとのファイルの写しを
作業用のディレクトリの `snap-<段>/` に置き、コミットの本文の下書きを `messages.txt`（`=== <段>` の見出しで区切る）に書く。経緯と、
確かめた結果は `implementation-plan.md` の §8 の 2026-11-15 (1)・(2)。

道具は `tests/y8950-pr/` にある。環境変数 `PR` に worktree の根、`WORK` に作業用のディレクトリ（`exe/`・`out/`・`seq/`・`user/` を置く）
を渡す。`WORK` は worktree の `derived/` の下など、短いパスに置く。

```sh
T=doc/fork/y8960/tests/y8950-pr
export PR=<worktree> WORK=<作業用>
mkdir -p "$WORK/user/machines" "$WORK/exe" && cp "$PR"/Contrib/cbios/* "$WORK/user/machines/"
py $T/gen_seq.py "$WORK/seq"; py $T/gen_ws.py "$WORK/seq/ws.txt"
# ベース（変える前の upstream）を組み、exe/base.exe に控えて基準を録る
sh $T/build.sh "$WORK/build-base.log" && cp "$PR/derived/x64-VC-Release/install/openmsx.exe" "$WORK/exe/base.exe"
sh $T/run.sh "$WORK/exe/base.exe" "$WORK/out/base-mel" "$WORK/seq/mel.txt" audio   # rhy も同じ
#   PCM_BSY（pcmbsy.tcl）と、古い版のセーブステート（state.tcl を T_MODE=save T_NAME=y8950v1）もベースで取っておく
# 段ごとに: 写しを置いて組み、ベースと比べる
sh $T/build.sh "$WORK/build-<段>.log" && sh $T/stage.sh <段>
# Type::Y8960 は、差し込みを入れて組んだ exe で試す（差し込みはコミットしない）
sh $T/harness.sh on; sh $T/build.sh "$WORK/build-h.log"; cp "$PR/derived/x64-VC-Release/install/openmsx.exe" "$WORK/exe/h.exe"; sh $T/harness.sh off
# 段をコミットにする（コミットごとに組む）
sh $T/commits.sh a b c d e
```

- `stage.sh`: 回帰の音列 2 本（楽音・BD・TOM・ADPCM と、SD・CY・HH）をチャンネルごとに録ってベースとバイト単位で比べ、PCM_BSY と古い版の
  セーブステートの読み込みも比べる
- `Type::Y8960` の確かめ: `cmpdir.py <差し込みの録音> <フォークの main の Y8960 OPL2 の録音> --scale 0.70710678`（フォークは中央の定位で
  √2/2 倍。音列は `seq/y8960.txt` を両方に流す）、`wscheck.py`（リズム音の波形選択を符号で見る。`seq/ws.txt`）、`pcmbsy.tcl`、
  `state.tcl` の書いた後と読んだ後を `cmpshift.py` で比べる（録り始めがずれるので、ずらしを合わせる）、`firmware.tcl`（音源・端子・
  デバッグ対象の名前の一覧）
- 雑音の発生器: `gen_noise.py` の音列（ch7・ch8 の F-Num 0 で HH と CY の位相を止め、HH と SD の出力から雑音のビットを読む）を
  チャンネルごとに録り、`noisecheck.py <録音> rtl|nuked` で模型と 1 ビットずつ照合する。両方の型とも `nuked` に合い、`rtl`
  （Y8960 の RTL の発生器）の模型では状態が解けない
- `perf.sh`: 速度制限なしで 300 秒ぶんを 5 巡流し、実時間を比べる
- openMSX のセーブステートは `OPENMSX_USER_DATA/../savestates`、つまり `WORK` の下に書かれる

## Y8960 の PR を確かめる

#2288 の作り直し（`YM2413` の `Type::Y8960` と `Y8960Cartridge`）は、upstream/master から切った worktree の枝
`y8960-v3` で、コミットごとに組んで確かめる。経緯と結果は `implementation-plan.md` の §8 の 2026-11-16 (20) 以降。道具は
`tests/y8960-pr/` にあり、`tests/y8950-pr/` の `build.sh`・`run.sh`・`chrec.tcl`・`cmpdir.py`・`cmpshift.py` も使う。環境変数は
「`Y8950` の PR を確かめる」と同じ。

```sh
T=doc/fork/y8960/tests/y8960-pr; U=doc/fork/y8960/tests/y8950-pr
export PR=<worktree> WORK=<作業用>
py $T/gen_patches.py "$PR/src/sound"            # opll.cc の 3 表を NukeYKT の形で出す（YM2413 の表で照合してから）。opll.cc がある 033b9731c より前の上流で
py $T/gen_opll.py "$PR/src/sound" "$WORK/seq"   # OPLL の音列
# YM2413 の Type::Y8960 は、差し込み（MSX-MUSIC の構築子。コミットしない）を入れて組んだ exe で試す
sh $T/harness.sh on; sh $U/build.sh "$WORK/build-h.log"; cp "$PR/derived/x64-VC-Release/install/openmsx.exe" "$WORK/exe/h.exe"; sh $T/harness.sh off
sh $U/run.sh "$WORK/exe/h.exe" "$WORK/out/bank-c" "$WORK/seq/bank-c.txt" fmpac-y8960test "Y8960 test" 14   # bank-d0〜d3 も
py $T/cmpbank.py "$WORK/out/bank-c" "$WORK/out/bank-d0" "$WORK/out/bank-d1" "$WORK/out/bank-d2" "$WORK/out/bank-d3"
# Y8960 本体: SCC と音量（メモリと最終ミックスだけを使うので、フォークの main の exe でも流せる）とデバッガブル
Y8960_TEST_OUT="$WORK/out/scc" <exe> -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script "$(pwd)/$T/scc.tcl"; py $T/check_scc.py "$WORK/out/scc"
Y8960_TEST_OUT="$WORK/out/mixer" <exe> -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script "$(pwd)/$T/mixer.tcl"   # 最終行の RESULT
# ブロックごと（OPLL・OPL2・SSG）も同じ形: <exe> ... -script $T/opll.tcl のあと py $T/check_opll.py <出力先>
# 新旧の最終ミックスの差: py $T/cmpmix.py <新の出力先> <旧の出力先>
# 開いた I/O ポートがセーブステートをまたぐか: cart_state.tcl を T_MODE=save / load、T_WHICH=opll / opl2 で
# 動いている MSX-TIMER のカウンタがセーブステートをまたぐか: timer_state.tcl を T_MODE=save / load で（両方の state.txt が一致すること）
# 一揃い（フォークの試験、ここの試験、セーブステートの往復、2 本差し、-testconfig）を exe ごとに回し、判定をまとめ、2 つの出力を比べる
sh $T/runall.sh <exe> <出力先> <名前>          # ONLY=<正規表現> で試験を絞れる
sh $T/summarize.sh <出力先>
py $T/cmpout.py <旧の出力先> <新の出力先>       # ファイルごとにバイトで比べる。違えば終了コード 1
# SSG の極性とミキサーの段差を実機と比べる。実機は tones-mga.ps1 に -Sequence で同じ音列を渡し、回ごとに -OutDir を分けて 3 回録る
L=doc/fork/y8960/level
Y8960_TEST_OUT=<新の出力先> Y8960_TONES="$(pwd)/$L/ssg-polarity.txt" <exe> -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script "$(pwd)/$L/tones.tcl"
py $L/ssg-polarity.py <新の出力先>/tones-openmsx.wav <旧の出力先>/tones-openmsx.wav <実機の出力先>/tones-mga.wav ...
```

- `gen_opll.py` の音列: `mus` は MSX-MUSIC の非回帰、`bank-c` と `bank-d<b>` はバンクの経路（C のバンク b のチャンネルが D_b とだけ一致する）、
  `rhy-b0` と `rhy-b3` はリズム中のバンク、`state` は `opll_state.tcl` のセーブステートの往復
- `opll_state.tcl` で書いたセーブステートは `$OPENMSX_USER_DATA/../savestates` に置かれる。書き出した側と読み込んだ側の録音は
  録り始めがずれるので `cmpshift.py` で比べる
- `check_scc.py` は各録音の後半だけで判定する。最終ミックスは、前の録音の音を直流除去とリサンプラが引きずる
- 最終ミックスで見る試験は、ほかの音源の音が混ざらないように組む。OPLL と SSG はトンネル（7FF4h/7FF5h、7FF0h/7FF1h）で書く
  （C-BIOS_MSX2+ は 7Ch/7Dh に MSX-MUSIC を持ち、A0h/A1h は本体の PSG と共有）。離鍵は RR を上げてから行い、リズムの前は余韻が消えるまで待つ
- `runall.sh` は回している間 `$PR/share` を読む。回している間に worktree の枝を切り替えると、拡張が読めずに終了コード 1 で終わる。
  機種の定義は `$WORK/user/machines`（`$PR/Contrib/cbios` から写す）、システム ROM は `$WORK/user/systemroms` に置く。無いと
  `-testconfig` の `Panasonic_FS-CA1`・`fmpac` が 1 になる
- `runall.sh` は 1 回を 60 秒で打ち切る。Tcl の `after` の中でエラーになると openMSX が終わらないため。コミットの途中の段では、
  まだ無いブロックの試験がこの形で打ち切られ、`rc.txt` が 124 になる。新旧で同じ試験が 124 になることを見る
- `PR=` には、今の `main` の作業ツリーの根も渡せる。`main` のコードは upstream と同じか、上流に出す直しを先に持つだけなので、
  PR の枝と同じ試験が当てはまる。その直しを持たない枝では、直しの試験が落ちる（`mapper-mirror.tcl` は直す前の exe だと起動の直後に
  落ち、`rc.txt` が 0 でなくなる。`opl2-read.tcl` は PCM_BSY の 4 項目が、`mapper-romblocks.tcl` は RAM のバンクの 10 項目が落ちる）

## 取り込み元

Y8960 の実装本体は buppu3/openMSX の `y8960` ブランチ由来で、
そのうち Y8960 分の 15 コミットを cherry-pick したもの（GPL、著者情報は保持）。
履歴に残っているのは 14 件で、1 件は取り消した変更だったので追従のときに空になった。
経緯は `implementation-plan.md` §3.0。

一次仕様である hra1129/Y8960_Cartridge からは**何も取り込んでいない**。
`hardware-notes.md` は RTL と仕様書を読解した結果の記述であって、複製ではない。
理由はルートの `CLAUDE.md` §1。
