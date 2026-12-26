# このフォークで作業するときの規則

本リポジトリは upstream の openMSX (https://github.com/openMSX/openMSX) の
unofficial fork である。**本書は upstream には無い、このフォーク固有のファイル。**
事実関係と文書の索引は `doc/fork/README.md` を見ること。

## 1. 持ち込んではいけないもの

openMSX は **GPL-2.0-only**（`meson.build` の `license` 宣言）。
次はライセンスが非互換なので、**コードもデータも取り込まない**。

- **hra1129/Y8960_Cartridge の FPGA ソースと図表。**
  そのライセンスは条項 3 で「書面による事前の許可なしに販売、および
  商業的な製品や活動に使用しないこと」を課している。
  非商用制限は GPL と両立しない

`doc/fork/y8960/hardware-notes.md` は**読解した事実の記述**であって、コードや文章の
複製ではない。仕様を参照するのは構わないが、この線を越えない。

## 2. 帰属表示が要るデータ

"Copyright free OPLL(x) ROM patches" (David Viens / Hubert Lamontagne) の
OPLL-X / OPLL-P / VRC7 音色データは、**CC BY-SA なので、持つなら帰属表示が要る**
（出所は 2026-09-09 に確認済み）。今の `main` は持たない（OPLL の音色表は upstream と同じ
Nuked-OPLL のもの）。リリースのタグ `21.0-y8960.1`〜`.5` は持っていて、表示もそれぞれの
ルートの `README` にある。このデータを `main` に戻すなら、`README` に表示を戻す。

## 3. 文書をどこに置くか

**フォーク固有の文書は `doc/fork/` 配下に置き、upstream の文書はなるべく触らない。**
`doc/` 直下や `doc/internal/` は upstream の文書が入る階層なので、そこには足さない。
upstream を取り込むときに衝突せず、どれがフォークの成果物かが階層で分かる。

- `CLAUDE.md`（本書、リポジトリのルート）— AI 向けの規則
- `doc/fork/README.md` — 人間向けの情報リソース。事実と索引
- `doc/fork/<主題>/` — 主題ごとの文書

### 例外: ルートの `README`

**`README` だけは upstream のものに追記する。** GitHub のフロントページであり、
ここに集約する理由がある。置くのは次の 2 つ。

- **フォークである旨** — upstream ではないこと、何が足してあるか、報告先。
  無いと利用者が upstream と取り違える
- **帰属表示**（§2）。表示が要るデータを持つときだけ。目に触れない場所に置いても意味がない

`doc/authors.txt` は upstream のクレジット一覧なので**触らない**。
フォーク側のクレジットは `README` に集める。

コードとビルド定義（`src/`, `build/`, `share/`）は、機能追加に必要な範囲で
upstream のファイルを変更してよい。「なるべく触らない」の対象外。

## 4. 作業の記録

主題ごとに作業計画と実行経緯の文書を持ち、決定・却下・訂正はその都度書く。
Y8960 なら `doc/fork/y8960/implementation-plan.md`。口頭で終えない。

主張には確度を併記する。走らせて確かめたなら**確認済み**とその手段を、
作っただけなら**未検証**、出典を示せないなら**推測**と根拠を一行。

**計画文書への記録だけのコミットは、確認を取らずに行ってよい**（2026-10-05、
ユーザーの承認）。対象は、決定・見送り・実行経緯を書き足すだけの変更。
コードや道具の変更を含むコミットと push は、その都度確認を取る。

**出典どうしの食い違いを主張するときは、名前ではなく挙動を決めている行まで辿る。**
2026-09-09 に「OPLL の番号が RTL と逆」と誤って断定した。localparam の名前だけを
見て、回路を選んでいるのが `bus_address[1]` だという 2 行を見ていなかった。
行番号を引用していても、それが名前を定義する行なら証拠にならない。

### RTL を仕様として写すとき

Y8960 はハードウェアとの結合の初期にあり、**RTL にも不具合がありうる**。RTL に書いてある
挙動を、そのまま正しい仕様として写さない。xlsx に無い挙動を RTL から取るときは、写す前に
次の 2 点を見る。

- **判定どうしが噛み合っているか。** 同じ番地を扱う判定の片方だけがモードや条件を見ている、
  といった形は不具合の候補
- **ファームウェアが使えなくなる形になっていないか。** Y8960 の BASIC 拡張は RAM モードで動く。
  RAM モードで機能が消える挙動は、そのまま写すと BASIC 側を確かめられなくなる

どちらかに当たったら、実装する前にユーザーに示す。不具合とみなした箇所は、あるべき姿で実装し、
RTL との差と前提を計画文書に書く。

## 5. openMSX を走らせるとき

**ウィンドウを出さない。** テストやスモークテストで openmsx.exe を起動するときは、
Tcl スクリプトの**先頭**に必ず次の 2 行を置く。

```tcl
set renderer none
set sound_driver null
```

設定が効く前にウィンドウが作られてしまうので、位置が先頭であることに意味がある。

理由は、ウィンドウが出るとキーボード入力を奪い、**人間の並行作業と衝突して
事故になる**こと。実際にウィンドウが出ないことは、プロセスの MainWindowHandle が
0 になることで確認できる。`renderer none` でも `recordChannel` による WAV 録音は
成立するので、音を測るテストも書ける。

`-testconfig` は構成を検証して終了するだけなのでウィンドウを作らない。

**`-testconfig` は、拡張を読めなくても理由を出さない。** Git Bash から起動すると、終了コード 1 を
返すだけで、標準出力にも標準エラーにも何も出ない。理由を見るときは `-testconfig` を使わず、通常の起動で
次のスクリプトを渡し、`ext` の失敗を `catch` してファイルに書き出させる。

```tcl
set renderer none
set sound_driver null
set out [open $::env(EXT_ERR_OUT) w]
if {[catch {ext HRA_Y8960} msg]} { puts $out "ERROR: $msg" } else { puts $out "OK" }
close $out
exit
```

## 6. ビルド

このマシン固有の詰まりどころが `doc/fork/build/README.md` にある。
msbuild には `-p:PlatformToolset=v145 -p:VcpkgEnabled=false` が要る。
理由もそちらに書いてある。

**ビルドをパイプに繋がないこと。** `msbuild ... | tail` のようにすると
パイプラインの終了コードが `tail` のものになり、ビルドが失敗しても後続の
`&&` が通ってしまう。ログはファイルにリダイレクトして終了コードを直接見る。

## 7. 出す前に

`sh doc/fork/tools/check-before-push.sh` を通す。
著者情報、trailer、ローカル固有のパスと非公開リポジトリの名前の混入、未コミット、
文書の整合、annotated タグが見えていないかを見る。

公開してよいと決まった非公開リポジトリの名前を初めて書くときだけ、
`PUBLIC_OK="名前"` を付けて走らせる。`origin/main` に入った後は要らない。

fork に push したオブジェクトは**親リポジトリから SHA で辿れて、後から消せない**。
点検は push の前にしか意味が無い。

振り返りと、そこで入れた対策の一覧は `doc/fork/retrospective.md`。

## 8. リリース

決まりと手順は `doc/fork/release/README.md`。**タグは lightweight で作る。**
annotated にすると `build/version.py` がビルド中に例外で止まる。

**upstream のタグをローカルに取り込まない。** upstream の fetch にはブランチ名を付ける
（`git fetch upstream master`）。ブランチ名なしの `git fetch upstream` は annotated タグを
取り込み、exe の版表示が `21.0-unknown` でなくなる。設定と確かめ方は `doc/fork/README.md`。

`CLAUDE.md` と `doc/fork/` は配布物に入れない。ソースアーカイブからは
`.gitattributes` の `export-ignore` で外している。`doc/fork/` に置いたものは
すべてソースアーカイブに入らないので、ビルドに要るものをここに置かない。
