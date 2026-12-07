# turboR PCM と 1 ビット音の状態がセーブステートを越えて残るかの回帰テスト。
#
#   T_MODE=save T_NAME=<名前> T_OUT=<dir> openmsx -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script pcm-state.tcl
#     A5h=02h（ダブルバッファ、音あり）、AAh の bit7 を 1 にし、A4h に 00h を書いた直後（次の区切りの前）に保存する
#   T_MODE=load T_NAME=<名前> T_OUT=<dir> openmsx -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script pcm-state.tcl
#     読み込んですぐ、PCM（Y8960 PCM_ch1_record）と 1 ビット音（Y8960 keyclick_ch1_record）のチャンネルを録る。
#     10ms 後に A4h に FFh を書き、さらに 10ms 録る
#
# 判定は check-pcm-state.py が行う。保存したときの状態が戻っていれば、読み込んだ後の最初の区切りで
# PCM が +127 に上がり（区切りを待つ値が残っている）、FFh を書くと -128 に下がる（ダブルバッファで
# 音ありのまま）。1 ビット音は読み込んだときから 1。
# PCM と 1 ビット音を持たない版で保存したものを読むと、どちらも黙っている（リセットの状態）。

# 人間の並行作業とキー入力が衝突しないよう、ウィンドウを出さずに走らせる。
# この 2 行は必ず先頭に置くこと（設定が効く前にウィンドウが作られてしまう）。
set renderer none
set sound_driver null

set OUT $::env(T_OUT)
set NAME $::env(T_NAME)
set ::f [open $OUT/state.txt w]

proc io {port val} { debug write ioports $port $val }

# 先に CPU を DI; HALT で止める。C-BIOS の割り込みは AAh を読んで書き戻すので、読み込んだ後に
# 本体の PPI の bit7 を Y8960 に書き直し、保存した 1 ビット音の状態を見えなくする。
# 止めた CPU はセーブステートに入るので、読み込んだ後も止まっている。
proc do_save {} {
	debug write memory 0xE000 0xF3
	debug write memory 0xE001 0x76
	reg PC 0xE000
	io 0xA5 0x02
	io 0xA4 0x7F
	after time 0.01 {
		io 0xAA [expr {[debug read ioports 0xAA] | 0x80}]
		io 0xA4 0x00
		if {[catch {savestate $::NAME} msg]} { puts $::f "save ERROR: $msg" } else { puts $::f "save OK" }
		close $::f
		exit
	}
}

proc do_load {} {
	if {[catch {loadstate $::NAME} msg]} {
		puts $::f "load ERROR: $msg"
		close $::f
		exit
	}
	puts $::f "load OK"
	set "::Y8960 PCM_ch1_record" "$::OUT/pcm.wav"
	set "::Y8960 keyclick_ch1_record" "$::OUT/keyclick.wav"
	after time 0.01 {
		io 0xA4 0xFF
		after time 0.02 {
			set "::Y8960 PCM_ch1_record" ""
			set "::Y8960 keyclick_ch1_record" ""
			close $::f
			after time 0.05 exit
		}
	}
}

after time 2 [expr {$::env(T_MODE) eq "save" ? "do_save" : "do_load"}]
